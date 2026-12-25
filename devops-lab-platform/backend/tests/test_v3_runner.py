"""v3 section labs through the API: payload, grading, exam hiding, disruptive questions,
history, mistakes, readiness, XP. Only the lab-manager call is stubbed."""
import json
import threading
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta

import pytest

import lab_content
import models
import verification as verification_mod
from auth import utcnow
from tests.conftest import FAKE_REDIS, LABS_DIR, force_running, login_headers

LAB = "cka-98-demo"
#        id     domain                    disruptive
QUESTIONS = (("q01", "Storage", False), ("q02", "Troubleshooting", False), ("q03", "Troubleshooting", True))


@pytest.fixture()
def v3_root(tmp_path, monkeypatch):
    lab = tmp_path / "kubernetes/cka/98-demo"
    for qid, domain, disruptive in QUESTIONS:
        d = lab / "questions" / qid
        d.mkdir(parents=True)
        (d / "question.yaml").write_text(json.dumps({
            "id": qid, "title": f"Title {qid}", "domain": domain, "topics": ["t"], "difficulty": "easy",
            "weight": 5, "minutes": 4, "type": "hands-on", "disruptive": disruptive, "docs": ["https://k"]}))
        (d / "prompt.md").write_text(f"Do {qid}")
        (d / "solution.md").write_text(f"Answer {qid}")
        (d / "hints.md").write_text("## Direction\nlook\n\n## Resource\nthis\n\n## Near-solution\nthat\n")
    (lab / "lab.yaml").write_text(json.dumps({
        "title": "Demo", "section": 98, "profile": "single", "time_limit_minutes": 100, "pass_mark": 66,
        "questions": [q[0] for q in QUESTIONS]}))
    monkeypatch.setattr(lab_content, "labs_root", lambda: str(tmp_path))
    return tmp_path


class Cluster:
    """What the lab-manager does: `solved` is the state of the cluster. While the disruptive q03 is injected
    and not solved, no other question passes. Actions in `failing` cannot run."""
    def __init__(self):
        self.solved, self.calls, self.gone, self.injected, self.failing = set(), [], False, False, set()

    def __call__(self, runtime_id, lab_id, question_id, action, retry_cap=None):
        if self.gone:
            raise verification_mod.HTTPException(400, "Container not found")
        self.calls.append((action, question_id))
        if (action, question_id) in self.failing:
            self.injected = self.injected or action == "setup"  # stopped halfway, but the fault is in
            raise verification_mod.HTTPException(502, "The lab checker could not run.")
        if action != "verify":
            self.solved.discard(question_id)
            if question_id == "q03":
                self.injected = action != "restore"
            return {"ok": True}
        broken = self.injected and "q03" not in self.solved
        ok = question_id in self.solved and not broken
        return {"passed": ok, "checks": [{"name": "n", "passed": ok, "expected": "2", "actual": "2" if ok else "0",
                                          "message": "" if ok else "look at the pods"}]}


class Learner:
    def __init__(self, client, db, student, cluster):
        self.client, self.db, self.student, self.cluster = client, db, student, cluster
        self.h = login_headers(student.email, "Passw0rd!")

    def launch(self):
        r = self.client.post("/api/sessions/", json={"lab_id": LAB}, headers=self.h)
        assert r.status_code == 200, r.text
        self.sid = r.json()["session_id"]
        force_running(self.db, self.sid)

    def start(self, mode="practice"):
        body = self.client.post(f"/api/sessions/{self.sid}/attempts", json={"mode": mode}, headers=self.h).json()
        self.aid = body["id"]
        return body

    def do(self, qid, action, status=200):
        FAKE_REDIS.flushall()  # rate limits have their own tests
        r = self.client.post(f"/api/sessions/{self.sid}/attempts/{self.aid}/questions/{qid}/{action}", headers=self.h)
        assert r.status_code == status, r.text
        return r.json()

    def finish(self):
        return self.client.post(f"/api/sessions/{self.sid}/attempts/{self.aid}/finish", headers=self.h).json()

    def get(self, path):
        FAKE_REDIS.flushall()
        r = self.client.get(f"/api{path}", headers=self.h)
        assert r.status_code == 200, r.text
        return r.json()

    def attempt(self):
        return self.get(f"/sessions/{self.sid}/attempts/{self.aid}")

    def xp(self):
        self.db.expire_all()
        return self.db.get(models.Student, self.student.id).xp


