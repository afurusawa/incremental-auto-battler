# Compare controls and hero influence

Launch from the project root with `python scripts/godot.py --path game`. Choose a movement mode, set **Wind-up** to **0.15 s** with Reset, and start. Between trials, choose the mode, then press **R**. Check that the HUD shows the intended playing mode, Wave 0, full bases, and 0.15 s wind-up. Wind-up is the delay before the hero releases a shot.

## Four trials

1. **WASD idle.** Leave the hero at the starting point for three minutes or until the battle ends.
2. **WASD intervention.** Left-click an enemy to target it, then use WASD to keep attacking while moving. Use Q then left-click to Burst enemy groups, and E then left-click to Rally allied groups. Stay with allied troops and step out of the Bombardier's red circle before its projectile lands.
3. **Right-click idle.** Repeat the idle trial after changing modes and restarting.
4. **Right-click intervention.** Follow the same support priorities as in WASD. Right-click an enemy to pursue, right-click ground to move without attacking, and tap A then left-click ground to advance while engaging enemies. Use ordinary right-click movement to escape a Bombardier warning and try placing both abilities while a movement order is active.

At 30, 60, 90, 120, and 180 seconds, or when the battle ends, record surviving allies, the leading allied group's position (home half, center, enemy half, or at the enemy base), both base health values, and the result. Use the same wind-up across all four trials. If you repeat at 0.10 or 0.20 s, log those runs separately.

| Mode and trial | Wind-up | Time | Allies alive | Allied advance | Home / enemy HP | Result |
| --- | --- | --- | --- | --- | --- | --- |
| WASD idle | 0.15 s | | | | | |
| WASD intervention | 0.15 s | | | | | |
| Right-click idle | 0.15 s | | | | | |
| Right-click intervention | 0.15 s | | | | | |

## What to try and record

- Click just outside a visible body but within its ground footprint in a crowd. Try inspection and the mode's attack command. Did you get the unit you expected? Check the inspection panel and the attack target separately.
- Try Q, E, and, in right-click mode, A in succession. The newest command clears any previous preview or armed attack-move. A ready ability or armed attack-move then owns the next click. Escape cancels it. Right-click cancels the preview and issues a normal command in right-click mode.
- Dodge in both modes. Could you tell when damage would land from the projectile, the circle, or the countdown? Could you follow both teams' Marksman shots in the crowd?
- Did attacks release when you expected at 0.15 s? Which actions felt comfortable or confusing in each mode? If anything made the comparison unfair, record the specific refinement you would try before choosing a mode.

## Repeat the automated comparison

Run `python scripts/godot.py --headless --path game --script res://tests/compare_battle.gd`. It uses the playable scene's tuning and one scripted support policy per mode, with movement orders appropriate to each. The peak count includes both armies and the Bombardier. Negative allied front values indicate progress toward the enemy. This compares each intervention run with its own idle run. Differences between the scripts cannot establish a human control preference.
