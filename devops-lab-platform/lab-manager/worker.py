"""Lab-manager worker: starts, stops and cleans up lab environments.

Every environment is named by the session's stored runtime_id ("s-<session id hex>").
v3 section labs run in labrt (kind); Linux and weekly labs run in Docker Compose.
"""
import redis
import os
import json
import threading
import time
import re
import socket
import docker
import yaml
import traceback
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from database import SessionLocal
import labrt
import models
import settings_service
from datetime import datetime, timedelta, timezone
import subprocess
import shutil

redis_client = redis.from_url(os.getenv("REDIS_URL", "redis://redis:6379/0"))
try:
    docker_client = docker.from_env()
except Exception as _docker_err:  # unit tests / daemons without docker
    docker_client = None
    print(f"[worker] Docker daemon unavailable: {_docker_err}")

COMPOSE_LABEL = "com.docker.compose.project"
LAB_SRC_LABEL = "opslance.lab-src"      # lab folder under the labs repo; api.py grades from it
RUNTIMES_KEY = "lab_runtimes"           # Redis set: every environment this platform created and has not removed
LIVE = ("starting", "running", "submitted")
MAX_STARTS = int(os.getenv("LAB_MAX_PARALLEL_STARTS", "4"))
HOST_FULL_WAIT = 30                     # seconds a start waits for a slot, e.g. one that is being freed right now
HOST_FULL = "The lab host is full right now. Wait for another lab to finish, then try again."
START_FAILED = "The lab environment could not start. Please launch it again."
MIN_FREE_DISK = 5 * 10**9               # bytes; below this nothing starts
STOP_FREE_DISK = 2 * 10**9              # bytes; below this the largest session is stopped, even a running exam
WORTH_STOPPING = 5 * 10**8              # bytes; stopping a smaller session would cost its work and free nothing
DISK_LOW = "The lab host is low on disk space. Please try again later, or tell your administrator."
DISK_STOPPED = "The lab was stopped because the lab host is low on disk space and this lab used the most. Please launch it again."

_locks = defaultdict(threading.Lock)    # runtime id -> lock: start and stop of one environment never overlap


class Cancelled(Exception):
    """The session was stopped or deleted while its environment was starting."""


class StartError(RuntimeError):
    """A start failure whose text is safe to show to the learner."""


SUDOERS_HOST_PATH = os.path.join(os.path.dirname(__file__), "sudoers-lab-student")
SUDOERS_CONTAINER_PATH = "/etc/sudoers.d/lab-student"

def _utcnow():
    """Naive UTC now (_utcnow() is deprecated in 3.12+)."""
    return datetime.now(timezone.utc).replace(tzinfo=None)



def _resolve_labs_host_path(mountinfo_path: str = "/proc/self/mountinfo") -> str:
    """Derive the host-side path of the /labs-repo mount.

    Bind mounts for lab containers are resolved by the host Docker daemon,
    so relative paths from the lab compose files must be rewritten to the
    absolute host path. This container's mount table records exactly the
    source path the daemon used, which removes the need to hardcode
    LABS_HOST_PATH per machine.
    """
    try:
        with open(mountinfo_path) as fh:
            for line in fh:
                fields = line.split()
                # fields[3] = source path on the host, fields[4] = mount point
                if len(fields) > 4 and fields[4] == "/labs-repo" and fields[3].startswith("/"):
                    return fields[3]
    except OSError:
        pass
    return "./labs-repo"


