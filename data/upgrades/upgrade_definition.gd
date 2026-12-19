class_name UpgradeDefinition
extends Resource

enum Effect {
	SPEED, FIRE_RATE, DAMAGE, SIDE_SHOT, SHIELD, ENERGY,
	ORB_MAGNET, SCORE, PIERCING, CRITICAL_HITS, MICRO_MISSILES, ESCORT_DRONE,
	ORBITING_SATELLITES, IMPACT_EXPLOSIONS, ENERGY_CHAINS, RICOCHET,
	# BEAM_RECHARGE is retired; its slot stays so saved and authored ordinals do not shift.
	BEAM_POWER, BEAM_RECHARGE, BEAM_PIERCING,
	REACTIVE_ARMOR, RETALIATION_PULSE,
	GUARD_BLADES,
}
enum Category { UTILITY, OFFENSIVE, REWARD, FALLBACK }

@export var id: StringName
@export var effect: Effect = Effect.SPEED
@export var anim: StringName
@export var weight: int = 10
@export var value: float = 1.0
@export var max_rank: int = 0
@export var hud_label: StringName

@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D
@export var category: Category = Category.UTILITY
@export var repeatable: bool = false
@export var rank_values: PackedFloat32Array = []
@export var damage_bonus_values: PackedFloat32Array = []
@export var width_bonus_values: PackedFloat32Array = []
@export var range_values: PackedFloat32Array = []
@export var secondary_damage_scale := 0.0
@export var secondary_damage_retention := 1.0
@export var proc_cooldown := 0.0
@export var target_limit := 0
@export var blast_expansion_duration := 0.0
@export var blast_active_duration := 0.0
@export var blast_visual_duration := 0.0
@export var protection_duration := 0.0
@export var weapon: WeaponDefinition
@export var interval_values: PackedFloat32Array = []
@export var projectile_counts: PackedInt32Array = []
@export var secondary_visual_tiers: PackedInt32Array = []
@export var support_counts: PackedInt32Array = []
@export var size_scales: PackedFloat32Array = []
@export var orbit_radius := 0.0
@export var orbit_period := 0.0
@export var spin_period := 0.0
@export var contact_radius := 0.0
@export var contact_cooldown := 0.0
@export var shield_radius := 0.0
@export var recharge_values: PackedFloat32Array = []
@export var sweep_inner_radius := 0.0
@export var sweep_width_degrees := 0.0
@export var sweep_start_angles := Vector2.ZERO
@export var sweep_end_angles := Vector2.ZERO
@export var sweep_motion_duration := 0.0
@export var sweep_duration := 0.0
@export var sweep_visual_duration := 0.0
@export var sweep_warning_duration := 0.0

func support_count(rank: int) -> int:
	return support_counts[mini(rank, support_counts.size()) - 1] if rank > 0 and not support_counts.is_empty() else 0

func size_scale(rank: int) -> float:
	return size_scales[mini(rank, size_scales.size()) - 1] if rank > 0 and not size_scales.is_empty() else 1.0

func recharge_value(rank: int) -> float:
	return recharge_values[mini(rank, recharge_values.size()) - 1] if rank > 0 and not recharge_values.is_empty() else 0.0

func projectile_count(rank: int) -> int:
	return projectile_counts[mini(rank, projectile_counts.size()) - 1] if rank > 0 and not projectile_counts.is_empty() else 0

func secondary_visual_tier(rank: int) -> int:
	return secondary_visual_tiers[mini(rank, secondary_visual_tiers.size()) - 1] if rank > 0 and not secondary_visual_tiers.is_empty() else 0

func interval_value(rank: int) -> float:
	return interval_values[mini(rank, interval_values.size()) - 1] if rank > 0 and not interval_values.is_empty() else 0.0

func range_value(rank: int) -> float:
	return range_values[mini(rank, range_values.size()) - 1] if rank > 0 and not range_values.is_empty() else 0.0

func blast_radius(rank: int, elapsed: float) -> float:
	return range_value(rank) * lerpf(0.25, 1.0, clampf(elapsed / blast_expansion_duration, 0.0, 1.0))

