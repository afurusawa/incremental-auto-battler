class_name Battle
extends RefCounted
## Shared battle rules. Coordinates are ground-plane metres, x and z.

enum Mode { WASD, RIGHT_CLICK }

const START: Vector2 = Vector2(0, 4)
const SPEED: float = 5.0
const LIMIT: Vector2 = Vector2(13, 9)
const ATTACK_RANGE: float = 7.5
const ATTACK_INTERVAL: float = 1.2
const WINDUP: float = 0.4
const FLIGHT_TIME: float = 0.18
const DAMAGE: int = 25
const TICK: float = 1.0 / 120.0

class Enemy extends RefCounted:
	var position: Vector2
	var health: int = 100
	func _init(point: Vector2) -> void:
		position = point

class Shot extends RefCounted:
	var target: int
	var origin: Vector2
	var destination: Vector2
	var impact_at: float
	func _init(enemy_id: int, start: Vector2, end: Vector2, impact: float) -> void:
		target = enemy_id
		origin = start
		destination = end
		impact_at = impact

var hero_position: Vector2 = START
var mode: Mode = Mode.WASD
var destination: Vector2 = START
var has_destination: bool = false
var enemies: Array[Enemy] = []
var target_id: int = -1
var shots: Array[Shot] = []
var shots_released: int = 0
var elapsed: float = 0.0
var next_attack_at: float = 0.0
var release_at: float = -1.0
var _steering: Vector2 = Vector2.ZERO

func _init() -> void:
	restart(Mode.WASD)

func restart(chosen_mode: Mode) -> void:
	mode = chosen_mode
	hero_position = START
	_steering = Vector2.ZERO
	destination = START
	has_destination = false
	enemies = [Enemy.new(Vector2(-3, 0)), Enemy.new(Vector2(3, -1)), Enemy.new(Vector2(0, -5))]
	target_id = -1
	shots.clear()
	shots_released = 0
	elapsed = 0.0
	next_attack_at = 0.0
	release_at = -1.0

func steer(direction: Vector2) -> void:
	if mode == Mode.WASD:
		_steering = direction.limit_length()
		if is_moving():
			release_at = -1.0

func move_to(point: Vector2) -> void:
	if mode == Mode.RIGHT_CLICK:
		destination = point.clamp(-LIMIT, LIMIT)
		has_destination = not hero_position.is_equal_approx(destination)
		if is_moving():
			release_at = -1.0

func is_moving() -> bool:
	return not _steering.is_zero_approx() if mode == Mode.WASD else has_destination

func select_target(enemy_id: int) -> bool:
	if not _valid_target(enemy_id):
		return false
	if target_id != enemy_id:
		release_at = -1.0
	target_id = enemy_id
	return true

func advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	# Bounded simulation steps preserve shot order even across a long elapsed-time call.
	_update_combat()
	var remaining: float = seconds
	while remaining > 0.0000001:
		var step: float = minf(remaining, TICK)
		_move(step)
		elapsed += step
		_update_combat()
		remaining -= step

func _move(seconds: float) -> void:
	if mode == Mode.WASD:
		hero_position += _steering * SPEED * seconds
	elif has_destination:
		hero_position = hero_position.move_toward(destination, SPEED * seconds)
		has_destination = not hero_position.is_equal_approx(destination)
	hero_position = hero_position.clamp(-LIMIT, LIMIT)

func _valid_target(enemy_id: int) -> bool:
	return enemy_id >= 0 and enemy_id < enemies.size() and enemies[enemy_id].health > 0 \
		and hero_position.distance_to(enemies[enemy_id].position) <= ATTACK_RANGE

func _update_combat() -> void:
	for index: int in range(shots.size() - 1, -1, -1):
		var shot: Shot = shots[index]
		if elapsed + 0.0000001 >= shot.impact_at:
			enemies[shot.target].health = maxi(0, enemies[shot.target].health - DAMAGE)
			shots.remove_at(index)
	if not _valid_target(target_id):
		target_id = -1
		release_at = -1.0
	if is_moving():
		return
	if target_id == -1:
		var nearest: float = INF
		for index: int in enemies.size():
			var distance: float = hero_position.distance_to(enemies[index].position)
			if _valid_target(index) and distance < nearest:
				target_id = index
				nearest = distance
	if target_id == -1:
		return
	if release_at >= 0.0 and elapsed + 0.0000001 >= release_at:
		shots.append(Shot.new(target_id, hero_position, enemies[target_id].position, elapsed + FLIGHT_TIME))
		shots_released += 1
		release_at = -1.0
	if release_at < 0.0 and elapsed + 0.0000001 >= next_attack_at:
		release_at = elapsed + WINDUP
		next_attack_at = elapsed + ATTACK_INTERVAL
