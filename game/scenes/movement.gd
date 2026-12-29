extends Node3D
## Translates real input into the same Battle rules used by the scenarios.

const BattleRules = preload("res://battle/battle.gd")
const EnemyView = preload("res://scenes/enemy_view.gd")

var battle: BattleRules = BattleRules.new()
var chosen_mode: BattleRules.Mode = BattleRules.Mode.WASD
var running: bool = false
var attempt: int = 0
var enemies: Array[EnemyView] = []
var release_until: float = 0.0
var observed_releases: int = 0
var muzzle: MeshInstance3D
var projectile: MeshInstance3D

@onready var hero: Node3D = $Hero
@onready var destination: Node3D = $Destination
@onready var camera: Camera3D = $Camera3D
@onready var wasd: Button = %Wasd
@onready var click_mode: Button = %RightClick
@onready var start: Button = %Start
@onready var status: Label = %Status
@onready var hint: Label = %Hint
@onready var combat: Label = %Combat

func _ready() -> void:
	camera.look_at(Vector3.ZERO)
	_add_grid()
	_add_encounter()
	wasd.pressed.connect(_choose.bind(BattleRules.Mode.WASD))
	click_mode.pressed.connect(_choose.bind(BattleRules.Mode.RIGHT_CLICK))
	start.pressed.connect(_restart)
	_choose(BattleRules.Mode.WASD)
	start.grab_focus()
	_present()
	print("Movement ready: choose WASD or Right-click, then Start.")

func _choose(mode: BattleRules.Mode) -> void:
	chosen_mode = mode
	wasd.set_pressed_no_signal(mode == BattleRules.Mode.WASD)
	click_mode.set_pressed_no_signal(mode == BattleRules.Mode.RIGHT_CLICK)
	_update_controls()

func _restart() -> void:
	battle.restart(chosen_mode)
	release_until = 0.0
	observed_releases = 0
	running = true
	attempt += 1
	_update_controls()
	_present()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.is_echo():
		return
	if event.is_action_pressed("choose_wasd"):
		_choose(BattleRules.Mode.WASD)
	elif event.is_action_pressed("choose_click"):
		_choose(BattleRules.Mode.RIGHT_CLICK)
	elif event.is_action_pressed("restart_attempt") or event.is_action_pressed("start_attempt"):
		_restart()
	else:
		return
	get_viewport().set_input_as_handled()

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
	if event.button_index == MOUSE_BUTTON_LEFT:
		for index: int in enemies.size():
			if battle.enemies[index].health > 0 and enemies[index].contains_pointer(event.position, camera):
				battle.select_target(index)
				get_viewport().set_input_as_handled()
				return
	elif event.button_index == MOUSE_BUTTON_RIGHT and battle.mode == BattleRules.Mode.RIGHT_CLICK:
		var origin: Vector3 = camera.project_ray_origin(event.position)
		var direction: Vector3 = camera.project_ray_normal(event.position)
		var point: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
		if point != null and absf(point.x) <= 14.0 and absf(point.z) <= 10.0:
			battle.move_to(Vector2(point.x, point.z))
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if running:
		battle.steer(Input.get_vector("move_left", "move_right", "move_forward", "move_back"))
		battle.advance(delta)
	_present()

func _present() -> void:
	hero.position = Vector3(battle.hero_position.x, 0.0, battle.hero_position.y)
	destination.visible = running and battle.has_destination
	destination.position = Vector3(battle.destination.x, 0.03, battle.destination.y)
	for index: int in enemies.size():
		enemies[index].present(battle.enemies[index], running and battle.target_id == index, battle.elapsed)
	if battle.shots_released > observed_releases:
		release_until = battle.elapsed + 0.25
	observed_releases = battle.shots_released
	muzzle.visible = running and battle.elapsed < release_until
	muzzle.position = hero.position + Vector3(0, 1.45, 0)
	projectile.visible = running and not battle.shots.is_empty()
	if projectile.visible:
		var shot: BattleRules.Shot = battle.shots[0]
		var progress: float = 1.0 - (shot.impact_at - battle.elapsed) / BattleRules.FLIGHT_TIME
		var point: Vector2 = shot.origin.lerp(shot.destination, clampf(progress, 0.0, 1.0))
		projectile.position = Vector3(point.x, 1.1, point.y)
	var target: String = "—" if battle.target_id == -1 else String.chr(65 + battle.target_id)
	if not running:
		combat.text = "STOP to fire  /  LEFT-CLICK a red enemy to choose your target"
	elif battle.elapsed < release_until:
		combat.text = "SHOT RELEASED  /  Move now!  /  Target %s  /  Shots %d" % [target, battle.shots_released]
	elif battle.is_moving():
		combat.text = "MOVING  /  Automatic fire paused  /  Target %s  /  Shots %d" % [target, battle.shots_released]
	elif battle.release_at >= 0.0:
		combat.text = "WIND-UP %.2fs  /  Moving cancels this shot  /  Target %s  /  Shots %d" % [battle.release_at - battle.elapsed, target, battle.shots_released]
	elif battle.target_id == -1:
		combat.text = "NO TARGET IN RANGE  /  Move closer or restart the encounter"
	else:
		combat.text = "RECOVERING %.2fs  /  Move now!  /  Target %s  /  Shots %d" % [maxf(0.0, battle.next_attack_at - battle.elapsed), target, battle.shots_released]

func _add_encounter() -> void:
	for index: int in battle.enemies.size():
		var view := EnemyView.new(String.chr(65 + index))
		add_child(view)
		enemies.append(view)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1, 0.77, 0.12)
	for radius: float in [0.32, 0.16]:
		var sphere := SphereMesh.new()
		sphere.radius = radius
		sphere.height = radius * 2
		var view := MeshInstance3D.new()
		view.mesh = sphere
		view.material_override = material
		add_child(view)
		if muzzle == null:
			muzzle = view
		else:
			projectile = view

func _update_controls() -> void:
	var chosen: String = "WASD" if chosen_mode == BattleRules.Mode.WASD else "Right-click"
	start.text = "Restart [R]" if running else "Start [Enter]"
	if not running:
		status.text = "READY  /  %s selected" % chosen
		hint.text = "Choose controls, then Start. Stop to shoot. Both modes share the same encounter."
		return
	var active: String = "WASD" if battle.mode == BattleRules.Mode.WASD else "Right-click"
	status.text = "ATTEMPT %02d  /  Playing: %s  /  Next restart: %s" % [attempt, active, chosen]
	if battle.mode == BattleRules.Mode.WASD:
		hint.text = "WASD: move. Release: shoot. Left-click: target. Gold flash: move safely. R: restart."
	else:
		hint.text = "Right-click: move. Stop: shoot. Left-click: target. Gold flash: move safely. R: restart."