@pytest.fixture()
def learner(client, db, make_student, make_lab, v3_root, monkeypatch):
    make_lab(lab_id=LAB, module_number=198, points=15, title="Demo")
    cluster = Cluster()
    monkeypatch.setattr(verification_mod, "question_action", cluster)
    me = Learner(client, db, make_student(subscription_tier="pro"), cluster)
    me.launch()
    return me


def test_practice_payload_matches_the_contract(learner):
    q = learner.start()["questions"][0]
    assert set(q) == {"id", "order", "title", "domain", "topics", "difficulty", "weight", "minutes", "disruptive",
                      "docs", "prompt_md", "hints_total", "hints", "flagged", "status", "solution_viewed", "checks"}
    assert (q["prompt_md"], q["hints_total"], q["hints"], q["checks"]) == ("Do q01", 3, [], [])
    assert learner.do("q01", "hint")["content"] == "look"
    assert learner.attempt()["questions"][0]["hints"] == [{"number": 1, "title": "Direction", "content": "look"}]


def test_practice_check_gives_a_reason(learner):
    learner.start()
    r = learner.do("q01", "check")
    assert set(r) == {"passed", "checks", "score_earned", "score_total"}
    assert r["passed"] is False and r["checks"][0]["message"] == "look at the pods"
    q = learner.attempt()["questions"][0]
    assert q["status"] == "failed" and q["checks"] == r["checks"]
    learner.cluster.solved.add("q01")
    r = learner.do("q01", "check")
    assert (r["passed"], r["score_earned"], r["score_total"]) == (True, 5, 15)


def test_active_exam_reveals_nothing(learner):
    learner.start("exam")
    learner.cluster.solved = {"q01"}
    assert learner.do("q01", "check") == {"recorded": True}
    assert learner.do("q02", "check") == {"recorded": True}
    learner.do("q01", "hint", 403)
    learner.do("q01", "solution", 403)
    body = learner.attempt()
    assert [q["status"] for q in body["questions"]] == ["answered", "answered", "unanswered"]
    assert all(q["checks"] == [] and q["hints"] == [] and "solution_md" not in q for q in body["questions"])
    assert body["score_earned"] == 0 and all(d["earned"] == 0 for d in body["domain_breakdown"])
    # nor do the side doors
    assert learner.get("/attempts")[0]["score_earned"] is None
    assert learner.get("/progress/readiness")["percent"] == 0
    assert learner.xp() == 0

    body = learner.finish()
    assert (body["status"], body["score_earned"], body["passed"]) == ("completed", 5, False)
    assert body["questions"][0]["solution_md"] == "Answer q01"
    assert body["questions"][1]["checks"][0]["expected"] == "2"
    assert {d["domain"]: (d["earned"], d["total"]) for d in body["domain_breakdown"]} == {
        "Storage": (5, 5), "Troubleshooting": (0, 10)}


def test_exam_keeps_its_recorded_answers_when_the_environment_dies(learner):
    learner.start("exam")
    learner.cluster.solved = {"q01", "q02"}
    learner.do("q01", "check"), learner.do("q02", "check")
    learner.cluster.gone = True
    body = learner.finish()
    assert (body["score_earned"], body["passed"]) == (10, True)


@pytest.mark.parametrize("session_minutes", [10, 600])
def test_exam_extends_the_session(learner, db, session_minutes):
    s = db.get(models.LabSession, uuid.UUID(learner.sid))
    before = utcnow() + timedelta(minutes=session_minutes)
    s.expires_at = before
    db.commit()
    learner.start("exam")
    db.refresh(s)
    end = s.expires_at.replace(tzinfo=None)
    if session_minutes == 10:
        assert utcnow() + timedelta(minutes=114) < end <= utcnow() + timedelta(minutes=115)
    else:
        assert end == before  # never shortened


def test_checks_after_the_exam_time_are_refused(learner, db):
    learner.start("exam")
    db.get(models.ExamAttempt, uuid.UUID(learner.aid)).expires_at = utcnow() - timedelta(seconds=1)
    db.commit()
    learner.do("q01", "check", 400)
    assert learner.attempt()["status"] == "completed"