def _inject_sudoers(container_name: str) -> None:
    """Give the ``intern`` user passwordless sudo for every command.

    This is NOT a restriction: the learner is root inside the lab container, and
    many labs need that. The container is the boundary (see _harden_compose).

    Steps performed:
      1. ``docker cp``  — copy the file in
      2. ``chown root:root`` — must be owned by root
      3. ``chmod 0440`` — required by sudo (world-unreadable)
      4. Strip any ``NOPASSWD:ALL`` line for ``intern`` from ``/etc/sudoers``,
         so the copied file is the only rule.
    """
    sudoers_src = SUDOERS_HOST_PATH
    if not os.path.exists(sudoers_src):
        print(f"[sudoers] WARNING: {sudoers_src} not found — skipping sudoers injection")
        return

    try:
        # 1. Copy the sudoers file into the container
        subprocess.run(
            ["docker", "cp", sudoers_src, f"{container_name}:{SUDOERS_CONTAINER_PATH}"],
            check=True,
        )
        # 2. Set owner, then mode, as root: most lab images default to `intern` (sudo refuses
        #    files not owned by root, or that are world-writable / group-writable)
        subprocess.run(
            ["docker", "exec", "-u", "root", container_name, "chown", "root:root", SUDOERS_CONTAINER_PATH],
            check=True,
        )
        subprocess.run(
            ["docker", "exec", "-u", "root", container_name, "chmod", "0440", SUDOERS_CONTAINER_PATH],
            check=True,
        )
        # 3. Remove a duplicate rule from /etc/sudoers
        #    (e.g. "intern ALL=(ALL) NOPASSWD:ALL")
        subprocess.run(
            [
                "docker", "exec", "-u", "root", container_name,
                "sed", "-i",
                r"/intern.*NOPASSWD\s*:\s*ALL/d",
                "/etc/sudoers",
            ],
            check=True,
        )
        # Note: "unable to resolve host" is suppressed via "Defaults !log_host" in
        #       sudoers-lab-student rather than patching /etc/hosts, which is unreliable
        #       when the container runs with network_mode: none.
        print(f"[sudoers] passwordless sudo enabled in {container_name}")
    except subprocess.CalledProcessError as exc:
        print(f"[sudoers] ERROR injecting sudoers into {container_name}: {exc}")


def _resolve_labs_host_path_docker() -> str:
    """Resolve the /labs-repo bind source via the Docker API.

    Docker Desktop (macOS/Windows) reports the true client-side source path
    here (e.g. /Users/you/.../labs), while /proc/self/mountinfo only shows
    VM-internal paths — so this is the reliable method on Desktop installs.
    """
    try:
        own = docker_client.containers.get(socket.gethostname())
        for m in (own.attrs.get("Mounts") or []):
            if m.get("Destination") == "/labs-repo":
                src = (m.get("Source") or "").rstrip("/")
                if src.startswith("/"):
                    return src
    except Exception as e:
        print(f"[labs-path] docker-inspect resolution failed: {e}")
    return None


def _labs_host_path() -> str:
    """Host-side path of the labs dir, for rewriting relative bind mounts.

    Order: LABS_HOST_PATH env > docker inspect (works on Docker Desktop)
    > mountinfo (works on plain Linux). Returns None only when nothing
    works — start_lab then refuses bind-mount labs with a clear error
    instead of crashing every start like os.path.join(None, ...) did.
    """
    env = os.getenv("LABS_HOST_PATH")
    if env:
        print(f"[labs-path] using LABS_HOST_PATH from env: {env}")
        return env.rstrip("/")
    via_docker = _resolve_labs_host_path_docker()
    if via_docker:
        print(f"[labs-path] resolved labs host path via docker inspect: {via_docker}")
        return via_docker
    via_mountinfo = _resolve_labs_host_path()
    if via_mountinfo:
        print(f"[labs-path] resolved labs host path via mountinfo: {via_mountinfo}")
        return via_mountinfo
    print("[labs-path] WARNING: host-side labs path unknown. Labs with relative "
          "bind mounts will fail - set LABS_HOST_PATH in .env (see .env.example).")
    return None


def _update_session(session_id, only=("starting",), **fields) -> bool:
    """Update a session that is still in one of the given states. False = it is not."""
    with SessionLocal() as db:
        n = db.query(models.LabSession).filter(
            models.LabSession.id == session_id, models.LabSession.status.in_(only),
        ).update(fields, synchronize_session=False)
        db.commit()
        return bool(n)


