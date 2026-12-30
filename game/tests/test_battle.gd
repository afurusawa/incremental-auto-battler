extends SceneTree

const BattleRules = preload("res://battle/battle.gd")
const Encounter = preload("res://tests/encounter_fixture.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var tests: Array[StringName] = [
		&"test_adjustable_windup_and_fixed_attack_interval",
		&"test_live_windup_change_preserves_pending_attack_and_restart_setting",
		&"test_wasd_explicit_out_of_range_target_attacks_while_moving",
		&"test_wasd_target_persists_through_range_loss_and_death_clears_it",
		&"test_wasd_attack_windup_survives_movement_and_target_changes_preserve_cadence",
		&"test_unit_inspection_does_not_replace_attack_orders",
		&"test_right_click_direct_attack_chases_and_stops_at_range",
		&"test_right_click_target_follows_out_of_range_and_visibility_break_cancels",
		&"test_right_click_direct_target_death_does_not_acquire_another",
		&"test_right_click_ground_move_never_attacks_enemies_along_route",
		&"test_right_click_order_change_preserves_attack_interval",
		&"test_attack_move_pauses_for_first_enemy_then_resumes_route",
		&"test_attack_move_resumes_when_target_leaves_range",
		&"test_restart_clears_all_mode_specific_orders_and_inspection",
		&"test_attack_cadence_is_shared_and_frame_partition_independent",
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

func test_adjustable_windup_and_fixed_attack_interval() -> bool:
	for mode: BattleRules.Mode in [BattleRules.Mode.WASD, BattleRules.Mode.RIGHT_CLICK]:
		for seconds: float in [0.0, 0.15, 0.4, 1.2]:
			var battle: BattleRules = Encounter.create()
			check(is_equal_approx(battle.attack_windup, 0.15), "new encounter defaults to 0.15-second wind-up")
			Encounter.restart(battle, mode)
			battle.attack_windup = seconds
			if mode == BattleRules.Mode.WASD:
				battle.click_unit(0)
			else:
				battle.attack_move(Vector2(8, 4))
			if seconds > 0.0:
				battle.advance(seconds - 0.01)
				check(battle.shots_released == 0, "configured wind-up delays release until preparation ends")
				battle.advance(0.02)
			else:
				battle.advance(0.01)
			check(battle.shots_released == 1, "ready attack releases after the configured wind-up in either mode")
			battle.advance(1.18)
			check(battle.shots_released == 1, "shorter preparation cannot grant an early second attack")
			battle.advance(0.03)
			check(battle.shots_released == 2, "successive releases stay 1.2 seconds apart at a fixed wind-up")
	return true

func test_live_windup_change_preserves_pending_attack_and_restart_setting() -> bool:
	var battle: BattleRules = Encounter.create()
	battle.attack_windup = 0.4
	battle.click_unit(0)
	battle.advance(0.1)
	battle.attack_windup = 0.05
	battle.advance(0.28)
	check(battle.shots_released == 0, "editing wind-up leaves an attack already preparing on its original schedule")
	battle.advance(0.03)
	check(battle.shots_released == 1, "pending attack completes its original wind-up")
	battle.advance(0.83)
	check(battle.shots_released == 1, "editing wind-up does not reset the attack-start interval")
	battle.advance(0.02)
	check(battle.shots_released == 2, "next attack uses the newly selected wind-up")
	Encounter.restart(battle, BattleRules.Mode.RIGHT_CLICK)
	check(is_equal_approx(battle.attack_windup, 0.05), "changing modes and restarting retains the tuning value")
	battle.attack_windup = -1.0
	check(battle.attack_windup == 0.0, "negative wind-up is limited to zero")
	battle.attack_windup = 5.0
	check(battle.attack_windup == BattleRules.ATTACK_INTERVAL, "wind-up cannot exceed the fixed attack interval")
	return true

func test_wasd_explicit_out_of_range_target_attacks_while_moving() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.WASD)
	battle.advance(0.5)
	check(battle.attack_target_id == -1 and battle.shots_released == 0, "stopping does not acquire the nearest enemy")
	check(battle.click_unit(2), "WASD can target and inspect an enemy beyond attack range")
	check(battle.inspected_unit_id == 2 and battle.attack_target_id == 2, "clicked enemy becomes both the inspected unit and attack target")
	check(battle.hero_position == Vector2(0, 4), "WASD selection never chases the target")
	battle.advance(0.4)
	check(battle.shots_released == 0 and battle.units[2].health == 100, "selected enemy waits without attacking out of range")
	battle.steer(Vector2.UP)
	battle.advance(0.9)
	check(battle.hero_position.y < 4.0, "WASD movement remains under direct control")
	check(battle.shots_released == 1 and battle.units[2].health == 75, "selected enemy is attacked while the hero moves into range")
	check(battle.attack_target_id == 2, "attack target remains selected while in range")
	return true

