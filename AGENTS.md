# Working agreement

## Current scope

- The current milestone is the first playable solo battle. Deliver one requested checkpoint at a time.
- Read `docs/agents/workflow.md` before planning a milestone or working an implementation ticket.
- Before Godot work, read `tools/toolchain.json` and `docs/agents/verification.md`.
- Movement, restart, or HUD verification: `.agents/skills/verify-game/SKILL.md`.
- Before performance work, resolve the open measurement decisions in `docs/agents/workflow.md` with the user. The crowd target is a design goal, not a measured capability.

## Work and ownership

- Keep accepted decisions across sessions. Use grilling for unresolved decisions and investigate facts from the repository before asking the user.
- Deliver one complete, verifiable slice at a time. Separate exploratory prototypes from accepted implementation.
- The coordinator owns planning, architecture, ambiguous product decisions, integration, and final review. Delegated tasks need a bounded scope, relevant rules, concrete acceptance checks, and an owner for integration.
- Use the active harness's delegation tools and available models. Follow explicit user model and delegation preferences.
- Keep simulation rules separate from presentation and networking when game code begins, so the same rules can be exercised by automated scenarios.
- Explain game-development terms in plain language when reporting decisions to the user.

## Skills

- Use Matt's skills for planning and delivery; select Godot skills for the current technical task. See `docs/agents/skills.md` for routing and source maintenance.
- Skill installation makes instructions available; it does not authorize executing every installed workflow.
- Vendored skills are upstream material. Put repository-specific instructions here or in `docs/agents/`; update vendored content through its pinned source and lockfile.
- Apply `writing-for-agents` when changing agent-facing instructions. Preserve one source of truth and use explicit context pointers.

## Verification and handoff

- Run `python3 scripts/check_setup.py` after workflow or skill changes. Run `python3 scripts/doctor.py` after changing local tooling.
- Read `docs/agents/verification.md` before generating or maintaining a gameplay verification skill.
- Show evidence from the actual artifact. Distinguish setup checks, automated game checks, rendered verification, human playtesting, and performance measurements.
- Report what changed, the checks actually observed, material limits, and the next step. Describe unobserved CI results as pending.
- Keep run artifacts under `.scratch/`; preserve evidence when cleaning up owned processes.

## Agent skills configuration

- Issue tracker: GitHub Issues on `afurusawa/incremental-auto-battler`. Read `docs/agents/issue-tracker.md` before tracker operations.
- Triage: use the canonical roles mapped in `docs/agents/triage-labels.md`.
- Domain documents: single-context layout, described in `docs/agents/domain.md`; create domain documents when decisions require them.
