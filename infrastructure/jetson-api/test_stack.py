"""Run from the API virtual environment. Uses loopback and in-memory jobs."""
import base64
import socket
import tempfile
import subprocess
import os
import secrets
import sys
import threading
import time
from contextlib import ExitStack
from pathlib import Path
from unittest.mock import patch

import httpx
import uvicorn

services = Path(__file__).resolve().parents[2] / "services"
for name in ("api", "media", "monitor"):
    sys.path.insert(0, str(services / name))

import main
import monitor
from server import Server, Handler
from jobs import Jobs
from test_media import Fake, MOVIE, TORRENT
from test_api import METRICS


def run_media(server):
    server.jobs = Jobs(":memory:", Fake(), lambda: 1024)
    try:
        server.serve_forever()
    finally:
        server.jobs.db.close()


def run():
    token = secrets.token_hex(32)
    internal = secrets.token_hex(32)
    address = "127.0.0.1"
    with ExitStack() as stack:
        stack.enter_context(patch.dict(os.environ, HC_API_TOKEN=token, HC_MEDIA_TOKEN=internal, HC_DEVICES_TOKEN=os.urandom(32).hex()))
        if "--web" in sys.argv:
            from sessions import Sessions
            with socket.socket() as sock:
                sock.bind((address, 0))
                port = sock.getsockname()[1]
            tmp = stack.enter_context(tempfile.TemporaryDirectory())
            stack.enter_context(patch.dict(os.environ, HC_WEB_ORIGIN=f"http://{address}:{port}",
                                           HC_SESSION_DB=str(Path(tmp) / "session.sqlite3")))
            code = Sessions().pair()
        stack.enter_context(patch.object(monitor, "snapshot", return_value=METRICS))
        media = stack.enter_context(Server((address, 8787), Handler))
        status = stack.enter_context(monitor.HTTPServer((address, 8765), monitor.Handler))
        media.auth = ("Bearer " + internal).encode()
        for listener, fn in [(media, lambda: run_media(media)), (status, status.serve_forever)]:
            worker = threading.Thread(target=fn, daemon=True)
            worker.start()
            stack.callback(worker.join, 3)
            stack.callback(listener.shutdown)

        config = uvicorn.Config(main.create_app(), host=address, port=0, log_level="error")
        api = uvicorn.Server(config)
        sock = stack.enter_context(config.bind_socket())
        thread = threading.Thread(target=api.run, kwargs={"sockets": [sock]}, daemon=True)
        thread.start()
        stack.callback(thread.join, 3)
        stack.callback(setattr, api, "should_exit", True)
        for _ in range(100):
            if api.started:
                break
            time.sleep(.05)
        if not api.started:
            raise RuntimeError("API startup failed")
        client = stack.enter_context(httpx.Client(
            base_url=f"http://{address}:{sock.getsockname()[1]}",
            headers={"Authorization": "Bearer " + token}, trust_env=False))

        def post(path, body):
            return client.post("/api/v1/media/" + path, json=body).raise_for_status().json()

        assert client.get("/health/ready").raise_for_status().json()["ready"]
        assert client.get("/api/v1/monitor/status").json() == METRICS
        if "--web" in sys.argv:
            frontend = services.parent / "clients" / "frontend"
            env = dict(os.environ, HC_API_URL=str(client.base_url).rstrip("/"))
            env["HC_TEST_PAIR"] = code
            for key in ("HC_MEDIA_TOKEN", "HC_DEVICES_TOKEN","HC_API_TOKEN","HC_SESSION_DB"):
                env.pop(key, None)
            subprocess.run(["node", "tests/stack.mjs"], cwd=frontend, env=env, check=True, timeout=30)
        if "--desktop" in sys.argv:
            env = dict(os.environ, HC_TEST_INTERNAL=internal, HC_API_URL=str(client.base_url).rstrip("/"),
                       HC_TEST_TORRENT=base64.b64encode(TORRENT).decode())
            env.pop("HC_MEDIA_TOKEN")
            subprocess.run(["node", str(Path(__file__).with_name("test_desktop.cjs"))],
                           env=env, check=True, timeout=30)
        upload = client.post("/api/v1/media/uploads/movies", content=TORRENT,
                             headers={"Content-Type": "application/octet-stream"}).raise_for_status().json()
        rows = client.get("/api/v1/media/transfers").raise_for_status().json()["items"]
        assert rows[0]["hash"] == upload["id"]
        post("transfers/control", dict(id=upload["id"], action="stop"))
        release = post("releases/search", MOVIE)["releases"][0]
        job = post("downloads", dict(releaseId=release["id"], targetId="movies"))
        post("control", dict(id=job["id"], action="stop"))
        assert client.get("/api/v1/media/downloads").json()["jobs"][0]["id"] == job["id"]
        print("API + Media + Monitor HTTP OK")


if __name__ == "__main__":
    run()
