extends SceneTree

const BattleRules = preload("res://battle/battle.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	for test: StringName in [
		&"test_marksmen_exchange_shots", &"test_scheduled_waves", &"test_autonomous_melee_and_base_damage",
		&"test_hero_defeat_and_respawn_while_waves_continue",
		&"test_hero_orders_damage_base_and_finish_battle", &"test_army_defeat_and_complete_restart",
		&"test_hero_commands_against_troops_and_open_movement",
		&"test_committed_projectile_lands_during_hero_respawn",
		&"test_ranged_warning", &"test_ranged_replacement", &"test_ranged_death_cancels_warning", &"test_burst_confirmation", &"test_rally_protection",
	]:
		if call(test) != true:
			failed += 1
			push_error("FAIL %s did not finish" % test)
	print("Lane: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + message)

func test_burst_confirmation() -> bool:
	var battle := BattleRules.new()
	battle.tuning.first_wave_at = 10000.0
	battle.restart(BattleRules.Mode.RIGHT_CLICK)
	battle.move_to(Vector2(10, 4))
	battle.units.append(BattleRules.Unit.new("Edge", BattleRules.Team.ENEMY, Vector2(2.5, 0)))
	battle.units.append(BattleRules.Unit.new("Outside", BattleRules.Team.ENEMY, Vector2(2.51, 0)))
	battle.units.append(BattleRules.Unit.new("Ally", BattleRules.Team.ALLY, Vector2.ZERO))
	check(battle.select_burst() and battle.burst_cooldown_remaining() == 0.0,
		"selecting burst spends nothing")
	check(not battle.confirm_burst(Vector2(12, 0)) and battle.burst_aiming
		and battle.destination == Vector2(10, 4) and battle.burst_cooldown_remaining() == 0.0,
		"invalid confirmation preserves aim, cooldown and destination")
	battle.cancel_ability()
	check(not battle.confirm_burst(Vector2.ZERO) and battle.units[3].health == 100,
		"cancelled burst cannot deal damage")
	battle.select_burst()
	check(battle.confirm_burst(Vector2.ZERO) and battle.units[3].health == 55
		and battle.units[4].health == 100 and battle.units[5].health == 100,
		"confirmed burst instantly damages only enemies inside or on the circle")
	check(not battle.burst_aiming and not battle.select_burst() and battle.is_moving(),
		"cooldown blocks selection and casting preserves movement")
	battle.hero_unit.health = 0
	battle.advance(1.0)
	check(is_equal_approx(battle.burst_cooldown_remaining(), 5.0),
		"cooldown ticks through hero defeat")
	battle.advance(5.0)
	check(battle.select_burst(), "burst can be selected once cooldown ends")
	battle.restart(BattleRules.Mode.WASD)
	check(not battle.burst_aiming and battle.burst_cooldown_remaining() == 0.0,
		"restart clears pending aim and restores readiness")
	return true

func test_scheduled_waves() -> bool:
	var battle := BattleRules.new()
	check(battle.units.size() == 3, "initial lane has two bases and a hero")
	battle.advance(1.9)
	check(battle.units.size() == 3, "no wave before the two-second opening delay")
	battle.advance(0.2)
	check(battle.units.size() == 12, "both bases spawn melee and ranged troops at two seconds")
	battle.advance(9.8)
	check(battle.units.size() == 12, "no extra wave before twelve seconds")
	battle.advance(0.2)
	check(battle.units.size() == 20, "both bases repeat their waves every ten seconds")
	return true

func test_committed_projectile_lands_during_hero_respawn() -> bool:
	var battle := BattleRules.new()
	battle.tuning.first_wave_at = 10000.0
	battle.restart(BattleRules.Mode.WASD)
	battle.units.append(BattleRules.Unit.new("Target", BattleRules.Team.ENEMY, Vector2.ZERO))
	battle.click_unit(3)
	battle.advance(0.2)
	check(battle.shots_released == 1 and battle.units[3].health == 100,
		"hero releases a projectile that is still in flight")
	var attacker := BattleRules.Unit.new("Attacker", BattleRules.Team.ENEMY, battle.hero_position, 80, "Melee", BattleRules.Kind.MELEE)
	attacker.damage = 10
	attacker.attack_range = 1.25
	attacker.attack_interval = 1.2
	battle.units.append(attacker)
	battle.hero_unit.health = 1
	battle.advance(0.01)
	check(battle.hero_unit.health == 0 and battle.respawn_at > battle.elapsed,
		"enemy melee defeats the hero before the projectile impact")
	check(battle.shots.size() == 1 and battle.release_at < 0.0,
		"hero defeat clears preparation but preserves an already committed projectile")
	battle.advance(0.2)
	check(battle.units[3].health == 75 and battle.hero_unit.health == 0,
		"committed damage resolves while the hero waits to respawn")
	return true

func test_hero_commands_against_troops_and_open_movement() -> bool:
	for command: int in 3:
		var battle := BattleRules.new()
		battle.restart(BattleRules.Mode.WASD if command == 0 else BattleRules.Mode.RIGHT_CLICK)
		battle.advance(2.1)
		battle.hero_position = Vector2(0, -3)
		if command == 0:
			battle.click_unit(7)
			battle.click_unit(4)
			check(battle.attack_target_id == 7 and battle.inspected_unit_id == 4,
				"inspection of an allied troop preserves the enemy troop target")
			battle.steer(Vector2.RIGHT)
		elif command == 1:
			battle.direct_attack(7)
		else:
			battle.attack_move(Vector2(0, -7))
		battle.advance(0.5)
		check(battle.units[7].health == 55, "all three hero attack commands damage a spawned enemy troop")
	var battle := BattleRules.new()
	battle.advance(2.1)
	battle.hero_position = Vector2(0, 7)
	battle.steer(Vector2.UP)
	battle.advance(1.0)
	check(battle.hero_position.is_equal_approx(Vector2(0, 2)), "the hero passes through allied troops without crowd blocking")
	return true

func test_hero_defeat_and_respawn_while_waves_continue() -> bool:
	var battle := BattleRules.new()
	battle.tuning.wave_size = 1
	battle.tuning.wave_interval = 2.0
	battle.tuning.first_wave_at = 0.1
	battle.restart(BattleRules.Mode.WASD)
	battle.advance(0.11)
	battle.units[3].position = Vector2(-10, -8)
	battle.units[4].position = battle.hero_position
	battle.hero_unit.health = 1
	battle.click_unit(4)
	battle.steer(Vector2.RIGHT)
	battle.advance(0.02)
	check(battle.hero_unit.health == 0 and battle.respawn_at > battle.elapsed,
		"enemy melee defeats the hero and starts a respawn delay")
	check(battle.order == BattleRules.Order.NONE and battle.release_at < 0.0 and battle.shots.is_empty(),
		"hero defeat cancels movement, attack orders and pending shots")
	check(battle.outcome == BattleRules.Outcome.PLAYING, "hero defeat does not end the battle")
	battle.units[4].position = Vector2(10, -8)
	var defeated_at: float = battle.elapsed
	battle.move_to(Vector2(10, 4))
	battle.click_unit(4)
	battle.advance(2.0)
	check(battle.waves_spawned == 2 and battle.hero_unit.health == 0,
		"wave schedule and battle clock continue during hero defeat")
	battle.advance(2.01)
	check(battle.elapsed > defeated_at + 4.0 and battle.hero_unit.health == 150,
		"the hero returns at full health after four seconds")
	check(battle.hero_position == BattleRules.START and battle.order == BattleRules.Order.NONE,
		"respawn returns to the home base without resuming old or dead-time commands")
	battle.hero_unit.health = 0
	battle.advance(0.01)
	check(battle.respawn_at > battle.elapsed, "another hero defeat has a pending respawn")
	battle.restart(BattleRules.Mode.RIGHT_CLICK)
	check(battle.respawn_at < 0.0 and battle.hero_unit.health == 150 and battle.elapsed == 0.0
		and battle.units.size() == 3 and battle.waves_spawned == 0,
		"restart during a respawn delay clears defeat, troops and the previous battle clock")
	return true

func test_hero_orders_damage_base_and_finish_battle() -> bool:
	for command: int in 3:
		var battle := BattleRules.new()
		battle.tuning.first_wave_at = 10000.0
		battle.tuning.base_health = 25
		battle.restart(BattleRules.Mode.WASD if command == 0 else BattleRules.Mode.RIGHT_CLICK)
		battle.hero_position = Vector2(0, -4)
		if command == 0:
			battle.click_unit(BattleRules.ENEMY_BASE)
			battle.click_unit(BattleRules.ALLY_BASE)
			check(battle.attack_target_id == BattleRules.ENEMY_BASE,
				"allied base inspection preserves the enemy base attack target")
			battle.steer(Vector2.RIGHT)
		elif command == 1:
			battle.direct_attack(BattleRules.ENEMY_BASE)
		else:
			battle.attack_move(Vector2(0, -8))
		battle.advance(0.5)
		check(battle.units[BattleRules.ENEMY_BASE].health == 0 and battle.outcome == BattleRules.Outcome.VICTORY,
			"WASD while moving, direct pursuit, and attack-move can each destroy the enemy base")
		var finished_at: float = battle.elapsed
		var finished_position: Vector2 = battle.hero_position
		battle.advance(10.0)
		check(battle.elapsed == finished_at and battle.hero_position == finished_position,
			"a completed battle freezes simulation until restart")
	return true

func test_army_defeat_and_complete_restart() -> bool:
	var battle := BattleRules.new()
	battle.tuning.base_health = 10
	battle.tuning.wave_size = 1
	battle.tuning.wave_interval = 1000.0
	battle.restart(BattleRules.Mode.RIGHT_CLICK)
	battle.hero_position = Vector2(-12, 8)
	battle.advance(2.1)
	battle.units[3].health = 0
	battle.advance(20.0)
	check(battle.units[BattleRules.ALLY_BASE].health == 0 and battle.outcome == BattleRules.Outcome.DEFEAT,
		"an enemy troop can destroy the player's base and end the battle in defeat")
	battle.attack_windup = 0.4
	battle.restart(BattleRules.Mode.RIGHT_CLICK)
	check(battle.elapsed == 0.0 and battle.waves_spawned == 0 and battle.next_wave_at == 2.0,
		"restart restores the opening wave schedule and clock")
	check(battle.units.size() == 3 and battle.units[0].health == 10 and battle.units[1].health == 10,
		"restart clears every old troop and restores both bases")
	check(battle.hero_unit.health == 150 and battle.hero_position == BattleRules.START and battle.respawn_at < 0.0,
		"restart clears hero defeat and restores full health at home")
	check(battle.order == BattleRules.Order.NONE and battle.attack_target_id == -1 and battle.inspected_unit_id == -1
		and battle.release_at < 0.0 and battle.next_attack_at == 0.0 and battle.shots.is_empty(),
		"restart clears orders, inspection, pending attacks and attack timing")
	check(battle.attack_windup == 0.4 and battle.outcome == BattleRules.Outcome.PLAYING,
		"restart retains live wind-up tuning and makes the battle playable again")
	return true

func test_autonomous_melee_and_base_damage() -> bool:
	var battle := BattleRules.new()
	battle.tuning.wave_interval = 1000.0
	battle.restart(BattleRules.Mode.WASD)
	battle.advance(2.1)
	battle.units[3].unit_type = "Foot soldier"
	battle.advance(4.9)
	check(battle.units[3].position.y < 2.0 and battle.units[6].position.y > -2.0,
		"troops advance toward the opposing army without hero orders")
	check(battle.units[3].health < 80 and battle.units[6].health < 80,
		"both sides exchange melee damage even after an inspector type label changes")
	check(battle.units[3].position.distance_to(battle.units[4].position) > 0.8,
		"troops keep separate readable positions")
	check(battle.shots_released == 0 and battle.attack_target_id == -1,
		"automatic troop fighting never gives the idle hero an attack target")
	for unit: BattleRules.Unit in battle.units:
		if unit.team == BattleRules.Team.ENEMY and unit.kind != BattleRules.Kind.BASE:
			unit.health = 0
	battle.advance(12.0)
	check(battle.units[BattleRules.ENEMY_BASE].health < 900,
		"surviving troops continue to the opposing base and damage it")
	return true

func test_rally_protection() -> bool:
	var battle := BattleRules.new()
	battle.tuning.first_wave_at = 10000.0
	battle.restart(BattleRules.Mode.WASD)
	var ally := BattleRules.Unit.new("Ally", BattleRules.Team.ALLY, Vector2.ZERO, 100, "Melee", BattleRules.Kind.MELEE)
	var enemy := BattleRules.Unit.new("Enemy", BattleRules.Team.ENEMY, Vector2(1, 0), 100, "Melee", BattleRules.Kind.MELEE)
	enemy.damage = 10
	enemy.attack_range = 1.1
	enemy.attack_interval = 1.0
	var outside := BattleRules.Unit.new("Outside", BattleRules.Team.ALLY, Vector2(-2.51, 0), 100, "Melee", BattleRules.Kind.MELEE)
	var fallen := BattleRules.Unit.new("Fallen", BattleRules.Team.ALLY, Vector2(2, 0), 0, "Melee", BattleRules.Kind.MELEE)
	battle.units.append_array([ally, enemy, outside, fallen])
	battle.select_burst()
	battle.confirm_burst(Vector2(-2.0, 0))
	battle.units[BattleRules.ALLY_BASE].position = Vector2(-2.5, 0)
	battle.select_rally()
	check(not battle.confirm_rally(Vector2(12, 0)) and battle.rally_aiming
		and battle.rally_cooldown_remaining() == 0.0, "invalid rally keeps aiming and spends no cooldown")
	check(battle.select_rally() and battle.confirm_rally(Vector2.ZERO),
		"rally can be confirmed on allied troops")
	check(outside.protected_until == 0.0 and fallen.protected_until == 0.0
		and enemy.protected_until == 0.0 and battle.hero_unit.protected_until == 0.0
		and battle.units[BattleRules.ALLY_BASE].protected_until == 0.0,
		"only living allied troops in the area receive protection")
	check(not battle.select_rally(), "rally cannot be selected again during cooldown")
	battle.advance(0.1)
	check(ally.health == 95 and enemy.health == 100, "rally halves incoming damage to the selected ally")
	battle.hero_unit.health = 0
	battle.advance(1.0)
	check(battle.hero_unit.health == 0 and is_equal_approx(battle.rally_cooldown_remaining(), 6.9)
		and is_equal_approx(battle.burst_cooldown_remaining(), 4.9),
		"both cooldowns count down during defeat")
	battle.advance(3.1)
	check(ally.health == 70 and ally.max_health == 100, "normal damage resumes when protection expires")
	check(battle.hero_unit.health == battle.hero_unit.max_health
		and is_equal_approx(battle.rally_cooldown_remaining(), 3.8)
		and is_equal_approx(battle.burst_cooldown_remaining(), 1.8),
		"respawn preserves both cooldowns")
	battle.advance(4.0)
	check(battle.select_rally() and battle.confirm_rally(Vector2.ZERO), "rally is available when its cooldown ends")
	enemy.damage = 1
	var protected_health: int = ally.health
	battle.advance(1.1)
	check(ally.health == protected_health, "positive reduction lowers even a one-damage hit")
	enemy.damage = 10
	battle.tuning.rally_reduction_percent = 80
	battle.advance(1.0)
	check(ally.health == protected_health - 2, "an 80 percent reduction leaves exactly two damage from a ten-damage hit")
	battle.select_burst()
	battle.restart(BattleRules.Mode.RIGHT_CLICK)
	check(battle.units.size() == 3 and battle.rally_cooldown_remaining() == 0.0
		and battle.burst_cooldown_remaining() == 0.0 and battle.click_command == BattleRules.ClickCommand.NONE,
		"restart replaces protected troops and clears previews and cooldowns")
	return true


func test_ranged_warning() -> bool:
	for dodge: bool in [false, true]:
		var battle := BattleRules.new()
		battle.advance(2.75)
		var warning: BattleRules.RangedWarning = battle.ranged_warning
		check(warning != null, "the opening wave warns at the hero's position")
		if warning == null:
			continue
		check(warning.center == BattleRules.START and is_equal_approx(warning.impact_at, 4.0),
			"the fixed warning lasts 1.25 seconds independently of hero wind-up")
		battle.attack_windup = 0.4
		if dodge:
			battle.steer(Vector2.RIGHT)
		battle.advance(1.24)
		check(battle.hero_unit.health == 150 and battle.ranged_warning == warning,
			"damage waits until the advertised impact")
		battle.advance(0.01)
		check(battle.hero_unit.health == (150 if dodge else 120) and battle.ranged_warning == null,
			"the hero's position at impact determines whether the warning deals damage")
	return true


func living_ranged_count(battle: BattleRules) -> int:
	var count: int = 0
	for unit: BattleRules.Unit in battle.units:
		if unit.kind == BattleRules.Kind.RANGED and unit.health > 0:
			count += 1
	return count

func test_ranged_replacement() -> bool:
	var battle := BattleRules.new()
	battle.advance(2.75)
	var first_id: int = battle.ranged_attacker_id
	var first: BattleRules.Unit = battle.units[first_id]
	check(living_ranged_count(battle) == 1, "one ranged attacker joins the opening wave")
	battle.advance(1.25)
	check(battle.ranged_warning == null, "the first warning ends at impact")
	battle.advance(7.0)
	check(battle.ranged_warning != null, "seven quiet seconds separate an impact from the next warning")
	battle.advance(1.0)
	check(living_ranged_count(battle) == 1 and battle.ranged_attacker_id == first_id,
		"a wave keeps the same living ranged attacker")
	battle.hero_position = Vector2(5, 1)
	battle.click_unit(first_id)
	battle.advance(3.0)
	check(first.health == 0 and battle.attack_target_id == -1 and living_ranged_count(battle) == 0,
		"three basic shots kill the ranged attacker and clear the WASD target")
	battle.hero_position = Vector2(8, 4)
	battle.advance(7.8)
	check(living_ranged_count(battle) == 1 and battle.ranged_attacker_id != first_id and first.health == 0,
		"the next wave spawns a new attacker without reviving its old target ID")
	check(battle.ranged_warning != null, "the replacement can warn")
	battle.restart(BattleRules.Mode.RIGHT_CLICK)
	check(battle.ranged_warning == null and living_ranged_count(battle) == 0
		and battle.waves_spawned == 0 and battle.hero_unit.health == 150,
		"restart removes the pending impact and restores the opening state")
	battle.advance(2.75)
	check(living_ranged_count(battle) == 1 and battle.ranged_warning != null
		and battle.ranged_warning.center == BattleRules.START
		and is_equal_approx(battle.ranged_warning.impact_at, 4.0),
		"restart reproduces the initial threat timing in the other mode")
	return true


func test_ranged_death_cancels_warning() -> bool:
	var battle := BattleRules.new()
	battle.hero_position = Vector2(4, 2)
	battle.advance(2.75)
	var attacker_id: int = battle.ranged_attacker_id
	battle.units[attacker_id].health = 25
	battle.click_unit(attacker_id)
	battle.advance(0.4)
	check(battle.units[attacker_id].health == 0 and battle.ranged_warning == null,
		"killing the ranged attacker with a basic shot clears its pending warning")
	battle.advance(0.86)
	check(battle.hero_unit.health == 150 and living_ranged_count(battle) == 0,
		"the cancelled attack deals no damage and the attacker stays dead until a later wave")
	return true


func test_marksmen_exchange_shots() -> bool:
	var battle := BattleRules.new()
	battle.hero_position = Vector2(13, 9)
	battle.advance(2.01)
	var ally_id: int = -1
	var enemy_id: int = -1
	for index: int in battle.units.size():
		var unit: BattleRules.Unit = battle.units[index]
		if unit.kind == BattleRules.Kind.MARKSMAN:
			if unit.team == BattleRules.Team.ALLY:
				ally_id = index
			else:
				enemy_id = index
	check(ally_id >= 0 and enemy_id >= 0, "both sides spawn a Marksman")
	if ally_id < 0 or enemy_id < 0:
		return false
	var ally: BattleRules.Unit = battle.units[ally_id]
	var enemy: BattleRules.Unit = battle.units[enemy_id]
	ally.position = Vector2(-10, 2)
	enemy.position = Vector2(-10, -2)
	battle.advance(0.05)
	check(battle.shots.size() == 2 and ally.health == 60 and enemy.health == 60,
		"Marksmen automatically shoot each other from beyond melee range with no instant damage")
	if battle.shots.size() == 2:
		check(battle.shots[0].target == enemy_id and battle.shots[1].target == ally_id,
			"each projectile targets the opposing Marksman")
	battle.advance(0.18)
	check(ally.health == 52 and enemy.health == 52 and battle.shots.is_empty(),
		"both projectiles deal damage on arrival")
	battle.advance(1.45)
	check(battle.shots.size() == 2 and battle.shots_released == 0,
		"Marksmen fire again on their own cadence without releasing hero shots")
	battle.restart(BattleRules.Mode.WASD)
	check(battle.shots.is_empty(), "restart clears both teams' active shots")
	return true
