extends SceneTree
## Controlled lane fixtures exercise the real scene, input adapter, HUD and physics loop.
## --capture writes rendered viewport evidence; headless runs verify state and HUD text.

const BattleRules = preload("res://battle/battle.gd")
var scene: Node
var passed: int = 0
var failed: int = 0
var evidence: String

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + message)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)

func click(point: Vector3, right: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = scene.camera.unproject_position(point)
	event.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)

func capture(name: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(evidence.path_join(name + ".png"))

func fresh() -> void:
	if is_instance_valid(scene):
		scene.free()
	scene = load("res://scenes/movement.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	press(KEY_ENTER)

func _run() -> void:
	root.size = Vector2i(1152, 720)
	evidence = ProjectSettings.globalize_path("res://../.scratch/lane-scene/%d" % Time.get_unix_time_from_system())
	DirAccess.make_dir_recursive_absolute(evidence)
	print("Scene evidence: " + evidence)
	await fresh()
	# A one-shot base fixture proves the real WASD click, release, damage and result HUD.
	scene.battle.units[BattleRules.ENEMY_BASE].health = 25
	scene.battle.hero_position = Vector2(0, -4)
	await physics_frame
	await process_frame
	click(Vector3(0, 1.1, -7))
	await create_timer(0.5).timeout
	check(scene.battle.outcome == BattleRules.Outcome.VICTORY and "VICTORY" in scene.battle_status.text,
		"the playable scene displays victory after a clicked enemy base takes lethal hero damage")
	await capture("01-victory")
	scene.windup.value = 0.4
	press(KEY_2)
	press(KEY_R)
	await process_frame
	check(scene.battle.units.size() == 3 and scene.battle.units[1].health == 900
		and scene.battle.attack_windup == 0.4 and scene.battle.inspected_unit_id == -1,
		"scene restart removes troops and inspection, restores bases, and retains wind-up across modes")
	await capture("02-restart")
	click(Vector3(0, 0.8, 4))
	await process_frame
	check(scene.battle.inspected_unit_id == BattleRules.HERO and "25 dmg" in scene.inspector.text,
		"hero body inspection shows its team, health and combat stats")
	await capture("02b-hero-inspection")

	# One real spawned enemy is placed at the hero for a reproducible defeat/respawn fixture.
	await fresh()
	await create_timer(2.15).timeout
	check(scene.unit_views.size() == 9, "scene creates a pickable view for every spawned troop")
	scene.battle.hero_unit.health = 1
	scene.battle.units[6].position = scene.battle.hero_position
	scene.battle.units[3].position = Vector2(-10, -7)
	await create_timer(0.1).timeout
	check(scene.battle.hero_unit.health == 0 and "HERO DEFEATED" in scene.battle_status.text,
		"scene shows hero defeat and the respawn countdown")
	check(not scene.unit_views[BattleRules.HERO].visible, "defeated hero disappears from the battlefield")
	await capture("03-hero-defeated")
	# Remove the fixture's attacker from home before the hero returns.
	scene.battle.units[6].position = Vector2(12, -7)
	var respawn_at: float = scene.battle.respawn_at
	while scene.battle.elapsed < respawn_at - 0.05:
		await physics_frame
	await create_timer(0.1).timeout
	check(scene.battle.hero_unit.health == 150 and scene.battle.hero_position == BattleRules.START,
		"the scene restores the full-health hero at home after the delay")
	check(scene.battle.elapsed > 6.0 and scene.battle.waves_spawned == 1,
		"respawn preserves the battle clock and existing wave rather than restarting")
	await capture("04-respawn")

	# A spawned enemy placed at home proves the opposite result through the same melee rules.
	scene.battle.units[BattleRules.ALLY_BASE].health = 10
	scene.battle.hero_position = Vector2(-12, 7)
	scene.battle.units[6].position = Vector2(0, 6)
	for index: int in [3, 4, 5]:
		scene.battle.units[index].health = 0
	await create_timer(0.2).timeout
	check(scene.battle.outcome == BattleRules.Outcome.DEFEAT and "DEFEAT" in scene.battle_status.text,
		"enemy melee damage shows defeat when the home base falls")
	await capture("05-defeat")
	press(KEY_R)
	await process_frame
	check(scene.battle.outcome == BattleRules.Outcome.PLAYING and scene.battle.units.size() == 3,
		"restart from defeat returns to the same initial battle")
	await capture("06-fresh-battle")
	scene.free()
	print("Lane scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
