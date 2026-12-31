"""Internal exec/PTY API for the backend.

The backend no longer holds the Docker socket: verification commands and the
interactive terminal are proxied here. This API binds only inside the compose
network (never published to the host) and requires the shared LAB_API_TOKEN,
which the entrypoint fills from the auto-generated SECRET_KEY.
"""
import asyncio
import codecs
import json
import os
import re
import shlex
import socket
import subprocess
import tempfile
import threading
import uuid
from concurrent.futures import ThreadPoolExecutor

import docker
import labrt
from fastapi import FastAPI, HTTPException, Request, WebSocket, WebSocketDisconnect

LAB_API_TOKEN = os.getenv("LAB_API_TOKEN") or os.getenv("SECRET_KEY") or ""

app = FastAPI(title="Lab Manager Internal API")

try:
    docker_client = docker.from_env()
except Exception:  # no docker daemon in the current environment
    docker_client = None


# Only runtimes the platform created: never a labctl session.
RUNTIME_RE = re.compile(r"s-[0-9a-f]{32}")
CHECK_RE = re.compile(r"bash /check\.sh(?: (\d{1,3}))?")
EXEC_TIMEOUT = 270        # seconds
MAX_OUTPUT = 1_000_000    # bytes; the longest checker prints a few KB
# Every open terminal parks one thread in recv(); asyncio's default pool has only a handful.
_pty_threads = ThreadPoolExecutor(256, thread_name_prefix="pty")


def _authorized(token: str) -> bool:
    return bool(LAB_API_TOKEN) and token == LAB_API_TOKEN


@app.get("/internal/health")
def internal_health():
    return {"status": "ok", "service": "lab-manager-internal"}


@app.post("/internal/exec")
def internal_exec(body: dict, request: Request, token: str = ""):
    # The backend sends the token in the X-Lab-Token header (verification.py);
    # accept the query param too for direct calls.
    supplied = token or request.headers.get("x-lab-token", "")
    if not _authorized(supplied):
        raise HTTPException(status_code=403, detail="Forbidden")
    container_name = body.get("container") or ""
    cmd = body.get("cmd") or ""
    if not container_name or not cmd:
        raise HTTPException(status_code=400, detail="container and cmd are required")

    if docker_client is None:
        raise HTTPException(status_code=503, detail="Docker is not available")
    try:
        container = docker_client.containers.get(container_name)
    except docker.errors.NotFound:
        raise HTTPException(status_code=404, detail="Container not found")

    check = CHECK_RE.fullmatch(cmd)
    lab_src = container.labels.get("opslance.lab-src")
    if check and lab_src:
        return _run_checker(container_name, lab_src, check.group(1))

    return _bounded_exec(container_name, *shlex.split(cmd))


def _bounded_exec(container_name: str, *cmd: str, script: str = "") -> dict:
    """Run a command in a container with the script on stdin. Time and output are bounded, because
    the learner controls what runs there."""
    with tempfile.TemporaryFile() as stdin:  # a file, so a command that never reads it cannot block us
        stdin.write(script.encode())
        stdin.seek(0)
        with subprocess.Popen(["docker", "exec", "-i", container_name, *cmd], stdin=stdin,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT) as p:
            timer = threading.Timer(EXEC_TIMEOUT, p.kill)
            timer.start()
            try:
                output = p.stdout.read(MAX_OUTPUT + 1)
                if len(output) > MAX_OUTPUT:
                    raise HTTPException(status_code=502, detail="The checker printed too much")
                if p.wait() < 0:  # killed by the timer
                    raise HTTPException(status_code=504, detail="The checker took too long")
            finally:
                timer.cancel()
                p.kill()
    return {"exit_code": p.returncode, "output": output.decode("utf-8", errors="replace")}


def _run_checker(container_name: str, lab_src: str, task: str | None) -> dict:
    """Grade a Linux or weekly lab with check.sh from the labs repo. It goes in over stdin,
    because the learner is root in that container and must not find the answers there."""
    lab = labrt.labs_dir() / lab_src
    script = (lab / "check.sh").read_text(encoding="utf-8")
    if (lab / "check_lib.sh").is_file():
        script = script.replace("source /opt/ckalib/check_lib.sh", (lab / "check_lib.sh").read_text(encoding="utf-8"))
    # read it all first, so no command in the script can swallow the rest of it from stdin
    return _bounded_exec(container_name, "bash", "-c", 's=$(cat); exec </dev/null; eval "$s"',
                         "/check.sh", *([task] if task else []), script=script)


@app.post("/internal/question")
def internal_question(body: dict, request: Request):
    """setup | restore | reset | verify one question of a v3 lab in the session's grader."""
    if not _authorized(request.headers.get("x-lab-token", "")):
        raise HTTPException(status_code=403, detail="Forbidden")
    runtime_id, question_id = str(body.get("runtime_id")), body.get("question_id")
    action = {"setup": labrt.setup, "restore": labrt.restore, "reset": labrt.reset,
              "verify": labrt.verify}.get(body.get("action"))
    lab_dir = labrt.lab_dir(str(body.get("lab_id")))
    if not RUNTIME_RE.fullmatch(runtime_id) or not action or not lab_dir:
        raise HTTPException(status_code=400, detail="runtime_id, lab_id or action is not valid")
    question = next((q for q in labrt.load_lab(lab_dir)["loaded"] if q["id"] == question_id), None)
    if not question:
        raise HTTPException(status_code=400, detail="Unknown question")
    try:
        if action is labrt.verify:
            return labrt.verify(runtime_id, question, body.get("retry_cap"))
        action(runtime_id, question)
        return {"ok": True}
    except (RuntimeError, subprocess.TimeoutExpired) as e:
        # the text can hold parts of the check, so it stays in this log
        print(f"[question] {body.get('action')} {question_id} in {runtime_id} failed: {e}", flush=True)
        if "No such container" in str(e) or "is not running" in str(e):
            raise HTTPException(status_code=404, detail="Container not found")
        raise HTTPException(status_code=502, detail="The question script failed")


