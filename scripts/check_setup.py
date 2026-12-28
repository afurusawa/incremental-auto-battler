#!/usr/bin/env python3
"""Validate workflow setup without installing tools or executing vendored skills."""

import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
PROJECT_SKILLS = {"verify-game"}


def validate(root: Path = ROOT) -> list[str]:
    failures: list[str] = []
    required = (
        "AGENTS.md", "README.md", "docs/agents/workflow.md",
        "docs/agents/skills.md", "docs/agents/verification.md",
        "docs/agents/issue-tracker.md", "docs/agents/domain.md",
        "docs/agents/triage-labels.md", "tools/toolchain.json", "skills-lock.json",
    )
    for name in required:
        if not (root / name).is_file():
            failures.append(f"Missing {name}")
    if failures:
        return failures

    try:
        config = json.loads((root / "tools/toolchain.json").read_text(encoding="utf-8"))
        lock = json.loads((root / "skills-lock.json").read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        return [f"Cannot read setup configuration: {error}"]
    if lock.get("version") != 2:
        failures.append("Expected Skills CLI lockfile version 2")
    if not re.fullmatch(r"\d+\.\d+\.\d+", config.get("skills_cli_version", "")):
        failures.append("Skills CLI version must be pinned")
    if config.get("skill_agents") != ["codex", "claude-code"]:
        failures.append("Expected Codex and Claude Code agent registration")

    skills = lock.get("skills", {})
    if not isinstance(skills, dict) or not skills:
        return failures + ["No skills are recorded in the lockfile"]
    skills_root = root / ".agents/skills"
    if not skills_root.is_dir():
        return failures + ["Missing .agents/skills directory"]
    actual = {p.name for p in skills_root.iterdir() if p.is_dir()}
    expected = set(skills) | PROJECT_SKILLS
    if actual != expected:
        failures.append(f"Skill inventory differs from registered skills: {sorted(actual ^ expected)}")
    if PROJECT_SKILLS & set(skills):
        failures.append("Project-owned skills must stay outside the upstream lockfile")

    for name in sorted(expected):
        entry = skills.get(name)
        if name not in PROJECT_SKILLS and not isinstance(entry, dict):
            failures.append(f"Invalid lock entry for {name}")
            continue
        if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", name):
            failures.append(f"Invalid skill name {name}")
            continue
        folder = root / ".agents/skills" / name
        source = folder / "SKILL.md"
        if not source.is_file():
            failures.append(f"Missing {source.relative_to(root)}")
            continue
        text = source.read_text(encoding="utf-8")
        frontmatter = text.split("---", 2)
        if len(frontmatter) != 3 or frontmatter[0].strip():
            failures.append(f"Missing frontmatter for {name}")
        elif not re.search(rf"^name:\s*['\"]?{re.escape(name)}['\"]?\s*$", frontmatter[1], re.M):
            failures.append(f"Frontmatter name differs for {name}")
        if name not in PROJECT_SKILLS:
            commit = entry.get("commit", "")
            if entry.get("sourceType") != "github" or not re.fullmatch(r"[0-9a-f]{40}", commit):
                failures.append(f"Source commit is not pinned for {name}")
            if entry.get("ref") != commit:
                failures.append(f"Source ref differs from pinned commit for {name}")
            if not re.fullmatch(r"[0-9a-f]{64}", entry.get("computedHash", "")):
                failures.append(f"Missing installer content hash for {name}")
        link = root / ".claude/skills" / name
        if not link.is_symlink() or link.resolve() != folder.resolve():
            failures.append(f"Claude Code link is missing or incorrect for {name}")

    claude = root / "CLAUDE.md"
    if not claude.is_symlink() or claude.resolve() != (root / "AGENTS.md").resolve():
        failures.append("CLAUDE.md must link to AGENTS.md")
    for companion in (
        ".agents/skills/writing-for-agents/SKILL-MECHANICS.md",
        ".agents/skills/create-verification-skill/references/feature-map-example/README.md",
        ".agents/skills/verify-game/scripts/verify_game.py",
        ".agents/skills/verify-game/features/README.md",
        ".agents/skills/verify-game/features/movement.md",
        ".agents/skills/verify-game/features/restart.md",
    ):
        if not (root / companion).is_file():
            failures.append(f"Missing companion file {companion}")
    for repo in {entry.get("source", "") for entry in skills.values() if isinstance(entry, dict)}:
        license_path = root / "docs/skills/licenses" / (repo.replace("/", "--") + ".txt")
        if not license_path.is_file():
            failures.append(f"Missing upstream license for {repo}")
    return failures


def main() -> int:
    try:
        failures = validate()
    except (OSError, ValueError, TypeError) as error:
        failures = [f"Setup validation failed: {error}"]
    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        return 1
    lock = json.loads((ROOT / "skills-lock.json").read_text(encoding="utf-8"))
    print(f"PASS: workflow configuration, {len(lock['skills'])} pinned skills, "
          f"and {len(PROJECT_SKILLS)} project-owned skill with agent links")
    print("Scope: repository setup only; this check does not run gameplay or measure performance")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
