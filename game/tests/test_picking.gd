extends SceneTree
## Exercise real camera projection and scene input against observable orders.

const BattleRules = preload("res://battle/battle.gd")
const Encounter = preload("res://tests/encounter_fixture.gd")
var scene: Node
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)
	if key in [KEY_ENTER, KEY_R]:
		Encounter.restart(scene.battle, scene.chosen_mode)
	await physics_frame
	await process_frame

func click_at(point: Vector3, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var camera: Camera3D = scene.get_node("Camera3D")
	var event := InputEventMouseButton.new()
	event.position = camera.unproject_position(point)
	event.button_index = button
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)
	await physics_frame
	await process_frame

func capture(name: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	var directory: String = ProjectSettings.globalize_path("res://../.scratch/picking-ui")
	DirAccess.make_dir_recursive_absolute(directory)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(directory.path_join(name + ".png"))

func _run() -> void:
	root.size = Vector2i(1152, 720)
	scene = load("res://scenes/movement.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await press(KEY_ENTER)
	await physics_frame
	await process_frame
	# 0.8m from A's center is inside the 0.9m ring, outside the old 0.65m rectangle.
	await click_at(Vector3(-2.2, 0.04, 0))
	check(scene.battle.inspected_unit_id == 0 and scene.battle.attack_target_id == 0,
		"WASD footprint click inspects and targets the enemy")
	await capture("01-wasd-footprint")
	await click_at(Vector3(-2.05, 0.04, 0))
	check(scene.battle.inspected_unit_id == -1 and scene.battle.attack_target_id == 0,
		"ground beyond the ring clears inspection while retaining WASD target")
	await press(KEY_2)
	await press(KEY_R)
	await physics_frame
	await click_at(Vector3(-2.2, 0.04, 0))
	check(scene.battle.inspected_unit_id == 0 and scene.battle.attack_target_id == -1,
		"right-click mode footprint click only inspects")
	await capture("02-inspection-footprint")
	await click_at(Vector3(-2.2, 0.04, 0), MOUSE_BUTTON_RIGHT)
	check(scene.battle.attack_target_id == 0 and scene.battle.order == BattleRules.Order.DIRECT_TARGET,
		"right-click near the unit issues a direct attack instead of a ground move")
	await press(KEY_R)
	await press(KEY_A)
	await click_at(Vector3(-2.2, 0.04, 0))
	check(scene.battle.attack_target_id == 0 and scene.battle.order == BattleRules.Order.DIRECT_TARGET,
		"A-click uses the same enlarged target area")
	await capture("03-a-click-footprint")
	await press(KEY_R)
	await click_at(Vector3(-2.05, 0.04, 0), MOUSE_BUTTON_RIGHT)
	check(scene.battle.attack_target_id == -1 and scene.battle.order == BattleRules.Order.MOVE,
		"right-click outside the ring remains a ground movement order")
	await press(KEY_R)
	scene.battle.units[0].position = Vector2(-0.5, -0.55)
	scene.battle.units[1].position = Vector2.ZERO
	scene.battle.units[1].kind = BattleRules.Kind.RANGED
	await physics_frame
	await process_frame
	await click_at(Vector3(0, 0.8, 0))
	check(scene.battle.inspected_unit_id == 1,
		"a direct Bombardier body click beats a neighboring footprint even when that footprint is closer")
	await capture("04-body-priority")
	scene.battle.units[0].position = Vector2(0, 1)
	scene.battle.units[1].position = Vector2(0.8, 1)
	await physics_frame
	await process_frame
	await click_at(Vector3(0.5, 0.04, 1.7))
	check(scene.battle.inspected_unit_id == 1,
		"overlapping footprints choose the nearest center rather than the first unit")
	await capture("05-overlapping-footprints")
	scene.battle.units[1].visible = false
	await physics_frame
	await process_frame
	await click_at(Vector3(0.5, 0.04, 1.7))
	check(scene.battle.inspected_unit_id == 0, "invisible units do not intercept a footprint click")
	scene.battle.units[0].position = Vector2.ZERO
	scene.battle.units[1].position = Vector2(0, 0.3)
	scene.battle.units[1].visible = true
	await physics_frame
	await process_frame
	await click_at(Vector3(0, 0.8, 0.3))
	check(scene.battle.inspected_unit_id == 1, "overlapping bodies choose the one closest to the camera")
	print("Picking: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