def test_exam_that_is_over_finishes_once_under_concurrent_polls(learner, db, monkeypatch):
    learner.start("exam")
    learner.cluster.solved = {"q01", "q02"}
    db.get(models.ExamAttempt, uuid.UUID(learner.aid)).expires_at = utcnow() - timedelta(seconds=1)
    db.commit()
    grading, release = threading.Event(), threading.Event()

    def slow(*a, **k):
        grading.set()
        release.wait(10)
        return learner.cluster(*a, **k)
    monkeypatch.setattr(verification_mod, "question_action", slow)
    url = f"/api/sessions/{learner.sid}/attempts/"

    def call(method, path):
        return learner.client.request(method, url + path, headers=learner.h).json()
    with ThreadPoolExecutor(4) as pool:
        first = pool.submit(call, "GET", learner.aid)
        assert grading.wait(10)
        # polls during grading answer at once and reveal nothing
        for path in (learner.aid, "active"):
            body = call("GET", path)
            assert (body["status"], body["remaining_seconds"], body["score_earned"]) == ("active", 0, 0)
        finishes = [pool.submit(call, "POST", f"{learner.aid}/finish") for _ in range(3)]
        release.set()
        results = [f.result() for f in (first, *finishes)]
    assert [(r["status"], r["score_earned"]) for r in results] == [("completed", 10)] * 4
    assert db.query(models.Submission).filter_by(student_id=learner.student.id).count() == 1
    assert sum(xp for xp, in db.query(models.XpAward.xp).filter_by(student_id=learner.student.id)) == 10


def test_exam_needs_an_untouched_environment(learner):
    learner.start("practice")
    learner.client.post(f"/api/sessions/{learner.sid}/attempts/{learner.aid}/finish", headers=learner.h)
    r = learner.client.post(f"/api/sessions/{learner.sid}/attempts", json={"mode": "exam"}, headers=learner.h)
    assert r.status_code == 409


def test_flag_and_position_are_saved(learner):
    learner.start()
    r = learner.client.patch(f"/api/sessions/{learner.sid}/attempts/{learner.aid}/questions/q02",
                             json={"flagged": True, "current": True}, headers=learner.h)
    assert r.status_code == 200, r.text
    body = learner.attempt()
    assert body["current_index"] == 1 and [q["flagged"] for q in body["questions"]] == [False, True, False]


def test_disruptive_question_is_injected_graded_and_restored(learner):
    learner.start()
    learner.do("q03", "check", 409)  # a healthy cluster would look solved
    learner.do("q03", "reset", 409)
    learner.do("q03", "open")
    learner.do("q03", "open")  # a page refresh must not wipe the learner's work
    learner.cluster.solved.add("q03")
    learner.do("q01", "open")
    assert learner.cluster.calls == [("setup", "q03"), ("verify", "q03"), ("restore", "q03")]
    learner.cluster.calls.clear()
    body = learner.finish()
    assert ("verify", "q03") not in learner.cluster.calls
    assert body["questions"][2]["status"] == "passed" and body["score_earned"] == 5


def test_finish_repairs_the_cluster_before_it_grades_the_others(learner, db):
    learner.start()
    learner.cluster.solved = {"q01", "q02"}
    learner.do("q01", "check")
    learner.do("q03", "open")  # "the API server is down", never solved
    learner.cluster.calls.clear()
    body = learner.finish()
    assert [q["status"] for q in body["questions"]] == ["passed", "passed", "failed"]
    assert body["score_earned"] == 10 and body["passed"] is True
    assert learner.cluster.calls[:2] == [("verify", "q03"), ("restore", "q03")]
    assert body["questions"][2]["checks"][0]["message"] == "look at the pods"
    assert db.get(models.LabSession, uuid.UUID(learner.sid)).open_question is None


def test_finish_keeps_the_recorded_results_when_the_repair_fails(learner):
    learner.start()
    learner.cluster.solved = {"q01"}
    learner.do("q01", "check")
    learner.do("q03", "open")
    learner.cluster.failing = {("restore", "q03")}
    body = learner.finish()
    assert [q["status"] for q in body["questions"]] == ["passed", "unanswered", "failed"]
    assert body["score_earned"] == 5
    # the cluster is still broken, and the next attempt knows it: opening another question tries the repair again
    learner.aid = learner.client.post(f"/api/sessions/{learner.sid}/attempts/{learner.aid}/retry-failed",
                                      headers=learner.h).json()["id"]
    learner.cluster.failing.clear()
    learner.do("q02", "open")
    assert learner.cluster.calls[-1] == ("restore", "q03")


def test_open_goes_on_when_the_previous_question_cannot_be_graded(learner):
    learner.start()
    learner.do("q03", "open")
    learner.cluster.failing = {("verify", "q03")}
    assert learner.do("q01", "open") == {"ok": True}
    assert learner.cluster.calls[-1] == ("restore", "q03")
    learner.cluster.solved = {"q01"}
    assert learner.do("q01", "check")["passed"] is True


