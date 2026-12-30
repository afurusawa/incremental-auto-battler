# Movement and mode selection

Move the cyan hero over open ground with either WASD or a right-click destination. Choose controls before an attempt so both styles begin at the gold ring with the same speed.

## Sub-features

- `move-ready`: the hero waits for Start.
- `move-wasd`: W, A, S, and D steer; release stops movement.
- `move-click`: a right-click on the ground gives a destination; arrival stops movement.
- `move-mode`: button selection or 1 and 2 chooses the mode for the next attempt.
- `move-isolation`: keyboard steering affects WASD, and ground orders affect Right-click.

## How to get to it (user POV)

Launch the game. Click WASD or Right-click, or press 1 or 2. Click Start or press Enter. To change modes during play, select the mode and restart. The panel distinguishes the active mode from the next restart's selection.

## Driving it with Windows native input

Preconditions: the owned game window is foreground, has a 1152x720 client area, and shows READY. Run `python3 .agents/skills/verify-game/scripts/verify_game.py` for the complete recipe.

- Before start: hold D. `02-before-start.png` must match the starting hero position.
- Keyboard start: press Enter. `03-start.png` shows Playing: WASD.
- Steering: first move right beside the troop route (`03-open-ground.png`), then hold D, W, A, and S for 0.45 seconds each. The `04-wasd-*.png` captures show movement right, up, left, and down respectively.
- Release: wait with no keys held. `05-release.png` matches the preceding hero position.
- Inactive pointer input: right-click ground at 850,260 in WASD mode. `06-wasd-ignore-click.png` shows no displacement.
- Button mode selection: click Right-click at 260,622, then Restart at 1040,622. `07-select-click.png` shows the pending selection and `08-button-restart.png` shows the active Right-click mode.
- Inactive keyboard input: hold D. `09-ignore-key.png` shows the hero at the start.
- Pointer movement: right-click at 850,260. `10-ground-click.png` shows movement toward that location and a destination ring.
- Arrival: after the restart recipe, right-click at 390,300 and wait. `13-arrive.png` and `14-stopped.png` show the hero at rest near that point.
- Keyboard mode selection: press 1, Enter, then D. `15-key-select-wasd.png` and `16-wasd-again.png` show a fresh WASD attempt with working steering.
- Alternate selection entries: click WASD at 100,622, then press 2 and R. A ground click moves the hero in `17-key-select-click.png`.

## Gotchas

- Mode selection applies on Start or Restart. Selecting a button during play leaves the current attempt's controls active until restart.
- Ground outside the visible board accepts no destination. Movement stays within its edge so the fixed camera keeps the hero visible.
- The gold ring marks the starting location. The cyan capsule is the hero; the smaller gold ring marks a pending destination.
- Pixel measurements prove movement and stopping. Inspect mode text in screenshots separately.
- Wind-up text editing suppresses steering and keyboard shortcuts. Hero defeat and a finished battle also stop movement.
