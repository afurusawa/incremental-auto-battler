class_name Battle
extends RefCounted
## Shared movement and mode-specific attack-order rules. Coordinates are ground-plane metres, x and z.

enum Mode { WASD, RIGHT_CLICK }
enum Team { ALLY, ENEMY }
enum Order { NONE, MOVE, WASD_TARGET, DIRECT_TARGET, ATTACK_MOVE }

const START: Vector2 = Vector2(0, 4)
const SPEED: float = 5.0
const LIMIT: Vector2 = Vector2(13, 9)
const ATTACK_RANGE: float = 7.5
const ATTACK_INTERVAL: float = 1.2
const DEFAULT_WINDUP: float = 0.15
const FLIGHT_TIME: float = 0.18
const DAMAGE: int = 25
const TICK: float = 1.0 / 120.0

class Unit extends RefCounted:
	var display_name: String
	var unit_type: String
	var team: int
	var position: Vector2
	var health: int
	var max_health: int
	## Future vision systems update this shared visibility result.
	var visible: bool = true

	func _init(
		unit_name: String,
		unit_team: int,
		point: Vector2,
		starting_health: int = 100,
		type_name: String = "Unit",
	) -> void:
		display_name = unit_name
		unit_type = type_name
		team = unit_team
		position = point
		health = starting_health
		max_health = starting_health

class Shot extends RefCounted:
	var target: int
	var origin: Vector2
	var destination: Vector2
	var impact_at: float

	func _init(unit_id: int, start: Vector2, end: Vector2, impact: float) -> void:
		target = unit_id
		origin = start
		destination = end
		impact_at = impact

var hero_position: Vector2 = START
var mode: Mode = Mode.WASD
var destination: Vector2 = START
var has_destination: bool = false
var units: Array[Unit] = []
var attack_target_id: int = -1
var inspected_unit_id: int = -1
var order: Order = Order.NONE
var shots: Array[Shot] = []
var shots_released: int = 0
var elapsed: float = 0.0
var next_attack_at: float = 0.0
var release_at: float = -1.0
## Tuning applies when the next attack starts; restart preserves this setting.
var attack_windup: float = DEFAULT_WINDUP:
	set(value):
		attack_windup = clampf(value, 0.0, ATTACK_INTERVAL)
var _steering: Vector2 = Vector2.ZERO

func _init() -> void:
	restart(Mode.WASD)

func restart(chosen_mode: Mode) -> void:
	mode = chosen_mode
	hero_position = START
	_steering = Vector2.ZERO
	destination = START
	has_destination = false
	units = [
		Unit.new("Enemy A", Team.ENEMY, Vector2(-3, 0), 100, "Raider"),
		Unit.new("Enemy B", Team.ENEMY, Vector2(3, -1), 100, "Raider"),
		Unit.new("Enemy C", Team.ENEMY, Vector2(0, -5), 100, "Raider"),
	]
	attack_target_id = -1
	inspected_unit_id = -1
	order = Order.NONE
	shots.clear()
	shots_released = 0
	elapsed = 0.0
	next_attack_at = 0.0
	release_at = -1.0

func steer(direction: Vector2) -> void:
	if mode == Mode.WASD:
		_steering = direction.limit_length()

func move_to(point: Vector2) -> void:
	if mode != Mode.RIGHT_CLICK:
		return
	attack_target_id = -1
	order = Order.MOVE
	destination = point.clamp(-LIMIT, LIMIT)
	has_destination = not hero_position.is_equal_approx(destination)
	release_at = -1.0
	if not has_destination:
		order = Order.NONE

func inspect_unit(unit_id: int) -> bool:
	if not _unit_exists(unit_id) or not units[unit_id].visible:
		return false
	inspected_unit_id = unit_id
	return true

func click_unit(unit_id: int) -> bool:
	if not inspect_unit(unit_id):
		return false
	if mode == Mode.WASD and _is_living_enemy(unit_id):
		_set_attack_target(unit_id, Order.WASD_TARGET)
	return true

func direct_attack(unit_id: int) -> bool:
	if mode != Mode.RIGHT_CLICK or not _is_visible_living_enemy(unit_id):
		return false
	inspected_unit_id = unit_id
	has_destination = false
	_set_attack_target(unit_id, Order.DIRECT_TARGET)
	return true

func attack_move(point: Vector2) -> bool:
	if mode != Mode.RIGHT_CLICK:
		return false
	attack_target_id = -1
	order = Order.ATTACK_MOVE
	destination = point.clamp(-LIMIT, LIMIT)
	has_destination = not hero_position.is_equal_approx(destination)
	release_at = -1.0
	return true

func clear_inspection() -> void:
	inspected_unit_id = -1

func advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_update_combat()
	var remaining: float = seconds
	while remaining > 0.0000001:
		var step: float = minf(remaining, TICK)
		_move(step)
		elapsed += step
		_update_combat()
		remaining -= step

