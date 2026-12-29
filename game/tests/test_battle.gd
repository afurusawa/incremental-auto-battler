extends SceneTree

const BattleRules = preload("res://battle/battle.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var tests: Array[StringName] = [
		&"test_keyboard_movement", &"test_clicked_destination", &"test_restart_clears_orders",
		&"test_modes_and_visible_ground",
		&"test_stationary_hero_shoots_nearest_enemy",
		&"test_selected_target_is_retained_and_invalidated",
		&"test_movement_cancels_windup_without_accelerating_attacks",
		&"test_released_shot_survives_movement_and_target_changes",
		&"test_invalidating_or_switching_a_windup_preserves_cadence",
		&"test_restart_clears_combat",
		&"test_attack_timing_matches_elapsed_time_chunks",
	]
	if "--prove-failure" in OS.get_cmdline_user_args():
		check(false, "deliberate failure proves the runner exits nonzero")
	for test: StringName in tests:
		if call(test) != true:
			failed += 1
			push_error("FAIL %s did not finish" % test)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)

func test_stationary_hero_shoots_nearest_enemy() -> bool:
	var battle: BattleRules = BattleRules.new()
	battle.restart(battle.Mode.WASD)
	battle.advance(0.2)
	check(battle.target_id == 0, "stationary hero acquires the nearest enemy")
	check(battle.enemies[0].health == 100, "wind-up does not damage the enemy")
	battle.advance(0.25)
	check(battle.shots_released == 1, "wind-up ends with one committed shot")
	check(battle.enemies[0].health == 100, "released projectile has not impacted yet")
	battle.advance(0.2)
	check(battle.enemies[0].health == 75, "projectile impact deals 25 damage")
	check(battle.hero_position == Vector2(0, 4), "automatic attack never moves the hero")
	return true

func test_selected_target_is_retained_and_invalidated() -> bool:
	for mode: BattleRules.Mode in [BattleRules.Mode.WASD, BattleRules.Mode.RIGHT_CLICK]:
		var battle: BattleRules = BattleRules.new()
		battle.restart(mode)
		check(battle.select_target(1), "left-click action can choose the farther enemy in range")
		battle.advance(0.65)
		check(battle.target_id == 1 and battle.enemies[1].health == 75, "explicit target receives damage despite a nearer enemy")
		check(not battle.select_target(2), "out-of-range selection is rejected")
		check(not battle.select_target(-1), "empty selection is rejected")
		check(battle.target_id == 1, "invalid selection leaves the current target intact")
		battle.advance(3.6)
		check(battle.enemies[1].health == 0, "retained target can be killed")
		check(battle.target_id == 0, "death acquires the nearest surviving enemy")
		battle.hero_position = Vector2(0, -7)
		battle.advance(0.01)
		check(battle.target_id == 2, "leaving range acquires another enemy without pursuit")
		battle.hero_position = Vector2(12, 8)
		battle.advance(2.0)
		check(battle.target_id == -1, "no enemy in range clears selection")
		check(battle.hero_position == Vector2(12, 8), "hero does not pursue an out-of-range enemy")
	return true

func move(battle: BattleRules, direction: Vector2, seconds: float) -> void:
	if battle.mode == battle.Mode.WASD:
		battle.steer(direction)
	else:
		battle.move_to(battle.hero_position + direction * 20.0)
	battle.advance(seconds)
	if battle.mode == battle.Mode.WASD:
		battle.steer(Vector2.ZERO)
	else:
		battle.move_to(battle.hero_position)