func test_wasd_target_persists_through_range_loss_and_death_clears_it() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.WASD)
	battle.click_unit(0)
	battle.advance(0.85)
	check(battle.units[0].health == 75, "clicked in-range enemy is attacked")
	battle.hero_position = Vector2(12, 4)
	battle.advance(0.4)
	check(battle.attack_target_id == 0, "WASD target stays selected outside attack range")
	check(battle.shots_released == 1, "range loss pauses attacks")
	battle.hero_position = BattleRules.START
	battle.advance(0.65)
	check(battle.units[0].health == 50, "attack resumes after the same target returns to range")
	battle.units[0].health = 0
	battle.advance(0.1)
	check(battle.attack_target_id == -1 and battle.order == battle.Order.NONE, "death clears the explicit target")
	battle.advance(3.0)
	check(battle.units[1].health == 100 and battle.units[2].health == 100, "death does not auto-acquire another enemy")
	return true

func test_wasd_attack_windup_survives_movement_and_target_changes_preserve_cadence() -> bool:
	var battle: BattleRules = Encounter.create()
	battle.click_unit(0)
	battle.advance(0.05)
	battle.steer(Vector2.RIGHT)
	battle.advance(0.45)
	check(battle.shots_released == 1, "movement does not cancel a selected target's wind-up")
	check(battle.units[0].health == 75, "moving WASD hero deals committed damage")
	battle.steer(Vector2.ZERO)
	battle.click_unit(1)
	battle.advance(0.2)
	battle.click_unit(0)
	battle.advance(0.55)
	check(battle.shots_released == 1, "changing targets cannot shorten the attack interval")
	battle.advance(0.2)
	check(battle.shots_released == 2, "new target fires after the remaining interval and a full wind-up")
	return true

func test_unit_inspection_does_not_replace_attack_orders() -> bool:
	var wasd: BattleRules = Encounter.create()
	wasd.click_unit(0)
	wasd.units.append(BattleRules.Unit.new("Ally", BattleRules.Team.ALLY, Vector2(2, 3)))
	check(wasd.click_unit(3), "ally unit can be inspected")
	check(wasd.inspected_unit_id == 3 and wasd.attack_target_id == 0, "ally inspection does not replace the WASD attack target")
	wasd.clear_inspection()
	check(wasd.inspected_unit_id == -1 and wasd.attack_target_id == 0, "clearing the details view preserves the attack target")
	var right_click: BattleRules = Encounter.create()
	Encounter.restart(right_click, right_click.Mode.RIGHT_CLICK)
	check(right_click.click_unit(0), "right-click mode can inspect an enemy with left-click")
	check(right_click.inspected_unit_id == 0 and right_click.attack_target_id == -1, "ordinary left-click inspection issues no attack order")
	check(right_click.direct_attack(1), "right-click mode can issue a direct target order")
	right_click.click_unit(0)
	check(right_click.order == right_click.Order.DIRECT_TARGET and right_click.attack_target_id == 1, "inspection preserves the active direct order")
	check(right_click.units[0].unit_type == "Raider", "unit inspection data includes an explicit type")
	return true

func test_right_click_direct_attack_chases_and_stops_at_range() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	check(battle.direct_attack(2), "out-of-range right-click target accepts a direct attack order")
	battle.advance(1.0)
	check(battle.hero_position.y > BattleRules.START.y - 1.6, "hero stops at the edge of attack range instead of reaching the target")
	check(is_equal_approx(battle.hero_position.distance_to(battle.units[2].position), BattleRules.ATTACK_RANGE), "hero holds attack range")
	check(not battle.is_moving() and battle.order == battle.Order.DIRECT_TARGET, "direct order holds position while target remains in range")
	check(battle.shots_released == 1 and battle.units[2].health == 75, "direct target is attacked automatically on the shared cadence")
	battle.advance(1.2)
	check(battle.units[2].health == 50, "direct target receives repeated automatic attacks")
	return true

func test_right_click_target_follows_out_of_range_and_visibility_break_cancels() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.direct_attack(0)
	battle.advance(0.2)
	battle.units[0].position = Vector2(-11, -5)
	var position_before_follow: Vector2 = battle.hero_position
	battle.advance(0.5)
	check(battle.order == battle.Order.DIRECT_TARGET and battle.hero_position.distance_to(position_before_follow) > 1.0, "visible target moving out of range is pursued again")
	battle.units[0].visible = false
	var position_at_break: Vector2 = battle.hero_position
	battle.advance(0.2)
	check(battle.order == battle.Order.NONE and battle.attack_target_id == -1, "visibility break clears the direct order")
	check(battle.hero_position.is_equal_approx(position_at_break), "visibility break stops pursuit")
	battle.units[0].visible = true
	battle.advance(1.0)
	check(battle.order == battle.Order.NONE and battle.attack_target_id == -1, "regaining visibility does not resume the old order")
	return true

