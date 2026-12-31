"""lab-manager unit tests.

The worker talks to the host Docker daemon, which CI/sandboxes don't have —
these cover the pure logic that runs around it. Run from the repo root:
  PYTHONPATH=lab-manager python -m pytest lab-manager/test_worker.py -q
"""
import json
import re
import subprocess
import time
from pathlib import Path

import pytest
import yaml

pytest.importorskip("docker")  # module imports docker at top level

from fastapi.testclient import TestClient  # noqa: E402

import api  # noqa: E402
import labrt  # noqa: E402
import worker  # noqa: E402


MOUNTINFO = """36 28 0:33 / / rw,relatime
38 36 0:35 /labs /labs-repo rw,nosuid,nodev,relatime
40 36 0:36 /etc/hosts /etc/hosts rw
"""


def test_resolve_labs_host_path_reads_host_source_from_mountinfo(tmp_path):
    f = tmp_path / "mountinfo"
    f.write_text(MOUNTINFO)
    assert worker._resolve_labs_host_path(str(f)) == "/labs"


def test_resolve_labs_host_path_falls_back_without_mount(tmp_path):
    """No /labs-repo entry in mountinfo → relative fallback, never a wrong
    absolute host path."""
    f = tmp_path / "mountinfo"
    f.write_text("36 28 0:33 / / rw,relatime\n")
    result = worker._resolve_labs_host_path(str(f))
    assert result is None or not str(result).startswith("/")


def test_utcnow_is_naive_utc():
    now = worker._utcnow()
    assert now.tzinfo is None


# ---- image contents ----

HERE = Path(__file__).parent


def test_image_has_every_local_module_and_the_pinned_kind():
    """A missing settings_service.py once made the worker ignore the admin's limits in silence."""
    dockerfile = (HERE / "Dockerfile").read_text()
    local = {p.stem for d in (HERE, HERE.parent / "backend") for p in d.glob("*.py")}
    todo, seen = ["worker", "api"], set()
    while todo:
        name = todo.pop()
        seen.add(name)
        source = next(p for d in (HERE, HERE.parent / "backend") if (p := d / f"{name}.py").exists()).read_text()
        todo += {m for m in re.findall(r"^\s*(?:from|import) (\w+)", source, re.M)} & local - seen
    assert {"settings_service", "labrt", "models"} <= seen
    for name in seen:
        assert f"/{name}.py ." in dockerfile, f"{name}.py is not copied into the image"
    assert f"ARG KIND_VERSION={labrt.versions()['KIND_VERSION']}\n" in dockerfile


# ---- compose hardening ----

LABS = labrt.labs_dir()
WEEKLY = sorted(LABS.glob("kubernetes/cka-week-*/*/docker-compose.yml"))
LINUX = sorted(LABS.glob("linux/*/*/docker-compose.yml"))


def _hardened(path):
    compose = yaml.safe_load(path.read_text())
    limits = json.loads((path.parent / "metadata.json").read_text()).get("resource_limits", {})
    worker._harden_compose(compose, limits, path.parent.name, "some/dir")
    return compose["services"]


def test_only_the_k3s_server_is_privileged():
    assert len(WEEKLY) == 8
    for path in WEEKLY:
        services = _hardened(path)
        assert {n for n, svc in services.items() if svc["privileged"]} == {"k3s-server"}, path


def test_every_service_of_every_lab_has_limits():
    for path in WEEKLY + LINUX:
        for svc in _hardened(path).values():
            limits = svc["deploy"]["resources"]["limits"]
            assert float(limits["cpus"]) > 0 and limits["memory"] and limits["pids"] == svc["pids_limit"] > 0, path


def test_linux_labs_stay_locked_down():
    assert len(LINUX) == 64
    for path in LINUX:
        for svc in _hardened(path).values():
            assert "privileged" not in svc and svc["cap_drop"] == ["ALL"], path
            assert svc["labels"]["opslance.lab-src"] == "some/dir"
            assert "container_name" not in svc and svc["image"].startswith("opslance-lab/")


# ---- grading without /check.sh in the learner's container ----

@pytest.fixture()
def local_exec(monkeypatch):
    """Run what `docker exec -i <container> ...` would run, on this machine."""
    real = subprocess.Popen
    monkeypatch.setattr(api.subprocess, "Popen", lambda cmd, **kw: real(cmd[4:], **kw))


