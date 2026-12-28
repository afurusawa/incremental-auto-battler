class_name Battle
extends RefCounted
## Shared movement rules. Coordinates are ground-plane metres, x and z.

enum Mode { WASD, RIGHT_CLICK }

const START: Vector2 = Vector2(0, 4)
const SPEED: float = 5.0
const LIMIT: Vector2 = Vector2(13, 9)

var hero_position: Vector2 = START
var mode: Mode = Mode.WASD
var destination: Vector2 = START
var has_destination: bool = false
var _steering: Vector2 = Vector2.ZERO

func restart(chosen_mode: Mode) -> void:
	mode = chosen_mode
	hero_position = START
	_steering = Vector2.ZERO
	destination = START
	has_destination = false

func steer(direction: Vector2) -> void:
	if mode == Mode.WASD:
		_steering = direction.limit_length()

func move_to(point: Vector2) -> void:
	if mode == Mode.RIGHT_CLICK:
		destination = point.clamp(-LIMIT, LIMIT)
		has_destination = true

func advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	if mode == Mode.WASD:
		hero_position += _steering * SPEED * seconds
	elif has_destination:
		hero_position = hero_position.move_toward(destination, SPEED * seconds)
		has_destination = not hero_position.is_equal_approx(destination)
	hero_position = hero_position.clamp(-LIMIT, LIMIT)
