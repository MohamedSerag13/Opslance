"""CKA lab runtime: one kind cluster, one workstation and one grader per session.

Used by the lab-manager worker and by labctl, so a lab is proven on the same path a learner uses.
Security limits of this runtime: docs/v3/adr/001-lab-runtime.md.
"""
import fcntl
import json
import os
import re
import subprocess
import tempfile
import time
from pathlib import Path

import yaml

LABEL = "opslance.session"
MAX_CLUSTERS = int(os.getenv("LAB_MAX_CLUSTERS", "2"))
KIND = os.getenv("KIND_BIN", "kind")
PROFILES = {"single": 0, "multi": 2, "bare": 2, "upgrade": 1}  # workers beside the control plane
# images of runtime/build.sh each profile needs; the last one is its node image
IMAGES = {p: ["workstation", "node"] for p in PROFILES} | {
    "bare": ["workstation", "node", "node-bare"], "upgrade": ["workstation", "node-upgrade"]}
QUESTION_FILES = ("question.yaml", "prompt.md", "hints.md", "solution.md",
                  "setup.sh", "verify.sh", "solve.sh", "reset.sh")


class HostFull(RuntimeError):
    """The host already runs MAX_CLUSTERS lab clusters."""


def labs_dir() -> Path:
    default = "/labs-repo" if os.path.isdir("/labs-repo") else Path(__file__).resolve().parents[2] / "labs"
    return Path(os.getenv("LABS_DIR") or default)


def versions() -> dict:
    text = (labs_dir() / "kubernetes/versions.env").read_text()
    return {k: v.strip('"') for k, v in re.findall(r"^(\w+)=(.*)$", text, re.M)}


def run(*cmd, check=True, timeout=300, **kw):
    p = subprocess.run([str(c) for c in cmd], text=True, capture_output=True, timeout=timeout, **kw)
    if check and p.returncode:
        raise RuntimeError(f"{' '.join(map(str, cmd[:4]))}: {(p.stderr or p.stdout).strip()[-800:]}")
    return p


def name(session: str) -> str:
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]{0,39}", session):
        raise ValueError(f"bad session name {session!r}")
    return f"ops-{session}"


def node_names(session: str, profile: str) -> dict:
    """ssh alias (also the Kubernetes node name) -> container name, in kind's naming scheme."""
    n = name(session)
    nodes = {"controlplane": f"{n}-control-plane"}
    for i in range(1, PROFILES[profile] + 1):
        nodes[f"node{i:02d}"] = f"{n}-worker{i if i > 1 else ''}"
    return nodes


def sessions() -> list:
    out = run("docker", "ps", "-a", "--filter", f"label={LABEL}", "--format", "{{.Label \"" + LABEL + "\"}}").stdout
    return sorted(set(out.split()))