func damage_bonus(rank: int) -> float:
	return damage_bonus_values[mini(rank, damage_bonus_values.size()) - 1] if rank > 0 and not damage_bonus_values.is_empty() else 0.0

func width_bonus(rank: int) -> float:
	return width_bonus_values[mini(rank, width_bonus_values.size()) - 1] if rank > 0 and not width_bonus_values.is_empty() else 0.0

func rank_value(rank: int) -> float:
	if rank <= 0 or rank_values.is_empty():
		return 0.0
	return rank_values[mini(rank, rank_values.size()) - 1]

func is_family() -> bool:
	return category == Category.UTILITY or category == Category.OFFENSIVE

func foundation_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"" or display_name.is_empty() or description.is_empty():
		errors.append("Foundation upgrades require an ID, display name and description.")
	if weight <= 0 or max_rank <= 0 or rank_values.size() != max_rank:
		errors.append("Foundation weights and ranks must be positive and fully authored.")
	var previous := 0.0
	for amount in rank_values:
		if not is_finite(amount) or amount <= 0.0 or amount < previous:
			errors.append("Authored rank values must be finite, positive and nondecreasing.")
		previous = amount
	var expected := Category.OFFENSIVE
	if effect < Effect.SPEED or effect > Effect.GUARD_BLADES:
		errors.append("Unknown foundation effect.")
	match effect:
		Effect.SPEED, Effect.FIRE_RATE, Effect.DAMAGE, Effect.ORB_MAGNET, Effect.BEAM_POWER, Effect.BEAM_PIERCING, Effect.SHIELD, Effect.REACTIVE_ARMOR, Effect.RETALIATION_PULSE:
			expected = Category.UTILITY
		Effect.ENERGY:
			expected = Category.REWARD
		Effect.SCORE:
			expected = Category.FALLBACK
	if category != expected or repeatable != (category == Category.REWARD):
		errors.append("Foundation categories and repeatable rewards must match their effects.")
	if effect == Effect.BEAM_PIERCING:
		for bonuses in [damage_bonus_values, width_bonus_values]:
			if bonuses.size() != max_rank:
				errors.append("Beam piercing requires authored damage and width bonuses for every rank.")
			var previous_bonus := 0.0
			for bonus in bonuses:
				if not is_finite(bonus) or bonus <= 0.0 or bonus < previous_bonus:
					errors.append("Beam bonuses must be positive, finite and nondecreasing.")
				previous_bonus = bonus
	if effect == Effect.SHIELD:
		if not is_finite(shield_radius) or shield_radius <= 0.0 or recharge_values.size() != max_rank:
			errors.append("Reflector geometry and rank recharge data must be authored.")
		var previous_recharge := INF
		for duration in recharge_values:
			if not is_finite(duration) or duration <= 0.0 or duration > previous_recharge:
				errors.append("Shield recharge periods must be positive, finite and nonincreasing.")
			previous_recharge = duration
		for count in rank_values:
			if count != roundf(count): errors.append("Shield capacities must be whole charges.")
	if effect == Effect.SIDE_SHOT:
		if projectile_counts.size() != max_rank or secondary_visual_tiers.size() != max_rank:
			errors.append("Side cannons require projectile counts and secondary visual tiers for every rank.")
		for count in projectile_counts:
			if count not in [2, 4]: errors.append("Side cannons require one or two symmetric pairs.")
		var previous_tier := 0
		for tier in secondary_visual_tiers:
			if tier < previous_tier or tier > 4:
				errors.append("Secondary cannon tiers must be nondecreasing native frames from zero to four.")
			previous_tier = tier
		if not is_finite(secondary_damage_scale) or secondary_damage_scale <= 0.0 or secondary_damage_scale > 1.0:
			errors.append("Secondary cannons require a positive damage fraction no greater than one.")
	if effect == Effect.REACTIVE_ARMOR:
		if interval_values.size() != max_rank:
			errors.append("Reactive armor requires a repair delay for every rank.")
		for amount in rank_values:
			if amount != 1.0: errors.append("Reactive armor restores exactly one hull point per injury.")
		var previous_delay := INF
		for delay in interval_values:
			if not is_finite(delay) or delay <= 0.0 or delay > previous_delay:
				errors.append("Repair delays must be finite, positive and nonincreasing.")
			previous_delay = delay
	if effect == Effect.GUARD_BLADES:
		if range_values.size() != max_rank or interval_values.size() != max_rank:
			errors.append("Guard blades require radius and interval data for every rank.")
		if not is_finite(sweep_inner_radius) or sweep_inner_radius <= 0.0 or not is_finite(sweep_width_degrees) or sweep_width_degrees <= 0.0 or sweep_width_degrees > 90.0:
			errors.append("Guard blade geometry must be positive, finite and forward-facing.")
		if not is_finite(sweep_duration) or sweep_duration <= 0.0 or not is_finite(sweep_visual_duration) or sweep_visual_duration <= sweep_duration:
			errors.append("Guard blades require a positive active duration and longer visual duration.")
		if not is_finite(sweep_motion_duration) or sweep_motion_duration <= 0.0 or sweep_motion_duration >= sweep_duration:
			errors.append("Guard blade motion must be positive, finite and leave an active overlap hold.")
		if not is_finite(sweep_warning_duration) or sweep_warning_duration <= 0.0:
			errors.append("Guard blades require a positive finite warning duration.")
		if not sweep_start_angles.is_finite() or not sweep_end_angles.is_finite():
			errors.append("Guard blade sweep angles must be finite.")
		for angle in [sweep_start_angles.x, sweep_start_angles.y, sweep_end_angles.x, sweep_end_angles.y]:
			if angle - sweep_width_degrees * 0.5 < -180.0 or angle + sweep_width_degrees * 0.5 > 0.0:
				errors.append("Guard blade sectors must stay in the forward half-plane.")
		var previous_radius := sweep_inner_radius
		for radius in range_values:
			if not is_finite(radius) or radius <= sweep_inner_radius or radius < previous_radius:
				errors.append("Guard blade outer radii must exceed their inner radius and be nondecreasing.")
			previous_radius = radius
		var previous_interval := INF
		for duration in interval_values:
			if not is_finite(duration) or duration < sweep_visual_duration + sweep_warning_duration or duration > previous_interval:
				errors.append("Guard blade intervals must be finite, nonincreasing and cover their visual and warning lifetimes.")
			previous_interval = duration
	if effect == Effect.IMPACT_EXPLOSIONS or effect == Effect.RETALIATION_PULSE:
		if range_values.size() != max_rank or target_limit != 0:
			errors.append("Blasts require authored ranges and unlimited area targets.")
		if effect == Effect.IMPACT_EXPLOSIONS and (not is_finite(proc_cooldown) or proc_cooldown <= 0.0):
			errors.append("Impact explosions require a positive finite cooldown.")
		if not is_finite(blast_expansion_duration) or not is_finite(blast_active_duration) or not is_finite(blast_visual_duration) or blast_expansion_duration <= 0.0 or blast_active_duration < blast_expansion_duration or blast_visual_duration <= blast_active_duration:
			errors.append("Blast timing must have a positive expansion, an active interval and a longer visual lifetime.")
		var previous_range := 0.0
		for radius in range_values:
			if not is_finite(radius) or radius <= 0.0 or radius < previous_range:
				errors.append("Explosion radii must be finite, positive and nondecreasing.")
			previous_range = radius
	if effect == Effect.RETALIATION_PULSE:
		if recharge_values.size() != max_rank or not is_finite(protection_duration) or protection_duration <= 0.0:
			errors.append("Retaliation requires rank recharge data and a positive finite protection duration.")
		var previous_recharge := INF
		for duration in recharge_values:
			if not is_finite(duration) or duration <= protection_duration or duration < blast_visual_duration or duration > previous_recharge:
				errors.append("Retaliation recharge must be finite, nonincreasing and longer than its protection and visuals.")
			previous_recharge = duration
	if effect in [Effect.ENERGY_CHAINS, Effect.RICOCHET]:
		if range_values.size() != max_rank or not is_finite(secondary_damage_scale) or secondary_damage_scale <= 0.0 or not is_finite(proc_cooldown) or proc_cooldown <= 0.0:
			errors.append("Energy chains require authored ranges, positive damage scale and cooldown.")
		var previous_range := 0.0
		for radius in range_values:
			if not is_finite(radius) or radius <= 0.0 or radius < previous_range:
				errors.append("Chain ranges must be finite, positive and nondecreasing.")
			previous_range = radius
		for jumps in rank_values:
			if jumps != roundf(jumps) or jumps > (5.0 if effect == Effect.RICOCHET else 3.0):
				errors.append("Propagation budgets must be whole numbers within the effect limit.")
	if effect == Effect.RICOCHET:
		if projectile_counts.size() != max_rank:
			errors.append("Ricochet requires a shard count for every rank.")
		for count in projectile_counts:
			if count <= 0 or count > 3: errors.append("Ricochet volleys require one to three shards.")
		if weapon == null or not is_finite(weapon.projectile_speed) or weapon.projectile_speed <= 0.0 or not is_finite(weapon.projectile_lifetime) or weapon.projectile_lifetime <= 0.0 or weapon.active_limit <= 0:
			errors.append("Ricochet requires positive finite speed, lifetime and owner capacity.")
		if not is_finite(secondary_damage_retention) or secondary_damage_retention <= 0.0 or secondary_damage_retention > 1.0:
			errors.append("Ricochet damage retention must be positive and at most one.")
	if effect == Effect.ORBITING_SATELLITES:
		if support_counts.size() != max_rank or size_scales.size() != max_rank:
			errors.append("Satellites require authored counts and sizes for every rank.")
		for count in support_counts:
			if count != 3:
				errors.append("Every satellite rank requires exactly three orbiters.")
		var previous_size := 0.0
		for scale_value in size_scales:
			if not is_finite(scale_value) or scale_value <= 0.0 or scale_value < previous_size:
				errors.append("Satellite sizes must be finite, positive and nondecreasing.")
			previous_size = scale_value
		for amount in [orbit_radius, orbit_period, spin_period, contact_radius, contact_cooldown]:
			if not is_finite(amount) or amount <= 0.0:
				errors.append("Satellite orbit and contact data must be positive and finite.")
	if effect == Effect.ESCORT_DRONE:
		if support_counts.size() != max_rank:
			errors.append("Escort drones require an authored support count at every rank.")
		var previous_supports := 0
		for count in support_counts:
			if count < 1 or count > 2 or count < previous_supports:
				errors.append("Escort counts must be nondecreasing and bounded to two companions.")
			previous_supports = count
		if weapon == null or weapon.kind != WeaponDefinition.Kind.DRONE_BOLT or weapon.projectile == null:
			errors.append("Escort drones require their authored bolt weapon and projectile.")
		elif weapon.active_limit <= 0 or weapon.active_limit > 6 or not is_finite(weapon.target_range) or weapon.target_range <= 0.0 or not is_finite(weapon.projectile_speed) or weapon.projectile_speed <= 0.0 or not is_finite(weapon.projectile_lifetime) or weapon.projectile_lifetime <= 0.0:
			errors.append("Drone bolt range, speed, lifetime and capacity must be positive and bounded.")
		if weapon != null and (not is_finite(weapon.forward_angle_degrees) or weapon.forward_angle_degrees <= 0.0 or weapon.forward_angle_degrees > 180.0):
			errors.append("Drone targeting requires a finite forward cone no wider than 180 degrees.")
	if effect == Effect.MICRO_MISSILES or effect == Effect.ESCORT_DRONE:
		if interval_values.size() != max_rank:
			errors.append("Autonomous weapons require an authored interval for every rank.")
		var previous_interval := INF
		for interval in interval_values:
			if not is_finite(interval) or interval <= 0.0 or interval > previous_interval:
				errors.append("Autonomous intervals must be positive, finite and nonincreasing.")
			previous_interval = interval
	if effect == Effect.MICRO_MISSILES:
		if projectile_counts.size() != max_rank:
			errors.append("Micro-missiles require an authored volley count for every rank.")
		var previous_count := 0
		for count in projectile_counts:
			if count <= 0 or count > 3 or count < previous_count:
				errors.append("Missile volley counts must increase within the three-missile cap.")
			previous_count = count
		if weapon == null or weapon.kind != WeaponDefinition.Kind.MICRO_MISSILE or weapon.projectile == null:
			errors.append("Micro-missiles require their authored weapon and projectile.")
		elif weapon.active_limit <= 0 or weapon.active_limit > 3 or not is_finite(weapon.target_range) or weapon.target_range <= 0.0 or not is_finite(weapon.projectile_speed) or weapon.projectile_speed <= 0.0 or not is_finite(weapon.turn_speed_degrees) or weapon.turn_speed_degrees <= 0.0 or not is_finite(weapon.projectile_lifetime) or weapon.projectile_lifetime <= 0.0:
			errors.append("Missile guidance, lifetime and capacity must be positive and bounded.")
		if weapon != null:
			if not is_finite(weapon.forward_angle_degrees) or weapon.forward_angle_degrees <= 0.0 or weapon.forward_angle_degrees > 180.0:
				errors.append("Missile targeting requires a finite forward cone no wider than 180 degrees.")
			if weapon.collision_sizes.size() != max_rank or weapon.collision_offsets.size() != max_rank:
				errors.append("Every missile size requires matching collision dimensions and offsets.")
			for size in weapon.collision_sizes:
				if not size.is_finite() or size.x <= 0.0 or size.y <= 0.0:
					errors.append("Missile collision sizes must be positive and finite.")
			for offset in weapon.collision_offsets:
				if not offset.is_finite(): errors.append("Missile collision offsets must be finite.")
	if not is_family() and max_rank != 1:
		errors.append("Rewards require one authored value and no acquired ranks.")
	if not is_family() and not rank_values.is_empty() and not is_equal_approx(rank_values[0], roundf(rank_values[0])):
		errors.append("Reward amounts must be whole numbers.")
	return errors

