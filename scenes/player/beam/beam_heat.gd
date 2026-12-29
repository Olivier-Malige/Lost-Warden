## Heat of one player's beam. It drives the beam's damage, width and weight, and locks the beam once it overheats.
class_name BeamHeat
extends RefCounted

var stats: PlayerStats
## 0 is cold, 1 is the overheat limit.
var heat := 0.0
var overheated := false
## Beam upgrades lengthen the red zone, never the climb to full power.
var extra_time := 0.0

func _init(p_stats: PlayerStats) -> void:
	stats = p_stats

## Returns true on the tick that overheats the beam.
func tick(delta: float, firing: bool) -> bool:
	if firing and not overheated:
		heat = minf(heat + delta / (stats.beam_overheat_time + extra_time), 1.0)
		overheated = heat >= 1.0
		return overheated
	heat = maxf(heat - delta / (stats.beam_overheat_lock if overheated else stats.beam_cooldown_time), 0.0)
	if heat <= 0.0:
		overheated = false
	return false

## The beam peaks before it overheats, which leaves a red zone to play with.
func power() -> float:
	return minf(heat / full_power_heat(), 1.0)

func full_power_heat() -> float:
	return stats.beam_full_power_time / (stats.beam_overheat_time + extra_time)

func in_red_zone() -> bool:
	return heat >= full_power_heat()

func damage_scale() -> float:
	return lerpf(stats.beam_damage_scale.x, stats.beam_damage_scale.y, power())

func width_scale() -> float:
	return lerpf(stats.beam_width_scale.x, stats.beam_width_scale.y, power())

func speed_multiplier() -> float:
	return lerpf(stats.beam_speed_multiplier.x, stats.beam_speed_multiplier.y, power())
