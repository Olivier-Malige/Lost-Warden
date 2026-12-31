class_name PlayerWeapons
extends RefCounted

const SIDE_SPREAD_SPEED := 51.0
const EXTRA_SIDE_SPREAD_SPEED := 110.5
const SIDE_UPGRADE: UpgradeDefinition = preload("res://data/upgrades/foundation/side_shot.tres")
const MISSILES: UpgradeDefinition = preload("res://data/upgrades/micro_missiles.tres")
const MISSILE_SOUND := preload("res://assets/audio/sfx/player/missile_launch.wav")
const DRONE := preload("res://scenes/player/weapons/escort_drone.tscn")
const DRONE_UPGRADE: UpgradeDefinition = preload("res://data/upgrades/escort_drone.tres")
# Path length between the ship and the first drone, then between the drones.
const ESCORT_SPACING := 48.0
const SATELLITES := preload("res://scenes/player/weapons/orbiting_satellites.tscn")
const GUARD_BLADES := preload("res://scenes/player/weapons/guard_blades.tscn")

# Escorts answer halfway to the next main shot: fired together, the two sounds blur into one.
const ESCORT_REPLY := 0.5

var player: Player
var missile_wait := 0.0
var volley_size := 0
var volley_left := 0
var volley_wait := 0.0
var escorts: Array[Node2D] = []
var _escort_beam_wait := 0.0
var _escort_wait := 0.0
var _trail: PackedVector2Array = [] # newest first, in the coordinates of the player's parent
var satellites: Node2D
var guard_blades: Node2D
var escort: Node2D:
	get: return escorts[0] if not escorts.is_empty() else null

func _init(p_player: Player) -> void:
	player = p_player

func update_autonomous(delta: float) -> void:
	if not is_instance_valid(player) or player.state >= Player.State.DYING:
		return
	sync_support()
	_update_escort_reply(delta)
	_update_beam_escorts(delta)
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.MICRO_MISSILES)
	if rank == 0:
		missile_wait = 0.0
		volley_left = 0
		return
	missile_wait = maxf(missile_wait - delta, 0.0)
	volley_wait = maxf(volley_wait - delta, 0.0)
	if (volley_wait if volley_left > 0 else missile_wait) > 0.0:
		return
	_launch_missile(rank)

# Missiles of a volley leave one after the other so each launch is seen and heard. A volley
# that loses its target or its capacity is dropped rather than resumed later.
func _launch_missile(rank: int) -> void:
	var remaining := volley_left
	volley_left = 0
	var service := PlayerHitEffects.find_service(player)
	if service == null or not service.owner_alive(StringName(player.id_Player)):
		return
	var targets := CombatTargeting.targets(player.get_parent(), player.primary_origin.global_position, MISSILES.weapon.target_range, {}, true, [], MISSILES.weapon.forward_angle_degrees)
	if targets.is_empty():
		return
	if remaining == 0:
		missile_wait = MISSILES.interval_value(rank) * maxf(player.loadout.fire_delay / 0.20, 0.6)
		volley_size = MISSILES.projectile_count(rank)
		remaining = volley_size
	var index := volley_size - remaining
	var origin := player.primary_origin.global_position + Vector2((index * 2 - volley_size + 1) * 5, 0)
	if not service.queue_missile(StringName(player.id_Player), MISSILES, rank, origin,
		targets[0], player.loadout.direct_damage_multiplier, player.loadout.acquired_ranks, player.loadout.critical_chance):
		return
	volley_left = remaining - 1
	volley_wait = MISSILES.weapon.volley_delay
	player.get_node("/root/Sfx").play(MISSILE_SOUND, &"missile", origin)

func _update_escort_reply(delta: float) -> void:
	if _escort_wait <= 0.0:
		return
	_escort_wait -= delta
	if _escort_wait <= 0.0:
		_fire_escorts()

# The beam has no shots to follow, so escorts keep the manual cadence while it is held.
func _update_beam_escorts(delta: float) -> void:
	_escort_beam_wait = maxf(_escort_beam_wait - delta, 0.0)
	if player.beam_active and _escort_beam_wait <= 0.0 and not escorts.is_empty():
		_escort_beam_wait = player.loadout.fire_delay
		_escort_wait = 0.0
		_fire_escorts()

func _fire_escorts() -> void:
	for support in escorts:
		support.fire()

# Called after the ship moved. Distance, not time, drives the escorts: when the ship stops they hold
# their ground, so the pilot can park them over another lane.
func follow_escorts() -> void:
	if escorts.is_empty():
		return
	if player.position != _trail[0]:
		_trail.insert(0, player.position)
	for index in escorts.size():
		escorts[index].position = _trail_point((index + 1) * ESCORT_SPACING) - player.position
	var length := 0.0
	for index in range(1, _trail.size()):
		length += _trail[index - 1].distance_to(_trail[index])
		if length >= ESCORT_SPACING * DRONE_UPGRADE.support_count(DRONE_UPGRADE.max_rank):
			_trail.resize(index + 1)
			break

func _trail_point(distance: float) -> Vector2:
	for index in range(1, _trail.size()):
		var step := _trail[index - 1].distance_to(_trail[index])
		if step > 0.0 and distance <= step:
			return _trail[index - 1].lerp(_trail[index], distance / step)
		distance -= step
	return _trail[-1]

# A ship that has not moved yet has no path, so its first escorts line up on the side with the most room.
func _start_trail() -> void:
	var side := 1.0 if player.position.x <= player.get_viewport_rect().size.x * 0.5 else -1.0
	var length := ESCORT_SPACING * DRONE_UPGRADE.support_count(DRONE_UPGRADE.max_rank)
	_trail = [player.position, player.position + Vector2(side * length, 0)]