def start_lab(data):
    """Start one environment. Safe to run twice: only a session that is still 'starting' starts."""
    session_id, runtime_id, lab_id = data["session_id"], data["runtime_id"], data["lab_id"]
    with _locks[runtime_id]:
        if not _update_session(session_id, stage="queued"):
            print(f"[start_lab] {session_id} was cancelled or is already up - nothing to start")
            return
        redis_client.sadd(RUNTIMES_KEY, runtime_id)

        def stage(name):
            if not _update_session(session_id, stage=name, error=None):
                raise Cancelled()

        try:
            if _free_disk() < MIN_FREE_DISK:
                raise StartError(DISK_LOW)
            lab_dir = labrt.lab_dir(lab_id)
            container = (_start_v3(session_id, runtime_id, lab_dir, stage) if lab_dir
                         else _start_compose(runtime_id, lab_id, stage))
            if _mark_running(session_id, container):
                return
            print(f"[start_lab] {session_id} was cancelled while starting")
        except Cancelled:
            print(f"[start_lab] {session_id} was cancelled while starting")
        except labrt.HostFull as e:
            print(f"[start_lab] {session_id} stays queued: {e}")
        except Exception as e:
            print(f"[start_lab] FAILED for session {session_id} - traceback follows")
            traceback.print_exc()
            _update_session(session_id, status="expired", stage="failed",
                            error=str(e) if isinstance(e, StartError) else START_FAILED)
        _destroy(runtime_id)


def _mark_running(session_id, container_name) -> bool:
    with SessionLocal() as db:
        session = db.query(models.LabSession).filter_by(
            id=session_id, status="starting").with_for_update().first()
        if not session:
            return False
        settings_service.invalidate_cache()  # admins change limits in another process
        tier = session.student.subscription_tier
        minutes = int(settings_service.tier_setting(db, "default_session_minutes", tier))
        print(f"[session] TTL set to {minutes} min for lab {session.lab_id} (tier: {tier})")
        session.container_name = container_name
        session.status, session.stage, session.error = "running", "ready", None
        session.expires_at = _utcnow() + timedelta(minutes=minutes)
        session.last_activity_at = _utcnow()
        db.commit()
        return True


def _start_v3(session_id, runtime_id, lab_dir, stage) -> str:
    """kind cluster + workstation + grader, then every question that may be prepared up front."""
    lab = labrt.load_lab(lab_dir)
    stages = {"Creating nodes": "creating_nodes", "Waiting for the control plane": "control_plane"}
    deadline = time.time() + HOST_FULL_WAIT
    while True:
        try:
            labrt.up(runtime_id, lab["profile"], stage=lambda text: stage(stages.get(text, "control_plane")),
                     addons=lab.get("addons", ()))
            break
        except labrt.HostFull:
            if not _update_session(session_id, stage="queued", error=HOST_FULL):
                raise Cancelled()
            if time.time() > deadline:
                raise
            time.sleep(5)

    stage("preparing_questions")

    def prepare(q):
        try:
            labrt.setup(runtime_id, q)
        except Exception as e:
            traceback.print_exc()
            raise StartError(f"Question {q['id']} could not be prepared. Please launch the lab again.") from e

    # disruptive questions break the cluster for the others: injected when the learner opens them
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(prepare, [q for q in lab["loaded"] if not q.get("disruptive")]))
    return f"{labrt.name(runtime_id)}-ws"


