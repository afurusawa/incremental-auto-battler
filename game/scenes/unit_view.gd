extends Node3D
## Presentation only; health, orders, and timing come from Battle.

const BattleRules = preload("res://battle/battle.gd")
const SELECTION_RADIUS: float = 0.9

var body: MeshInstance3D
var material: StandardMaterial3D
var health_bar: MeshInstance3D
var protection_label: Label3D
var label: Label3D
var target_ring: MeshInstance3D
var inspection_ring: MeshInstance3D
var previous_health: int = -1
var hit_until: float = 0.0
var _body_planes: Array[Plane] = []
var _kind: BattleRules.Kind = BattleRules.Kind.UNIT
var _configured: bool = false
var _body_height: float = 1.6

func _init() -> void:
	material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	protection_label = Label3D.new()
	protection_label.position.y = 3.0
	protection_label.text = "PROTECTED"
	protection_label.modulate = Color(0.43, 1.0, 0.59)
	protection_label.font_size = 29
	protection_label.pixel_size = 0.013
	protection_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	protection_label.outline_size = 10
	add_child(protection_label)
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
	if not _configured or _kind != unit.kind:
		_configure(unit.kind)
	visible = unit.visible and (unit.health > 0 or unit.kind == BattleRules.Kind.BASE)
	position = Vector3(unit.position.x, 0, unit.position.y)
	if previous_health >= 0 and unit.health < previous_health:
		hit_until = elapsed + 0.25
	elif unit.health > previous_health or elapsed == 0.0:
		hit_until = 0.0
	previous_health = unit.health
	var alive: bool = unit.health > 0
	protection_label.visible = alive and unit.is_protected_at(elapsed)
	body.scale.y = 1.0 if alive else 0.15
	body.position.y = _body_height / 2.0 if alive else 0.12
	var team_color: Color = Color(0.32, 0.57, 1) if unit.team == BattleRules.Team.ALLY else Color(0.95, 0.27, 0.2)
	if unit.kind == BattleRules.Kind.HERO:
		team_color = Color(0.08, 0.9, 0.93)
	elif unit.kind == BattleRules.Kind.RANGED:
		team_color = Color(0.9, 0.36, 0.68)
	elif unit.kind == BattleRules.Kind.MARKSMAN:
		team_color = team_color.lightened(0.28)
	material.albedo_color = Color.WHITE if elapsed < hit_until else team_color
	if elapsed < unit.attack_until and unit.kind != BattleRules.Kind.MARKSMAN:
		material.albedo_color = Color(1, 0.77, 0.12)
	if not alive:
		material.albedo_color = Color(0.23, 0.18, 0.18)
	health_bar.visible = alive
	var health_fraction: float = float(unit.health) / float(unit.max_health)
	health_bar.scale.x = maxf(0.001, health_fraction)
	health_bar.position.x = -0.8 * (1.0 - health_fraction)
	label.text = "%d" % unit.health if unit.is_troop() \
		else "%s  %d/%d" % [unit.display_name, unit.health, unit.max_health]
	target_ring.visible = targeted and alive
	inspection_ring.visible = inspected and alive and not targeted

func _configure(kind: BattleRules.Kind) -> void:
	_kind = kind
	_configured = true
	if kind == BattleRules.Kind.BASE:
		_body_height = 2.2
		var box := BoxMesh.new()
		box.size = Vector3(1.2, _body_height, 1.2)
		body.mesh = box
		_body_planes = Geometry3D.build_box_planes(box.size / 2.0)
	else:
		_body_height = 1.35 if kind == BattleRules.Kind.MARKSMAN else 1.6
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.42 if kind == BattleRules.Kind.HERO else 0.48
		if kind == BattleRules.Kind.MARKSMAN:
			capsule.radius = 0.36
		capsule.height = _body_height
		body.mesh = capsule
		_body_planes = Geometry3D.build_capsule_planes(capsule.radius, capsule.height, 16, 4, 1)
	# Bases need a wider attack marker so their tall body does not hide the feedback.
	# The blue inspection ring and circular picking footprint remain 0.9 metres.
	var marker := target_ring.mesh as TorusMesh
	marker.inner_radius = 0.98 if kind == BattleRules.Kind.BASE else 0.66
	marker.outer_radius = 1.08 if kind == BattleRules.Kind.BASE else 0.77
	for child: Node in get_children():
		if child is MeshInstance3D and child != body and child != target_ring and child != inspection_ring:
			child.position.y = _body_height + 0.4
	label.position.y = _body_height + 0.8
	label.font_size = 48 if kind in [BattleRules.Kind.BASE, BattleRules.Kind.HERO] else 42
	label.pixel_size = 0.013 if kind in [BattleRules.Kind.BASE, BattleRules.Kind.HERO] else 0.016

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
