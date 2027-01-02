# Repeatable restart

Restore the hero to the gold starting ring and rebuild the entire lane while applying the chosen mode. Remove troops, base damage, hero defeat/respawn, outcome, clock, wave timing, orders, inspection, and pending attacks. Preserve the session's wind-up value.

## Sub-features

- `restart-button`: the Restart button restores the start.
- `restart-key`: R and Enter start fresh attempts.
- `restart-clear`: an old clicked destination never resumes after restart.
- `restart-mode`: the chosen mode applies to the new attempt and remains usable.
- `restart-combat`: health returns to full, old selection clears, and no old shot survives.

## How to get to it (user POV)

Start an attempt and move away from the ring. Optionally choose the next attempt's mode. Click Restart, press R, or press Enter. All three return to the same start.

## Driving it with Windows native input

Preconditions: use the foreground owned 1152x720 window from the movement recipe. Run `python3 .agents/skills/verify-game/scripts/verify_game.py`; it includes these steps.

- Button reset: after WASD movement, choose Right-click and click Restart at 1040,622. `08-button-restart.png` shows the hero back at the gold ring, with Right-click active.
- Pending order: right-click the ground at 850,260. `10-ground-click.png` shows the hero moving toward the visible destination.
- Keyboard reset: press R before arrival. `11-key-restart.png` shows the starting position.
- Stale-order rejection: wait 4.3 seconds for the first wave to pass the ring. `12-no-stale-order.png` must match the starting hero position and show no pending destination.
- Mode retention: right-click ground at 390,300. `13-arrive.png` proves the chosen Right-click mode still works; `14-stopped.png` proves arrival stops movement.
- Enter reset: press 1 and Enter. `15-key-select-wasd.png` shows the starting position with WASD active. Hold D to prove the new mode works.
- Combat reset: follow [the combat recipe](combat.md). Its `18-combat-*-restart.png` frames show full 2200-health bases, the full 150-health hero at home, Wave 0, no troops, and no attack target. Shared-rule checks establish clearing pending attacks and timing. Wind-up remains selected.
- Result and respawn reset: controlled scene fixtures cover restart after victory and defeat, plus hero defeat and respawn without restarting the battle. Shared-rule scenarios cover restart during a pending respawn.

## Gotchas

- Restart clears a stored destination and steering. A movement key deliberately held after restart is fresh input and can move the hero again.
- Reset before reaching the clicked location. Restart after arrival does not prove that pending orders were cleared.
- Compare the delayed screenshot with the initial READY hero position, not just with the frame immediately after restart.
