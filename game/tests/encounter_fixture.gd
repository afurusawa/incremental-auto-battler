extends RefCounted
## Checkpoint-two command scenarios use a quiet encounter, independent of lane balance.
const BattleRules = preload("res://battle/battle.gd")

static func create() -> BattleRules:
	var battle := BattleRules.new()
	restart(battle, BattleRules.Mode.WASD)
	return battle

static func restart(battle: BattleRules, mode: BattleRules.Mode) -> void:
	battle.tuning.first_wave_at = 10000.0
	battle.restart(mode)
	battle.units.assign([
		BattleRules.Unit.new("Enemy A", BattleRules.Team.ENEMY, Vector2(-3, 0), 100, "Raider"),
		BattleRules.Unit.new("Enemy B", BattleRules.Team.ENEMY, Vector2(3, -1), 100, "Raider"),
		BattleRules.Unit.new("Enemy C", BattleRules.Team.ENEMY, Vector2(0, -5), 100, "Raider"),
	])
