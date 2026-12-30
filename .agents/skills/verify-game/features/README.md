# Gameplay verification map

The current playable checkpoint has three user-facing features:

- [Movement and mode selection](movement.md).
- [Repeatable restart](restart.md).
- [Lane battle, inspection, and hero attack orders](combat.md).

Launch from the repository root with `python3 scripts/godot.py --path game`. The baseline shows READY with WASD selected, a cyan hero on the gold starting ring, and visible Start and mode buttons.

The Windows harness is `python3 .agents/skills/verify-game/scripts/verify_game.py`. It owns one 1152x720 game window, uses real OS input, and runs all three recipes. Keep its window foreground and leave the mouse and keyboard alone during the run. Coordinates below are client coordinates at that size. Each action and its observed pixels are recorded beside its PNG in `.scratch/verify-game/<run>/actions.json`.

Inspect the evidence after cleanup. Match each mapped entry point to its action record and screenshot. Report skipped paths as unverified. Human movement preference and performance remain separate from this map's automated checks.

Run `python3 .agents/skills/verify-game/scripts/verify_game.py --scene-fixtures` separately for rendered victory, defeat, respawn, and restart fixtures. These use engine-injected inputs and controlled battle states; report them separately from native desktop input.
