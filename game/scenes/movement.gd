extends Node3D
## Translates real input into the same Battle rules used by the scenarios.

const BattleRules = preload("res://battle/battle.gd")
const UnitView = preload("res://scenes/unit_view.gd")
const BURST_VALID: Color = Color(0.3, 0.85, 1.0, 0.38)
const INVALID_PLACEMENT: Color = Color(1.0, 0.29, 0.24, 0.38)
const RALLY_VALID: Color = Color(0.27, 1.0, 0.52, 0.38)
const BURST_IMPACT: Color = Color(1.0, 0.65, 0.2, 0.65)

@export var lane_tuning: BattleRules.LaneTuning = BattleRules.LaneTuning.new()

var battle: BattleRules = BattleRules.new()
var chosen_mode: BattleRules.Mode = BattleRules.Mode.WASD
var running: bool = false
var attempt: int = 0
var attack_move_armed: bool:
	get:
		return battle.click_command == BattleRules.ClickCommand.ATTACK_MOVE
var unit_views: Array[UnitView] = []
var release_until: float = 0.0
var observed_releases: int = 0
var muzzle: MeshInstance3D
var projectile_views: Array[MeshInstance3D] = []
var ability_preview: MeshInstance3D
var ranged_projectile: MeshInstance3D
var danger_area: MeshInstance3D
var danger_outline: MeshInstance3D
var burst_impact: MeshInstance3D
var burst_impact_remaining: float = 0.0
var preview_material: StandardMaterial3D
var pointer_position: Vector2

@onready var hero: Node3D = $Hero
@onready var destination: Node3D = $Destination
@onready var camera: Camera3D = $Camera3D
@onready var wasd: Button = %Wasd
@onready var click_mode: Button = %RightClick
@onready var start: Button = %Start
@onready var status: Label = %Status
@onready var hint: Label = %Hint
@onready var combat: Label = %Combat
@onready var inspector: Label = %Details
@onready var attack_stats: Label = %Subtitle
@onready var windup: SpinBox = %Windup
@onready var reset_windup: Button = %ResetWindup
@onready var battle_status: Label = %BattleStatus
@onready var burst_status: Label = %BurstStatus
@onready var rally_status: Label = %RallyStatus

func _ready() -> void:
	camera.look_at(Vector3.ZERO)
	pointer_position = get_viewport().get_mouse_position()
	battle.tuning = lane_tuning
	battle.restart(chosen_mode)
	$Hero/Body.hide()
	$Hero/Visor.hide()
	_add_grid()
	_add_encounter()
	ability_preview = _add_ground_disc(BURST_VALID)
	preview_material = ability_preview.material_override as StandardMaterial3D
	burst_impact = _add_ground_disc(BURST_IMPACT)
	danger_area = _add_ground_disc(Color(1.0, 0.17, 0.1, 0.36))
	danger_outline = MeshInstance3D.new()
	var outline := TorusMesh.new()
	outline.inner_radius = 0.95
	outline.outer_radius = 1.0
	danger_outline.mesh = outline
	var outline_material := StandardMaterial3D.new()
	outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline_material.albedo_color = Color(1.0, 0.29, 0.12)
	danger_outline.material_override = outline_material
	danger_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	danger_area.add_child(danger_outline)
	wasd.pressed.connect(_choose.bind(BattleRules.Mode.WASD))
	click_mode.pressed.connect(_choose.bind(BattleRules.Mode.RIGHT_CLICK))
	start.pressed.connect(_restart)
	windup.max_value = BattleRules.ATTACK_INTERVAL
	windup.value = battle.attack_windup
	windup.value_changed.connect(_set_windup)
	windup.get_line_edit().text_submitted.connect(_finish_windup_edit)
	reset_windup.pressed.connect(_reset_windup)
	_set_windup(windup.value)
	_choose(BattleRules.Mode.WASD)
	start.grab_focus()
	_present()
	print("Combat ready: choose WASD or Right-click, then Start.")

func _choose(mode: BattleRules.Mode) -> void:
	chosen_mode = mode
	wasd.set_pressed_no_signal(mode == BattleRules.Mode.WASD)
	click_mode.set_pressed_no_signal(mode == BattleRules.Mode.RIGHT_CLICK)
	_update_controls()

