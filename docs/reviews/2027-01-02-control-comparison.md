# Issue 8 review and verification

- Ticket: [Compare controls and demonstrate hero influence](https://github.com/afurusawa/incremental-auto-battler/issues/8).
- Base: `811af2e00c9304330976a0e03fdbe1078f852f8c`.
- Initial reviewed head: `ad93e20eecc36b57210623e94e51d8604a3f5e94`.
- Final implementation head: `4468ed2cb870fd7d0007176ab69fb6c2a3311c40`. Scope: playable scene tuning and title, actual-scene regression expectations, paired comparison script and UID, Windows verification helper and recipes, and the playtest worksheet.

## Independent review

- Spec `/root/spec` completed at `ad93e20`. Confirmed the worksheet's wording about command precedence could imply a cooling-down ability leaves an earlier command armed. Corrected the worksheet to describe the tested behavior. Report: `.scratch/issue-8-spec.md`.
- Standards `/root/standards` completed at `ad93e20`. Renamed the peak army count to distinguish it from the HUD troop tally because the comparison includes the Bombardier. The reviewer also noted that repeatedly issuing attack-move can cancel a pending basic attack. Kept the scripted policy because each intervention trial is paired with its own idle trial and the worksheets reserve movement comparisons for human judgment. Report: `.scratch/issue-8-standards.md`.

- Spec recheck `/root/spec_final` completed at `4468ed2` with no remaining findings. Report: `.scratch/issue-8-spec-final.md`.
- Standards recheck `/root/standards_final` completed at `4468ed2` with no remaining findings. The reviewer independently reproduced the same paired results. Report: `.scratch/issue-8-standards-final.md`.

The subsequent journal and review receipt commit adds evidence and handoff documentation.

## Verification

- `python scripts/test_game.py`: 108 combat, 85 lane, 10 picking, and 81 actual-scene assertions passed. Layout and fresh-launch checks passed. Evidence: `.scratch/game-tests/20270102T094829213359Z/`. The earlier run caught an expectation tied to the old base health. The assertion now uses actual scene tuning and the agreed attack damage.
- `python scripts/check_setup.py`: passed the repository setup and verification-skill checks.
- `python .agents/skills/verify-game/scripts/verify_game.py`: passed native Windows movement, attack orders, restart, defeat/respawn, and wind-up journeys with 62 preserved screenshots. Evidence: `.scratch/verify-game/20270102T094631867372Z/`. The earlier run `20270102T094401873854Z` caught a temporary white damage flash during a cyan-pixel assertion. The helper now preserves those frames and retries briefly.
- `python .agents/skills/verify-game/scripts/verify_game.py --scene-fixtures`: 81 assertions passed using engine-injected inputs in the rendered scene. Evidence: `.scratch/verify-game/20270102T094806507902Z-scene-fixtures/` and `.scratch/lane-scene/1798883287/`. Inspected the warning and Marksman projectile frames. The Q/E/A precedence, focus, ability placement, Bombardier dodge and warning, and Marksman projectile checks rely on controlled scene input. Picking overlap cases use the separate picking fixtures.
- `python scripts/godot.py --headless --path game --script res://tests/compare_battle.gd`: standard Godot 4.8, playable scene tuning, 0.15-second hero wind-up. At 60 seconds the idle trials had four living allies with both bases at 2,200 HP. The intervention trials had 16?17 living allies and advanced to the enemy base. They won at 89.6 seconds in WASD and 90.4 seconds in right-click. Peak sampled living army units were 33 and 32 respectively, and 19 in each idle trial. The idle trials were still running at the 180-second cutoff. Evidence: `.scratch/compare-battle-final.log`.
- Initial human playtesting found WASD easier to maneuver while attacking and showed that the faster hero could flank and pick off ranged units unopposed. Andrew said targeting feels good with the current pill-shaped units and found the Bombardier's warning intuitive and pleasant. Use the paired simulations above for survival, advance, base damage, and outcome. The 0.15-second wind-up felt fine. Marksman shots were harder to follow in crowds, and overhead health numbers added clutter. Andrew identified future weapon and projectile effects as a factor in readability. These impressions complete the human feedback for the checkpoint, with the movement preference provisional. Performance was not measured.
