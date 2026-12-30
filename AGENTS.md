# Working agreement

The current milestone is the first playable solo battle. Deliver one requested checkpoint at a time.

Use Matt's skills for planning and delivery, and Godot skills for the technical task. Explain game-development terms in plain language.

## Read when needed

- Project setup, planning, implementation, gameplay verification, or performance work: `docs/agents/workflow.md`.
- Implementation completion, code review, or shipping: `docs/agents/review.md`.
- Movement, restart, or HUD verification: `.agents/skills/verify-game/SKILL.md`.
- Godot work: `tools/toolchain.json` for the pinned engine version.
- Tracker operations: `docs/agents/issue-tracker.md`; triage also uses `docs/agents/triage-labels.md`.
- Domain terminology or architectural decisions: `docs/agents/domain.md`.
- Installing or updating skills: `docs/agents/skills.md`. Keep vendored skills unchanged; put repository-specific rules here or in `docs/agents/`.
- Editing agent instructions: use `writing-for-agents`.

## Checks

- After workflow or skill changes: `python3 scripts/check_setup.py`.
- After local tooling changes: `python3 scripts/doctor.py`.
- Keep run artifacts under `.scratch/`; preserve evidence when cleaning up owned processes.
