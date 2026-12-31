"""Worker lifecycle against the real database, with every Docker call stubbed."""
import json
import os
import sys
import threading
import uuid
from datetime import timedelta

import pytest

import models
import settings_service
from auth import utcnow
from tests.conftest import FAKE_REDIS, PLATFORM_DIR, force_running, login_headers

sys.path.insert(0, os.path.join(PLATFORM_DIR, "lab-manager"))
import worker  # noqa: E402


class FakeDocker:
    """Records docker commands. `running` is what `docker ps` prints."""
    def __init__(self):
        self.calls, self.running = [], []

    def __call__(self, *cmd, **kw):
        self.calls.append(" ".join(map(str, cmd)))
        out = "\n".join(self.running) if cmd[1] == "ps" and "{{.Names}}" in cmd else ""
        return type("P", (), {"stdout": out, "returncode": 0})()


@pytest.fixture()
def fake_docker(monkeypatch):
    fake = FakeDocker()
    monkeypatch.setattr(worker.labrt, "run", fake)
    monkeypatch.setattr(worker, "_free_disk", lambda: worker.MIN_FREE_DISK)
    return fake


@pytest.fixture()
def stopped(monkeypatch):
    """Data of every environment the worker stops."""
    out = []
    monkeypatch.setattr(worker, "stop_lab", out.append)
    return out


@pytest.fixture()
def make_session(db, make_student, make_lab):
    # sweeps look at every session, so start from none
    db.query(models.LabSession).filter(models.LabSession.status != "expired").update({"status": "expired"})
    db.commit()

    def _make(status="running", student=None, tier="pro", **kw):
        st = student or make_student(subscription_tier=tier)
        sid = uuid.uuid4()
        kw = {"runtime_id": f"s-{sid.hex}", "container_name": f"ops-s-{sid.hex}-ws",
              "expires_at": utcnow() + timedelta(hours=1), "last_activity_at": utcnow(), **kw}
        s = models.LabSession(id=sid, student_id=st.id, lab_id=make_lab().id, status=status, **kw)
        db.add(s)
        db.commit()
        return s
    return _make


def job(s):
    return {"type": "start_lab", "session_id": str(s.id), "runtime_id": s.runtime_id, "lab_id": s.lab_id}


# ---- defects 1 and 5: cleanup ----

def test_submitted_session_is_cleaned_up(db, make_session, stopped):
    s = make_session("submitted", expires_at=utcnow() - timedelta(minutes=1))
    worker.cleanup_idle_labs()
    db.refresh(s)
    assert s.status == "expired"
    assert [d["runtime_id"] for d in stopped] == [s.runtime_id]


def test_idle_cleanup_spares_an_active_exam_until_its_hard_expiry(db, make_session, stopped):
    long_ago = utcnow() - timedelta(hours=1)
    idle, exam = make_session(last_activity_at=long_ago), make_session(last_activity_at=long_ago)
    db.add(models.ExamAttempt(session_id=exam.id, student_id=exam.student_id, lab_id=exam.lab_id,
                              mode="exam", expires_at=utcnow() + timedelta(minutes=30)))
    db.commit()
    worker.cleanup_idle_labs()
    db.refresh(idle), db.refresh(exam)
    assert (idle.status, exam.status) == ("expired", "running")
    assert "20 minutes" in idle.error

    exam.expires_at = utcnow() - timedelta(seconds=1)
    db.commit()
    worker.cleanup_idle_labs()
    db.refresh(exam)
    assert exam.status == "expired"


def test_stuck_start_expires_with_a_reason_but_a_running_start_continues(db, make_session, stopped):
    old = utcnow() - timedelta(minutes=11)
    stuck, busy = make_session("starting", started_at=old), make_session("starting", started_at=old)
    with worker._locks[busy.runtime_id]:
        worker.cleanup_idle_labs()
    db.refresh(stuck), db.refresh(busy)
    assert (stuck.status, stuck.stage, bool(stuck.error)) == ("expired", "failed", True)
    assert busy.status == "starting"


# ---- defect 2: names come from the stored session id ----

def test_stop_uses_stored_runtime_id_not_the_student_name(db, make_session, fake_docker):
    s = make_session()
    s.student.full_name = "Renamed Person"
    db.commit()
    FAKE_REDIS.sadd(worker.RUNTIMES_KEY, s.runtime_id)
    worker.stop_lab({"runtime_id": s.runtime_id})
    worker.stop_lab({"runtime_id": s.runtime_id})  # twice is fine
    filters = [c.split("label=")[1] for c in fake_docker.calls if "label=" in c]
    assert filters and all(s.runtime_id in f for f in filters)
    assert not FAKE_REDIS.sismember(worker.RUNTIMES_KEY, s.runtime_id)


