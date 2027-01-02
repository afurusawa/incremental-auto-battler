class_name Battle
extends RefCounted
## Shared movement and mode-specific attack-order rules. Coordinates are ground-plane metres, x and z.

enum Mode { WASD, RIGHT_CLICK }
enum Team { ALLY, ENEMY }
enum Kind { UNIT, BASE, HERO, MELEE, RANGED, MARKSMAN }
enum Order { NONE, MOVE, WASD_TARGET, DIRECT_TARGET, ATTACK_MOVE }
enum ClickCommand { NONE, ATTACK_MOVE, BURST, RALLY }
enum Outcome { PLAYING, VICTORY, DEFEAT }

const LaneTuning = preload("res://battle/lane_tuning.gd")
const ALLY_BASE: int = 0
const ENEMY_BASE: int = 1
const HERO: int = 2

const START: Vector2 = Vector2(0, 4)
const SPEED: float = 5.0
const LIMIT: Vector2 = Vector2(13, 9)
const GROUND_LIMIT: Vector2 = Vector2(14, 10)
const ATTACK_RANGE: float = 7.5
const ATTACK_INTERVAL: float = 1.2
const DEFAULT_WINDUP: float = 0.15
const FLIGHT_TIME: float = 0.18
const DAMAGE: int = 25
const TICK: float = 1.0 / 120.0

class Unit extends RefCounted:
	var display_name: String
	## Inspector label; gameplay behavior is determined by kind.
	var unit_type: String
	var kind: Kind
	var team: int
	var position: Vector2
	var health: int
	var max_health: int
	var protected_until: float = 0.0
	var damage: int = 0
	var attack_range: float = 0.0
	var attack_interval: float = 0.0
	var speed: float = 0.0
	var next_attack_at: float = 0.0
	var attack_until: float = 0.0
	## Future vision systems update this shared visibility result.
	var visible: bool = true

	func _init(
		unit_name: String,
		unit_team: int,
		point: Vector2,
		starting_health: int = 100,
		type_name: String = "Unit",
		unit_kind: Kind = Kind.UNIT,
	) -> void:
		display_name = unit_name
		unit_type = type_name
		kind = unit_kind
		team = unit_team
		position = point
		health = starting_health
		max_health = starting_health

	func is_troop() -> bool:
		return kind == Kind.MELEE or kind == Kind.MARKSMAN

	func is_protected_at(time: float) -> bool:
		return time < protected_until

class Shot extends RefCounted:
	var target: int
	var origin: Vector2
	var destination: Vector2
	var impact_at: float
	var damage: int
	var source_id: int

	func _init(unit_id: int, start: Vector2, end: Vector2, impact: float, hit: int, source: int) -> void:
		target = unit_id
		origin = start
		destination = end
		impact_at = impact
		damage = hit
		source_id = source

class RangedWarning extends RefCounted:
	var origin: Vector2
	var launched_at: float
	var center: Vector2
	var radius: float
	var impact_at: float

	func _init(start: Vector2, point: Vector2, area_radius: float, launch: float, impact: float) -> void:
		origin = start
		launched_at = launch
		center = point
		radius = area_radius
		impact_at = impact

var ranged_warning: RangedWarning
var ranged_attacker_id: int = -1

var tuning: LaneTuning = LaneTuning.new()
var hero_unit: Unit
var hero_position: Vector2:
	get:
		return hero_unit.position
	set(value):
		hero_unit.position = value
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
var next_wave_at: float = 2.0
var waves_spawned: int = 0
var outcome: Outcome = Outcome.PLAYING
var respawn_at: float = -1.0
var click_command: ClickCommand = ClickCommand.NONE
var burst_aiming: bool:
	get:
		return click_command == ClickCommand.BURST
var rally_aiming: bool:
	get:
		return click_command == ClickCommand.RALLY
var burst_ready_at: float = 0.0
var rally_ready_at: float = 0.0

func _init() -> void:
	restart(Mode.WASD)

