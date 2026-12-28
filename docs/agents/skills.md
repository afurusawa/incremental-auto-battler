# Skills and maintenance

## Where skills live

`.agents/skills/` contains the project-scoped skills. `.claude/skills/` contains relative links to those same directories. `CLAUDE.md` links to the root working agreement. There are no project-specific global skill installations.

`skills-lock.json` is the authority for installed names, source repositories, source paths, immutable commits, and content hashes. `tools/toolchain.json` pins the installer and engine versions. Keep upstream skill files unchanged; put project-specific behavior in `AGENTS.md` or `docs/agents/`.

## Routing

- **Matt Pocock:** grilling, wayfinding, specifications, tickets, implementation, TDD, domain modeling, diagnosis, review, handoff, and writing for agents.
- **GameDev Skills:** select Godot scripting, scenes, resources, 3D, animation, physics, UI, export, headless testing, or multiplayer for the current task. Discipline skills cover input, AI, game feel, UI, prototyping, and measured performance work.
- **pstack:** `create-verification-skill`, `maintain-verification-skill`, and `principle-prove-it-works`. Read `verification.md` before generating a game-specific skill. Matt remains the planning workflow; installing these helpers does not enable another orchestration mode.
- **Andrew's skills:** `optimize-tests` for test/CI efficiency work, `retro-explain` for explaining changes, and `to-product-owner` for product-facing communication.

Load skill bodies when the task calls for them. A task does not need every installed skill.

## Project-owned verification

`verify-game` is project-owned. Its source and feature map live in `.agents/skills/verify-game/`, with a relative link at `.claude/skills/verify-game`. `scripts/check_setup.py` registers it separately from the pinned upstream inventory. Keep it outside `skills-lock.json`; update it with the actual game controls and prove its recipes after changes.

## Restore

The installed files are tracked, so a normal clone already includes them. To restore missing files or agent links from the lockfile:

```sh
python3 scripts/skills.py restore
python3 scripts/check_setup.py
```

The restore uses the pinned Skills CLI, project scope, Codex and Claude Code, and frozen-lockfile mode. It does not upgrade sources or skip security checks.

## Update deliberately

Choose the source and skill set to update. Inspect the upstream change, install from a selected immutable source commit using the pinned CLI, then review the installed files and `skills-lock.json` together. Run the setup check before committing. Preserve upstream license notices in `docs/skills/licenses/`.

For example, replacing `COMMIT` with a reviewed full commit ID:

```sh
npx --yes skills@1.12.2 add \
  https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/COMMIT \
  --skill godot-gdscript-headless-testing \
  --agent codex claude-code --project --yes \
  --no-config --no-telemetry --no-gitignore
```

Restart agent sessions after installation or updates. Discovery depends on the harness; the checked-in files do not change an already-loaded session's skill catalog.
