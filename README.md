# Incremental Auto Battler

A planned hero-controlled army battler: lead automatically spawning troops, turn the tide of a fight, and push toward the enemy base. The intended direction is stylized 3D, solo play, and two-player PvE co-op.

**Current milestone: workflow and tools setup.** There is no game project or playable scene yet. Battle-performance requirements will be discussed before a benchmark is designed.

## Start here

1. Clone this repository and open an agent session in its root directory.
2. Read [the working agreement](AGENTS.md) and [the workflow](docs/agents/workflow.md).
3. Install Git, GitHub CLI, Node.js 22.20 or newer, Python 3.10 or newer, and the standard GDScript edition of [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/).
4. Run the local setup check:

   ```sh
   python3 scripts/doctor.py
   ```

On this Mac, Godot is installed at `~/Applications/Godot.app`. Other machines can put `godot` on `PATH` or set `GODOT_BIN` to the engine executable. Check the engine with:

```sh
python3 scripts/godot.py --headless --version
```

The skills are included in Git. Codex reads `.agents/skills/`; Claude Code has relative links to the same files in `.claude/skills/`. `CLAUDE.md` links to `AGENTS.md`. Start a new session after installing skills so the harness can discover them.

## Available checks

```sh
# Check the tracked workflow, skill inventory, pinned sources, and agent links.
python3 scripts/check_setup.py

# Also check local tools, engine version, and access to this GitHub repository.
python3 scripts/doctor.py --github

# Restore skills from the pinned lockfile if needed.
python3 scripts/skills.py restore
```

See [skills and maintenance](docs/agents/skills.md), [verification](docs/agents/verification.md), and [the issue tracker](docs/agents/issue-tracker.md). GitHub Actions runs the setup check on pushes and pull requests; this checks repository setup, not gameplay.
