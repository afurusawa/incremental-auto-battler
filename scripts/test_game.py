#!/usr/bin/env python3
"""Import, compile, and run the shared battle scenarios with bounded engine runs."""

import argparse
from datetime import datetime, timezone
from pathlib import Path
import re
import shutil
import subprocess

from godot import checked_engine

ROOT = Path(__file__).resolve().parents[1]
ERROR = re.compile(r"^\s*(SCRIPT ERROR:|ERROR:|Parse Error:)", re.M)


def run(binary: str, arguments: list[str], log: Path, project: Path = ROOT / "game") -> subprocess.CompletedProcess:
    # Write while the process runs so a timeout still leaves its diagnostics on disk.
    with log.open("w", encoding="utf-8") as output:
        result = subprocess.run(
            [binary, "--headless", "--path", str(project), *arguments],
            stdout=output, stderr=subprocess.STDOUT, timeout=90,
        )
    text = log.read_text(encoding="utf-8")
    print(text, end="")
    return subprocess.CompletedProcess(result.args, result.returncode, stdout=text, stderr="")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prove-failure", action="store_true")
    args = parser.parse_args()
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    evidence = ROOT / ".scratch/game-tests" / stamp
    evidence.mkdir(parents=True)
    print(f"Evidence: {evidence}", flush=True)
    try:
        binary, _ = checked_engine()
        fresh = evidence / "fresh-game"
        shutil.copytree(ROOT / "game", fresh, ignore=shutil.ignore_patterns(".godot"))
        launched = run(binary, ["--quit-after", "30"], evidence / "fresh-launch.log", project=fresh)
        if (launched.returncode or ERROR.search(launched.stdout + launched.stderr)
                or "Combat ready:" not in launched.stdout):
            return 1
        imported = run(binary, ["--import"], evidence / "import.log")
        if imported.returncode or ERROR.search(imported.stdout + imported.stderr):
            return 1
        command = ["--script", "res://tests/test_battle.gd"]
        if args.prove_failure:
            command += ["--", "--prove-failure"]
        tested = run(binary, command, evidence / "scenarios.log")
        output = tested.stdout + tested.stderr
        if tested.returncode or ERROR.search(output):
            return 1
        if not re.search(r"^Results: [1-9][0-9]* passed, 0 failed$", output, re.M):
            return 1
        lane = run(binary, ["--script", "res://tests/test_lane.gd"], evidence / "lane.log")
        if (lane.returncode or ERROR.search(lane.stdout)
                or not re.search(r"^Lane: [1-9][0-9]* passed, 0 failed$", lane.stdout, re.M)):
            return 1
        picking = run(binary, ["--script", "res://tests/test_picking.gd"], evidence / "picking.log")
        if (picking.returncode or ERROR.search(picking.stdout)
                or not re.search(r"^Picking: [1-9][0-9]* passed, 0 failed$", picking.stdout, re.M)):
            return 1
        lane_scene = run(binary, ["--script", "res://tests/test_lane_scene.gd"], evidence / "lane-scene.log")
        if (lane_scene.returncode or ERROR.search(lane_scene.stdout)
                or not re.search(r"^Lane scene: [1-9][0-9]* passed, 0 failed$", lane_scene.stdout, re.M)):
            return 1
        layout = run(binary, ["--script", "res://tests/test_layout.gd"], evidence / "layout.log")
        if layout.returncode or ERROR.search(layout.stdout + layout.stderr):
            return 1
        if "Layout: 0 failed" not in layout.stdout:
            return 1
        smoke = run(binary, ["--quit-after", "120"], evidence / "scene.log")
        return 1 if (smoke.returncode or ERROR.search(smoke.stdout + smoke.stderr)
                     or "Combat ready:" not in smoke.stdout) else 0
    except (OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        (evidence / "failure.log").write_text(str(error), encoding="utf-8")
        print(f"FAIL: {error}")
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