func restart(chosen_mode: Mode) -> void:
	mode = chosen_mode
	hero_unit = Unit.new("Hero", Team.ALLY, START, tuning.hero_health, "Hero", Kind.HERO)
	hero_unit.damage = DAMAGE
	hero_unit.attack_range = ATTACK_RANGE
	hero_unit.attack_interval = ATTACK_INTERVAL
	hero_position = START
	_steering = Vector2.ZERO
	destination = START
	has_destination = false
	units = [
		Unit.new("Home base", Team.ALLY, Vector2(0, 7), tuning.base_health, "Base", Kind.BASE),
		Unit.new("Enemy base", Team.ENEMY, Vector2(0, -7), tuning.base_health, "Base", Kind.BASE),
		hero_unit,
	]
	next_wave_at = tuning.first_wave_at
	waves_spawned = 0
	ranged_attacker_id = -1
	ranged_warning = null
	outcome = Outcome.PLAYING
	respawn_at = -1.0
	attack_target_id = -1
	inspected_unit_id = -1
	order = Order.NONE
	shots.clear()
	shots_released = 0
	elapsed = 0.0
	next_attack_at = 0.0
	release_at = -1.0
	cancel_click_command()
	burst_ready_at = 0.0
	rally_ready_at = 0.0

func burst_cooldown_remaining() -> float:
	return maxf(0.0, burst_ready_at - elapsed)

func rally_cooldown_remaining() -> float:
	return maxf(0.0, rally_ready_at - elapsed)

func select_burst() -> bool:
	return _select_ability(ClickCommand.BURST, burst_cooldown_remaining())

func select_rally() -> bool:
	return _select_ability(ClickCommand.RALLY, rally_cooldown_remaining())

func _select_ability(command: ClickCommand, cooldown: float) -> bool:
	cancel_click_command()
	if not _hero_can_act() or cooldown > 0.0000001:
		return false
	click_command = command
	return true

func arm_attack_move() -> void:
	if mode == Mode.RIGHT_CLICK and _hero_can_act():
		click_command = ClickCommand.ATTACK_MOVE

func cancel_ability() -> void:
	if burst_aiming or rally_aiming:
		cancel_click_command()

func cancel_click_command() -> void:
	click_command = ClickCommand.NONE

func can_place_burst(point: Vector2) -> bool:
	return burst_aiming and _can_place_ability(point, tuning.burst_range)

func can_place_rally(point: Vector2) -> bool:
	return rally_aiming and _can_place_ability(point, tuning.rally_range)

func _can_place_ability(point: Vector2, cast_range: float) -> bool:
	return _hero_can_act() \
		and point.abs().x <= GROUND_LIMIT.x and point.abs().y <= GROUND_LIMIT.y \
		and hero_position.distance_squared_to(point) <= cast_range * cast_range

func confirm_rally(point: Vector2) -> bool:
	if not can_place_rally(point):
		return false
	cancel_click_command()
	rally_ready_at = elapsed + tuning.rally_cooldown
	var radius_squared: float = tuning.rally_radius * tuning.rally_radius
	for unit: Unit in units:
		if unit.is_troop() and unit.team == Team.ALLY and unit.health > 0 \
			and unit.position.distance_squared_to(point) <= radius_squared:
			unit.protected_until = elapsed + tuning.rally_duration
	return true

func confirm_burst(point: Vector2) -> bool:
	if not can_place_burst(point):
		return false
	cancel_click_command()
	burst_ready_at = elapsed + tuning.burst_cooldown
	var radius_squared: float = tuning.burst_radius * tuning.burst_radius
	for unit: Unit in units:
		if unit.team == Team.ENEMY and unit.health > 0 and unit.position.distance_squared_to(point) <= radius_squared:
			unit.health = maxi(0, unit.health - tuning.burst_damage)
	_update_battle_state()
	if attack_target_id >= 0 and not _is_living_enemy(attack_target_id):
		if order == Order.ATTACK_MOVE:
			attack_target_id = -1
			release_at = -1.0
		else:
			_clear_attack_order()
	if not _is_living_enemy(ranged_attacker_id):
		ranged_warning = null
	return true

func steer(direction: Vector2) -> void:
	if _hero_can_act() and mode == Mode.WASD:
		_steering = direction.limit_length()

func move_to(point: Vector2) -> void:
	if not _hero_can_act() or mode != Mode.RIGHT_CLICK:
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
	if _hero_can_act() and mode == Mode.WASD and _is_living_enemy(unit_id):
		_set_attack_target(unit_id, Order.WASD_TARGET)
	return true

