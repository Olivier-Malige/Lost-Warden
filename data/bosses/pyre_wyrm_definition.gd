class_name PyreWyrmDefinition
extends BossDefinition

## Tuning of the Pyre Wyrm. It shares the health and selection fields of BossDefinition but none of the
## Dread Ark cannon, beam and shot pattern fields, so it validates its own values instead.

@export_group("Body")
@export_range(4, 40, 1) var segment_count := 24
@export_range(8.0, 64.0, 1.0) var segment_spacing := 24.0
## One segment out of this many stays open, hence vulnerable, while the wyrm attacks.
@export_range(1, 8, 1) var open_every := 3
## Cruise speed in px/s, one value per phase.
@export var swim_speeds := PackedFloat32Array([340.0, 390.0, 430.0])
@export var ember_speed := 120.0
## Seconds between two embers fired by the open segments during a crossing, one value per phase.
@export var ember_intervals := PackedFloat32Array([0.6, 0.45, 0.4])

@export_group("Openings")
## Every major attack ends with the whole body open and still for this long.
@export var overheat_time := 2.5

@export_group("Crossing")
@export var crossing_warning := 1.0
## Half of the height swept by one crossing, swimming wave included.
@export var crossing_half_height := 24.0

@export_group("Fire tide")
@export var tide_warning := 1.5
@export var tide_burn_time := 4.0
@export var tide_damage_interval := 0.8

@export_group("Ring")
@export var ring_warning := 1.5
@export var ring_radius := 104.0
@export var ring_speed := 230.0
@export var ring_turns := 2
@export var ring_volley_interval := 0.75
@export_range(4, 32, 1) var ring_volley_count := 14
@export var ring_shot_speed := 80.0
## The safe wedge, and how far it turns between two volleys.
@export var ring_gap_degrees := 80.0
@export var ring_gap_step_degrees := 36.0

func is_valid() -> bool:
	for value in [minimum_danger, maximum_danger, selection_weight, health, coop_health_multiplier, segment_spacing, ember_speed,
		overheat_time, crossing_warning, crossing_half_height, tide_warning, tide_burn_time, tide_damage_interval, ring_warning,
		ring_radius, ring_speed, ring_volley_interval, ring_shot_speed, ring_gap_degrees, ring_gap_step_degrees]:
		if not is_finite(value) or value < 0.0:
			return false
	var phases := phase_thresholds.size() + 1
	if id == &"" or scene == null or health <= 0.0 or coop_health_multiplier < 1.0 or minimum_danger < 1.0 or maximum_danger < minimum_danger:
		return false
	if phases != 3 or swim_speeds.size() != phases or ember_intervals.size() != phases:
		return false
	for index in phases:
		if swim_speeds[index] <= 0.0 or ember_intervals[index] <= 0.0:
			return false
	var previous := 1.0
	for threshold in phase_thresholds:
		if threshold <= 0.0 or threshold >= previous:
			return false
		previous = threshold
	# The ring must close: a body longer than the circle would bite its own tail.
	return segment_count > 0 and segment_spacing > 0.0 and open_every > 0 and ring_turns > 0 and ring_radius > 0.0 and ring_speed > 0.0 \
		and body_length() < TAU * ring_radius and ring_gap_degrees < 180.0 and ring_volley_interval > 0.0 and ring_shot_speed > 0.0 \
		and overheat_time > 0.0 and tide_damage_interval > 0.0

func body_length() -> float:
	return segment_count * segment_spacing
