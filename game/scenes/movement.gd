extends Node3D
## Translates real input into the same Battle rules used by the scenarios.

const BattleRules = preload("res://battle/battle.gd")

var battle: BattleRules = BattleRules.new()
var chosen_mode: BattleRules.Mode = BattleRules.Mode.WASD
var running: bool = false
var attempt: int = 0

@onready var hero: Node3D = $Hero
@onready var destination: Node3D = $Destination
@onready var camera: Camera3D = $Camera3D
@onready var wasd: Button = %Wasd
@onready var click_mode: Button = %RightClick
@onready var start: Button = %Start
@onready var status: Label = %Status
@onready var hint: Label = %Hint

func _ready() -> void:
	camera.look_at(Vector3.ZERO)
	_add_grid()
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
	if not running or battle.mode != BattleRules.Mode.RIGHT_CLICK:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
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

func _update_controls() -> void:
	var chosen: String = "WASD" if chosen_mode == BattleRules.Mode.WASD else "Right-click"
	start.text = "Restart [R]" if running else "Start [Enter]"
	if not running:
		status.text = "READY  /  %s selected" % chosen
		hint.text = "Choose your controls, then press Start. Both modes begin at the gold ring."
		return
	var active: String = "WASD" if battle.mode == BattleRules.Mode.WASD else "Right-click"
	status.text = "ATTEMPT %02d  /  Playing: %s  /  Next restart: %s" % [attempt, active, chosen]
	if battle.mode == BattleRules.Mode.WASD:
		hint.text = "Hold W A S D to move. Release to stop. Choose a mode and restart to compare."
	else:
		hint.text = "Right-click the ground to move. A new click replaces the destination. R restarts."