func direct_attack(unit_id: int) -> bool:
	if not _hero_can_act() or mode != Mode.RIGHT_CLICK or not _is_visible_living_enemy(unit_id):
		return false
	inspected_unit_id = unit_id
	has_destination = false
	_set_attack_target(unit_id, Order.DIRECT_TARGET)
	return true

func attack_move(point: Vector2) -> bool:
	if not _hero_can_act() or mode != Mode.RIGHT_CLICK:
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
	if seconds <= 0.0 or outcome != Outcome.PLAYING:
		return
	_update_actions()
	var remaining: float = seconds
	while remaining > 0.0000001 and outcome == Outcome.PLAYING:
		var step: float = minf(remaining, TICK)
		_move(step)
		elapsed += step
		if elapsed + 0.0000001 >= next_wave_at:
			_spawn_wave()
			next_wave_at += tuning.wave_interval
		_advance_troops(step)
		_update_actions()
		remaining -= step

func _update_actions() -> void:
	_update_battle_state()
	_update_combat()
	_update_ranged_threat()
	_update_battle_state()

func is_moving() -> bool:
	if not _hero_can_act():
		return false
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
	if not _hero_can_act():
		return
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
	if outcome != Outcome.PLAYING:
		return
	_resolve_impacts()
	if not _hero_can_act():
		return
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
			shots.append(Shot.new(attack_target_id, hero_position, unit.position, elapsed + FLIGHT_TIME, DAMAGE, HERO))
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
				var target: Unit = units[shot.target]
				target.health = maxi(0, target.health - _protected_damage(target, shot.damage))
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
	return _hero_can_act() and order in [Order.WASD_TARGET, Order.DIRECT_TARGET, Order.ATTACK_MOVE] \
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

func _spawn_wave() -> void:
	waves_spawned += 1
	for team: int in [Team.ALLY, Team.ENEMY]:
		for index: int in tuning.wave_size:
			var x: float = (index - (tuning.wave_size - 1) / 2.0) * 2.4
			var unit := Unit.new(
				"%s %d.%d" % ["Guard" if team == Team.ALLY else "Raider", waves_spawned, index + 1],
				team, Vector2(x, 6.4 if team == Team.ALLY else -6.4), tuning.troop_health, "Melee", Kind.MELEE,
			)
			unit.damage = tuning.troop_damage
			unit.attack_range = tuning.melee_range
			unit.attack_interval = tuning.troop_interval
			unit.speed = tuning.troop_speed
			units.append(unit)
	if not _is_living_enemy(ranged_attacker_id):
		ranged_warning = null
		var attacker := Unit.new("Bombardier", Team.ENEMY, Vector2(4, -3),
			tuning.ranged_health, "Ranged", Kind.RANGED)
		attacker.damage = tuning.ranged_damage
		attacker.attack_range = tuning.ranged_range
		attacker.attack_interval = tuning.ranged_warning_delay + tuning.ranged_recovery
		attacker.next_attack_at = elapsed + 0.75
		ranged_attacker_id = units.size()
		units.append(attacker)
	for team: int in [Team.ALLY, Team.ENEMY]:
		var marksman := Unit.new(
			"Marksman %d" % waves_spawned, team, Vector2(-4.8, 7.0 if team == Team.ALLY else -7.0),
			tuning.marksman_health, "Ranged troop", Kind.MARKSMAN,
		)
		marksman.damage = tuning.marksman_damage
		marksman.attack_range = tuning.marksman_range
		marksman.attack_interval = tuning.marksman_interval
		marksman.speed = tuning.troop_speed
		units.append(marksman)

func _update_ranged_threat() -> void:
	if outcome != Outcome.PLAYING or not _is_living_enemy(ranged_attacker_id):
		ranged_warning = null
		return
	var attacker: Unit = units[ranged_attacker_id]
	if ranged_warning != null:
		if elapsed + 0.0000001 >= ranged_warning.impact_at:
			var distance: float = hero_position.distance_squared_to(ranged_warning.center)
			if _hero_can_act() and distance <= ranged_warning.radius * ranged_warning.radius:
				hero_unit.health = maxi(0, hero_unit.health - attacker.damage)
			ranged_warning = null
		return
	if _hero_can_act() and elapsed + 0.0000001 >= attacker.next_attack_at \
		and hero_position.distance_to(attacker.position) <= attacker.attack_range:
		ranged_warning = RangedWarning.new(attacker.position, hero_position, tuning.ranged_radius,
			elapsed, elapsed + tuning.ranged_warning_delay)
		attacker.next_attack_at = elapsed + attacker.attack_interval