func test_right_click_direct_target_death_does_not_acquire_another() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.direct_attack(0)
	battle.units[0].health = 0
	battle.advance(0.1)
	check(battle.order == battle.Order.NONE and battle.attack_target_id == -1, "direct target death clears its pursuit order")
	battle.advance(2.0)
	check(battle.units[1].health == 100 and battle.units[2].health == 100, "direct target death does not auto-acquire another enemy")
	return true

func test_right_click_ground_move_never_attacks_enemies_along_route() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.move_to(Vector2(-3, 0))
	battle.advance(0.6)
	check(is_equal_approx(battle.hero_position.distance_to(BattleRules.START), 3.0), "plain ground order moves toward the destination at normal speed")
	check(battle.order == battle.Order.MOVE and battle.attack_target_id == -1, "plain ground order has no attack target")
	battle.advance(2.0)
	check(battle.units[0].health == 100 and battle.units[1].health == 100, "passing enemies does not trigger automatic attacks")
	return true

func test_right_click_order_change_preserves_attack_interval() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.direct_attack(0)
	battle.advance(0.05)
	battle.move_to(Vector2(-5, 1))
	check(battle.shots_released == 0 and battle.next_attack_at == 1.2, "ground movement cancels an uncommitted shot without resetting attack cadence")
	battle.direct_attack(1)
	battle.advance(0.9)
	check(battle.shots_released == 0, "a new direct order cannot shorten the existing attack interval")
	battle.advance(0.5)
	check(battle.shots_released == 1, "the new target fires after the preserved interval and full wind-up")
	battle.advance(0.2)
	check(battle.units[1].health == 75, "the committed shot damages the new direct target")
	return true

func test_attack_move_pauses_for_first_enemy_then_resumes_route() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.units[0].position = Vector2(0, -6)
	battle.units[1].position = Vector2(6, -6)
	battle.units[2].position = Vector2(12, -7)
	check(battle.attack_move(Vector2(0, -9)), "A+click ground accepts an attack-move route")
	battle.advance(1.15)
	check(battle.attack_target_id == 0 and battle.units[0].health == 75, "first enemy entering range is attacked")
	check(not battle.is_moving() and battle.has_destination, "attack-move pauses with its route saved")
	var hero_when_engaging: Vector2 = battle.hero_position
	battle.advance(4.6)
	check(battle.units[0].health == 0, "attack-move defeats its current target")
	check(battle.hero_position.distance_to(hero_when_engaging) > 0.5, "attack-move resumes the saved route after a kill")
	check(battle.attack_target_id == 1 and not battle.is_moving(), "route pauses for the next enemy encountered in range")
	return true

func test_attack_move_resumes_when_target_leaves_range() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.units[0].position = Vector2(0, 0)
	battle.units[1].position = Vector2(12, -6)
	battle.units[2].position = Vector2(12, -8)
	battle.attack_move(Vector2(0, -9))
	battle.advance(0.1)
	check(battle.attack_target_id == 0, "attack-move engages the nearest enemy already in range")
	var start: Vector2 = battle.hero_position
	battle.units[0].position = Vector2(-10, 0)
	battle.advance(0.3)
	check(battle.attack_target_id == -1 and battle.is_moving(), "attack-move resumes its route instead of chasing a target out of range")
	check(battle.hero_position.distance_to(start) > 1.0, "attack-move route advances after target range loss")
	return true

func test_restart_clears_all_mode_specific_orders_and_inspection() -> bool:
	var wasd: BattleRules = Encounter.create()
	wasd.click_unit(1)
	wasd.advance(0.05)
	wasd.steer(Vector2.RIGHT)
	Encounter.restart(wasd, wasd.Mode.WASD)
	check(wasd.order == wasd.Order.NONE and wasd.attack_target_id == -1 and wasd.inspected_unit_id == -1, "WASD restart clears target and inspection")
	check(wasd.release_at < 0.0 and wasd.next_attack_at == 0.0 and wasd.shots.is_empty(), "WASD restart clears attack timing and projectiles")
	check(wasd.hero_position == BattleRules.START and not wasd.is_moving(), "WASD restart clears movement")
	var click: BattleRules = Encounter.create()
	Encounter.restart(click, click.Mode.RIGHT_CLICK)
	click.attack_move(Vector2(12, 4))
	click.inspect_unit(1)
	Encounter.restart(click, click.Mode.RIGHT_CLICK)
	check(click.order == click.Order.NONE and click.attack_target_id == -1 and click.inspected_unit_id == -1, "right-click restart clears attack-move and inspection")
	check(not click.has_destination and click.hero_position == BattleRules.START, "right-click restart clears destination and restores position")
	return true

