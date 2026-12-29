# Targeting, inspection, and attack orders

The hero has the same 7.5 metre attack range, default 0.15-second wind-up, 1.2-second interval between attack starts, and 25 damage in both movement modes. A committed release flashes gold and sends a visible projectile. A gold ring marks the current attack target; a blue ring marks a unit inspected without targeting it.

## Sub-features

- `combat-no-autotarget`: stopping does not acquire an enemy in either mode.
- `combat-wasd-target`: left-clicking a visible enemy inspects and targets it at any distance; the hero attacks in range while moving and never chases.
- `combat-inspect`: left-clicking a visible unit shows its name, type, team, and current/max health. In right-click mode this does not issue an attack order.
- `combat-picking`: the unit body and its 0.9m circular ground footprint accept clicks for inspection and all target commands, even when the ring is hidden. Body hits take priority; overlapping bodies choose the frontmost hit, and overlapping footprints choose the nearest ground center. Invisible units do not intercept clicks.
- `combat-direct-order`: right-clicking an enemy makes the hero pursue it, stop in range, and attack. Death or a visibility break cancels the order.
- `combat-ground-move`: right-clicking ground moves to the point without attacking enemies along the route.
- `combat-attack-move`: A then left-clicking ground pauses the route to fight the nearest visible enemy in range and resumes after death or range loss.
- `combat-a-click-enemy`: A then left-clicking an enemy issues a direct attack order.
- `combat-cadence`: moving or changing orders cannot shorten the 1.2-second interval; WASD movement does not cancel wind-up.
- `combat-restart`: restart restores health and clears targets, inspection, pending shots, orders, and timing.
- `combat-windup-tuning`: the Wind-up field accepts 0.00–1.20 seconds in 0.01-second steps. Changes affect new attacks, preserve pending releases, and remain selected across restarts and mode changes during the session. Reset or reopening the game restores 0.15s.

## How to get to it (user POV)

Start an attempt in WASD or Right-click mode. Stop and wait: no enemy should be acquired. In WASD mode, left-click out-of-range Enemy C, inspect its details, and move toward it until the hero attacks while still moving. In Right-click mode, left-click Enemy B to inspect only, right-click Enemy C to pursue it, and right-click ground to move. Press A and click ground to attack-move; press A and click an enemy for a direct order. Escape cancels an armed A command. Restart should clear the current order and restore all enemy health.

## Driving it with Windows native input

Preconditions: the owned game window is foreground, has a 1152x720 client area, and shows READY. Run `python3 .agents/skills/verify-game/scripts/verify_game.py` for the complete recipe.

- Wait after restart in both modes. Health bars stay full and no target ring appears.
- WASD: click Enemy C at `(576, 252)`, move with W, and observe the target ring stay on C and its health decrease. Click empty ground at `(800, 320)` and check that the target remains.
- Right-click inspection: left-click Enemy B at `(656, 325)`. Its blue inspection ring appears and no gold attack-target ring appears.
- Direct pursuit: right-click Enemy C at `(576, 252)`. The hero moves toward it, stops at range, releases a shot, and damages it.
- Plain move: restart, right-click ground at `(410, 315)`, and observe the hero pass near Enemy A without changing its health.
- Attack-move: press A, then left-click ground at `(800, 205)`. The route engages the nearest enemy already in range. Press A and click Enemy B to give a direct order.
- Cancel: press A, then Escape. The armed command clears and the active target remains. Press A again, then right-click ground; the armed command clears and the hero follows the new movement order.
- Restart: press R. Health and hero position return to their initial values and old orders do not resume.
- Wind-up tuning: move in WASD, click the field at `(1000, 300)`, select all and enter `0.4`. Enter confirms the edit without restarting or steering. The `19-windup-*.png` frames show 0.40s in the field and header after R and after switching modes. Click `(990, 350)` to reset to 0.15s. Inspect field and header text in screenshots; shared-rule tests separately establish precise release timing.
- Enlarged picking: the `20-picking-*.png` frames click beside A at `(517, 359)` for WASD targeting, right-click-mode inspection, direct right-click, and A-click. Right-clicking beyond the footprint at `(523, 359)` remains a ground move. Headless `test_picking.gd` also drives the scene input with overlapping-unit fixtures to check body priority, frontmost body hits, nearest footprints, and visibility. Its optional `--capture` argument saves rendered viewport frames in `.scratch/picking-ui/`; these engine-injected inputs are distinct from native desktop verification.

## Gotchas

- Right-click enemy pursuit ends on death or a gameplay visibility break. Camera-edge/off-screen position by itself is not a visibility break; the current encounter has no fog, invisibility, or terrain visibility rules.
- Attack-move resumes its saved route after the active enemy dies or leaves range. Ordinary right-click movement never attacks passing enemies.
- Pixel checks measure hero movement, health bars, release flash, and target rings. Inspect the screenshots for readable unit details and control instructions.