func _advance_troops(seconds: float) -> void:
	# Resolve damage together so an earlier array entry cannot win a simultaneous exchange.
	var damage: Dictionary[int, int] = {}
	var positions: Dictionary[int, Vector2] = {}
	for index: int in units.size():
		var troop: Unit = units[index]
		if not troop.is_troop() or troop.health <= 0:
			continue
		var target_id: int = _troop_target(troop)
		if target_id < 0:
			continue
		var target: Unit = units[target_id]
		var distance: float = troop.position.distance_to(target.position)
		var point: Vector2 = troop.position
		if distance > troop.attack_range:
			point = point.move_toward(target.position, minf(troop.speed * seconds, distance - troop.attack_range))
		elif elapsed + 0.0000001 >= troop.next_attack_at:
			if troop.kind == Kind.MARKSMAN:
				shots.append(Shot.new(target_id, troop.position, target.position, elapsed + FLIGHT_TIME,
					troop.damage, index))
			else:
				damage[target_id] = damage.get(target_id, 0) + _protected_damage(target, troop.damage)
			troop.next_attack_at = elapsed + troop.attack_interval
			troop.attack_until = elapsed + 0.2
		# Gentle spacing between allies, without blocking the hero or reserving movement cells.
		var separation := Vector2.ZERO
		for other_id: int in units.size():
			var other: Unit = units[other_id]
			if other_id == index or not other.is_troop() or other.team != troop.team or other.health <= 0:
				continue
			var offset: Vector2 = troop.position - other.position
			var gap: float = offset.length()
			if gap < 1.0:
				var direction: Vector2 = offset / gap if gap > 0.001 else Vector2.RIGHT.rotated(index * 2.4)
				separation += direction * (1.0 - gap)
		positions[index] = (point + separation.limit_length() * seconds * 2.0).clamp(-LIMIT, LIMIT)
	for index: int in positions:
		units[index].position = positions[index]
	for index: int in damage:
		units[index].health = maxi(0, units[index].health - damage[index])

func _protected_damage(target: Unit, damage: int) -> int:
	if target.is_protected_at(elapsed):
		return floori(damage * (100 - tuning.rally_reduction_percent) / 100.0)
	return damage

func _troop_target(troop: Unit) -> int:
	var nearest: int = -1
	var nearest_distance: float = maxf(tuning.acquisition_range, troop.attack_range)
	var base_id: int = -1
	for index: int in units.size():
		var candidate: Unit = units[index]
		if candidate.team == troop.team or candidate.health <= 0 or not candidate.visible:
			continue
		if candidate.kind == Kind.BASE:
			base_id = index
			continue
		var distance: float = troop.position.distance_to(candidate.position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = index
	return nearest if nearest >= 0 else base_id

func _hero_can_act() -> bool:
	return hero_unit.health > 0 and outcome == Outcome.PLAYING

func _update_battle_state() -> void:
	for index: int in units.size():
		var unit: Unit = units[index]
		if unit.kind == Kind.BASE and unit.health <= 0:
			# If both bases fall together, losing the home base takes precedence.
			if unit.team == Team.ALLY:
				outcome = Outcome.DEFEAT
				break
			outcome = Outcome.VICTORY
	if outcome != Outcome.PLAYING:
		_clear_hero_actions()
		shots.clear()
		ranged_warning = null
		return
	if hero_unit.health <= 0 and respawn_at < 0.0:
		respawn_at = elapsed + tuning.respawn_delay
		hero_unit.visible = false
		_clear_hero_actions()
	elif respawn_at >= 0.0 and elapsed + 0.0000001 >= respawn_at:
		hero_unit.health = hero_unit.max_health
		hero_unit.position = START
		hero_unit.visible = true
		respawn_at = -1.0

func _clear_hero_actions() -> void:
	_clear_attack_order()
	cancel_click_command()
	_steering = Vector2.ZERO
	inspected_unit_id = -1