func is_eligible(build: Dictionary, vitals: Dictionary, config: ProgressionConfig) -> bool:
	if is_family():
		var rank := int(build.get("ranks", {}).get(id, 0))
		if rank < 0 or rank >= max_rank:
			return false
		var count_key := "offensive_count" if category == Category.OFFENSIVE else "utility_count"
		var capacity := config.offensive_slots if category == Category.OFFENSIVE else config.utility_slots
		return rank > 0 or int(build.get(count_key, 0)) < capacity
	if category == Category.REWARD:
		var current := int(vitals.get("energy", config.energy_max))
		return current >= 0 and current < config.energy_max
	return false

func offer_snapshot(rank: int) -> Dictionary:
	var next_rank := rank + 1 if is_family() else 1
	return {
		"id": id, "effect": effect, "category": category,
		"display_name": display_name, "description": description, "icon": icon,
		"repeatable": repeatable, "current_rank": rank, "next_rank": next_rank,
		"max_rank": max_rank, "current_value": rank_value(rank),
		"next_value": rank_value(next_rank), "rank_values": rank_values.duplicate(),
		"next_damage_bonus": damage_bonus(next_rank),
		"next_width_bonus": width_bonus(next_rank),
		"next_range": range_value(next_rank),
		"next_range_bonus": range_value(next_rank) / range_value(1) - 1.0 if range_value(1) > 0.0 else 0.0,
		"secondary_damage_scale": secondary_damage_scale, "proc_cooldown": proc_cooldown,
		"secondary_damage_retention": secondary_damage_retention,
		"target_limit": target_limit,
		"next_interval": interval_value(next_rank),
		"next_projectile_count": projectile_count(next_rank),
		"next_secondary_visual_tier": secondary_visual_tier(next_rank),
		"next_support_count": support_count(next_rank),
		"next_size_scale": size_scale(next_rank),
		"orbit_radius": orbit_radius, "orbit_period": orbit_period, "spin_period": spin_period,
		"contact_radius": contact_radius, "contact_cooldown": contact_cooldown,
		"shield_radius": shield_radius, "next_recharge": recharge_value(next_rank),
		"protection_duration": protection_duration,
	}