def test_open_says_when_the_previous_question_cannot_be_repaired(learner):
    learner.start()
    learner.do("q03", "open")
    learner.do("q03", "check")
    learner.cluster.solved.add("q03")
    learner.cluster.failing = {("restore", "q03")}
    assert "repair" in learner.do("q01", "open", 502)["detail"]
    assert learner.attempt()["questions"][2]["status"] == "passed"  # its result is saved all the same
    learner.cluster.failing.clear()
    learner.do("q01", "open")
    assert learner.cluster.calls[-2:] == [("restore", "q03"), ("restore", "q03")]  # tried again, not graded again


def test_a_half_injected_question_is_taken_out_again(learner):
    learner.start()
    learner.cluster.failing = {("setup", "q03")}
    learner.do("q03", "open", 502)
    assert learner.cluster.calls[-2:] == [("setup", "q03"), ("restore", "q03")]
    learner.do("q03", "check", 409)  # not open: a healthy cluster would look solved
    learner.cluster.solved = {"q01"}
    assert learner.do("q01", "check")["passed"] is True


@pytest.mark.parametrize("action", ["open", "reset"])
def test_open_and_reset_count_as_activity(learner, db, action):
    learner.start()
    s = db.get(models.LabSession, uuid.UUID(learner.sid))
    s.last_activity_at = utcnow() - timedelta(minutes=19)
    db.commit()
    learner.do("q01", action)
    db.refresh(s)
    assert utcnow() - s.last_activity_at.replace(tzinfo=None) < timedelta(minutes=1)


def test_reset_touches_only_its_question(learner):
    learner.start()
    learner.cluster.solved = {"q01", "q02"}
    learner.do("q01", "check"), learner.do("q02", "check")
    assert learner.do("q01", "reset") == {"ok": True}
    assert learner.cluster.calls[-1] == ("reset", "q01")
    assert [q["status"] for q in learner.attempt()["questions"]] == ["unanswered", "passed", "unanswered"]


def test_classic_grading_is_refused_for_v3(learner):
    for path in ("check", "submit"):
        assert learner.client.post(f"/api/sessions/{learner.sid}/{path}", headers=learner.h).status_code == 400


def test_v3_actions_do_not_exist_for_v2(client, db, make_student, make_lab):
    # paid: once the real catalog is synced (test_v3_defects.py) this lab is in module 13
    st, lab = make_student(subscription_tier="pro"), make_lab(lab_id="module-13-lab-04-fingerprint-audit")
    h = login_headers(st.email, "Passw0rd!")
    sid = client.post("/api/sessions/", json={"lab_id": lab.id}, headers=h).json()["session_id"]
    force_running(db, sid)
    aid = client.post(f"/api/sessions/{sid}/attempts", json={}, headers=h).json()["id"]
    for action in ("open", "reset", "solution"):
        assert client.post(f"/api/sessions/{sid}/attempts/{aid}/questions/check_1/{action}", headers=h).status_code == 404


def test_xp_once_per_question(learner):
    learner.start()
    learner.cluster.solved = {"q01", "q02"}
    learner.do("q01", "check"), learner.do("q01", "check")
    assert learner.xp() == 5
    learner.finish()
    once = learner.xp()  # q02 plus the badges of the first pass
    learner.launch()
    learner.start()
    learner.cluster.solved = {"q01", "q02"}
    learner.do("q01", "check")
    learner.finish()
    assert learner.xp() == once


def test_retry_failed_can_be_checked_after_a_pass(learner):
    learner.start()
    learner.cluster.solved = {"q01", "q02"}
    assert learner.finish()["passed"] is True
    r = learner.client.post(f"/api/sessions/{learner.sid}/attempts/{learner.aid}/retry-failed", headers=learner.h)
    assert r.status_code == 200, r.text
    assert [q["id"] for q in r.json()["questions"]] == ["q03"]
    learner.aid = r.json()["id"]
    learner.do("q03", "open")
    learner.cluster.solved.add("q03")
    assert learner.do("q03", "check")["passed"] is True


def test_history_outlives_the_session(learner):
    learner.start()
    learner.cluster.solved = {"q01"}
    learner.finish()
    learner.start()
    learner.client.delete(f"/api/sessions/{learner.sid}", headers=learner.h)
    rows = learner.get(f"/attempts?lab_id={LAB}")
    assert [(r["status"], r["session_id"], r["score_earned"]) for r in rows] == [
        ("abandoned", None, 0), ("completed", None, 5)]
    assert rows[0]["lab_title"] == "Demo"
    assert learner.get("/attempts?lab_id=other") == []


