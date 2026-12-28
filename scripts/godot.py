#!/usr/bin/env python3
"""Find the pinned engine and forward arguments without starting a game implicitly."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def find_engine() -> str:
    explicit = os.environ.get("GODOT_BIN")
    if explicit:
        resolved = shutil.which(explicit)
        if resolved:
            return resolved
        raise RuntimeError("GODOT_BIN does not point to an executable Godot binary")

    for name in ("godot", "godot4"):
        resolved = shutil.which(name)
        if resolved:
            return resolved
    for directory in (Path.home() / "Applications", Path("/Applications")):
        candidate = directory / "Godot.app/Contents/MacOS/Godot"
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
    raise RuntimeError("Install Godot 4.8 stable or set GODOT_BIN to its executable")


def checked_engine() -> tuple[str, str]:
    binary = find_engine()
    expected = json.loads((ROOT / "tools/toolchain.json").read_text())["godot_version"]
    result = subprocess.run(
        [binary, "--headless", "--version"], capture_output=True, text=True, timeout=30
    )
    if result.returncode:
        raise RuntimeError("Godot version check failed: " + result.stderr.strip())
    version = result.stdout.strip()
    if version != expected and not version.startswith(expected + "."):
        raise RuntimeError(f"Expected Godot {expected}; found {version}")
    if ".mono." in version:
        raise RuntimeError("This setup uses the standard GDScript edition of Godot")
    return binary, version


def main() -> int:
    try:
        binary, version = checked_engine()
        if sys.argv[1:] == ["--headless", "--version"] or sys.argv[1:] == ["--version"]:
            print(version)
            return 0
        if len(sys.argv) == 1:
            print("Usage: python3 scripts/godot.py <Godot arguments>", file=sys.stderr)
            return 2
        os.execv(binary, [binary, *sys.argv[1:]])
    except (RuntimeError, OSError, subprocess.TimeoutExpired) as error:
        print(f"Godot: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