func test_attack_cadence_is_shared_and_frame_partition_independent() -> bool:
	var wasd: BattleRules = Encounter.create()
	var direct: BattleRules = Encounter.create()
	var attack_move: BattleRules = Encounter.create()
	Encounter.restart(direct, direct.Mode.RIGHT_CLICK)
	Encounter.restart(attack_move, attack_move.Mode.RIGHT_CLICK)
	wasd.click_unit(0)
	direct.direct_attack(0)
	attack_move.attack_move(BattleRules.START)
	wasd.advance(4.0)
	direct.advance(4.0)
	attack_move.advance(4.0)
	check(wasd.shots_released == direct.shots_released, "WASD and direct attack orders share release timing")
	check(direct.shots_released == attack_move.shots_released, "direct attack and attack-move share release timing")
	var long_step: BattleRules = Encounter.create()
	long_step.click_unit(0)
	var short_steps: BattleRules = Encounter.create()
	short_steps.click_unit(0)
	long_step.advance(4.0)
	for index: int in 400:
		short_steps.advance(0.01)
	check(long_step.shots_released == short_steps.shots_released, "elapsed-time partition cannot grant extra releases")
	check(long_step.units[0].health == short_steps.units[0].health, "elapsed-time partition preserves damage")
	return true

func test_keyboard_movement() -> bool:
	var battle: BattleRules = Encounter.create()
	check(battle.hero_position == Vector2(0, 4), "hero begins at the comparison start")
	Encounter.restart(battle, battle.Mode.WASD)
	battle.steer(Vector2.RIGHT)
	battle.advance(1.0)
	check(battle.hero_position.is_equal_approx(Vector2(5, 4)), "one second of steering moves five metres")
	battle.steer(Vector2.ZERO)
	battle.advance(1.0)
	check(battle.hero_position.is_equal_approx(Vector2(5, 4)), "release stops keyboard movement")
	return true

func test_clicked_destination() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.move_to(Vector2(3, 0))
	battle.advance(0.5)
	check(battle.hero_position.is_equal_approx(Vector2(1.5, 2)), "clicked movement uses the same five metres per second")
	battle.advance(10.0)
	check(battle.hero_position.is_equal_approx(Vector2(3, 0)), "hero stops at the clicked point without overshooting")
	battle.advance(1.0)
	check(not battle.has_destination, "arrival consumes the movement order")
	return true

func test_restart_clears_orders() -> bool:
	var battle: BattleRules = Encounter.create()
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.move_to(Vector2(10, -4))
	battle.advance(0.2)
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	check(battle.hero_position == Vector2(0, 4), "restart restores the shared start")
	check(battle.mode == battle.Mode.RIGHT_CLICK, "restart retains the explicitly selected mode")
	check(not battle.has_destination, "restart clears the previous destination")
	battle.advance(3.0)
	check(battle.hero_position == Vector2(0, 4), "old clicked destination never resumes")
	Encounter.restart(battle, battle.Mode.WASD)
	battle.steer(Vector2.RIGHT)
	battle.advance(0.2)
	Encounter.restart(battle, battle.Mode.WASD)
	battle.advance(1.0)
	check(battle.hero_position == Vector2(0, 4), "restart clears stored steering")
	return true

func test_modes_and_visible_ground() -> bool:
	var battle: BattleRules = Encounter.create()
	battle.move_to(Vector2(6, 4))
	battle.advance(1.0)
	check(battle.hero_position == Vector2(0, 4), "WASD ignores clicked movement")
	battle.steer(Vector2(1, -1))
	battle.advance(1.0)
	check(is_equal_approx(battle.hero_position.distance_to(Vector2(0, 4)), 5.0), "diagonal steering has the same speed")
	Encounter.restart(battle, battle.Mode.RIGHT_CLICK)
	battle.steer(Vector2.RIGHT)
	battle.advance(1.0)
	check(battle.hero_position == Vector2(0, 4), "right-click mode ignores keyboard steering")
	battle.move_to(Vector2(100, 100))
	battle.advance(100.0)
	check(battle.hero_position == Vector2(13, 9), "destinations stay on the visible open ground")
	Encounter.restart(battle, battle.Mode.WASD)
	battle.steer(Vector2.LEFT)
	battle.advance(100.0)
	check(battle.hero_position == Vector2(-13, 4), "keyboard steering stays on the same ground")
	return true
