extends Node3D
## Presentation only; damage, selection, and timing come from Battle.

const BattleRules = preload("res://battle/battle.gd")

var body: MeshInstance3D
var material: StandardMaterial3D
var health_bar: MeshInstance3D
var label: Label3D
var selection: MeshInstance3D
var letter: String
var previous_health: int = 100
var hit_until: float = 0.0

func _init(enemy_letter: String) -> void:
	letter = enemy_letter
	material = StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.22, 0.18)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.6
	body = _mesh(capsule, material, Vector3(0, 0.8, 0))
	var back := BoxMesh.new()
	back.size = Vector3(1.65, 0.16, 0.08)
	_mesh(back, _flat(Color(0.08, 0.1, 0.12)), Vector3(0, 2.0, 0))
	var fill := BoxMesh.new()
	fill.size = Vector3(1.6, 0.11, 0.09)
	health_bar = _mesh(fill, _flat(Color(0.5, 0.95, 0.35)), Vector3(0, 2.0, 0.01))
	label = Label3D.new()
	label.position.y = 2.4
	label.font_size = 64
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 10
	add_child(label)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.66
	ring.outer_radius = 0.77
	selection = _mesh(ring, _flat(Color(1, 0.7, 0.1)), Vector3(0, 0.04, 0))

func _flat(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.albedo_color = color
	return result

func _mesh(shape: Mesh, tint: StandardMaterial3D, point: Vector3) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = shape
	result.material_override = tint
	result.position = point
	add_child(result)
	return result

func present(enemy: BattleRules.Enemy, selected: bool, elapsed: float) -> void:
	position = Vector3(enemy.position.x, 0, enemy.position.y)
	if enemy.health < previous_health:
		hit_until = elapsed + 0.25
	elif enemy.health > previous_health or elapsed == 0.0:
		hit_until = 0.0
	previous_health = enemy.health
	var alive: bool = enemy.health > 0
	body.scale.y = 1.0 if alive else 0.15
	body.position.y = 0.8 if alive else 0.12
	material.albedo_color = Color.WHITE if elapsed < hit_until else Color(0.9, 0.22, 0.18)
	if not alive:
		material.albedo_color = Color(0.23, 0.18, 0.18)
	health_bar.visible = alive
	health_bar.scale.x = maxf(0.001, enemy.health / 100.0)
	health_bar.position.x = -0.8 * (1.0 - enemy.health / 100.0)
	label.text = "%s   %d/100" % [letter, enemy.health] if alive else "%s   defeated" % letter
	selection.visible = selected and alive

func contains_pointer(pointer: Vector2, camera: Camera3D) -> bool:
	var top: Vector2 = camera.unproject_position(global_position + Vector3(0, 1.8, 0))
	var bottom: Vector2 = camera.unproject_position(global_position)
	var side: Vector2 = camera.unproject_position(global_position + Vector3(0.65, 0, 0))
	var radius: float = absf(side.x - bottom.x)
	return Rect2(Vector2(bottom.x - radius, top.y), Vector2(radius * 2.0, bottom.y - top.y)).has_point(pointer)