func _restart() -> void:
	battle.restart(chosen_mode)
	release_until = 0.0
	observed_releases = 0
	burst_impact_remaining = 0.0
	running = true
	attempt += 1
	_update_controls()
	_present()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer_position = (event as InputEventMouse).position
	if _editing_windup():
		return
	if not event is InputEventKey or event.is_echo():
		return
	if event.is_action_pressed("choose_wasd"):
		_choose(BattleRules.Mode.WASD)
	elif event.is_action_pressed("choose_click"):
		_choose(BattleRules.Mode.RIGHT_CLICK)
	elif event.is_action_pressed("restart_attempt") or event.is_action_pressed("start_attempt"):
		_restart()
	elif running and event.is_action_pressed("select_burst"):
		battle.select_burst()
		_present()
	elif running and event.is_action_pressed("select_rally"):
		battle.select_rally()
		_present()
	elif running and battle.mode == BattleRules.Mode.RIGHT_CLICK and event.is_action_pressed("attack_move"):
		battle.arm_attack_move()
		_present()
	elif battle.click_command != BattleRules.ClickCommand.NONE and event.is_action_pressed("cancel_command"):
		battle.cancel_click_command()
		_present()
	else:
		return
	get_viewport().set_input_as_handled()

func _editing_windup() -> bool:
	return windup.get_line_edit().has_focus()

func _set_windup(seconds: float) -> void:
	battle.attack_windup = seconds
	attack_stats.text = "%.1fm range  /  %.2fs wind-up  /  %.1fs attack interval  /  %d damage" % [
		BattleRules.ATTACK_RANGE, battle.attack_windup, BattleRules.ATTACK_INTERVAL, BattleRules.DAMAGE,
	]

func _reset_windup() -> void:
	windup.value = BattleRules.DEFAULT_WINDUP
	reset_windup.release_focus()

func _finish_windup_edit(_text: String) -> void:
	windup.get_line_edit().release_focus()

func _add_grid() -> void:
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.28, 0.38, 0.4)
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for x: int in range(-14, 15, 2):
		mesh.surface_add_vertex(Vector3(x, 0.012, -10))
		mesh.surface_add_vertex(Vector3(x, 0.012, 10))
	for z: int in range(-10, 11, 2):
		mesh.surface_add_vertex(Vector3(-14, 0.012, z))
		mesh.surface_add_vertex(Vector3(14, 0.012, z))
	mesh.surface_end()
	var grid := MeshInstance3D.new()
	grid.name = "GroundGrid"
	grid.mesh = mesh
	add_child(grid)

func _unhandled_input(event: InputEvent) -> void:
	if not running or not event is InputEventMouseButton or not event.pressed:
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index == MOUSE_BUTTON_LEFT:
		_handle_left_click(mouse.position)
		get_viewport().set_input_as_handled()
	elif mouse.button_index == MOUSE_BUTTON_RIGHT and (battle.burst_aiming or battle.rally_aiming or battle.mode == BattleRules.Mode.RIGHT_CLICK):
		_handle_right_click(mouse.position)
		get_viewport().set_input_as_handled()

func _handle_left_click(screen_point: Vector2) -> void:
	windup.get_line_edit().release_focus()
	if battle.burst_aiming or battle.rally_aiming:
		var placement: Variant = _project_ground(screen_point)
		if placement != null:
			var point := Vector2(placement.x, placement.z)
			if battle.rally_aiming:
				battle.confirm_rally(point)
			elif battle.confirm_burst(point):
				burst_impact.position = placement + Vector3(0, 0.04, 0)
				burst_impact_remaining = 0.45
		_present()
		return
	var unit_id: int = _unit_at(screen_point)
	var point: Variant = _ground_point(screen_point) if unit_id < 0 else null
	if attack_move_armed:
		battle.cancel_click_command()
		if unit_id >= 0:
			if not battle.direct_attack(unit_id):
				battle.click_unit(unit_id)
		elif point != null:
			battle.attack_move(Vector2(point.x, point.z))
		else:
			battle.clear_inspection()
	elif unit_id >= 0:
		battle.click_unit(unit_id)
	else:
		battle.clear_inspection()
	_present()

