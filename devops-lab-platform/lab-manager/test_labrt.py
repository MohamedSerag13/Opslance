"""labrt without Docker: what it decides, not what Docker does."""
import subprocess
from pathlib import Path

import labrt


def fake_docker(monkeypatch, present):
    """Record builds; an image exists when it is in `present`, and a build adds what it was asked for."""
    builds = []

    def run(*cmd, **kw):
        if cmd[:3] == ("docker", "image", "inspect"):
            return subprocess.CompletedProcess(cmd, 0 if cmd[3] in present else 1)
        assert cmd[0] == "bash" and Path(cmd[1]).name == "build.sh"
        builds.append(list(cmd[2:]))
        present.update(f"opslance/{i}:t" for i in cmd[2:])
    monkeypatch.setattr(labrt, "run", run)
    return builds


def test_first_start_builds_only_the_missing_images_and_says_so(monkeypatch):
    stages = []
    builds = fake_docker(monkeypatch, {"opslance/workstation:t", "opslance/node:t"})
    labrt._build_images("multi", "t", stages.append)
    assert (builds, stages) == ([], [])
    for _ in range(2):
        labrt._build_images("bare", "t", stages.append)
    assert (builds, stages) == ([["node-bare"]], ["Building lab images"])


def test_every_node_gets_cpu_memory_and_process_limits(monkeypatch):
    calls = []

    def run(*cmd, **kw):
        calls.append(list(map(str, cmd)))
        return subprocess.CompletedProcess(cmd, 0, "8\n" if cmd[1] == "info" else "", "")
    monkeypatch.setattr(labrt, "run", run)
    labrt.up("t", "multi")
    updates = {c[-1]: c for c in calls if c[:2] == ["docker", "update"]}
    assert set(updates) == set(labrt.node_names("t", "multi").values())
    for c in updates.values():
        assert {"--cpus", "--memory", "--memory-swap", "--pids-limit"} <= set(c)
    cpus = {name: float(c[c.index("--cpus") + 1]) for name, c in updates.items()}
    assert cpus == {"ops-t-control-plane": 3, "ops-t-worker": 1.5, "ops-t-worker2": 1.5}


def test_every_profile_has_images_that_build_sh_knows():
    script = (labrt.labs_dir() / "kubernetes/runtime/build.sh").read_text()
    assert set(labrt.IMAGES) == set(labrt.PROFILES)
    for images in labrt.IMAGES.values():
        for image in images:
            assert f"\n{image})\n" in script