def _reserve(session: str, tag: str) -> None:
    """Create the workstation under a host lock, so counting and reserving a slot is atomic."""
    n = name(session)
    with open(Path(tempfile.gettempdir()) / "opslance-labs.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        others = [s for s in sessions() if s != session]
        if len(others) >= MAX_CLUSTERS:
            raise HostFull(f"{len(others)} lab clusters are already running: {', '.join(others)}")
        run("docker", "network", "create", "--label", f"{LABEL}={session}", n)
        run("docker", "volume", "create", "--label", f"{LABEL}={session}", f"{n}-home")
        for role in ("ws", "grader"):
            run("docker", "run", "-d", "--init", "--name", f"{n}-{role}", "--hostname",
                "terminal" if role == "ws" else "grader", "--network", n, "--label", f"{LABEL}={session}",
                "--memory", "512m", "--cpus", "1", "--pids-limit", "256",
                "--security-opt", "no-new-privileges", "-v", f"{n}-home:/home/candidate",
                f"opslance/workstation:{tag}")


def _kind_config(session: str, profile: str) -> str:
    nodes = []
    for alias in node_names(session, profile):
        cp = alias == "controlplane"
        kind = "InitConfiguration" if cp else "JoinConfiguration"
        nodes.append({"role": "control-plane" if cp else "worker", "kubeadmConfigPatches": [
            f"kind: {kind}\nnodeRegistration:\n  name: {alias}\n"]})
    return yaml.safe_dump({"kind": "Cluster", "apiVersion": "kind.x-k8s.io/v1alpha4", "nodes": nodes})


def _build_images(profile: str, tag: str, stage) -> None:
    """The first start on a host builds the images of that profile. Takes minutes and needs internet access."""
    def missing():
        return [i for i in IMAGES[profile] if run("docker", "image", "inspect", f"opslance/{i}:{tag}", check=False).returncode]
    if missing():
        stage("Building lab images")
        with open(Path(tempfile.gettempdir()) / "opslance-images.lock", "w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            if todo := missing():
                run("bash", labs_dir() / "kubernetes/runtime/build.sh", *todo, timeout=3600)


# kube-proxy raises the connection tracking limit of its node. That limit belongs to the host, so a container cannot
# write it, but kube-proxy leaves it alone when it already has the value it wants: 32768 per CPU, from 128 Ki to 1 Mi.
HOST_CONNTRACK = """
m=$((32768 * $(getconf _NPROCESSORS_ONLN))); m=$((m < 131072 ? 131072 : m > 1048576 ? 1048576 : m))
h=/sys/module/nf_conntrack/parameters/hashsize
[ $(cat $h) -ge $((m / 4)) ] || echo $((m / 4)) > $h
echo $m > /proc/sys/net/netfilter/nf_conntrack_max
"""


def _start_bare(session: str, image: str) -> None:
    n = name(session)
    run("docker", "run", "--rm", "--privileged", "--network", "host", "--entrypoint", "bash", image, "-ec", HOST_CONNTRACK)
    nodes = node_names(session, "bare")
    for alias, container in nodes.items():
        run("docker", "run", "-d", "--name", container, "--hostname", alias, "--network", n,
            "--network-alias", alias, "--label", f"{LABEL}={session}", "--privileged", "--cgroupns=private",
            "--security-opt", "seccomp=unconfined", "--security-opt", "apparmor=unconfined",
            "--tmpfs", "/tmp", "--tmpfs", "/run", "-v", "/var", "-v", "/lib/modules:/lib/modules:ro", image)
    for container in nodes.values():
        run("docker", "exec", container, "timeout", "60", "sh", "-c",
            "until systemctl is-active -q containerd && systemctl is-active -q ssh; do sleep 1; done")


def up(session: str, profile: str, stage=lambda text: None, addons=()) -> None:
    """Start a session. Safe to call again after a failure: leftovers are removed first."""
    if profile not in PROFILES:
        raise ValueError(f"unknown profile {profile!r}")
    down(session)
    v, n = versions(), name(session)
    image = f"opslance/{IMAGES[profile][-1]}:{v['RUNTIME_TAG']}"
    _build_images(profile, v["RUNTIME_TAG"], stage)
    try:
        _reserve(session, v["RUNTIME_TAG"])
        stage("Creating nodes")
        if profile == "bare":
            _start_bare(session, image)
        else:
            with tempfile.TemporaryDirectory() as tmp:
                cfg = Path(tmp) / "kind.yaml"
                cfg.write_text(_kind_config(session, profile))
                run(KIND, "create", "cluster", "--name", n, "--image", image, "--config", cfg,
                    "--kubeconfig", Path(tmp) / "kubeconfig", "--wait", "0s", "-q",
                    env={**os.environ, "KIND_EXPERIMENTAL_DOCKER_NETWORK": n})
                kubeconfig = run(KIND, "get", "kubeconfig", "--internal", "--name", n).stdout
        nodes = node_names(session, profile)
        host_cpus = int(run("docker", "info", "-f", "{{.NCPU}}").stdout)
        for alias, container in nodes.items():
            # Three nodes get 3/4 of the host together, the control plane half of that: a starved API server restarts.
            cpus, mem = (host_cpus * 3 / 8, "1800m") if alias == "controlplane" else (host_cpus * 3 / 16, "900m")
            run("docker", "update", "--cpus", cpus, "--memory", mem, "--memory-swap", mem, "--pids-limit", "4096", container)
            # kindnet finds its node's Pods by hostname; with kind's container name no NetworkPolicy has any effect
            run("docker", "exec", container, "hostname", alias)
        _connect(session, nodes)
        if profile != "bare":
            for role, user, home in (("ws", "candidate", "/home/candidate"), ("grader", "root", "/root")):
                run("docker", "exec", "-i", "-u", user, f"{n}-{role}", "sh", "-c",
                    f"mkdir -p {home}/.kube && umask 077 && cat > {home}/.kube/config", input=kubeconfig)
            stage("Waiting for the control plane")
            grade_exec(session, f"retry 60 sh -c '[ $(kubectl get nodes --no-headers | wc -l) = {len(nodes)} ]' && "
                       "kubectl -n kube-system delete pod -l k8s-app=kindnet --wait >/dev/null && "  # started with the old hostname
                       "kubectl -n kube-system rollout status ds/kindnet --timeout=90s && "
                       "kubectl wait --for=condition=Ready node --all --timeout=90s && "
                       "kubectl -n kube-system rollout status deploy/coredns --timeout=90s && "
                       "retry 30 kubectl -n default get serviceaccount default", check=True)
            for addon in addons:
                _addon(session, addon)
    except Exception:
        down(session)
        raise


def _ip(container: str) -> str:
    return run("docker", "inspect", "-f", "{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}", container).stdout.strip()


def _addon(session: str, addon: str) -> None:
    """Apply runtime/addons/<addon>*.yaml in name order and wait until its Pods are ready."""
    files = sorted((labs_dir() / "kubernetes/runtime/addons").glob(f"{addon}*.yaml"))
    if not files:
        raise ValueError(f"unknown addon {addon!r}")
    for f in files:
        run("docker", "exec", "-i", f"{name(session)}-grader", "kubectl", "apply", "--server-side", "-f", "-",
            input=f.read_text())
        grade_exec(session, "kubectl wait --for=condition=Established crd --all --timeout=30s 2>/dev/null; "
                   "for d in $(kubectl get deploy -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name} {end}'); do "
                   "kubectl -n ${d%/*} rollout status deploy/${d#*/} --timeout=90s || exit 1; done", check=True)


def _connect(session: str, nodes: dict) -> None:
    """Give the workstation and the grader separate ssh keys to every node."""
    n = name(session)
    config = "".join(f"Host {a}\n  HostName {c}\n" for a, c in nodes.items()) + (
        "Host *\n  User root\n  StrictHostKeyChecking no\n  UserKnownHostsFile /dev/null\n  LogLevel ERROR\n")
    # node names also resolve outside ssh, for example curl http://node01:30080
    hosts = "".join(f"{_ip(c)} {a}\n" for a, c in nodes.items())
    for role in ("ws", "grader"):
        run("docker", "exec", "-i", "-u", "root", f"{n}-{role}", "sh", "-c", "cat >> /etc/hosts", input=hosts)
    keys = ""
    for role, user, home in (("ws", "candidate", "/home/candidate"), ("grader", "root", "/root")):
        keys += run("docker", "exec", "-i", "-u", user, f"{n}-{role}", "sh", "-c",
                    f"mkdir -p -m700 {home}/.ssh && cat > {home}/.ssh/config && chmod 600 {home}/.ssh/config && "
                    f"ssh-keygen -q -t ed25519 -N '' -f {home}/.ssh/id_ed25519 -C {role} && "
                    f"cat {home}/.ssh/id_ed25519.pub", input=config).stdout
    for container in nodes.values():
        run("docker", "exec", "-i", container, "sh", "-c",
            "mkdir -p -m700 /root/.ssh && cat > /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys",
            input=keys)


def down(session: str) -> None:
    """Remove everything labelled with this session, and nothing else."""
    n = name(session)
    ids = run("docker", "ps", "-aq", "--filter", f"label={LABEL}={session}").stdout.split()
    ids += run("docker", "ps", "-aq", "--filter", f"label=io.x-k8s.kind.cluster={n}").stdout.split()
    if ids:
        run("docker", "rm", "-f", "-v", *ids)
    run("docker", "volume", "rm", f"{n}-home", check=False)
    run("docker", "network", "rm", n, check=False)


def grade_exec(session: str, script: str, check=False, timeout=300):
    """Run a script in the grader with lib.sh. Passed as an argument, so nothing lands on disk."""
    lib = (labs_dir() / "kubernetes/runtime/lib.sh").read_text()
    return run("docker", "exec", "-u", "root", "-w", "/root", f"{name(session)}-grader",
               "bash", "-c", lib + "\n" + script, check=check, timeout=timeout)


def ws_exec(session: str, script: str, check=False, timeout=300):
    return run("docker", "exec", "-u", "candidate", f"{name(session)}-ws", "bash", "-c",
               "shopt -s expand_aliases; alias k=kubectl\n" + script, check=check, timeout=timeout)


def lab_dir(lab_id: str) -> Path | None:
    """Folder of a v3 section lab (`cka-14-kustomize-basics`), or None for any other lab id."""
    m = re.fullmatch(r"cka-(\d\d-[a-z0-9-]+)", lab_id or "")
    path = labs_dir() / "kubernetes/cka" / m.group(1) if m else None
    return path if path and (path / "lab.yaml").is_file() else None


def load_lab(path: Path) -> dict:
    lab = yaml.safe_load((path / "lab.yaml").read_text())
    lab["dir"] = path
    lab["loaded"] = [{**yaml.safe_load((path / "questions" / q / "question.yaml").read_text()),
                      "dir": path / "questions" / q} for q in lab["questions"]]
    return lab


def setup(session: str, q: dict) -> None:
    grade_exec(session, "set -euo pipefail\n" + (q["dir"] / "setup.sh").read_text(), check=True)


def restore(session: str, q: dict) -> None:
    """Remove what this question put in the cluster, without injecting it again."""
    grade_exec(session, "set -euo pipefail\n" + (q["dir"] / "reset.sh").read_text(), check=True)


def reset(session: str, q: dict) -> None:
    """reset.sh removes this question's objects, then setup.sh rebuilds its starting state."""
    restore(session, q)
    setup(session, q)


def verify(session: str, q: dict, retry_cap: int | None = None) -> dict:
    """Run verify.sh. A crash is an error, never a silent fail or pass."""
    cap = f"RETRY_CAP={retry_cap}\n" if retry_cap is not None else ""
    p = grade_exec(session, cap + (q["dir"] / "verify.sh").read_text() + "\nreport\n")
    try:
        result = json.loads(p.stdout.strip().splitlines()[-1])
        return {"passed": bool(result["passed"]), "checks": result["checks"]}
    except (IndexError, ValueError, KeyError) as e:
        raise RuntimeError(f"verify.sh of {q['id']} gave no report: {(p.stderr or p.stdout)[-500:]}") from e


def wait_for_slot(session: str, profile: str, addons=(), minutes: int = 30) -> None:
    """up(), but queue while the host is full."""
    end = time.time() + minutes * 60
    while True:
        try:
            return up(session, profile, addons=addons)
        except HostFull:
            if time.time() > end:
                raise
            time.sleep(5)
