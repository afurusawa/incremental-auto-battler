---
name: verify-game
description: Verify Godot lane battles, hero movement and respawn, attack orders, inspection, and restart through native input and controlled rendered scene fixtures.
---

# Verify the playable encounter

Use this project-owned skill after changes to movement, mode selection, combat, restart, or the HUD. Read [the feature map](features/README.md) before choosing proof paths. Run commands from the repository root.

## Launch

For an interactive attempt, run `python3 scripts/godot.py --path game`. READY, the cyan hero, the gold starting ring, and the controls panel mark a usable scene. Close that window when finished.

For repeatable Windows verification, run:

```sh
python3 .agents/skills/verify-game/scripts/verify_game.py
```

The helper launches the pinned standard engine with a 1152x720 client area and completes movement, restart, lane combat, respawn, and tuning journeys. It needs an unlocked Windows desktop. Let it keep focus for about two minutes. It uses native Windows input and screen capture without Python packages. It activates its owned window and waits for the rendered hero; it stops if the game later loses focus.

The helper prints its evidence directory before launching. It closes its own process after success or failure. Each attempt gets a new directory under `.scratch/verify-game/`. An exclusive `active.lock` prevents two helpers from driving the desktop together. Close other game instances before starting. A manual instance is never an automation target.

## Doctor

Run the read-only prerequisite check:

```sh
python3 .agents/skills/verify-game/scripts/verify_game.py --doctor
```

It requires Windows and the pinned standard engine. During a journey, the helper additionally checks the live subprocess PID, window ownership, foreground focus, and client size before every action or screenshot. A visible READY screenshot proves launch readiness. An engine version alone does not prove the scene works.

If a previous run left `active.lock`, inspect its helper PID and the recorded game PID first. Stop only a process that the run created. Remove the stale lock only after confirming that run has stopped.

## Drive

The [movement recipe](features/movement.md) covers all four WASD directions, release, ground clicks, and both mode-selection entry points. The [restart recipe](features/restart.md) covers the button, R, Enter, preserved mode, and a pending destination that must not resume.

The [combat recipe](features/combat.md) covers targeting, inspection, hero control modes, wave spawning, troop fighting, base health, respawn, results, and live wind-up tuning. Follow its separate controlled-fixture command for rendered victory and defeat; those inputs are engine-injected and the battle states are explicitly controlled.

The helper sends OS keyboard and mouse events to its own window. It observes the cyan hero's screen position in captured pixels. It never sets battle state or calls game methods. Coordinates in the map refer to the verified 1152x720 client area. If the layout changes, inspect fresh screenshots and update coordinates before trusting a run.

On other operating systems, launch the scene and follow the same mapped actions using an available native desktop harness. Preserve screenshots and an action transcript. Report Windows helper coverage separately from any unverified platform.

## Evidence

A passing native run needs exit code 0, `passed: true` in `result.json`, a clean `engine.log`, and screenshots that match `actions.json`. Inspect screenshots for readability, modes, instructions, health, target rings, release cues, and restored position. Pixel assertions measure displacement, stopping, troop colors, target markers, and hero disappearance/return. Inspect health and HUD text separately; shared rules assert exact damage and timing. Pixels do not establish control comfort or exact cadence.

Keep the full run directory, including failed attempts. Prove the action and its resulting state. The game currently writes no save data and has no network integration. Read-only screenshots provide the observed state; shared-rule tests provide separate automated logic coverage:

```sh
python3 scripts/test_game.py
```

Report setup checking, headless scenarios, rendered interaction, human playtesting, and performance measurements separately. Automated input does not establish which movement style feels better.

## Cleanup

The helper releases held input and terminates only its own `Popen` process in `finally`, then waits for exit and removes its lock. `result.json` records `process_stopped` and the remaining screenshot count. Confirm both after the run. If forcibly interrupted, use the run's PID records to check ownership before stopping a leftover process. Preserve PNGs, JSON, and logs after cleanup.

## Helpers

`scripts/verify_game.py` is the executable Python CLI invoked above. `--doctor` does not launch a scene. The default invocation launches, checks, drives, captures, and cleans up in one bounded journey.

`--scene-fixtures` runs the controlled scene runner with rendering, saving a separate log/result under `.scratch/verify-game/` and PNGs under `.scratch/lane-scene/`. Run it separately from the native journey. It is bounded to 45 seconds and uses engine-injected inputs and controlled starting states.

Use `/maintain-verification-skill` when entry points or expected behavior change. Update the feature map and prove the revised recipe against the actual scene.
