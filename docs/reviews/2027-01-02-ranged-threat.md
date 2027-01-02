# Review of the ranged threat checkpoint

[Issue #7](https://github.com/afurusawa/incremental-auto-battler/issues/7). Base commit `72728f3c7689619d1eec7c7221d45f4791152bbc`. The first review covered `7f2f9e2c4ab7cfd12e418dae3c0d7b756795586c`. The final review covered `411a40b0929c13215013171a9b5abb97886c0ee0`. The subsequent journal and receipt commit is administrative.

Scope includes `game/battle/{battle,lane_tuning}.gd`, `game/scenes/{movement.gd,movement.tscn,unit_view.gd}`, `game/tests/{test_lane,test_lane_scene,test_picking}.gd`, and `.agents/skills/verify-game/features/combat.md`. Review reports are retained under `.scratch/ranged-threat-review/`.

## Spec

- `/root/spec` completed the first review. It found no behavior defects or out-of-scope changes. Generic body priority was covered separately from the Bombardier footprint fixture.
- `/root/spec_recheck` completed the final review. It found no defects and confirmed the added ranged-kind body-priority check and the existing Bombardier footprint coverage. Exact hero attack timing comes from shared rules. The rendered fixture checks outcomes using two wind-up settings.

## Standards

- `/root/standards` completed the first review. It found no documented violations. The follow-up consolidated the repeated phase sequence, bounded the rendered dodge wait, and renamed the circle helper to describe its use for both abilities and enemy warnings.
- `/root/standards_recheck` completed the final review. It found no blocking issues. It noted that the body-priority assertion calls the fixture a Bombardier even though the fixture changes only the kind and retains its generic display name. The assertion exercises the intended ranged presentation path, so wording cleanup was deferred.

## Verification

- `python scripts/test_game.py` passed on the final review head. The run covered fresh launch, baseline combat (108 checks), lane rules (79), picking (10), scene checks (74), layout, and smoke launch. Evidence is under `.scratch/game-tests/20270102T091535740722Z/`. The pre-implementation test failed on the missing warning as expected, recorded in `.scratch/ranged-red.log`.
- `python .agents/skills/verify-game/scripts/verify_game.py --scene-fixtures` passed 74 checks with rendered, engine-injected input. The log and result are under `.scratch/verify-game/20270102T091535863970Z-scene-fixtures/`. Screenshots 13 and 14 for both modes are under `.scratch/lane-scene/1798881336/`.
- The native Windows helper passed its prerequisite check. Both runs stopped when the game window lost focus. The helper stopped its own game processes and preserved 10 and 2 screenshots under `.scratch/verify-game/20270102T091425961304Z/` and `.scratch/verify-game/20270102T091556617810Z/`.
- `python scripts/check_setup.py` and `git diff --check` passed. Human judgement of warning readability and control comfort remains open. Performance was outside this checkpoint's verification.

## Projectile visibility follow-up

Base `e580b08`, reviewed head `6ef7ff92cc34b801c8739c201721054a290a66fe`. The follow-up records the launch point and time in `game/battle/battle.gd`, renders the flight in `game/scenes/movement.gd`, and extends the dodge fixture in `game/tests/test_lane_scene.gd`.

- Spec reviewer `/root/flight_spec` completed the review with no behavior findings. The projectile shares the fixed warning target, impact timer, and cancellation lifecycle. Captures show motion during the dodge. Human readability remains unverified.
- Standards reviewer `/root/flight_standards` completed the review with no documented violations. The fixture verifies visibility, movement, and removal at impact. A separate path assertion could catch flight-direction or retargeting regressions and was deferred. The fixed path was confirmed by source inspection.
- `python scripts/test_game.py` passed. The rendered fixture passed 78 checks with engine-injected input. Logs are under `.scratch/game-tests/20270102T093107819881Z/` and `.scratch/verify-game/20270102T093110626798Z-scene-fixtures/`. Captures are under `.scratch/lane-scene/1798882271/`. Native desktop verification and human playtesting were not repeated for this follow-up.

## Marksmen for both armies

Base `eceb019`, reviewed head `8f199e3edcf634ace4e8c1edd6e1f6374e492a23`. The scope covers battle rules, lane tuning, unit and projectile presentation, and the shared-rule and scene fixtures. Each side adds one Marksman per wave, with 60 health, 5 m range, 8 damage, and 1.6 seconds between shots.

- Spec reviewer `/root/marksmen_spec` completed both passes with no defects. The scenario verifies repeated firing, but does not isolate the moment immediately before a second shot or a target choice with both a unit and a base in range.
- Standards reviewer `/root/marksmen_standards` completed the final pass with no documented violations or blocking findings. A common launch helper and a capture that holds the flight frame were deferred as optional refinements. Both launchers share impact resolution and the live capture passed.
- The final full suite passed under `.scratch/game-tests/20270102T093432985206Z/`. The rendered fixture passed 81 checks using engine-injected input, with evidence under `.scratch/verify-game/20270102T093415280344Z-scene-fixtures/`. Frame 15 in `.scratch/lane-scene/1798882456/` shows both teams firing simultaneously. Human playtesting and native desktop verification were outside this follow-up.