def test_stop_of_a_session_without_runtime_id_asks_its_container(monkeypatch):
    calls = []

    def fake_run(*cmd, **kw):
        calls.append(" ".join(cmd))
        return type("P", (), {"stdout": "mona-ab12\n" if cmd[1] == "inspect" else ""})()
    monkeypatch.setattr(worker.labrt, "run", fake_run)
    worker.stop_lab({"runtime_id": None, "container_name": "mona-ab12-ws-1"})
    assert any("label=com.docker.compose.project=mona-ab12" in c for c in calls)


# ---- defects 3, 4, 6: starting ----

def test_start_does_not_evict_other_sessions(db, make_session, make_student, monkeypatch, fake_docker):
    st = make_student(subscription_tier="pro")
    other, new = make_session(student=st), make_session("starting", student=st)
    monkeypatch.setattr(worker, "_start_compose", lambda *a: "ws-1")
    worker.start_lab(job(new))
    db.refresh(other), db.refresh(new)
    assert (other.status, new.status, new.stage) == ("running", "running", "ready")


@pytest.mark.parametrize("tier,minutes", [("free", 45), ("pro", 200), ("enterprise", 200)])
def test_session_time_comes_from_admin_settings(db, make_session, monkeypatch, fake_docker, tier, minutes):
    settings_service.get_all(db)  # a cached copy, like a worker that has been up for days
    key = f"default_session_minutes_{'free' if tier == 'free' else 'pro'}"
    db.merge(models.PlatformSetting(key=key, value=str(minutes)))
    db.commit()
    try:
        s = make_session("starting", tier=tier, expires_at=None)
        monkeypatch.setattr(worker, "_start_compose", lambda *a: "ws-1")
        worker.start_lab(job(s))
        db.refresh(s)
        left = s.expires_at.replace(tzinfo=None) - utcnow()
        assert timedelta(minutes=minutes - 1) < left <= timedelta(minutes=minutes)
    finally:
        db.query(models.PlatformSetting).delete()
        db.commit()
        settings_service.invalidate_cache()


def test_start_twice_starts_once(make_session, monkeypatch, fake_docker):
    s, starts = make_session("starting"), []
    monkeypatch.setattr(worker, "_start_compose", lambda rid, *a: starts.append(rid) or "ws-1")
    worker.start_lab(job(s))
    worker.start_lab(job(s))
    assert starts == [s.runtime_id]


def test_session_deleted_while_starting_leaves_nothing(db, make_session, monkeypatch, fake_docker):
    s = make_session("starting")
    data = job(s)

    def start(rid, lab_id, stage):
        db.delete(s)
        db.commit()
        stage("creating_nodes")  # notices the cancellation
    monkeypatch.setattr(worker, "_start_compose", start)
    worker.start_lab(data)
    assert not FAKE_REDIS.sismember(worker.RUNTIMES_KEY, data["runtime_id"])
    assert any(data["runtime_id"] in c for c in fake_docker.calls)


def test_failed_start_is_visible(db, make_session, monkeypatch, fake_docker):
    s = make_session("starting")

    def boom(*a):
        raise RuntimeError("docker exec -u root: secret check text")
    monkeypatch.setattr(worker, "_start_compose", boom)
    worker.start_lab(job(s))
    db.refresh(s)
    assert (s.status, s.stage, s.error) == ("expired", "failed", worker.START_FAILED)


def test_full_host_stays_queued_with_a_reason(db, make_session, monkeypatch, fake_docker):
    s = make_session("starting")

    def full(*a, **k):
        raise worker.labrt.HostFull("others: s-somebody-else")
    monkeypatch.setattr(worker.labrt, "lab_dir", lambda lab_id: "x")
    monkeypatch.setattr(worker.labrt, "load_lab", lambda path: {"profile": "single", "loaded": []})
    monkeypatch.setattr(worker.labrt, "up", full)
    monkeypatch.setattr(worker, "HOST_FULL_WAIT", -1)
    worker.start_lab(job(s))
    db.refresh(s)
    assert (s.status, s.stage, s.error) == ("starting", "queued", worker.HOST_FULL)