func is_moving() -> bool:
	if mode == Mode.WASD:
		return not _steering.is_zero_approx()
	match order:
		Order.MOVE:
			return has_destination
		Order.DIRECT_TARGET:
			return _is_visible_living_enemy(attack_target_id) and _distance_to_target() > ATTACK_RANGE
		Order.ATTACK_MOVE:
			return attack_target_id < 0 and has_destination
	return false

func is_attacking() -> bool:
	return _can_attack_target()

func _move(seconds: float) -> void:
	if mode == Mode.WASD:
		hero_position = (hero_position + _steering * SPEED * seconds).clamp(-LIMIT, LIMIT)
		return
	if order == Order.DIRECT_TARGET:
		if not _is_visible_living_enemy(attack_target_id):
			return
		var distance: float = _distance_to_target()
		var travel: float = minf(SPEED * seconds, maxf(0.0, distance - ATTACK_RANGE))
		if travel > 0.0:
			hero_position = hero_position.move_toward(units[attack_target_id].position, travel)
	elif order == Order.MOVE or (order == Order.ATTACK_MOVE and attack_target_id < 0):
		if has_destination:
			hero_position = hero_position.move_toward(destination, SPEED * seconds)
			has_destination = not hero_position.is_equal_approx(destination)
			if not has_destination and order == Order.MOVE:
				order = Order.NONE
		elif order == Order.ATTACK_MOVE:
			order = Order.NONE

func _update_combat() -> void:
	_resolve_impacts()
	if inspected_unit_id >= 0 and not _is_unit_visible(inspected_unit_id):
		inspected_unit_id = -1
	if order == Order.WASD_TARGET and not _is_living_enemy(attack_target_id):
		_clear_attack_order()
	elif order == Order.DIRECT_TARGET and not _is_visible_living_enemy(attack_target_id):
		_clear_attack_order()
	elif order == Order.ATTACK_MOVE:
		if attack_target_id >= 0 and (not _is_visible_living_enemy(attack_target_id) or _distance_to_target() > ATTACK_RANGE):
			attack_target_id = -1
			release_at = -1.0
		if attack_target_id < 0:
			attack_target_id = _nearest_enemy_in_range()
			if attack_target_id < 0 and not has_destination:
				order = Order.NONE
	if _can_attack_target():
		if release_at >= 0.0 and elapsed + 0.0000001 >= release_at:
			var unit: Unit = units[attack_target_id]
			shots.append(Shot.new(attack_target_id, hero_position, unit.position, elapsed + FLIGHT_TIME))
			shots_released += 1
			release_at = -1.0
		if release_at < 0.0 and elapsed + 0.0000001 >= next_attack_at:
			release_at = elapsed + attack_windup
			next_attack_at = elapsed + ATTACK_INTERVAL
	elif release_at >= 0.0:
		release_at = -1.0

func _resolve_impacts() -> void:
	for index: int in range(shots.size() - 1, -1, -1):
		var shot: Shot = shots[index]
		if elapsed + 0.0000001 >= shot.impact_at:
			if _unit_exists(shot.target) and units[shot.target].health > 0:
				units[shot.target].health = maxi(0, units[shot.target].health - DAMAGE)
			shots.remove_at(index)

func _set_attack_target(unit_id: int, chosen_order: Order) -> void:
	if attack_target_id != unit_id:
		release_at = -1.0
	attack_target_id = unit_id
	order = chosen_order
	has_destination = false

func _clear_attack_order() -> void:
	attack_target_id = -1
	order = Order.NONE
	has_destination = false
	release_at = -1.0

func _can_attack_target() -> bool:
	return order in [Order.WASD_TARGET, Order.DIRECT_TARGET, Order.ATTACK_MOVE] \
		and _is_visible_living_enemy(attack_target_id) and _distance_to_target() <= ATTACK_RANGE

func _nearest_enemy_in_range() -> int:
	var nearest_id: int = -1
	var nearest_distance: float = INF
	for index: int in units.size():
		if not _is_visible_living_enemy(index):
			continue
		var distance: float = hero_position.distance_to(units[index].position)
		if distance <= ATTACK_RANGE and distance < nearest_distance:
			nearest_id = index
			nearest_distance = distance
	return nearest_id

func _distance_to_target() -> float:
	if not _unit_exists(attack_target_id):
		return INF
	return hero_position.distance_to(units[attack_target_id].position)

func _is_unit_visible(unit_id: int) -> bool:
	return _unit_exists(unit_id) and units[unit_id].visible

func _is_living_enemy(unit_id: int) -> bool:
	return _unit_exists(unit_id) and units[unit_id].team == Team.ENEMY and units[unit_id].health > 0

func _is_visible_living_enemy(unit_id: int) -> bool:
	return _is_unit_visible(unit_id) and _is_living_enemy(unit_id)

func _unit_exists(unit_id: int) -> bool:
	return unit_id >= 0 and unit_id < units.size()
