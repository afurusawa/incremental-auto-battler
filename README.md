# Incremental Auto Battler

A planned hero-controlled army battler: lead automatically spawning troops, turn the tide of a fight, and push toward the enemy base. The intended direction is stylized 3D, solo play, and two-player PvE co-op.

**Current milestone: first playable solo battle.** The third checkpoint delivers a complete solo lane: troop waves, automatic melee fighting, two destructible bases, hero respawn, and full battle restart. Both hero control modes and live attack tuning remain available. Battle-performance requirements will be discussed before a benchmark is designed.

## Play the lane battle

```sh
python3 scripts/godot.py --path game
```

Choose WASD or Right-click with the on-screen buttons, or press 1 or 2. Click Start or press Enter. In WASD mode, hold WASD to steer and left-click an enemy to inspect and target it. The hero automatically attacks that target in range, including while moving. In Right-click mode, right-click ground to move, right-click an enemy to pursue and attack, or press A then left-click ground to attack-move. Left-click any visible unit to inspect it. Choose a mode and click Restart, press R, or press Enter to begin a fresh attempt. The chosen mode applies on restart. Both modes use the same start and speed, and restart clears old orders.

The fixed camera shows the cyan hero, blue allies, red enemies, and both bases. Three troops spawn per side after two seconds and repeat every ten seconds. Troops advance and fight automatically; the hero can pass through them. Destroy the enemy base to win, or lose your home base for defeat. Hero defeat causes a four-second respawn while the army and battle clock continue. The inspector shows name, type, team, health, and defined combat stats. A gold ring marks the current attack target; a blue ring marks an inspected unit. Attacks default to a 0.15-second wind-up, a visible release flash and projectile, a 1.2-second interval between attack starts, and 25 damage. Movement and changing orders cannot shorten the interval. Restart removes troops and restores bases, hero health, wave timing, battle time, shots, inspection, orders, and movement.

Adjust **Wind-up** in the panel below unit details to compare timings from 0.00 to 1.20 seconds, in 0.01-second steps. Type a value and press Enter, or use its arrows. Changes apply when the next attack starts; an attack already preparing keeps its scheduled release. The value is shared by both modes and survives restarts during this session. **Reset to 0.15s** restores the default; reopening the game also starts at 0.15s. The 1.2-second attack interval stays fixed.

Click a unit's body or anywhere inside its blue ring's 0.9-metre ground footprint, even while the ring is hidden. The same area applies to inspection, right-click attacks, and A-click attacks. A body hit takes priority over nearby footprints. Overlapping bodies pick the one closest to the camera; overlapping footprints pick the nearest unit center on the ground.

Run headless battle-rule scenarios, restart, and HUD checks with `python3 scripts/test_game.py`. Run the native Windows interaction proof with `python3 .agents/skills/verify-game/scripts/verify_game.py` on an unlocked desktop. Leave its window foreground for about two minutes. It closes its own process and preserves screenshots, action records, and logs under `.scratch/verify-game/`.

Wave sizes, intervals, troop stats, base/hero health, and respawn delay are editable in the scene root's **Lane Tuning** resource in Godot. Its defaults are defined in [lane_tuning.gd](game/battle/lane_tuning.gd). These are provisional balance values for the small solo experiment.

Use `python3 .agents/skills/verify-game/scripts/verify_game.py --scene-fixtures` separately for rendered victory, defeat, respawn, and restart fixtures. These use controlled starting states and engine-injected input. Natural battle duration, balance, and control comfort still need human playtesting.

See [the gameplay verification skill](.agents/skills/verify-game/SKILL.md) for feature recipes and evidence requirements. Setup checks, automated scenarios, rendered interaction, human playtesting, and performance measurements establish different things.

## Start here

1. Clone this repository and open an agent session in its root directory.
2. Read [the working agreement](AGENTS.md) and [the workflow](docs/agents/workflow.md).
3. Install Git, GitHub CLI, Node.js 22.20 or newer, Python 3.10 or newer, and the standard GDScript edition of [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/).
4. Run the local setup check:

   ```sh
   python3 scripts/doctor.py
   ```

Put `godot` on `PATH` or set `GODOT_BIN` to the engine executable. Check the engine with:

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

See [skills and maintenance](docs/agents/skills.md), [workflow and verification](docs/agents/workflow.md), and [the issue tracker](docs/agents/issue-tracker.md). GitHub Actions runs repository setup checks and the pinned Godot game checks on pushes and pull requests. `scripts/check_setup.py` checks repository setup; `scripts/test_game.py` runs the automated game and scene checks. Neither measures performance or replaces human playtesting.

See the [development journal](docs/devlog/index.md) for dated decisions, lessons, and screenshots from the build.
