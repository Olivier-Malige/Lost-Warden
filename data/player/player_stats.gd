class_name PlayerStats
extends Resource

@export var shoot_delay_base: float = 0.18
@export var shoot_delay_min: float = 0.12
@export var speed: float = 180.0
@export var malus_speed: float = 50.0
@export_range(0.1, 1.0, 0.01) var weapon_speed_multiplier: float = 1.0
@export var energy_max: int = 12
@export_range(1, 100, 1) var starting_energy: int = 4
@export var speed_max: float = 240.0
@export var bound_min := Vector2(112.5, 12)
@export var bound_max := Vector2(527.5, 392)

@export_group("Beam")
@export_range(0.01, 1.0, 0.01) var beam_damage_interval := 0.1
## Reference damage per tick, a little under the average of one climb to the overheat. Heat scales it with beam_damage_scale.
@export_range(0.1, 100.0, 0.1) var beam_damage := 1.0
@export_range(1.0, 256.0, 1.0) var beam_width := 8.0
@export_range(1.0, 2.0, 0.05) var beam_collision_width_multiplier := 1.2

## Share of its cooldown's beam damage that a chain or explosion set off by the beam carries.
@export_range(0.05, 1.0, 0.05) var beam_proc_share := 0.5

@export_group("Beam heat")
## Seconds of continuous fire from cold to overheat.
@export_range(0.5, 20.0, 0.1) var beam_overheat_time := 5.0
## Seconds the beam stays locked after an overheat.
@export_range(0.1, 10.0, 0.1) var beam_overheat_lock := 2.5
## Seconds to cool from the limit when the beam is released in time.
@export_range(0.1, 10.0, 0.1) var beam_cooldown_time := 2.5
## Seconds of continuous fire until the beam peaks; the rest until the overheat is the red zone.
@export_range(0.1, 20.0, 0.1) var beam_full_power_time := 3.5
## Cold (x) and full power (y) multipliers.
@export var beam_damage_scale := Vector2(0.6, 1.75)
@export var beam_width_scale := Vector2(0.5, 1.75)
@export var beam_speed_multiplier := Vector2(0.85, 0.4)