def _harden_compose(compose: dict, lab_limits: dict, lab_id: str, lab_src: str) -> None:
    """Apply limits and isolation in place. The first service is the learner's workstation."""
    cpu = str(lab_limits.get("cpu", "0.1"))
    memory = str(lab_limits.get("memory", "100m"))
    pids = int(lab_limits.get("pids", 50))
    cluster_lab = bool(lab_limits.get("privileged", False))
    for i, (name, svc) in enumerate(compose["services"].items()):
        svc.pop("container_name", None)
        if i == 0:
            labels = svc.get("labels") or {}
            if isinstance(labels, list):
                labels = dict(label.split("=", 1) for label in labels)
            svc["labels"] = {**labels, LAB_SRC_LABEL: lab_src}
        if "build" in svc:
            # one shared image per lab; the default name would leave a new image behind per session
            svc.setdefault("image", f"opslance-lab/{lab_id}-{name}")
        if cluster_lab:
            # Only the k3s server may be privileged, and only when its compose file says so.
            # Never the workstation: the learner is root there, and that is a path to the host.
            svc["privileged"] = i > 0 and svc.get("privileged") is True
            svc.pop("network_mode", None)
            # memory and processes as for the control plane and the workstation of a v3 lab (labrt.py)
            cpus, mem, max_pids = ("2", "1800m", 4096) if svc["privileged"] else ("1", "512m", 256)
            svc.setdefault("deploy", {})["resources"] = {"limits": {"cpus": cpus, "memory": mem, "pids": max_pids}}
            svc["pids_limit"] = max_pids
        else:
            svc.pop("privileged", None)
            svc.setdefault("deploy", {})["resources"] = {
                "limits": {"cpus": cpu, "memory": memory, "pids": pids},
                "reservations": {"cpus": str(float(cpu) / 2), "memory": "32m"},
            }
            svc["pids_limit"] = pids
            ulimits = svc.setdefault("ulimits", {})
            ulimits["nproc"] = {"soft": pids, "hard": pids}
            ulimits["nofile"] = {"soft": 256, "hard": 512}
            svc["network_mode"] = str(lab_limits.get("network", "none"))
            svc["cap_drop"] = ["ALL"]
            # CHOWN, SETUID, SETGID are required for sudo's SUID mechanism. The learner has
            # full sudo, so these dropped capabilities are what limits root in the container.
            # AUDIT_WRITE silences "unable to send audit message" warnings from sudo.
            svc["cap_add"] = ["CHOWN", "SETUID", "SETGID", "AUDIT_WRITE"]
        # Keep terminal containers alive: compose CMDs like plain
        # `bash` exit immediately without a TTY, which would break
        # the websocket terminal and grading.
        svc["tty"] = True
        svc["stdin_open"] = True


