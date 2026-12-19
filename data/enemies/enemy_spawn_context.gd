class_name EnemySpawnContext
extends RefCounted

var health_multiplier := 1.0
var elite := false
var elite_definition: EliteDefinition
var speed_multiplier := 1.0
var rule_health_multiplier := 1.0
var movement_profile: MovementProfile
var movement_seed := 0
var formation_seed := 0
var movement_time_offset := 0.0
var fire_delay_multiplier := 1.0
var asteroid_fragment := false
## Act 2 kills drop more XP so levelling keeps pace with its tougher hulls.
var xp_multiplier := 1.0
var combat_id: StringName = &""