def test_v3_start_reports_stages_and_skips_disruptive_setup(db, make_session, monkeypatch, fake_docker):
    s, prepared, stages = make_session("starting"), [], []
    monkeypatch.setattr(worker.labrt, "lab_dir", lambda lab_id: "x")
    monkeypatch.setattr(worker.labrt, "load_lab", lambda path: {
        "profile": "single", "addons": ["gateway"], "loaded": [{"id": "q01"}, {"id": "q02", "disruptive": True}]})

    def see():
        db.expire_all()
        stages.append(s.stage)

    def up(rid, profile, stage, addons):
        assert addons == ["gateway"]
        for text in ("Creating nodes", "Waiting for the control plane"):
            stage(text)
            see()

    def setup(rid, q):
        prepared.append(q["id"])
        see()
    monkeypatch.setattr(worker.labrt, "up", up)
    monkeypatch.setattr(worker.labrt, "setup", setup)
    worker.start_lab(job(s))
    see()
    assert stages == ["creating_nodes", "control_plane", "preparing_questions", "ready"]
    assert prepared == ["q01"]
    assert s.container_name == f"ops-{s.runtime_id}-ws"


def test_jobs_run_concurrently(monkeypatch):
    meet, done = threading.Barrier(2, timeout=10), []

    def start(data):
        meet.wait()  # passes only when both starts run at the same time
        done.append(data["session_id"])
    jobs = [("lab_jobs", json.dumps({"type": "start_lab", "session_id": i})) for i in (1, 2)]

    def brpop(*a, **k):
        if jobs:
            return jobs.pop()
        raise SystemExit  # ends the endless loop
    monkeypatch.setattr(worker, "start_lab", start)
    monkeypatch.setattr(worker, "_maintain", lambda: None)
    monkeypatch.setattr(worker, "redis_client", type("R", (), {"brpop": staticmethod(brpop)}))
    monkeypatch.setattr(worker, "ThreadPoolExecutor", lambda n: pools.append(Pool(n)) or pools[-1])
    from concurrent.futures import ThreadPoolExecutor as Pool
    pools = []
    with pytest.raises(SystemExit):
        worker.run_worker()
    for p in pools:
        p.shutdown(wait=True)
    assert sorted(done) == [1, 2]


# ---- defect 6: reconciler ----

def test_reconcile_removes_only_own_orphans(make_session, fake_docker, stopped):
    live = make_session()
    fake_docker.running = [live.container_name, "ops-test-14-ws", "ops-dev14-ws"]
    FAKE_REDIS.sadd(worker.RUNTIMES_KEY, live.runtime_id, "s-orphan")
    worker.reconcile()
    assert stopped == [{"runtime_id": "s-orphan"}]


def test_reconcile_expires_a_session_without_containers(db, make_session, fake_docker, stopped):
    gone, starting = make_session(), make_session("starting")
    worker.reconcile()
    db.refresh(gone), db.refresh(starting)
    assert gone.status == "expired" and "unexpectedly" in gone.error
    assert starting.status == "starting"


def test_reconcile_changes_nothing_when_docker_is_down(db, make_session, monkeypatch, stopped):
    s = make_session()

    def down(*a, **k):
        raise RuntimeError("Cannot connect to the Docker daemon")
    monkeypatch.setattr(worker.labrt, "run", down)
    with pytest.raises(RuntimeError):
        worker.reconcile()
    db.refresh(s)
    assert s.status == "running" and not stopped


# ---- disk space ----

def test_low_disk_refuses_a_start_with_a_reason(db, make_session, monkeypatch, fake_docker):
    s, starts = make_session("starting"), []
    monkeypatch.setattr(worker, "_free_disk", lambda: worker.MIN_FREE_DISK - 1)
    monkeypatch.setattr(worker, "_start_compose", lambda *a: starts.append(a))
    worker.start_lab(job(s))
    db.refresh(s)
    assert (s.status, s.stage, s.error, starts) == ("expired", "failed", worker.DISK_LOW, [])