def _start_compose(project_name, lab_id, stage) -> str:
    """Linux and weekly labs. Returns the workstation container name."""
    stage("creating_nodes")

    # 1. Find correct lab files
    src = None
    cache_key = f"lab_src:{lab_id}"
    cached_src = redis_client.get(cache_key)
    
    if cached_src:
        src = cached_src.decode('utf-8')
    else:
        for root_dir, _, files in os.walk("/labs-repo"):
            if "docker-compose.yml" in files:
                current_lab_id = os.path.basename(root_dir)
                if "metadata.json" in files:
                    try:
                        with open(os.path.join(root_dir, "metadata.json")) as f:
                            meta = json.load(f)
                            current_lab_id = meta.get("id", current_lab_id)
                    except:
                        pass
                if current_lab_id == lab_id:
                    src = root_dir
                    redis_client.setex(cache_key, 3600, src)
                    break
                
    if not src:
        raise RuntimeError(
            f"Lab {lab_id} not found under /labs-repo - is the labs volume mounted "
            "and did the backend lab sync run? (check: docker compose logs backend)"
        )
    print(f"[start_lab] found lab dir {src}")

    dest = _env_dir(project_name)
    # Always copy fresh to avoid stale files from previous failures
    shutil.copytree(src, dest, dirs_exist_ok=True)

    # Get relative path from /labs-repo
    rel_path = os.path.relpath(src, "/labs-repo")
    labs_host_path = _labs_host_path()
    
    # Remove hardcoded container_name and rewrite volume paths
    compose_path = os.path.join(dest, "docker-compose.yml")
    if os.path.exists(compose_path):
        with open(compose_path, "r") as f:
            content = f.read()
            
        # Rewrite relative bind mounts e.g. - ./solution:/solution:ro -> - /absolute/host/path/solution:/solution:ro
        # We look for lines like `      - ./something:` or `- "./something:"`
        if re.search(r'^(\s*-\s*["\']?)\./', content, flags=re.MULTILINE):
            if not labs_host_path:
                raise RuntimeError(
                    "This lab uses relative bind mounts but the host-side labs path is "
                    "unknown (typical on Docker Desktop). Set LABS_HOST_PATH=/absolute/"
                    "host/path/to/Opslance/labs in .env and restart the stack."
                )
            host_lab_path = os.path.join(labs_host_path, rel_path)
            print(f"[start_lab] rewriting relative bind mounts against {host_lab_path}")

            def replace_volume(match):
                prefix = match.group(1)
                rest = match.group(2)
                return f"{prefix}{host_lab_path}/{rest}"

            content = re.sub(r'^(\s*-\s*["\']?)\./(.*?)$', replace_volume, content, flags=re.MULTILINE)
        
        # US-001 — Parse with PyYAML and inject resource limits
        # Load per-lab overrides from metadata.json if present
        meta_path = os.path.join(dest, "metadata.json")
        lab_limits = {}
        if os.path.exists(meta_path):
            try:
                with open(meta_path) as f:
                    meta = json.load(f)
                    lab_limits = meta.get("resource_limits", {})
            except Exception as e:
                print(f"Error reading metadata.json for limits: {e}")

        # An unhardened lab must not start, so errors here fail the start.
        compose = yaml.safe_load(content)
        _harden_compose(compose, lab_limits, lab_id, rel_path)
        with open(compose_path, "w") as f:
            yaml.safe_dump(compose, f, sort_keys=False)

    # 2. Run docker-compose up
    try:
        print(f"[start_lab] running docker-compose up for {project_name} "
              f"(first run builds the image; k3s labs pull ~200MB on first start)")
        subprocess.run(["docker-compose", "-p", project_name, "up", "-d", "--build"], cwd=dest, check=True)
    except Exception:
        print("Failed to start lab - the docker-compose output above is the cause")
        traceback.print_exc()
        raise
    
    # The terminal/verification container is the FIRST service listed in the
    # lab's docker-compose.yml — select it deterministically instead of
    # relying on `docker-compose ps` output ordering.
    first_service = None
    try:
        with open(compose_path) as f:
            first_service = next(iter((yaml.safe_load(f) or {}).get("services", {})), None)
    except Exception:
        first_service = None

    try:
        ps_cmd = ["docker-compose", "-p", project_name, "ps", "-q"]
        if first_service:
            ps_cmd.append(first_service)
        out = subprocess.check_output(ps_cmd, cwd=dest)
        container_ids = [c for c in out.decode('utf-8').strip().split('\n') if c.strip()]
        if container_ids:
            container_obj = docker_client.containers.get(container_ids[0])
            container_name = container_obj.name
        else:
            container_name = f"{project_name}-{first_service or '1'}-1"
    except Exception:
        container_name = f"{project_name}-{first_service or '1'}-1"
    
    _inject_sudoers(container_name)
    # The answers must not stay where the learner is root. api.py pipes the checker in to grade.
    labrt.run("docker", "exec", "-u", "root", container_name,
              "rm", "-f", "/check.sh", "/opt/ckalib/check_lib.sh")
    return container_name


def _env_dir(project_name) -> str:
    return f"/tmp/lab-envs/{project_name}"


def _compose_down(project_name) -> None:
    """Remove a Compose project by label, so it works without its files and when run twice."""
    label = f"label={COMPOSE_LABEL}={project_name}"
    for listing, remove in ((("ps", "-aq"), ("rm", "-f", "-v")),
                            (("network", "ls", "-q"), ("network", "rm")),
                            (("volume", "ls", "-q"), ("volume", "rm"))):
        ids = labrt.run("docker", *listing, "--filter", label).stdout.split()
        if ids:
            labrt.run("docker", *remove, *ids)


def _destroy(runtime_id) -> None:
    """Remove everything of one environment, whatever kind it is. Caller holds its lock."""
    if runtime_id.startswith("s-"):
        labrt.down(runtime_id)
    _compose_down(runtime_id)
    shutil.rmtree(_env_dir(runtime_id), ignore_errors=True)
    redis_client.srem(RUNTIMES_KEY, runtime_id)


