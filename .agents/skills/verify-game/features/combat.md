# Basic attacks and stutter stepping

Stop to fire automatic ranged attacks. Left-click a red enemy to choose it. Move after the gold release flash to reposition while the next attack is recovering. Alternating attacks and movement is stutter stepping.

## Sub-features

- `combat-auto`: stationary hero acquires the nearest living enemy within 7.5 metres; movement never automatically pursues it.
- `combat-select`: left-click chooses an in-range enemy, retained until death or range loss.
- `combat-cancel`: movement before the 0.4-second wind-up ends cancels that shot.
- `combat-release`: gold muzzle flash, projectile, and release text distinguish commitment from later damage.
- `combat-step`: movement after release preserves committed damage and the 1.2-second attack interval.
- `combat-health`: labelled health bars and a white hit flash show 25 damage per impact.
- `combat-reset`: restart restores all three enemies and clears combat and movement state.

## How to get to it (user POV)

Choose either mode and Start. A is the nearest enemy, B is farther but in range, and C initially sits outside range. Left-click B's capsule to override the automatic choice. In WASD mode, release keys to stop. In Right-click mode, reach a short destination to stop. The gold ring under an enemy marks the current target. Neither left-click selection nor losing a target issues movement.

## Driving it with Windows native input

Run `python3 .agents/skills/verify-game/scripts/verify_game.py` from the repository root. After the movement journey, the helper repeats these actions in WASD and Right-click mode. Coordinates refer to its owned 1152x720 window.

1. Select the mode with 1 or 2, then briefly press R. `18-combat-<mode>-reset.png` shows full health, the starting hero, and fresh wind-up against A.
2. During that wind-up, briefly hold D (WASD), or right-click nearby ground at 600,447 (Right-click). `*-cancel.png` shows displacement with A still at full health. Exact cancellation and preserved cadence are proved separately by the shared-rule scenarios.
3. Restart and left-click B at 656,325. `*-select-b.png` shows B's gold ring despite A being closer.
4. Watch `*-release-*.png` until a gold flash appears above the hero. That frame shows SHOT RELEASED, Target B, and Shots 1. The helper requires visible release pixels within 2.5 seconds.
5. Immediately hold D briefly or right-click at 603,447. `*-step-after-release.png` shows the hero displaced and B at 75/100, while A remains at 100/100.
6. Press R. `*-restart.png` restores the hero and B's full health. A can already be selected again by the fresh automatic attack.

Inspect the actual PNGs, including the release frame in each mode. `actions.json` records hero position, muzzle gold pixels, target-ring gold pixels, and green health-bar pixels. These observations come from screen capture; the helper never reads or changes battle state. Frame counts vary with capture speed.

## Limits and gotchas

- Clicking empty ground, a dead enemy, or an out-of-range enemy leaves the valid target unchanged. There is no automatic pursuit.
- Cancelling a wind-up consumes its existing attack interval. Repeated clicks or movement cannot gain an earlier shot.
- A committed projectile keeps its original target even if movement or selection changes afterward.
- The release flash can cover the cyan head. Movement measurements use the lower body so the flash cannot look like displacement.
- Pixel measurements require the mapped camera and window size. Recheck coordinates from fresh images after presentation changes.
- `python3 scripts/test_game.py` exercises the shared rules for death, range invalidation, cadence, retargeting during wind-up or flight, and reset. Rendered pixels do not independently prove exact timing. Human playtesting must judge comfort and readability during real play.