def test_low_disk_stops_only_the_largest_session(db, make_session, monkeypatch, stopped):
    small, cluster, compose = make_session(), make_session("submitted"), make_session()
    gb, home = 10**9, f"ops-{cluster.runtime_id}-home"

    def container(label, value, size, *volumes):
        return {"Labels": {label: value}, "SizeRw": size, "Mounts": [{"Type": "bind"}, *({"Name": v} for v in volumes)]}
    usage = {"Containers": [
        container("opslance.session", small.runtime_id, 1),
        container("opslance.session", cluster.runtime_id, 1, home), container("opslance.session", cluster.runtime_id, 1, home),
        container("io.x-k8s.kind.cluster", f"ops-{cluster.runtime_id}", 1, "node-var"),
        container("com.docker.compose.project", compose.runtime_id, 3 * gb),
        container("opslance.session", "dev14", 90 * gb)],  # not a session of this platform
        "Volumes": [{"Name": home, "UsageData": {"Size": gb}}, {"Name": "node-var", "UsageData": {"Size": 2 * gb}},
                    {"Name": "unused", "UsageData": {"Size": -1}}]}
    monkeypatch.setattr(worker.docker, "from_env", lambda **kw: type("D", (), {"df": lambda self: usage})())

    monkeypatch.setattr(worker, "_free_disk", lambda: worker.STOP_FREE_DISK)
    worker.protect_disk()
    assert not stopped  # enough space

    monkeypatch.setattr(worker, "_free_disk", lambda: worker.STOP_FREE_DISK - 1)
    for expected in (cluster, compose, None):  # 3 GB and 3 bytes, then 3 GB, then nothing worth stopping
        stopped.clear()
        worker.protect_disk()
        assert [d["runtime_id"] for d in stopped] == ([expected.runtime_id] if expected else [])
    for s in (small, cluster, compose):
        db.refresh(s)
    assert (cluster.status, cluster.error, cluster.auto_stopped) == ("expired", worker.DISK_STOPPED, True)
    assert (small.status, small.error) == ("running", None)


# ---- the API side of the same contract ----

def test_relaunch_after_a_pass_is_fresh(client, db, full_pass_flow):
    st, lab, sid, _ = full_pass_flow()
    old = json.loads(FAKE_REDIS.lindex("lab_jobs", -1))["runtime_id"]
    FAKE_REDIS.flushall()
    r = client.post("/api/sessions/", json={"lab_id": lab.id}, headers=login_headers(st.email, "Passw0rd!")).json()
    assert r["session_id"] != sid
    stop, start = (json.loads(FAKE_REDIS.rpop("lab_jobs")) for _ in range(2))
    assert (stop["type"], stop["runtime_id"], stop["container_name"]) == ("stop_lab", old, "container-x")
    assert start["type"] == "start_lab" and start["runtime_id"] == f"s-{uuid.UUID(r['session_id']).hex}" != old


def test_launching_another_lab_frees_the_passed_one(client, db, full_pass_flow, make_lab):
    st, _lab, sid, _ = full_pass_flow()
    FAKE_REDIS.flushall()
    client.post("/api/sessions/", json={"lab_id": make_lab().id}, headers=login_headers(st.email, "Passw0rd!"))
    jobs = [json.loads(j) for j in FAKE_REDIS.lrange("lab_jobs", 0, -1)]
    assert [j["type"] for j in reversed(jobs)] == ["stop_lab", "start_lab"]
    db.expire_all()
    assert db.get(models.LabSession, uuid.UUID(sid)).status == "expired"


def test_enterprise_gets_pro_limits(client, db, make_student, make_lab):
    h = login_headers(make_student(subscription_tier="enterprise").email, "Passw0rd!")
    for _ in range(2):
        r = client.post("/api/sessions/", json={"lab_id": make_lab().id}, headers=h)
        assert r.status_code == 200, r.text
        FAKE_REDIS.flushall()
    sid = r.json()["session_id"]
    force_running(db, sid)
    assert client.get(f"/api/sessions/{sid}", headers=h).json()["can_extend"] is True
    assert client.post(f"/api/sessions/{sid}/extend", headers=h).status_code == 200


def test_session_payload_has_stage_and_error(client, make_student, make_lab):
    st, lab = make_student(), make_lab()
    h = login_headers(st.email, "Passw0rd!")
    sid = client.post("/api/sessions/", json={"lab_id": lab.id}, headers=h).json()["session_id"]
    for url in (f"/api/sessions/{sid}", f"/api/sessions/active/{lab.id}"):
        body = client.get(url, headers=h).json()
        assert (body["stage"], body["error"], body["can_extend"]) == ("queued", None, False)
        assert body["started_at"] and "expires_at" in body


def test_admin_kill_stops_the_whole_environment(client, db, admin_headers, make_session):
    s = make_session()
    r = client.delete(f"/api/admin/environments/{s.container_name}", headers=admin_headers)
    assert r.status_code == 200
    db.refresh(s)
    assert s.status == "killed"
    assert json.loads(FAKE_REDIS.rpop("lab_jobs"))["runtime_id"] == s.runtime_id
