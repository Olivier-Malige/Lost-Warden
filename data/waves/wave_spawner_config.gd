class_name WaveSpawnerConfig
extends Resource

@export_group("Formation")
@export_range(0.0, 10.0, 0.5) var initial_spawn_delay := 3.0
@export_range(1, 32, 1) var lane_count := 12
@export_range(1, 200, 1) var solo_enemy_cap := 70
@export_range(1, 200, 1) var coop_enemy_cap := 90
@export_range(0.0, 20.0, 1.0) var v_formation_depth := 6.0

@export_group("Pacing")
## Scales the threat budget of act 1 (opening) encounters, so the first boss arrives through a dense stream.
@export_range(1.0, 5.0, 0.05) var opening_budget_multiplier := 2.0
## Scales the threat budget of act 2 (after the first boss), which must feel much denser than act 1.
@export_range(1.0, 5.0, 0.05) var survival_budget_multiplier := 1.5
## Specialist and heavy formations alive at once after the first boss; lighter formations never wait for them.
@export_range(1, 8, 1) var survival_formation_limit := 2
## The same limit from the third survival tier (six minutes of act 2).
@export_range(1, 8, 1) var late_survival_formation_limit := 3
## Health of fighters and tougher ships after the first boss, on top of the time curve.
@export_range(1.0, 5.0, 0.05) var survival_health_multiplier := 1.25
## Health of asteroids and fodder after the first boss; in act 1 they always die in one hit.
@export_range(1.0, 5.0, 0.05) var survival_light_health_multiplier := 1.5
## Extra act 2 health per survival tier (every two minutes), for both multipliers above.
@export_range(0.0, 1.0, 0.01) var survival_health_growth := 0.12
## XP per kill after the first boss; act 2 hulls take longer to kill, so each one is worth more.
@export_range(1.0, 5.0, 0.05) var survival_xp_multiplier := 1.5

@export_group("Act 2 obstacles")
## Indestructible wrecks drifting through act 2; none while a debris crossing or a boss is on.
@export var wreck_scene: PackedScene = preload("res://scenes/obstacles/wreck.tscn")
## Average seconds between two wrecks.
@export_range(1.0, 60.0, 0.5) var wreck_interval := 7.0

@export_group("Repair caches")
## Supply crate that drops a hull repair module when shot open.
@export var repair_cache_scene: PackedScene = preload("res://scenes/pickups/repair_cache.tscn")
## Average seconds of regular combat between two caches; one also arrives as soon as a boss falls.
@export_range(10.0, 300.0, 1.0) var repair_cache_interval := 90.0
## Damage a cache absorbs in act 1; act 2 builds hit harder, so the crate is sturdier there.
@export_range(1.0, 500.0, 1.0) var repair_cache_health := 16.0
@export_range(1.0, 10.0, 0.1) var repair_cache_act_two_health_multiplier := 2.5
## Co-op drops one cache per player, side by side, instead of one sturdier crate.
@export_range(1, 4, 1) var coop_repair_cache_count := 2

@export_group("Enemy Health")
## X is regular combat time in seconds. Y is the fraction of the maximum health bonus.
@export var enemy_health_curve: Curve = preload("res://data/waves/enemy_health_progression.tres")

@export_group("Co-op")
@export_range(1.0, 3.0, 0.05) var coop_budget_multiplier := 1.1
@export_range(1.0, 5.0, 0.05) var coop_common_health_multiplier := 1.1
@export_range(1.0, 5.0, 0.05) var coop_specialist_health_multiplier := 1.25
@export_range(1.0, 5.0, 0.05) var coop_heavy_health_multiplier := 1.4

@export_group("Elite")
@export var elite_definition: EliteDefinition
@export_range(1, 10, 1) var elite_cap := 3

@export_group("Bosses")
@export var bosses: Array[BossDefinition] = []
@export_range(0.1, 5.0, 0.1) var boss_approach_clear_time := 0.5

func is_valid() -> bool:
	for boss in bosses:
		if boss == null or not boss.is_valid():
			return false
	return initial_spawn_delay >= 0.0 and lane_count > 0 and solo_enemy_cap > 0 and coop_enemy_cap >= solo_enemy_cap \
		and v_formation_depth >= 0.0 and coop_budget_multiplier >= 1.0 \
		and coop_common_health_multiplier >= 1.0 and coop_specialist_health_multiplier >= 1.0 \
		and coop_heavy_health_multiplier >= 1.0 and elite_definition != null and elite_cap > 0 \
		and boss_approach_clear_time > 0.0 and enemy_health_curve != null and enemy_health_curve.point_count > 0