func test_movement_cancels_windup_without_accelerating_attacks() -> bool:
	for mode: BattleRules.Mode in [BattleRules.Mode.WASD, BattleRules.Mode.RIGHT_CLICK]:
		var battle: BattleRules = BattleRules.new()
		battle.restart(mode)
		battle.advance(0.2)
		move(battle, Vector2.RIGHT, 0.1)
		battle.advance(0.85)
		check(battle.shots_released == 0, "movement before release cancels the shot and preserves its interval")
		check(battle.enemies[0].health == 100, "cancelled shot cannot deal damage later")
		battle.advance(0.3)
		move(battle, Vector2.LEFT, 0.01)
		battle.advance(0.3)
		check(battle.shots_released == 0, "a second cancellation cannot reset the attack interval")
		battle.advance(1.1)
		check(battle.shots_released == 1, "shooting resumes only after the preserved interval and a full wind-up")
		battle.advance(0.2)
		check(battle.enemies[0].health == 75, "only the successfully committed shot causes damage")
		battle.restart(mode)
		move(battle, Vector2.RIGHT, 1.0)
		check(battle.shots_released == 0, "moving hero never begins automatic fire")
		battle.advance(0.2)
		check(battle.shots_released == 0, "stopping still requires a full wind-up")
	return true

func test_released_shot_survives_movement_and_target_changes() -> bool:
	for mode: BattleRules.Mode in [BattleRules.Mode.WASD, BattleRules.Mode.RIGHT_CLICK]:
		var battle: BattleRules = BattleRules.new()
		battle.restart(mode)
		battle.advance(0.45)
		move(battle, Vector2.RIGHT, 0.2)
		check(battle.hero_position.x > 0.9, "released shot permits immediate repositioning")
		check(battle.enemies[0].health == 75, "movement after release cannot cancel committed damage")
		check(battle.target_id == 0, "automatic target stays selected when another enemy becomes nearer")
		battle.advance(0.9)
		check(battle.shots_released == 1, "post-release movement cannot gain an early second shot")
		battle.advance(0.1)
		check(battle.shots_released == 2, "next release follows the normal 1.2 second cadence")
		check(battle.select_target(1), "a different target can be selected after release")
		battle.advance(0.2)
		check(battle.enemies[0].health == 50 and battle.enemies[1].health == 100, "in-flight shot stays committed to its original enemy")
	return true

func test_invalidating_or_switching_a_windup_preserves_cadence() -> bool:
	var battle: BattleRules = BattleRules.new()
	battle.advance(0.2)
	battle.select_target(1)
	battle.advance(0.9)
	check(battle.shots_released == 0, "changing targets cancels wind-up without granting an early replacement")
	battle.advance(0.55)
	check(battle.shots_released == 1, "replacement target gets a full wind-up after the original interval")
	battle.restart(battle.Mode.WASD)
	battle.advance(0.2)
	battle.hero_position = Vector2(0, -7)
	battle.advance(0.3)
	check(battle.target_id == 2 and battle.shots_released == 0, "range loss cancels pending shot rather than redirecting it")
	battle.advance(1.15)
	check(battle.shots_released == 1, "range replacement also preserves the original interval")
	return true

func test_restart_clears_combat() -> bool:
	for mode: BattleRules.Mode in [BattleRules.Mode.WASD, BattleRules.Mode.RIGHT_CLICK]:
		for restart_time: float in [0.2, 0.45, 0.65]:
			var battle: BattleRules = BattleRules.new()
			battle.restart(mode)
			battle.select_target(1)
			battle.advance(restart_time)
			# Preserve an active wind-up in the first case. Moving would cancel it
			# before restart, masking a reset regression.
			if restart_time >= 0.4:
				move(battle, Vector2.RIGHT, 0.01)
			battle.restart(mode)
			check(battle.target_id == -1 and battle.shots.is_empty() and battle.release_at < 0.0, "restart clears selection, flight, and wind-up")
			check(battle.shots_released == 0 and battle.elapsed == 0.0 and battle.next_attack_at == 0.0, "restart clears attack timing and release history")
			check(battle.hero_position == Vector2(0, 4) and not battle.is_moving(), "restart clears movement alongside combat")
			check(battle.enemies[0].health == 100 and battle.enemies[1].health == 100 and battle.enemies[2].health == 100, "restart restores the encounter's health")
			battle.advance(0.2)
			check(battle.shots_released == 0 and battle.enemies[1].health == 100, "old shot cannot release or impact after restart")
			battle.advance(0.45)
			check(battle.enemies[0].health == 75 and battle.enemies[1].health == 100, "fresh attempt acquires and fires normally")
	return true