def _parse_client_frame(text: str):
    """("input", str) or ("resize", cols, rows). Anything that is not a protocol frame is raw
    input from an old client."""
    try:
        frame = json.loads(text)
        if frame["t"] == "i" and isinstance(frame["d"], str):
            return "input", frame["d"]
        if frame["t"] == "r":
            cols, rows = int(frame["cols"]), int(frame["rows"])
            return "resize", min(max(cols, 2), 500), min(max(rows, 2), 500)
    except (ValueError, TypeError, KeyError):
        pass
    return "input", text


def _shell_command(tab: int, pid_file: str) -> list:
    """tmux session tabN, so a reconnect finds the same screen; bash where tmux is missing.
    The status line is off because the UI draws the tabs, and mouse mode makes the wheel scroll."""
    return ["/bin/sh", "-c",
            f"echo $$ > {pid_file}; "  # exec keeps this pid, see _hang_up
            "command -v tmux >/dev/null 2>&1 || exec /bin/bash; "
            f"exec tmux -u new-session -A -s tab{tab} \\; set -g status off \\; set -g mouse on"]


def _hang_up(container: str, pid_file: str) -> None:
    """Docker keeps an exec running after its client is gone. Without this every reconnect leaves
    a process behind, and a stale tmux client. SIGHUP ends the client, not the tmux session."""
    try:
        exec_id = docker_client.api.exec_create(
            container, cmd=["/bin/sh", "-c", f"kill -HUP $(cat {pid_file}); rm -f {pid_file}"])
        docker_client.api.exec_start(exec_id["Id"], detach=True)
    except docker.errors.APIError:
        pass  # the container is gone, and the process with it


@app.websocket("/internal/pty")
async def internal_pty(websocket: WebSocket, container: str = "", token: str = "", tab: int = 1):
    if not _authorized(token):
        await websocket.accept()
        await websocket.close(code=1008)
        return
    await websocket.accept()

    if docker_client is None:
        await websocket.send_text("Docker is unavailable on the lab host — the terminal cannot start.\r\n")
        await websocket.close()
        return

    pid_file = f"/tmp/.pty-{uuid.uuid4().hex}"
    try:
        exec_id = docker_client.api.exec_create(
            container, cmd=_shell_command(tab, pid_file), stdin=True, tty=True,
            environment={"TERM": "xterm-256color", "LANG": "C.UTF-8"})
        sock = docker_client.api.exec_start(
            exec_id["Id"], detach=False, tty=True, stream=True, socket=True)
    except docker.errors.NotFound:
        await websocket.send_text("Lab container not found — please restart the lab and reopen the terminal.\r\n")
        await websocket.close()
        return
    except WebSocketDisconnect:
        raise
    except Exception as e:
        print(f"[lab-manager] pty setup failed for {container}: {e}", flush=True)
        await websocket.send_text("The terminal could not attach to the lab container.\r\n")
        await websocket.close()
        return

    loop = asyncio.get_running_loop()

    raw = getattr(sock, "_sock", sock)
    raw.settimeout(None)  # docker-py gives it 60 s, which cut terminals after a quiet minute

    async def sock_to_ws():
        decode = codecs.getincrementaldecoder("utf-8")("replace").decode  # a character may span two reads
        while True:
            data = await loop.run_in_executor(_pty_threads, raw.recv, 4096)
            if not data:
                break
            await websocket.send_text(decode(data))

    async def ws_to_sock():
        while True:
            kind, *args = _parse_client_frame(await websocket.receive_text())
            if kind == "resize":
                cols, rows = args
                try:
                    await loop.run_in_executor(_pty_threads, lambda: docker_client.api.exec_resize(
                        exec_id["Id"], height=rows, width=cols))
                except docker.errors.APIError as e:
                    print(f"[lab-manager] resize failed for {container}: {e}", flush=True)
            else:
                await loop.run_in_executor(_pty_threads, raw.sendall, args[0].encode("utf-8"))

    reader = asyncio.create_task(sock_to_ws())
    try:
        done, pending = await asyncio.wait(
            [reader, asyncio.create_task(ws_to_sock())],
            return_when=asyncio.FIRST_COMPLETED,
        )
        for task in pending:
            task.cancel()
        for task in done:
            task.result()
    except WebSocketDisconnect:
        pass
    except Exception as e:
        print(f"[lab-manager] pty stream error for {container}: {e}", flush=True)
    finally:
        shell_left_open = reader.cancelled() or not reader.done()
        try:
            raw.shutdown(socket.SHUT_RDWR)  # frees the thread blocked in recv()
        except OSError:
            pass
        sock.close()
        if shell_left_open:
            await loop.run_in_executor(_pty_threads, _hang_up, container, pid_file)
        try:
            await websocket.close()
        except Exception:
            pass