def test_mistakes_come_back_after_1_3_and_7_days(learner, db):
    learner.start()
    learner.do("q01", "check")            # tried and failed
    learner.do("q02", "solution")         # needed the solution
    learner.finish()                      # q03 was never touched: skipped, not missed
    rows = learner.get("/mistakes")
    assert {r["question_id"] for r in rows} == {"q01", "q02"} and learner.get("/mistakes?due=true") == []
    first = next(r for r in rows if r["question_id"] == "q01")
    assert (first["title"], first["domain"], first["topics"], first["step"], first["lab_title"]) == (
        "Title q01", "Storage", ["t"], 1, "Demo")

    learner.start()
    learner.cluster.solved = {"q01"}
    learner.do("q01", "check")            # not due yet: no progress
    assert next(r for r in learner.get("/mistakes") if r["question_id"] == "q01")["step"] == 1
    for days, step in ((3, 2), (7, 3), (None, None)):
        m = db.get(models.Mistake, uuid.UUID(first["id"]))
        db.refresh(m)
        m.due_at = utcnow() - timedelta(minutes=1)
        db.commit()
        assert [r["question_id"] for r in learner.get("/mistakes?due=true")] == ["q01"]
        learner.do("q01", "check")
        db.refresh(m)
        if days:
            assert m.step == step and timedelta(days=days - 1) < m.due_at.replace(tzinfo=None) - utcnow() <= timedelta(days=days)
        else:
            assert m.resolved


def test_mistake_note_and_resolve(learner, make_student):
    learner.start("exam")
    learner.finish()  # an exam question left empty is a miss
    rows = learner.get("/mistakes")
    assert len(rows) == 3
    url = f"/api/mistakes/{rows[0]['id']}"
    r = learner.client.patch(url, json={"note": "read the events"}, headers=learner.h)
    assert r.json()["note"] == "read the events"
    stranger = login_headers(make_student().email, "Passw0rd!")
    assert learner.client.patch(url, json={"resolved": True}, headers=stranger).status_code == 404
    assert learner.client.patch(url, json={"resolved": True}, headers=learner.h).status_code == 200
    assert len(learner.get("/mistakes")) == 2


def test_readiness_counts_only_unaided_answers(learner):
    learner.start()
    learner.do("q02", "solution")
    learner.cluster.solved = {"q01", "q02"}
    learner.do("q01", "check"), learner.do("q02", "check")
    learner.do("q01", "solution")  # after solving it: costs nothing
    r = learner.get("/progress/readiness")
    domains = {d["domain"]: d for d in r["domains"]}
    assert sum(d["weight"] for d in r["domains"]) == 100
    assert (domains["Storage"]["percent"], domains["Troubleshooting"]["solved"], domains["Troubleshooting"]["total"]) == (100, 0, 2)
    assert r["percent"] == 10  # Storage is 10% of the exam
    assert r["sections"] == [{"lab_id": LAB, "title": "Demo", "solved": 1, "total": 3}]
    # a second attempt on the same solved cluster does not turn a copied answer into a solved one
    learner.finish()
    learner.client.post(f"/api/sessions/{learner.sid}/attempts/{learner.aid}/retry-failed", headers=learner.h)
    assert learner.get("/progress/readiness")["percent"] == 10


def test_reference_lab_loads_from_the_repo():
    assert lab_content.labs_root() == LABS_DIR
    meta, questions = lab_content.get_questions("cka-14-kustomize-basics")
    assert meta["pass_mark"] == 66 and len(questions) >= 1
    for q in questions:
        assert len(q["hints"]) == 3 and q["prompt_md"] and q["solution_md"], q["id"]


@pytest.mark.parametrize("code,status", [(404, 400), (502, 502)])
def test_checker_errors_are_not_wrong_answers(monkeypatch, code, status):
    def fail(*a, **k):
        raise verification_mod.urllib.error.HTTPError("u", code, "secret", {}, None)
    monkeypatch.setattr(verification_mod, "LAB_MANAGER_URL", "http://lm")
    monkeypatch.setattr(verification_mod.urllib.request, "urlopen", fail)
    with pytest.raises(verification_mod.HTTPException) as e:
        verification_mod.question_action("s-1", LAB, "q01", "verify")
    assert e.value.status_code == status and "secret" not in e.value.detail
