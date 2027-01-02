extends SceneTree
## Compare four runs from the playable scene's starting conditions.

const BattleRules = preload("res://battle/battle.gd")
const LaneScene = preload("res://scenes/movement.tscn")
const TRIAL_SECONDS: int = 180

func _initialize() -> void:
	var scene := LaneScene.instantiate()
	for mode: BattleRules.Mode in [BattleRules.Mode.WASD, BattleRules.Mode.RIGHT_CLICK]:
		run_trial(scene.lane_tuning, mode, false)
		run_trial(scene.lane_tuning, mode, true)
	scene.free()
	quit()

func run_trial(tuning: BattleRules.LaneTuning, mode: BattleRules.Mode, intervene: bool) -> void:
	var battle := BattleRules.new()
	battle.tuning = tuning
	battle.attack_windup = BattleRules.DEFAULT_WINDUP
	battle.restart(mode)
	var peak_army_units: int = 0
	print("%s / %s / wind-up %.2fs" % [
		BattleRules.Mode.keys()[mode], "intervene" if intervene else "idle", battle.attack_windup])
	for second: int in TRIAL_SECONDS:
		if intervene:
			help_army(battle)
		battle.advance(1.0)
		var allies: int = 0
		var enemies: int = 0
		var ally_front: float = INF
		for unit: BattleRules.Unit in battle.units:
			if unit.health <= 0 or not (unit.is_troop() or unit.kind == BattleRules.Kind.RANGED):
				continue
			if unit.team == BattleRules.Team.ALLY:
				allies += 1
				ally_front = minf(ally_front, unit.position.y)
			else:
				enemies += 1
		peak_army_units = maxi(peak_army_units, allies + enemies)
		if (second + 1) % 30 == 0 or battle.outcome != BattleRules.Outcome.PLAYING:
			print("  %6.1fs | living ally/enemy %d/%d | base HP ally/enemy %d/%d | allied front z %.1f" % [
				battle.elapsed, allies, enemies, battle.units[BattleRules.ALLY_BASE].health,
				battle.units[BattleRules.ENEMY_BASE].health, ally_front])
		if battle.outcome != BattleRules.Outcome.PLAYING:
			break
	print("  %s | peak living army units (1s samples) %d | hero shots %d" % [
		BattleRules.Outcome.keys()[battle.outcome], peak_army_units, battle.shots_released])

func help_army(battle: BattleRules) -> void:
	var front: BattleRules.Unit = null
	var threat: BattleRules.Unit = null
	for unit: BattleRules.Unit in battle.units:
		if unit.health <= 0 or not unit.is_troop():
			continue
		if unit.team == BattleRules.Team.ALLY and (front == null or unit.position.y < front.position.y):
			front = unit
		if unit.team == BattleRules.Team.ENEMY:
			if threat != null and battle.hero_position.distance_squared_to(threat.position) <= \
					battle.hero_position.distance_squared_to(unit.position):
				continue
			threat = unit
	var point := Vector2(0, 1) if front == null else front.position + Vector2(0, 2)
	if battle.ranged_warning != null:
		point = battle.hero_position + Vector2(5 if battle.hero_position.x < 0 else -5, 0)
	if battle.mode == BattleRules.Mode.WASD:
		battle.steer((point - battle.hero_position) / BattleRules.SPEED)
		var target_id: int = BattleRules.ENEMY_BASE if threat == null else battle.units.find(threat)
		if target_id != battle.attack_target_id:
			battle.click_unit(target_id)
	elif battle.ranged_warning != null:
		battle.move_to(point)
	else:
		battle.attack_move(point)
	if threat != null and battle.can_place_burst(threat.position) and battle.select_burst():
		battle.confirm_burst(threat.position)
	if front != null and battle.can_place_rally(front.position) and battle.select_rally():
		battle.confirm_rally(front.position)
