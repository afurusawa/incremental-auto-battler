#!/usr/bin/env python3
"""Read-only local setup check; optional GitHub access check."""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys

from check_setup import validate
from godot import checked_engine

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--github", action="store_true", help="Also check repository access")
    args = parser.parse_args()
    failures = validate()
    if sys.version_info < (3, 10):
        failures.append("Python 3.10 or newer is required")
    for name in ("git", "gh", "node", "npx"):
        if not shutil.which(name):
            failures.append(f"Missing tool: {name}")
        else:
            print(f"FOUND: {name}")
    try:
        if shutil.which("node"):
            result = subprocess.run(["node", "--version"], capture_output=True, text=True, timeout=10)
            parts = result.stdout.strip().lstrip("v").split(".")
            if result.returncode or tuple(map(int, parts[:2])) < (22, 20):
                failures.append("Node.js 22.20 or newer is required for the skills installer")
        binary, version = checked_engine()
        print(f"FOUND: Godot {version} at {binary}")
        if args.github:
            repo = json.loads((ROOT / "tools/toolchain.json").read_text())["repository"]
            result = subprocess.run(
                ["gh", "api", "repos/" + repo, "--jq", ".full_name"],
                capture_output=True, text=True, timeout=30,
            )
            if result.returncode or result.stdout.strip() != repo:
                failures.append("GitHub repository access check failed: " + result.stderr.strip())
            else:
                print(f"FOUND: GitHub access to {repo}")
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        failures.append(str(error))
    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        return 1
    print("PASS: development toolchain and repository setup are available")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
