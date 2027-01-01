"""Run the same checks locally and in CI from the API Python environment."""
from pathlib import Path
import argparse
import json
import os
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
os.environ["PYTHON"] = sys.executable
NPM = shutil.which("npm.cmd" if os.name == "nt" else "npm")
PACKAGES = ["infrastructure/ci", "services/devices", "clients/frontend", "clients/desktop"]


def run(*cmd, cwd="."):
    print(">", cwd, *cmd, flush=True)
    subprocess.run(cmd, check=True, cwd=ROOT / cwd)


def versions():
    version = (ROOT / "VERSION").read_text().strip()
    if not re.fullmatch(r"(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}", version):
        raise SystemExit("Expected stable MAJOR.MINOR.PATCH")
    for folder in PACKAGES:
        pkg = json.loads((ROOT / folder / "package.json").read_text(encoding="utf8"))
        lock = json.loads((ROOT / folder / "package-lock.json").read_text(encoding="utf8"))
        if pkg.get("version") != lock["packages"][""].get("version"):
            raise SystemExit("Lockfile version mismatch: " + folder)
        if folder.startswith("clients/") and pkg["version"] != version:
            raise SystemExit("Client version mismatch: " + folder)
    tag = os.getenv("GITHUB_REF", "")
    if tag.startswith("refs/tags/v") and tag != "refs/tags/v" + version:
        raise SystemExit("Release tag mismatch")
    print("Home Control", version, flush=True)


def checks():
    parser = argparse.ArgumentParser()
    parser.add_argument("--install", action="store_true", help="Clean npm ci in each package")
    parser.add_argument("--quick", action="store_true", help="Skip Chrome, Electron and integration tests")
    args = parser.parse_args()
    versions()
    if not NPM:
        raise SystemExit("npm required")
    if args.install:
        for folder in PACKAGES:
            run(NPM, "ci", "--no-audit", "--no-fund", cwd=folder)
    run("node", "infrastructure/ci/client.mjs", "--check")
    for name in ("api", "monitor", "media"):
        run(sys.executable, "-B", "-m", "unittest", cwd="services/" + name)
    run("node", "--test", "catalog/*.test.mjs", "jellyfin/*.test.mjs", cwd="services/media")
    for folder in PACKAGES[1:]:
        run(NPM, "test", cwd=folder)
    if not args.quick:
        run(NPM, "run", "test:web", cwd="clients/frontend")
        run(NPM, "run", "test:http", cwd="clients/frontend")
        run(sys.executable, "-B", "infrastructure/jetson-api/test_stack.py", "--web", "--desktop")
        run(NPM, "run", "test:electron", cwd="clients/desktop")
        run("node", "node_modules/electron/cli.js", "tests/profiles-ui.cjs", cwd="clients/desktop")
        run("node", "node_modules/electron/cli.js", "tests/identity-ui.cjs", cwd="clients/desktop")
        run("node", "node_modules/electron/cli.js", "tests/reset-ui.cjs", cwd="clients/desktop")
    print("Checks passed", flush=True)


if __name__ == "__main__":
    checks()
