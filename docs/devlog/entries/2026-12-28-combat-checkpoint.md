# When is it safe to move after a shot?

> Recorded from the request to implement issue #3, the approved first-playable specification, and automated and rendered verification on 2026-12-28. Intent beyond the explicit request is labelled as inference.

## The question

Can the hero attack, then move between shots, in a way the player can read and repeat? That matters because the army will eventually fight on its own. Moving the hero should give the player something useful to do during that fight.

You asked to implement [Shoot enemies and stutter step](https://github.com/afurusawa/incremental-auto-battler/issues/3). The approved [first-playable specification](https://github.com/afurusawa/incremental-auto-battler/issues/1) already chose the important behavior: stop to begin a basic attack, cancel it by moving before release, and permit movement after release without accelerating the next attack. **Stutter stepping** means alternating those attacks and movement.

My inference is that the shared timing is meant to make the WASD and right-click comparison useful: each style should face the same combat decisions. You have not selected a permanent control scheme or judged this checkpoint's feel.

## Making commitment visible

The hero now fights three stationary red enemies on the existing open ground. Stopping selects the nearest living enemy within 7.5 metres. Left-click can choose another in-range enemy; a gold ring marks the retained target. An enemy dying or leaving range invalidates that selection. The hero never walks after a target automatically.

The prototype uses a 0.4-second **wind-up**, the preparation before the shot releases. A gold flash and SHOT RELEASED text mark commitment, followed by a travelling projectile. Impact deals 25 damage, reduces the labelled health bar, and briefly flashes the enemy white. These numbers are tunable prototype values within the approved scope.

![A gold flash and release text mark a committed shot against selected enemy B in WASD mode.](../images/2026-12-28-shot-release.png)

Moving before release cancels the shot, but its 1.2-second attack interval still runs from the original attack start. This keeps repeated cancellation from producing extra shots. Moving after release leaves that projectile committed to its original enemy, even if the player selects a different target.

![After the WASD step, the hero has moved right and B has taken 25 damage; nearer enemy A remains unharmed.](../images/2026-12-28-wasd-stutter-step.png)

![The equivalent right-click step also leaves B at 75/100 while the hero repositions during recovery.](../images/2026-12-28-click-stutter-step.png)

Restart restores the hero, all enemy health, and the initial positions. It also clears movement orders, target selection, wind-up, projectiles, and attack timers. A fresh attempt can immediately start acquiring its own target again.

## What the checks establish

The playable scene and automated scenarios use the same battle rules. The scenarios apply player actions and elapsed time, then check the resulting battle state. Test-first cycles recorded failures before implementing automatic shooting, explicit selection, and movement cancellation. The suite currently passes 112 checks covering movement, selection, retention, target death and range loss, no automatic pursuit, committed damage, attack cadence, and combat restart in both modes. A deliberate failure also confirms that a broken scenario returns a failing exit status.

The Windows interaction helper passed a combined movement, restart, and combat journey. It used real keyboard and mouse input, captured 57 screenshots, and observed selection rings, the gold release flash, movement, and health-bar changes in both modes. The original images, action records, clean engine log, and process-cleanup result remain under `.scratch/verify-game/20261229T014649231197Z/`. Its UTC directory date is the next day; the local session date is December 28.

Inspection of early screenshots showed that the health text was too small, so it was enlarged before the passing run. The flash also covered part of the cyan hero, which made a centroid-based pixel measurement falsely report movement. The helper now measures the lower body. Early focus failures and this failed measurement remain in the scratch evidence; the passing run closed its owned game process and preserved the images.

Headless checks also covered a fresh project launch, script compilation, and HUD layout at three window sizes. Repository setup and local toolchain checks passed separately. Those results establish working rules and input paths, not a preference between movement styles. Human playtesting has not been performed, and performance has not been measured. Troop waves, bases, and active abilities remain later checkpoints.

Two independent reviews checked repository standards and the issue requirements. They found a duplicated verification helper and a gap in the restart test: moving before restart had already cancelled its pending wind-up. Both were corrected. An isolated scratch copy with the wind-up reset deliberately removed now fails that scenario, proving the corrected test catches the regression. The production rules still pass all 112 checks. A second complete rendered run also passed, preserving 58 screenshots under `.scratch/verify-game/20261229T015125080038Z/` and closing its owned process.

## Notes to fill in

- Does the gold flash make the safe movement moment clear without reading the text?
- Does the cancelled-shot delay feel understandable, or does it seem unresponsive?
- Which movement style makes short steps between shots easier, and what would need refinement before comparing them fairly?