def stop_lab(data):
    """Stop an environment from stored data. Safe to run twice."""
    runtime_id = data.get("runtime_id")
    if not runtime_id and data.get("container_name"):
        # session from before runtime ids: ask its container which project it belongs to
        runtime_id = labrt.run("docker", "inspect", "-f", '{{index .Config.Labels "%s"}}' % COMPOSE_LABEL,
                               data["container_name"], check=False).stdout.strip()
    if not runtime_id:
        return
    with _locks[runtime_id]:
        _destroy(runtime_id)


def _stop_quietly(session_or_id) -> None:
    """One environment that will not stop must not keep the others alive; reconcile() retries it."""
    if isinstance(session_or_id, str):
        data = {"runtime_id": session_or_id}
    else:
        data = {"runtime_id": session_or_id.runtime_id, "container_name": session_or_id.container_name}
    try:
        stop_lab(data)
    except Exception as e:
        print(f"[cleanup] could not stop {data}: {e}")


def cleanup_idle_labs():
    """Expire sessions that are idle, over their time, or stuck, and remove their environments."""
    idle_timeout_min = int(os.getenv("LAB_IDLE_TIMEOUT_MINUTES", 20))
    now = _utcnow()
    idle = models.LabSession.last_activity_at < now - timedelta(minutes=idle_timeout_min)
    LS, EA = models.LabSession, models.ExamAttempt
    with SessionLocal() as db:
        # reading without typing is normal in an exam: only the hard expiry ends it
        in_exam = db.query(EA.id).filter(
            EA.session_id == LS.id, EA.mode == "exam", EA.status == "active",
            EA.expires_at.is_(None) | (EA.expires_at > now - timedelta(minutes=settings_service.EXAM_GRACE_MINUTES)),
        ).exists()
        for s in db.query(LS).filter(LS.status.in_(("running", "submitted")),
                                     (LS.expires_at < now) | (idle & ~in_exam)).all():
            over_time = s.expires_at and s.expires_at.replace(tzinfo=None) < now
            print(f"[cleanup] expiring session {s.id}: {'hard expiry' if over_time else 'idle timeout'}")
            # conditional, because the learner may have deleted or changed the session meanwhile
            if _update_session(s.id, only=(s.status,), status="expired", auto_stopped=True,
                               error="The session time is over." if over_time else
                                     f"The lab was stopped after {idle_timeout_min} minutes without activity."):
                _stop_quietly(s)

        # Sessions stuck in 'starting' (host still full, worker restarted) — expire
        # them so the UI stops polling forever. A start that is running keeps going.
        for s in db.query(LS).filter(LS.status == "starting", LS.started_at < now - timedelta(minutes=10)).all():
            if s.runtime_id and _locks[s.runtime_id].locked():
                continue
            print(f"[cleanup] expiring stuck 'starting' session {s.id}")
            _update_session(s.id, status="expired", stage="failed", auto_stopped=True, error=s.error or START_FAILED)


def _free_disk() -> int:
    """Bytes free for lab data. "/" is Docker's disk. On Docker Desktop that disk is a file on the
    computer's own disk, which can be full first; the labs folder is mounted from there."""
    return min(shutil.disk_usage(p).free for p in ("/", "/labs-repo") if os.path.exists(p))


def _disk_use() -> dict:
    """runtime id -> bytes in its containers and volumes."""
    usage = docker.from_env(timeout=300).df()  # Docker measures every volume, which can take a minute
    volumes = {v["Name"]: max(0, (v.get("UsageData") or {}).get("Size", 0)) for v in usage["Volumes"] or []}
    use, mounted = defaultdict(int), defaultdict(set)
    for c in usage["Containers"] or []:
        labels = c.get("Labels") or {}
        runtime_id = (labels.get(labrt.LABEL) or labels.get(COMPOSE_LABEL)
                      or labels.get("io.x-k8s.kind.cluster", "").removeprefix("ops-"))
        use[runtime_id] += c.get("SizeRw") or 0
        mounted[runtime_id] |= {m.get("Name") for m in c.get("Mounts") or []}  # a set: containers share the home
    return {r: use[r] + sum(volumes.get(name, 0) for name in mounted[r]) for r in use}