func _handle_right_click(screen_point: Vector2) -> void:
	windup.get_line_edit().release_focus()
	battle.cancel_click_command()
	if battle.mode != BattleRules.Mode.RIGHT_CLICK:
		_present()
		return
	var unit_id: int = _unit_at(screen_point)
	if unit_id >= 0:
		battle.direct_attack(unit_id)
	else:
		var point: Variant = _ground_point(screen_point)
		if point != null:
			battle.move_to(Vector2(point.x, point.z))
	_present()

func _unit_at(screen_point: Vector2) -> int:
	var body_id: int = -1
	var footprint_id: int = -1
	var nearest_body: float = INF
	var nearest_footprint: float = INF
	for index: int in unit_views.size():
		if not unit_views[index].visible:
			continue
		var body_distance: float = unit_views[index].body_hit_distance(screen_point, camera)
		if body_distance < nearest_body:
			nearest_body = body_distance
			body_id = index
		var footprint_distance: float = unit_views[index].footprint_distance_squared(screen_point, camera)
		if footprint_distance < nearest_footprint:
			nearest_footprint = footprint_distance
			footprint_id = index
	return body_id if body_id >= 0 else footprint_id

func _ground_point(screen_point: Vector2) -> Variant:
	var point: Variant = _project_ground(screen_point)
	if point == null or absf(point.x) > BattleRules.GROUND_LIMIT.x or absf(point.z) > BattleRules.GROUND_LIMIT.y:
		return null
	return point

func _project_ground(screen_point: Vector2) -> Variant:
	var ray_origin: Vector3 = camera.project_ray_origin(screen_point)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_point)
	return Plane(Vector3.UP, 0.0).intersects_ray(ray_origin, ray_direction)

func _physics_process(delta: float) -> void:
	burst_impact_remaining = maxf(0.0, burst_impact_remaining - delta)
	if running:
		var steering: Vector2 = Vector2.ZERO if _editing_windup() else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		battle.steer(steering)
		battle.advance(delta)
	_present()

func _present() -> void:
	_sync_unit_views()
	hero.position = Vector3(battle.hero_position.x, 0.0, battle.hero_position.y)
	destination.visible = running and battle.has_destination
	destination.position = Vector3(battle.destination.x, 0.03, battle.destination.y)
	for index: int in unit_views.size():
		unit_views[index].present(
			battle.units[index],
			running and battle.attack_target_id == index,
			battle.inspected_unit_id == index,
			battle.elapsed,
		)
	if battle.shots_released > observed_releases:
		release_until = battle.elapsed + 0.25
	observed_releases = battle.shots_released
	muzzle.visible = running and battle.outcome == BattleRules.Outcome.PLAYING and battle.hero_unit.health > 0 and battle.elapsed < release_until
	muzzle.position = hero.position + Vector3(0, 1.45, 0)
	_present_projectiles()
	_update_inspector()
	_update_combat_message()
	_update_battle_status()
	_update_controls()
	_present_abilities()
	_present_ranged_attack()

func _present_projectiles() -> void:
	while projectile_views.size() < battle.shots.size():
		projectile_views.append(_add_projectile_sphere(0.16, Color.WHITE))
	for index: int in projectile_views.size():
		var view: MeshInstance3D = projectile_views[index]
		view.visible = running and index < battle.shots.size()
		if not view.visible:
			continue
		var shot: BattleRules.Shot = battle.shots[index]
		var source: BattleRules.Unit = battle.units[shot.source_id]
		var color: Color = Color(0.45, 0.8, 1.0) if source.team == BattleRules.Team.ALLY else Color(1.0, 0.47, 0.34)
		var material := view.material_override as StandardMaterial3D
		material.albedo_color = Color(1, 0.77, 0.12) if shot.source_id == BattleRules.HERO else color
		var progress: float = 1.0 - (shot.impact_at - battle.elapsed) / BattleRules.FLIGHT_TIME
		var aim: Vector2 = shot.destination if shot.source_id == BattleRules.HERO else battle.units[shot.target].position
		var point: Vector2 = shot.origin.lerp(aim, clampf(progress, 0.0, 1.0))
		view.position = Vector3(point.x, 1.1, point.y)

