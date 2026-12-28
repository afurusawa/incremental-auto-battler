# Gameplay verification

The movement checkpoint is runnable. Use [verify-game](../../.agents/skills/verify-game/SKILL.md) for launch, readiness checks, real player input, rendered evidence, and cleanup. Its feature map covers movement modes and restart.

`python3 scripts/test_game.py` checks the shared movement rules, HUD layout, and startup without an import cache. `python3 scripts/check_setup.py` checks workflow and skill registration. `python3 scripts/doctor.py` checks local tools. Report these separately from rendered interaction, human playtesting, and performance measurements.

The project owns `.agents/skills/verify-game/`; Claude Code links to that source. Keep it separate from the pinned upstream skills. Use `maintain-verification-skill` when the controls or feature map change.

Preserve run artifacts under `.scratch/`. The Windows interaction helper uses `.scratch/verify-game/` and closes only the process it starts.
