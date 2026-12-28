extends SceneTree

const BattleRules = preload("res://battle/battle.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var tests: Array[StringName] = [
		&"test_keyboard_movement", &"test_clicked_destination", &"test_restart_clears_orders",
		&"test_modes_and_visible_ground",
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