func _present_ranged_attack() -> void:
	var warning: BattleRules.RangedWarning = battle.ranged_warning
	danger_area.visible = running and warning != null
	ranged_projectile.visible = danger_area.visible
	if not danger_area.visible:
		return
	danger_area.position = Vector3(warning.center.x, 0.03, warning.center.y)
	danger_area.scale = Vector3(warning.radius, 1.0, warning.radius)
	var progress: float = inverse_lerp(warning.launched_at, warning.impact_at, battle.elapsed)
	var launch := Vector3(warning.origin.x, 1.4, warning.origin.y)
	var landing := Vector3(warning.center.x, 0.05, warning.center.y)
	ranged_projectile.position = launch.lerp(landing, progress)
	ranged_projectile.position.y += sin(progress * PI) * 1.8

func _add_ground_disc(color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var circle := CylinderMesh.new()
	circle.top_radius = 1.0
	circle.bottom_radius = 1.0
	circle.height = 0.01
	var view := MeshInstance3D.new()
	view.mesh = circle
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view

func _present_abilities() -> void:
	var burst_radius: float = battle.tuning.burst_radius
	burst_impact.scale = Vector3(burst_radius, 1.0, burst_radius)
	burst_impact.visible = burst_impact_remaining > 0.0
	ability_preview.hide()
	burst_status.text = _ability_status("BURST [Q]", battle.burst_cooldown_remaining())
	if burst_impact.visible:
		burst_status.text += "  /  CAST"
	rally_status.text = _ability_status("RALLY [E]", battle.rally_cooldown_remaining())
	if not battle.burst_aiming and not battle.rally_aiming:
		return

	var rally: bool = battle.rally_aiming
	var radius: float = battle.tuning.rally_radius if rally else burst_radius
	var point: Variant = _project_ground(pointer_position)
	var valid: bool = false
	if point != null:
		var placement := Vector2(point.x, point.z)
		valid = battle.can_place_rally(placement) if rally else battle.can_place_burst(placement)
		ability_preview.scale = Vector3(radius, 1.0, radius)
		ability_preview.position = point + Vector3(0, 0.04, 0)
		preview_material.albedo_color = (RALLY_VALID if rally else BURST_VALID) if valid else INVALID_PLACEMENT
		ability_preview.show()
	var status_label: Label = rally_status if rally else burst_status
	var shortcut: String = "RALLY [E]" if rally else "BURST [Q]"
	var instruction: String = "Left-click to cast" if valid else "Out of range"
	status_label.text = "%s  /  %s  /  Esc or right-click cancels" % [shortcut, instruction]

func _ability_status(shortcut: String, cooldown: float) -> String:
	if cooldown > 0.0000001:
		return "%s  /  %.1fs cooldown" % [shortcut, cooldown]
	if running and (battle.hero_unit.health <= 0 or battle.outcome != BattleRules.Outcome.PLAYING):
		return "%s  /  Unavailable" % shortcut
	return "%s  /  Ready" % shortcut

func _update_inspector() -> void:
	var unit_id: int = battle.inspected_unit_id
	if unit_id < 0 or unit_id >= battle.units.size():
		inspector.text = "UNIT DETAILS\nLeft-click a visible unit"
		return
	var unit: BattleRules.Unit = battle.units[unit_id]
	var side: String = "ENEMY" if unit.team == BattleRules.Team.ENEMY else "ALLY"
	inspector.text = "%s\n%s  /  %s\nHEALTH  %d / %d" % [unit.display_name, side, unit.unit_type, unit.health, unit.max_health]
	if unit.damage > 0:
		inspector.text += "\n%d dmg / %.2fm / %.1fs" % [unit.damage, unit.attack_range, unit.attack_interval]

func _update_battle_status() -> void:
	var headline: String = "Destroy the enemy base"
	if battle.outcome == BattleRules.Outcome.VICTORY:
		headline = "VICTORY / Enemy base destroyed / R to restart"
	elif battle.outcome == BattleRules.Outcome.DEFEAT:
		headline = "DEFEAT / Home base destroyed / R to restart"
	elif battle.hero_unit.health <= 0:
		headline = "HERO DEFEATED / Respawn in %.1fs / Army continues" % maxf(0.0, battle.respawn_at - battle.elapsed)
	elif battle.ranged_warning != null:
		headline = "INCOMING SHOT / Leave the red circle / %.1fs" % maxf(0.1, battle.ranged_warning.impact_at - battle.elapsed)
	var living: int = 0
	for unit: BattleRules.Unit in battle.units:
		if unit.is_troop() and unit.health > 0:
			living += 1
	battle_status.text = "%s\nHome %d / %d   |   Enemy %d / %d   |   Hero %d / %d\n%02d:%02d   Wave %d   Next in %.1fs   Troops %d" % [
		headline, battle.units[0].health, battle.units[0].max_health,
		battle.units[1].health, battle.units[1].max_health, battle.hero_unit.health, battle.hero_unit.max_health,
		int(battle.elapsed) / 60, int(battle.elapsed) % 60, battle.waves_spawned,
		maxf(0.0, battle.next_wave_at - battle.elapsed), living,
	]

func _update_combat_message() -> void:
	if not running:
		combat.text = "Choose a mode and Start. Both modes share the encounter and attack timing."
		return
	if battle.outcome != BattleRules.Outcome.PLAYING or battle.hero_unit.health <= 0:
		combat.text = "Restart [R] for a fresh battle." if battle.outcome != BattleRules.Outcome.PLAYING else "Waiting to respawn at home. Battle time and waves continue."
		return
	if attack_move_armed:
		combat.text = "ATTACK-MOVE ARMED  /  Left-click ground or enemy  /  Esc cancels"
		return
	var target: String = "none"
	if battle.attack_target_id >= 0 and battle.attack_target_id < battle.units.size():
		target = battle.units[battle.attack_target_id].display_name
	if battle.order == BattleRules.Order.MOVE:
		combat.text = "MOVING  /  Plain right-click orders do not attack  /  Target %s" % target
		return
	if battle.order == BattleRules.Order.ATTACK_MOVE and battle.attack_target_id < 0:
		combat.text = "ATTACK-MOVE  /  Moving to point  /  Attacks the first enemy in range"
		return
	var attack_state: String
	if battle.order == BattleRules.Order.NONE:
		attack_state = "No attack order"
	elif battle.order == BattleRules.Order.DIRECT_TARGET and battle.is_moving():
		attack_state = "PURSUING %s" % target
	elif battle.order == BattleRules.Order.ATTACK_MOVE:
		attack_state = "ATTACK-MOVE / Engaging %s" % target
	elif not battle.is_attacking():
		attack_state = "TARGET %s / OUT OF RANGE" % target
	elif battle.release_at >= 0.0:
		attack_state = "WIND-UP %.2fs / Target %s" % [battle.release_at - battle.elapsed, target]
	elif battle.elapsed < battle.next_attack_at:
		attack_state = "RECOVERING %.2fs / Target %s" % [battle.next_attack_at - battle.elapsed, target]
	else:
		attack_state = "READY / Target %s" % target
	if battle.elapsed < release_until:
		combat.text = "SHOT RELEASED  /  Move now  /  %s" % target
	else:
		combat.text = "%s%s" % [attack_state, " / MOVING" if battle.is_moving() else ""]

func _add_encounter() -> void:
	_sync_unit_views()
	muzzle = _add_projectile_sphere(0.32, Color(1, 0.77, 0.12))
	ranged_projectile = _add_projectile_sphere(0.32, Color(1.0, 0.38, 0.12))

func _add_projectile_sphere(radius: float, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	var view := MeshInstance3D.new()
	view.mesh = sphere
	view.material_override = material
	add_child(view)
	return view

func _sync_unit_views() -> void:
	while unit_views.size() > battle.units.size():
		var view: UnitView = unit_views.pop_back()
		view.free()
	while unit_views.size() < battle.units.size():
		var view := UnitView.new()
		add_child(view)
		unit_views.append(view)

func _update_controls() -> void:
	var chosen: String = "WASD" if chosen_mode == BattleRules.Mode.WASD else "Right-click"
	start.text = "Restart [R]" if running else "Start [Enter]"
	if not running:
		status.text = "READY  /  %s selected" % chosen
		hint.text = "Choose a mode, then Start. Unit inspection and the attack order are separate."
		return
	var active: String = "WASD" if battle.mode == BattleRules.Mode.WASD else "Right-click"
	var phase: String = "Playing" if battle.outcome == BattleRules.Outcome.PLAYING else "Finished"
	status.text = "ATTEMPT %02d  /  %s: %s  /  Next restart: %s" % [attempt, phase, active, chosen]
	if battle.mode == BattleRules.Mode.WASD:
		hint.text = "WASD: move / Click enemy: inspect + target / A moves left / R restarts"
	else:
		hint.text = "Right-click ground: move / enemy: pursue / A+click: attack-move or target / Esc: cancel / R: restart"
