#!/usr/bin/env python3
"""Restore repository-local skills from the committed lockfile."""

import argparse
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["restore"])
    parser.parse_args()
    config = json.loads((ROOT / "tools/toolchain.json").read_text())
    command = [
        "npx", "--yes", "skills@" + config["skills_cli_version"], "install",
        "--agent", *config["skill_agents"], "--frozen-lockfile", "--no-gitignore",
        "--no-config", "--no-telemetry",
    ]
    return subprocess.run(command, cwd=ROOT).returncode


if __name__ == "__main__":
    raise SystemExit(main())