func sync_support() -> void:
	_sync_satellites()
	_sync_guard_blades()
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.ESCORT_DRONE)
	if player.state >= Player.State.DYING or rank == 0:
		_stop_escorts()
		return
	var desired := DRONE_UPGRADE.support_count(rank)
	while escorts.size() > desired:
		var support := escorts.pop_back() as Node2D
		support.burst_out()
		support.hide()
		support.queue_free()
	while escorts.size() < desired:
		var support := DRONE.instantiate() as Node2D
		if escorts.is_empty():
			_start_trail()
		support.slot = escorts.size()
		escorts.append(support)
		support.position = _trail_point(escorts.size() * ESCORT_SPACING) - player.position
		player.add_child(support)
		# Drawn under the ship, which often flies back over its own path.
		player.move_child(support, 0)

func stop_support() -> void:
	volley_left = 0
	_escort_wait = 0.0
	_stop_escorts()
	if is_instance_valid(satellites):
		satellites.shutdown()
	satellites = null
	if is_instance_valid(guard_blades): guard_blades.shutdown()
	guard_blades = null

func _sync_guard_blades() -> void:
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.GUARD_BLADES)
	if player.state >= Player.State.DYING or rank == 0:
		if is_instance_valid(guard_blades): guard_blades.shutdown()
		guard_blades = null
		return
	if not is_instance_valid(guard_blades):
		guard_blades = GUARD_BLADES.instantiate()
		player.add_child(guard_blades)
	guard_blades.sync_rank(rank)

func _sync_satellites() -> void:
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.ORBITING_SATELLITES)
	if player.state >= Player.State.DYING or rank == 0:
		if is_instance_valid(satellites): satellites.shutdown()
		satellites = null
		return
	if not is_instance_valid(satellites):
		satellites = SATELLITES.instantiate()
		player.add_child(satellites)
	satellites.sync_rank(rank)

func _stop_escorts() -> void:
	for support in escorts:
		if is_instance_valid(support):
			support.burst_out()
			support.hide()
			support.set_process(false)
			support.queue_free()
	escorts.clear()

func fire_primary() -> void:
	if not is_instance_valid(player) or player.state >= Player.State.DYING:
		return
	_spawn_gun(Player.WEAPON_PRIMARY.projectile, player.primary_origin, Player.WEAPON_PRIMARY.damage, PlayerHitSnapshot.Kind.GUN)
	player.play_shot_recoil()
	_muzzle_flash()
	Sfx.play_from(player.shooting_audio, &"player_shot")
	player.canShooting = false
	player.shooting_delay_timer.start()
	if player.loadout.side_shot:
		_fire_side_shots()
	_escort_wait = player.loadout.fire_delay * ESCORT_REPLY

# FIRE_RATE ranks show as a muzzle flash that grows with the rank, riding on the ship.
func _muzzle_flash() -> void:
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.FIRE_RATE)
	if rank > 0:
		FlashDisc.spawn(player, player.primary_origin.global_position, Color("7ad9ff") if TeamTint.row(player.id_Player) == 1 else Color("ff5a4d"), 2.0 + rank, 0.06)

func _fire_side_shots() -> void:
	var projectile := Player.WEAPON_SIDE.projectile
	var authored_damage := player.loadout.side_base_damage
	_spawn_gun(projectile, player.left_origin, authored_damage, PlayerHitSnapshot.Kind.SIDE_GUN, SIDE_SPREAD_SPEED)
	_spawn_gun(projectile, player.right_origin, authored_damage, PlayerHitSnapshot.Kind.SIDE_GUN, -SIDE_SPREAD_SPEED)
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.SIDE_SHOT)
	if SIDE_UPGRADE.projectile_count(rank) < 4:
		return
	_spawn_gun(
		projectile,
		player.left_origin,
		authored_damage,
		PlayerHitSnapshot.Kind.SIDE_GUN,
		-EXTRA_SIDE_SPREAD_SPEED,
		SIDE_UPGRADE.secondary_damage_scale,
		SIDE_UPGRADE.secondary_visual_tier(rank)
	)
	_spawn_gun(
		projectile,
		player.right_origin,
		authored_damage,
		PlayerHitSnapshot.Kind.SIDE_GUN,
		EXTRA_SIDE_SPREAD_SPEED,
		SIDE_UPGRADE.secondary_damage_scale,
		SIDE_UPGRADE.secondary_visual_tier(rank)
	)

func _spawn_gun(
	packed: PackedScene,
	origin: Marker2D,
	authored_damage: float,
	source_kind: PlayerHitSnapshot.Kind,
	speed_x: float = 0.0,
	damage_multiplier: float = 1.0,
	visual_tier: int = -1
) -> void:
	var shot := ProjectilePool.spawn(packed, origin.global_position, player.get_parent())
	shot.player_Id = player.id_Player
	var tier := mini(player.loadout.rank_for(UpgradeDefinition.Effect.DAMAGE), 4)
	if packed == Player.WEAPON_SIDE.projectile:
		tier = [0, 1, 2, 4][clampi(player.loadout.rank_for(UpgradeDefinition.Effect.SIDE_SHOT) - 1, 0, 3)]
	if visual_tier >= 0: tier = visual_tier
	shot.set_foundation_damage(authored_damage, player.loadout.direct_damage_multiplier * damage_multiplier, tier)
	var effects := PlayerHitEffects.find_service(player)
	if effects:
		var hit := effects.create_hit(StringName(player.id_Player), minf(authored_damage, shot.damage_Max), shot.damage, player.loadout.acquired_ranks, source_kind, player.loadout.critical_chance)
		if hit:
			shot.configure_hit(hit, effects)
	shot.speedX = speed_x
	shot.scale = Vector2.ONE
	shot.rotation = Vector2.UP.angle_to(Vector2(shot.speedX, shot.speedY))
