# Skills and maintenance

## Sources and registration

`skills-lock.json` records installed skills, source paths, immutable commits, and content hashes. `tools/toolchain.json` pins the installer version and agent registrations. The tracked source is `.agents/skills/`; `.claude/skills/` links to it. `CLAUDE.md` links to `AGENTS.md`.

## Project-owned verification

`verify-game` is project-owned. Its source and feature map live in `.agents/skills/verify-game/`, with a relative link at `.claude/skills/verify-game`. `scripts/check_setup.py` registers it separately from the pinned upstream inventory. Keep it outside `skills-lock.json`; update it with the actual game controls and prove its recipes after changes.

## Restore

To restore missing skills or agent links from the lockfile:

```sh
python3 scripts/skills.py restore
python3 scripts/check_setup.py
```

Restore uses the pinned Skills CLI in project scope with a frozen lockfile.

## Update deliberately

Inspect the upstream changes for the selected skills, then install from a reviewed full commit using the pinned CLI. Use `--agent codex claude-code --project --yes --no-config --no-telemetry --no-gitignore`. Review the installed files and lockfile together, preserve licenses in `docs/skills/licenses/`, and run the setup check.

Restart agent sessions after installation or updates so the harness discovers the changes.