def protect_disk():
    """Below STOP_FREE_DISK, stop the session that uses the most disk. One per pass, then measure again."""
    if _free_disk() >= STOP_FREE_DISK:
        return
    use = _disk_use()
    with SessionLocal() as db:
        rows = db.query(models.LabSession).filter(models.LabSession.status.in_(("running", "submitted"))).all()
    largest = max(rows, key=lambda s: use.get(s.runtime_id, 0), default=None)
    if largest is None or use.get(largest.runtime_id, 0) < WORTH_STOPPING:
        print("[disk] the host is low on disk space, but no lab session is the cause")
        return
    print(f"[disk] low on disk space: stopping session {largest.id}, {use[largest.runtime_id] // 10**6} MB")
    if _update_session(largest.id, only=(largest.status,), status="expired", auto_stopped=True, error=DISK_STOPPED):
        _stop_quietly(largest)


def reconcile():
    """Make Docker and the database agree. Only environments recorded in Redis by this platform
    are ever removed, so labctl sessions and a second stack on the same host are never touched.

    shortcut: an environment is not found again if Redis loses its data; remove it by its
    "s-..." label by hand, or give labrt an owner label if that ever happens."""
    owned = {r.decode() for r in redis_client.smembers(RUNTIMES_KEY)}
    with SessionLocal() as db:
        rows = db.query(models.LabSession).filter(models.LabSession.status.in_(LIVE)).all()
    # Docker is asked after the database: a session is 'running' only once its container is up
    running = set(labrt.run("docker", "ps", "--format", "{{.Names}}").stdout.split())
    for s in rows:
        if s.status != "starting" and s.container_name not in running:
            print(f"[reconcile] session {s.id} has no running container")
            if _update_session(s.id, only=(s.status,), status="expired", auto_stopped=True,
                               error="The lab environment stopped unexpectedly. Please launch it again."):
                _stop_quietly(s)
    for runtime_id in owned - {s.runtime_id for s in rows}:
        if not _locks[runtime_id].locked():
            print(f"[reconcile] removing {runtime_id}: no live session")
            _stop_quietly(runtime_id)


def _maintain():
    while True:
        for task in (cleanup_idle_labs, reconcile, protect_disk):
            try:
                task()
            except Exception as e:
                print(f"[{task.__name__}] failed: {e}")
        time.sleep(60)


def _run_job(data):
    try:
        {"start_lab": start_lab, "stop_lab": stop_lab}[data["type"]](data)
    except Exception:
        print(f"[worker] job failed: {data}")
        traceback.print_exc()


def run_worker():
    print("Starting Lab Manager Worker...")
    # separate pools: slow starts must never delay the stops that free their slots
    pools = {"start_lab": ThreadPoolExecutor(MAX_STARTS), "stop_lab": ThreadPoolExecutor(2)}
    with SessionLocal() as db:  # starts lost by a restart; a duplicate of a queued job is skipped
        for s in db.query(models.LabSession).filter(models.LabSession.status == "starting",
                                                    models.LabSession.runtime_id.isnot(None)).all():
            pools["start_lab"].submit(_run_job, {"type": "start_lab", "session_id": str(s.id),
                                                 "runtime_id": s.runtime_id, "lab_id": s.lab_id})
    threading.Thread(target=_maintain, daemon=True).start()
    while True:
        try:
            job = redis_client.brpop("lab_jobs", timeout=5)
            if job:
                data = json.loads(job[1])
                print(f"Processing job: {data['type']}")
                pools[data["type"]].submit(_run_job, data)
        except redis.exceptions.TimeoutError:
            pass
        except Exception as e:
            print(f"Error in worker job processing: {e}")
            time.sleep(1)


def _serve_internal_api():
    """Run the internal exec/PTY API on the compose network only (no published
    port). The backend proxies verification + terminal here, so it never needs
    the Docker socket itself."""
    import uvicorn
    from api import app as internal_app

    thread = threading.Thread(
        target=uvicorn.run,
        args=(internal_app,),
        kwargs={"host": "0.0.0.0", "port": 8100, "log_level": "warning"},
        daemon=True,
    )
    thread.start()


if __name__ == "__main__":
    _serve_internal_api()
    run_worker()