def test_checker_is_piped_with_its_library_and_task_number(local_exec):
    src = str(WEEKLY[0].parent.relative_to(LABS))
    one = api._run_checker("c", src, "3")
    assert one["output"].strip().startswith("FAIL [    0] Namespace stage carries label"), one
    full = api._run_checker("c", src, None)
    assert full["output"].count("FAIL [") + full["output"].count("PASS [") == 34
    assert "SCORE:" in full["output"] and full["exit_code"] == 1


def test_checker_commands_cannot_eat_the_script(local_exec, tmp_path, monkeypatch):
    (tmp_path / "check.sh").write_text("cat >/dev/null\necho \"SCORE: 1/1 $0 $1\"\nexit 3\n")
    monkeypatch.setenv("LABS_DIR", str(tmp_path))
    assert api._run_checker("c", ".", "7") == {"exit_code": 3, "output": "SCORE: 1/1 /check.sh 7\n"}


@pytest.mark.parametrize("script,status", [("head -c 5000000 /dev/zero", 502), ("exec sleep 30", 504)])
def test_checker_output_and_time_are_bounded(local_exec, tmp_path, monkeypatch, script, status):
    (tmp_path / "check.sh").write_text(script)
    monkeypatch.setenv("LABS_DIR", str(tmp_path))
    monkeypatch.setattr(api, "EXEC_TIMEOUT", 2)
    start = time.time()
    with pytest.raises(api.HTTPException) as e:
        api._run_checker("c", ".", None)
    assert e.value.status_code == status and time.time() - start < 15


# ---- internal API ----

RID = "s-" + "a" * 32


@pytest.fixture()
def question(monkeypatch):
    monkeypatch.setattr(api, "LAB_API_TOKEN", "t")
    client = TestClient(api.app)

    def call(token="t", **body):
        body = {"runtime_id": RID, "lab_id": "cka-14-kustomize-basics", "question_id": "q01", "action": "verify", **body}
        return client.post("/internal/question", json=body, headers={"X-Lab-Token": token})
    return call


def test_question_endpoint_validates(question):
    assert question(token="wrong").status_code == 403
    for bad in ({"runtime_id": "dev14"}, {"lab_id": "cka-../../x"}, {"lab_id": "cka-99-none"},
                {"question_id": "q99"}, {"action": "solve"}):
        assert question(**bad).status_code == 400, bad


def test_question_endpoint_runs_labrt_and_hides_script_errors(question, monkeypatch):
    seen = []
    monkeypatch.setattr(labrt, "verify", lambda rid, q, cap: seen.append((rid, q["id"], cap)) or {"passed": True, "checks": []})
    assert question(retry_cap=5).json() == {"passed": True, "checks": []}
    assert seen == [(RID, "q01", 5)]
    monkeypatch.setattr(labrt, "reset", lambda rid, q: seen.append("reset"))
    assert question(action="reset").json() == {"ok": True}

    def fail(text):
        def run(*a):
            raise RuntimeError(text)
        return run
    monkeypatch.setattr(labrt, "setup", fail("the answer is 42"))
    r = question(action="setup")
    assert r.status_code == 502 and "42" not in r.text
    monkeypatch.setattr(labrt, "setup", fail("Error response from daemon: No such container: x"))
    assert question(action="setup").status_code == 404


@pytest.mark.parametrize("text,expected", [
    ('{"t":"i","d":"ls\\r"}', ("input", "ls\r")),
    ('{"t":"r","cols":120,"rows":40}', ("resize", 120, 40)),
    ('{"t":"r","cols":99999,"rows":0}', ("resize", 500, 2)),
    ("ls -la\r", ("input", "ls -la\r")),
    ("5", ("input", "5")),
    ('{"a":1}', ("input", '{"a":1}')),
    ('{"t":"r","cols":"x"}', ("input", '{"t":"r","cols":"x"}')),
])
def test_terminal_frames(text, expected):
    assert api._parse_client_frame(text) == expected


def test_quiet_terminal_has_no_read_timeout(monkeypatch):
    import socket
    from types import SimpleNamespace
    ours, theirs = socket.socketpair()
    ours.settimeout(0.2)  # docker-py hands over its socket with a timeout (60 s)
    docker_api = SimpleNamespace(exec_create=lambda *a, **k: {"Id": "e"}, exec_start=lambda *a, **k: ours)
    monkeypatch.setattr(api, "docker_client", SimpleNamespace(api=docker_api))
    monkeypatch.setattr(api, "_authorized", lambda token: True)
    monkeypatch.setattr(api, "_hang_up", lambda *a: None)
    with TestClient(api.app).websocket_connect("/internal/pty?container=c") as ws:
        time.sleep(0.6)
        theirs.sendall(b"still here")
        assert ws.receive_text() == "still here"
    theirs.close()
