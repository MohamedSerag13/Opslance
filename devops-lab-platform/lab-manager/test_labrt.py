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


def test_every_profile_has_images_that_build_sh_knows():
    script = (labrt.labs_dir() / "kubernetes/runtime/build.sh").read_text()
    assert set(labrt.IMAGES) == set(labrt.PROFILES)
    for images in labrt.IMAGES.values():
        for image in images:
            assert f"\n{image})\n" in script