func test_attack_timing_matches_elapsed_time_chunks() -> bool:
	var long_step: BattleRules = BattleRules.new()
	var short_steps: BattleRules = BattleRules.new()
	long_step.advance(8.0)
	for index: int in 800:
		short_steps.advance(0.01)
	check(long_step.shots_released == short_steps.shots_released, "elapsed-time partition cannot grant extra releases")
	check(long_step.enemies[0].health == short_steps.enemies[0].health and long_step.enemies[1].health == short_steps.enemies[1].health, "long and short updates preserve damage and retargeting")
	return true

func test_keyboard_movement() -> bool:
	var battle: BattleRules = BattleRules.new()
	check(battle.hero_position == Vector2(0, 4), "hero begins at the comparison start")
	battle.restart(battle.Mode.WASD)
	battle.steer(Vector2.RIGHT)
	battle.advance(1.0)
	check(battle.hero_position.is_equal_approx(Vector2(5, 4)), "one second of steering moves five metres")
	battle.steer(Vector2.ZERO)
	battle.advance(1.0)
	check(battle.hero_position.is_equal_approx(Vector2(5, 4)), "release stops keyboard movement")
	return true

func test_clicked_destination() -> bool:
	var battle: BattleRules = BattleRules.new()
	battle.restart(battle.Mode.RIGHT_CLICK)
	battle.move_to(Vector2(3, 0))
	battle.advance(0.5)
	check(battle.hero_position.is_equal_approx(Vector2(1.5, 2)), "clicked movement uses the same five metres per second")
	battle.advance(10.0)
	check(battle.hero_position.is_equal_approx(Vector2(3, 0)), "hero stops at the clicked point without overshooting")
	battle.advance(1.0)
	check(not battle.has_destination, "arrival consumes the movement order")
	return true

func test_restart_clears_orders() -> bool:
	var battle: BattleRules = BattleRules.new()
	battle.restart(battle.Mode.RIGHT_CLICK)
	battle.move_to(Vector2(10, -4))
	battle.advance(0.2)
	battle.restart(battle.Mode.RIGHT_CLICK)
	check(battle.hero_position == Vector2(0, 4), "restart restores the shared start")
	check(battle.mode == battle.Mode.RIGHT_CLICK, "restart retains the explicitly selected mode")
	check(not battle.has_destination, "restart clears the previous destination")
	battle.advance(3.0)
	check(battle.hero_position == Vector2(0, 4), "old clicked destination never resumes")
	battle.restart(battle.Mode.WASD)
	battle.steer(Vector2.RIGHT)
	battle.advance(0.2)
	battle.restart(battle.Mode.WASD)
	battle.advance(1.0)
	check(battle.hero_position == Vector2(0, 4), "restart clears stored steering")
	return true

func test_modes_and_visible_ground() -> bool:
	var battle: BattleRules = BattleRules.new()
	battle.move_to(Vector2(6, 4))
	battle.advance(1.0)
	check(battle.hero_position == Vector2(0, 4), "WASD ignores clicked movement")
	battle.steer(Vector2(1, -1))
	battle.advance(1.0)
	check(is_equal_approx(battle.hero_position.distance_to(Vector2(0, 4)), 5.0), "diagonal steering has the same speed")
	battle.restart(battle.Mode.RIGHT_CLICK)
	battle.steer(Vector2.RIGHT)
	battle.advance(1.0)
	check(battle.hero_position == Vector2(0, 4), "right-click mode ignores keyboard steering")
	battle.move_to(Vector2(100, 100))
	battle.advance(100.0)
	check(battle.hero_position == Vector2(13, 9), "destinations stay on the visible open ground")
	battle.restart(battle.Mode.WASD)
	battle.steer(Vector2.LEFT)
	battle.advance(100.0)
	check(battle.hero_position == Vector2(-13, 4), "keyboard steering stays on the same ground")
	return true
