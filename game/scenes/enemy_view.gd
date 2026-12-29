extends Node3D
## Presentation only; health, orders, and timing come from Battle.

const BattleRules = preload("res://battle/battle.gd")
const SELECTION_RADIUS: float = 0.9

var body: MeshInstance3D
var material: StandardMaterial3D
var health_bar: MeshInstance3D
var label: Label3D
var target_ring: MeshInstance3D
var inspection_ring: MeshInstance3D
var previous_health: int = 100
var hit_until: float = 0.0
var _body_planes: Array[Plane] = []

func _init() -> void:
	material = StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.22, 0.18)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.6
	_body_planes = Geometry3D.build_capsule_planes(capsule.radius, capsule.height, 16, 4, 1)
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
	target_ring = _ring(_flat(Color(1, 0.7, 0.1)), 0.66, 0.77)
	inspection_ring = _ring(_flat(Color(0.15, 0.45, 1)), 0.82, SELECTION_RADIUS)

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

func _ring(tint: StandardMaterial3D, inner: float, outer: float) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	return _mesh(ring, tint, Vector3(0, 0.04, 0))

func present(unit: BattleRules.Unit, targeted: bool, inspected: bool, elapsed: float) -> void:
	visible = unit.visible
	position = Vector3(unit.position.x, 0, unit.position.y)
	if unit.health < previous_health:
		hit_until = elapsed + 0.25
	elif unit.health > previous_health or elapsed == 0.0:
		hit_until = 0.0
	previous_health = unit.health
	var alive: bool = unit.health > 0
	body.scale.y = 1.0 if alive else 0.15
	body.position.y = 0.8 if alive else 0.12
	material.albedo_color = Color.WHITE if elapsed < hit_until else Color(0.9, 0.22, 0.18)
	if not alive:
		material.albedo_color = Color(0.23, 0.18, 0.18)
	health_bar.visible = alive
	var health_fraction: float = float(unit.health) / float(unit.max_health)
	health_bar.scale.x = maxf(0.001, health_fraction)
	health_bar.position.x = -0.8 * (1.0 - health_fraction)
	label.text = "%s  %d/%d" % [unit.display_name, unit.health, unit.max_health]
	target_ring.visible = targeted and alive
	inspection_ring.visible = inspected and alive and not targeted

func body_hit_distance(pointer: Vector2, camera: Camera3D) -> float:
	if not is_visible_in_tree() or camera.is_position_behind(global_position):
		return INF
	var origin: Vector3 = camera.project_ray_origin(pointer)
	var end: Vector3 = origin + camera.project_ray_normal(pointer) * camera.far
	var hit: PackedVector3Array = Geometry3D.segment_intersects_convex(
		body.to_local(origin), body.to_local(end), _body_planes,
	)
	return origin.distance_to(body.to_global(hit[0])) if not hit.is_empty() else INF

func footprint_distance_squared(pointer: Vector2, camera: Camera3D) -> float:
	if not is_visible_in_tree() or camera.is_position_behind(global_position):
		return INF
	var point: Variant = Plane(Vector3.UP, global_position.y + 0.04).intersects_ray(
		camera.project_ray_origin(pointer), camera.project_ray_normal(pointer),
	)
	if point == null:
		return INF
	var distance: float = Vector2(point.x - global_position.x, point.z - global_position.z).length_squared()
	return distance if distance <= SELECTION_RADIUS * SELECTION_RADIUS else INF
