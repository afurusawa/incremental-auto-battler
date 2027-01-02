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

func press(key: Key, unicode: int = 0) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.unicode = unicode
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)

func aim(point: Vector3) -> void:
	var event := InputEventMouseMotion.new()
	event.position = scene.camera.unproject_position(point)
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
	check("Unavailable" in scene.burst_status.text, "victory disables burst readiness")
	await capture("01-victory")
	scene.windup.value = 0.4
	press(KEY_2)
	press(KEY_R)
	await process_frame
	check(scene.battle.units.size() == 3 and scene.battle.units[1].health == scene.lane_tuning.base_health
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
	check(scene.unit_views.size() == 12, "scene creates a pickable view for every spawned troop")
	scene.battle.hero_unit.health = 1
	scene.battle.units[6].position = scene.battle.hero_position
	scene.battle.units[3].position = Vector2(-10, -7)
	await create_timer(0.1).timeout
	check(scene.battle.hero_unit.health == 0 and "HERO DEFEATED" in scene.battle_status.text,
		"scene shows hero defeat and the respawn countdown")
	check(not scene.unit_views[BattleRules.HERO].visible, "defeated hero disappears from the battlefield")
	check("Unavailable" in scene.burst_status.text, "respawn delay disables burst readiness")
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
	for unit: BattleRules.Unit in scene.battle.units:
		if unit.team == BattleRules.Team.ALLY and unit.is_troop():
			unit.health = 0
	await create_timer(0.2).timeout
	check(scene.battle.outcome == BattleRules.Outcome.DEFEAT and "DEFEAT" in scene.battle_status.text,
		"enemy melee damage shows defeat when the home base falls")
	await capture("05-defeat")
	press(KEY_R)
	await process_frame
	check(scene.battle.outcome == BattleRules.Outcome.PLAYING and scene.battle.units.size() == 3,
		"restart from defeat returns to the same initial battle")
	await capture("06-fresh-battle")
	await test_burst_inputs()
	await test_rally_inputs()
	await test_ranged_dodge_inputs()
	await test_marksman_projectile_views()
	scene.free()
	print("Lane scene: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func test_burst_inputs() -> void:
	await fresh()
	scene.battle.hero_position = Vector2(0, -3)
	await physics_frame
	await process_frame
	click(Vector3(0, 1.1, -7))
	var steering := InputEventKey.new()
	steering.physical_keycode = KEY_A
	steering.pressed = true
	Input.parse_input_event(steering)
	await create_timer(0.08).timeout
	var start_x: float = scene.battle.hero_position.x
	var invalid := Vector3(10, 0, 0)
	aim(invalid)
	press(KEY_Q)
	check(scene.battle.burst_aiming and scene.ability_preview.visible and "Out of range" in scene.burst_status.text,
		"Q follows the pointer with an invalid preview beyond range")
	check(scene.ability_preview.position.distance_to(invalid) < 0.05, "the preview projects to the aimed ground point")
	click(invalid)
	check(scene.battle.burst_aiming and scene.battle.burst_cooldown_remaining() == 0.0,
		"invalid click leaves the WASD preview open")
	await capture("07-burst-out-of-range")
	press(KEY_ESCAPE)
	check(not scene.battle.burst_aiming, "Escape cancels WASD preview")
	press(KEY_Q)
	click(Vector3(1, 0, 0), true)
	check(not scene.battle.burst_aiming and scene.battle.is_moving(), "right-click cancels WASD aim while A steers")
	var point := Vector3(-0.7, 0, -3)
	aim(point)
	press(KEY_Q)
	await create_timer(0.08).timeout
	await capture("08-burst-wasd-aim")
	click(point)
	check(scene.burst_impact.visible and scene.battle.burst_cooldown_remaining() > 0.0
		and scene.battle.inspected_unit_id == BattleRules.ENEMY_BASE
		and scene.battle.attack_target_id == BattleRules.ENEMY_BASE, "WASD burst preserves inspection and the attack target")
	await capture("09-burst-impact")
	await create_timer(0.08).timeout
	check(scene.battle.hero_position.x < start_x and scene.battle.is_moving(),
		"holding A moves the WASD hero through aiming and casting")
	await create_timer(0.25).timeout
	var expected_health: int = scene.lane_tuning.base_health - BattleRules.DAMAGE
	check(scene.battle.units[BattleRules.ENEMY_BASE].health == expected_health and scene.battle.is_moving(),
		"the selected enemy takes basic attack damage while the WASD hero aims, casts, and moves")
	steering = steering.duplicate()
	steering.pressed = false
	Input.parse_input_event(steering)
	press(KEY_Q)
	check(not scene.battle.burst_aiming, "Q cannot rearm burst during cooldown")

	press(KEY_2)
	press(KEY_R)
	var destination := Vector3(8, 0, 0)
	click(destination, true)
	var start: Vector2 = scene.battle.hero_position
	press(KEY_Q)
	await create_timer(0.12).timeout
	check(scene.battle.hero_position.distance_to(start) > 0.25 and scene.battle.has_destination,
		"click-mode hero keeps following its destination while aiming")
	press(KEY_ESCAPE)
	check(not scene.battle.burst_aiming and scene.battle.destination == Vector2(8, 0), "Escape preserves the click-mode route")
	press(KEY_Q)
	press(KEY_A)
	click(destination)
	check(not scene.battle.burst_aiming and scene.battle.order == BattleRules.Order.ATTACK_MOVE,
		"Q then A then ground click issues attack-move")
	press(KEY_Q)
	click(Vector3(-8, 0, 0), true)
	check(not scene.battle.burst_aiming and scene.battle.order == BattleRules.Order.MOVE
		and scene.battle.destination.x < -7.9, "right-click cancels aim and replaces the ground order")
	press(KEY_Q)
	click(Vector3(0.8, 0, -7), true)
	check(not scene.battle.burst_aiming and scene.battle.order == BattleRules.Order.DIRECT_TARGET
		and scene.battle.attack_target_id == BattleRules.ENEMY_BASE,
		"right-click cancels aim and pursues an enemy picked by its footprint")

	scene.battle.hero_position = Vector2(0, -2)
	await physics_frame
	await process_frame
	var enemy_health: int = scene.battle.units[BattleRules.ENEMY_BASE].health
	var footprint := Vector3(0.8, 0, -7)
	var body := Vector3(0, 1.1, -7)
	press(KEY_A)
	aim(footprint)
	press(KEY_Q)
	check(scene.ability_preview.position.distance_to(footprint) < 0.05 and "Left-click to cast" in scene.burst_status.text,
		"the valid preview follows the pointer over the footprint")
	await capture("10-burst-click-aim")
	click(footprint)
	check(not scene.attack_move_armed and scene.battle.units[BattleRules.ENEMY_BASE].health == enemy_health - 45
		and scene.burst_impact.position.x > 0.7 and scene.battle.order == BattleRules.Order.DIRECT_TARGET,
		"A then Q casts at the pointed footprint and keeps the existing attack order")
	press(KEY_R)
	check(not scene.burst_impact.visible and scene.battle.burst_cooldown_remaining() == 0.0,
		"restart clears the impact and restores burst readiness")
	scene.battle.hero_position = Vector2(0, -2)
	aim(body)
	press(KEY_Q)
	click(body)
	check(scene.burst_impact.visible and scene.battle.inspected_unit_id == -1
		and absf(scene.burst_impact.position.z + 7.0) > 0.1,
		"body click casts at the ground ray rather than the unit center")
	press(KEY_R)
	click(destination, true)
	press(KEY_Q)
	click(Vector3(1, 0, 1))
	start = scene.battle.hero_position
	await create_timer(0.12).timeout
	check(scene.burst_impact.visible and scene.battle.hero_position.distance_to(start) > 0.25
		and scene.battle.order == BattleRules.Order.MOVE, "confirmed burst leaves click-mode movement running")
	press(KEY_A)
	press(KEY_Q)
	click(Vector3(-8, 0, 0))
	check(not scene.attack_move_armed and not scene.battle.burst_aiming
		and scene.battle.order == BattleRules.Order.MOVE and scene.battle.destination.x > 7.9,
		"Q during cooldown disarms A and leaves the existing route")
	press(KEY_R)
	var field: LineEdit = scene.windup.get_line_edit()
	field.grab_focus()
	press(KEY_Q)
	press(KEY_A)
	field.select_all()
	press(KEY_0, 48)
	press(KEY_PERIOD, 46)
	press(KEY_3, 51)
	press(KEY_0, 48)
	press(KEY_ENTER)
	await process_frame
	check(not scene.battle.burst_aiming and not scene.attack_move_armed
		and is_equal_approx(scene.battle.attack_windup, 0.3),
		"wind-up editing accepts a number without arming a gameplay command")

func test_rally_inputs() -> void:
	for mode_key: int in [KEY_1, KEY_2]:
		press(mode_key)
		press(KEY_R)
		scene.battle.advance(2.01)
		scene.battle.hero_position = Vector2(0, 2)
		for index: int in range(3, 6):
			scene.battle.units[index].position.y = 0.0
		await physics_frame
		await process_frame
		var ally_id: int = 3
		var ally: BattleRules.Unit = scene.battle.units[ally_id]
		var footprint := Vector3(ally.position.x - 0.75, 0, ally.position.y)
		var body := Vector3(ally.position.x, 0.8, ally.position.y)
		var enemy := Vector3(0.8, 0, -7)
		var click_mode: bool = mode_key == KEY_2
		click(enemy, click_mode)
		click(body)
		check(scene.battle.inspected_unit_id == ally_id
			and scene.battle.attack_target_id == BattleRules.ENEMY_BASE,
			"ordinary ally inspection preserves the existing enemy target")
		scene.battle.clear_inspection()
		if click_mode:
			press(KEY_E)
			press(KEY_A)
			check(scene.attack_move_armed and not scene.battle.rally_aiming, "A replaces Rally")
			press(KEY_Q)
			check(scene.battle.burst_aiming and not scene.attack_move_armed, "Q replaces A")
			press(KEY_E)
			click(Vector3(8, 0, 0), true)
			check(not scene.battle.rally_aiming and scene.battle.order == BattleRules.Order.MOVE,
				"right-click cancels Rally and gives a ground move")
			press(KEY_E)
			click(enemy, true)
			check(not scene.battle.rally_aiming and scene.battle.order == BattleRules.Order.DIRECT_TARGET,
				"right-click cancels Rally and picks the enemy footprint")
		press(KEY_E)
		press(KEY_Q)
		check(scene.battle.burst_aiming and scene.battle.rally_cooldown_remaining() == 0.0,
			"Q replaces E without spending Rally")
		press(KEY_ESCAPE)
		check(not scene.ability_preview.visible and scene.battle.burst_cooldown_remaining() == 0.0,
			"Escape clears the preview without spending Burst")
		var previous_inspection: int = scene.battle.inspected_unit_id
		var invalid := Vector3(11, 0, 0)
		aim(invalid)
		press(KEY_E)
		click(invalid)
		check(scene.battle.rally_aiming and "Out of range" in scene.rally_status.text
			and scene.battle.rally_cooldown_remaining() == 0.0,
			"invalid Rally stays selected with range feedback and no cooldown")
		aim(footprint)
		press(KEY_E)
		check(scene.ability_preview.visible and "Left-click to cast" in scene.rally_status.text,
			"E previews valid placement over the allied footprint")
		var mode_name: String = "right-click" if click_mode else "wasd"
		var steering := InputEventKey.new()
		steering.physical_keycode = KEY_D
		steering.pressed = true
		if not click_mode:
			Input.parse_input_event(steering)
		var aim_start: Vector2 = scene.battle.hero_position
		await create_timer(0.10).timeout
		check(scene.battle.hero_position.distance_to(aim_start) > 0.15, "hero keeps moving while aiming Rally")
		await capture("11-rally-preview-" + mode_name)
		body = Vector3(ally.position.x, 0.8, ally.position.y)
		click(body if click_mode else footprint)
		check(scene.unit_views[ally_id].protection_label.visible
			and scene.battle.inspected_unit_id == previous_inspection
			and scene.battle.attack_target_id == BattleRules.ENEMY_BASE,
			"%s Rally confirms over the ally and marks protection while preserving orders" % mode_name)
		await capture("12-rally-protected-" + mode_name)
		var cast_start: Vector2 = scene.battle.hero_position
		await create_timer(0.10).timeout
		check(scene.battle.hero_position.distance_to(cast_start) > 0.15, "hero keeps moving after confirming Rally")
		if not click_mode:
			steering = steering.duplicate()
			steering.pressed = false
			Input.parse_input_event(steering)
		press(KEY_Q)
		press(KEY_R)
		check(not scene.ability_preview.visible and scene.battle.units.size() == 3
			and scene.battle.rally_cooldown_remaining() == 0.0
			and is_equal_approx(scene.battle.attack_windup, 0.3),
			"restart clears Rally and pending Burst while retaining live wind-up tuning")


func test_ranged_dodge_inputs() -> void:
	for right_click: bool in [false, true]:
		await fresh()
		if right_click:
			press(KEY_2)
			press(KEY_R)
			scene.windup.value = 0.4
		var battle: BattleRules = scene.battle
		battle.hero_position = Vector2(4, 2)
		battle.advance(2.75)
		var attacker_id: int = battle.ranged_attacker_id
		var attacker: BattleRules.Unit = battle.units[attacker_id]
		# Put another unit beside the Bombardier so the footprint click has a competing body nearby.
		battle.units[6].position = attacker.position + Vector2(-1.1, 0)
		await physics_frame
		await process_frame
		var footprint := Vector3(attacker.position.x + 0.75, 0, attacker.position.y)
		click(footprint)
		check(battle.inspected_unit_id == attacker_id and "Ranged" in scene.inspector.text,
			"the Bombardier's hidden footprint is pickable beside another unit")
		if right_click:
			check(battle.attack_target_id == -1, "right-click mode left-click only inspects the Bombardier")
			press(KEY_A)
			click(footprint)
			check(battle.order == BattleRules.Order.DIRECT_TARGET and battle.attack_target_id == attacker_id,
				"A-clicking the Bombardier footprint gives a direct attack")
		check(battle.attack_target_id == attacker_id, "the Bombardier is a valid explicit target")
		var warning: BattleRules.RangedWarning = battle.ranged_warning
		check(warning != null and scene.danger_area.visible and "INCOMING SHOT" in scene.battle_status.text,
			"the active warning shows the world-space danger circle and HUD countdown")
		if warning == null:
			continue
		check(is_equal_approx(warning.impact_at, 4.0)
			and is_equal_approx(scene.danger_area.scale.x, warning.radius),
			"both wind-up settings show the same warning duration and damage radius")
		var mode_name: String = "right-click" if right_click else "wasd"
		check(scene.ranged_projectile.visible, "the Bombardier launches a visible projectile during the warning")
		var launch_position: Vector3 = scene.ranged_projectile.position
		await capture("13-warning-" + mode_name)
		var steering := InputEventKey.new()
		steering.physical_keycode = KEY_D
		steering.pressed = true
		var released_before_escape: int = battle.shots_released
		if right_click:
			click(Vector3(9, 0, 2), true)
			check(battle.order == BattleRules.Order.MOVE and battle.attack_target_id == -1,
				"ground escape replaces the direct attack with a plain move")
		else:
			Input.parse_input_event(steering)
		await create_timer(0.58).timeout
		if not right_click:
			steering = steering.duplicate()
			steering.pressed = false
			Input.parse_input_event(steering)
			check(battle.shots_released > released_before_escape and battle.attack_target_id == attacker_id,
				"WASD releases a basic attack while dodging and keeps its target")
		else:
			check(battle.shots_released == released_before_escape,
				"the ground escape releases no new shot")
		check(battle.hero_position.distance_to(warning.center) > warning.radius and scene.danger_area.visible,
			"the hero clears the marked circle before impact")
		check(scene.ranged_projectile.visible and scene.ranged_projectile.position.distance_to(launch_position) > 1.0,
			"the projectile travels toward the fixed danger area as the hero dodges")
		await capture("14-dodge-" + mode_name)
		await create_timer(0.75).timeout
		check(battle.elapsed >= warning.impact_at and battle.hero_unit.health == 150 and not scene.danger_area.visible
			and not scene.ranged_projectile.visible,
			"the dodge preserves full health and both warning and projectile clear at impact")
		if right_click:
			click(footprint, true)
			check(battle.order == BattleRules.Order.DIRECT_TARGET and battle.attack_target_id == attacker_id,
				"contextual right-click on the footprint resumes direct attack")
			await create_timer(1.15).timeout
			check(battle.shots_released > released_before_escape and attacker.health < attacker.max_health,
				"the explicit attack resumes and lands with the changed wind-up")


func test_marksman_projectile_views() -> void:
	await fresh()
	var battle: BattleRules = scene.battle
	battle.hero_position = Vector2(13, 9)
	battle.advance(2.01)
	for unit: BattleRules.Unit in battle.units:
		if unit.kind == BattleRules.Kind.MARKSMAN:
			unit.position = Vector2(-9, 2 if unit.team == BattleRules.Team.ALLY else -2)
	await create_timer(0.07).timeout
	await process_frame
	check(scene.projectile_views.size() >= 2 and scene.projectile_views[0].visible
		and scene.projectile_views[1].visible, "both Marksman projectiles are visible at once")
	await capture("15-marksman-projectiles")
	press(KEY_R)
	for view: MeshInstance3D in scene.projectile_views:
		check(not view.visible, "restart hides the active Marksman shots")
