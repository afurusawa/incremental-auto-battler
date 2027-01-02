extends Resource
## Balance values for the small solo-lane experiment. Edit on the scene's Lane Tuning resource.

@export_range(1, 8, 1) var wave_size: int = 3
@export_range(1.0, 30.0, 0.5) var wave_interval: float = 10.0
@export_range(0.0, 30.0, 0.5) var first_wave_at: float = 2.0
@export_range(1, 3000, 1) var base_health: int = 900
@export_range(1, 500, 1) var hero_health: int = 150
@export_range(1.0, 10.0, 0.5) var respawn_delay: float = 4.0
@export_range(1, 500, 1) var troop_health: int = 80
@export_range(1, 100, 1) var troop_damage: int = 10
@export_range(0.2, 3.0, 0.1) var troop_interval: float = 1.2
@export_range(0.5, 4.0, 0.1) var troop_speed: float = 1.6
@export_range(0.5, 2.0, 0.05) var melee_range: float = 1.25
@export_range(2.0, 8.0, 0.5) var acquisition_range: float = 5.0
@export_range(1.0, 20.0, 0.5) var burst_range: float = 8.0
@export_range(0.5, 8.0, 0.1) var burst_radius: float = 2.5
@export_range(1, 300, 1) var burst_damage: int = 45
@export_range(0.5, 30.0, 0.5) var burst_cooldown: float = 6.0

@export_range(1.0, 20.0, 0.5) var rally_range: float = 8.0
@export_range(0.5, 8.0, 0.1) var rally_radius: float = 2.5
@export_range(0, 100, 5, "suffix:%") var rally_reduction_percent: int = 50
@export_range(0.5, 30.0, 0.5) var rally_duration: float = 4.0
@export_range(0.5, 30.0, 0.5) var rally_cooldown: float = 8.0

@export_range(1, 500, 1) var ranged_health: int = 75
@export_range(1, 100, 1) var ranged_damage: int = 30
@export_range(1.0, 30.0, 0.5) var ranged_range: float = 10.0
@export_range(0.5, 8.0, 0.1) var ranged_radius: float = 2.2
@export_range(0.5, 5.0, 0.05) var ranged_warning_delay: float = 1.25
## Time from one impact to the earliest next warning.
@export_range(1.0, 30.0, 0.5) var ranged_recovery: float = 7.0

@export_range(1, 500, 1) var marksman_health: int = 60
@export_range(1, 100, 1) var marksman_damage: int = 8
@export_range(1.0, 12.0, 0.5) var marksman_range: float = 5.0
@export_range(0.2, 5.0, 0.1) var marksman_interval: float = 1.6
