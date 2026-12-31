extends "res://tests/player/test_player_hit_contract.gd"

const UPGRADE: UpgradeDefinition = preload("res://data/upgrades/escort_drone.tres")
const BOLT := preload("res://scenes/player/weapons/drone_bolt.tscn")

func active_bolts() -> Array:
	return get_nodes_in_group(&"player_Shot").filter(func(shot): return not shot.get_meta("pooled", false) and shot.get_meta("pool_key", "") == BOLT.resource_path)

func materialize_bolts() -> void:
	for id in effects._requests.keys(): effects._materialize(id)
	for shot in active_bolts(): shot.set_physics_process(false)

func reset_case() -> void:
	for shot in active_bolts(): ProjectilePool.despawn(shot)
	for target in get_nodes_in_group(&"enemy"):
		if stage.is_ancestor_of(target): target.free()
	for group in [&"critical_impact", &"energy_chain", &"combat_feedback", &"pixel_burst", &"flash_disc"]:
		for visual in get_nodes_in_group(group):
			if stage.is_ancestor_of(visual): visual.free()
	for player in [p1, p2]:
		player.weapons.stop_support()
		player.loadout.reset()
		player.state = player.State.ACTIVE
		player.position = Vector2(200 if player == p1 else 450, 350)
		player.reset_weapon_input()
	effects.start([p1, p2], globals.run_random)
	accepted.clear()
	await settle()

func equip(player: Node, rank: int) -> void:
	for index in rank: check(player.apply_upgrade(UPGRADE).applied, "each authored drone rank must acquire normally")
	check(is_instance_valid(player.weapons.escort), "acquisition immediately creates the support")
	check(player.weapons.escorts.size() == UPGRADE.support_count(rank), "support counts follow the authored one / one / two rank progression")
	for support in player.weapons.escorts: support.set_process(false)

func run() -> void:
	globals = root.get_node("global")
	events = root.get_node("Events")
	globals.Debug = false
	globals.coop = true
	globals.reset_run(909)
	root.size = Vector2i(640, 400)
	stage = Node2D.new()
	root.add_child(stage)
	pool = ProjectilePool.new()
	stage.add_child(pool)
	effects = PlayerHitEffects.new()
	effects.name = "PlayerHitEffects"
	stage.add_child(effects)
	for index in 2:
		var player = load("res://scenes/player/player.tscn").instantiate()
		player.set_Player_2 = index == 1
		stage.add_child(player)
		player.set_physics_process(false)
		player.set_process(false)
		for kind in ["AudioStreamPlayer", "AudioStreamPlayer2D"]:
			for audio in player.find_children("*", kind, true, false): audio.stream = null
		if index == 0: p1 = player
		else: p2 = player
	effects.hit_accepted.connect(func(hit, target, at, first): accepted.append({"hit": hit, "target": target, "position": at, "first": first}))
	await reset_case()
	check(UPGRADE.foundation_errors().is_empty() and PackedFloat32Array(UPGRADE.rank_values) == PackedFloat32Array([0.4, 0.6, 0.7]) and UPGRADE.interval_values.is_empty(), "all drone ranks match the approved contract")
	for field in ["projectile_speed", "projectile_lifetime"]:
		var invalid := UPGRADE.duplicate() as UpgradeDefinition
		invalid.weapon = UPGRADE.weapon.duplicate()
		invalid.weapon.set(field, NAN)
		check(not invalid.foundation_errors().is_empty(), "nonfinite weapon data must reject before offers: " + field)
	var invalid_cap := UPGRADE.duplicate() as UpgradeDefinition
	invalid_cap.weapon = UPGRADE.weapon.duplicate()
	invalid_cap.weapon.active_limit = 21
	check(not invalid_cap.foundation_errors().is_empty(), "the authored bolt cap cannot exceed twenty")
	var invalid_count := UPGRADE.duplicate() as UpgradeDefinition
	invalid_count.support_counts = PackedInt32Array([1, 2, 3])
	check(not invalid_count.foundation_errors().is_empty(), "support data cannot spawn a third companion")
	for rank in range(1, 4):
		for boosted in [false, true]: await rank_and_flight(rank, boosted)
	await movement_and_reactors()
	await trail_following()
	await capacity()
	await reply_timing()
	await beam_cadence()
	await modifiers_and_contacts()
	await chain_exclusion()
	await lifecycle()
	if DisplayServer.get_name() != "headless": await native_presentation()
	stage.free()
	await settle()
	print("Escort drone: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func rank_and_flight(rank: int, boosted: bool) -> void:
	await reset_case()
	equip(p1, rank)
	var drone = p1.weapons.escort
	for index in 5 if boosted else 0:
		p1.loadout.apply_foundation(&"damage")
		p1.loadout.apply_foundation(&"fire_rate")
	var aside = enemy(&"aside", drone.muzzle.global_position + Vector2(60, -100), 100)
	await settle()
	p1.weapons.update_autonomous(20)
	check(effects.get_debug_snapshot().requests == 0 and drone.flash == 0, "escorts never fire on their own, even with an enemy in reach")
	p1.weapons.fire_primary()
	p1.weapons.update_autonomous(p1.loadout.fire_delay * 0.4)
	materialize_bolts()
	check(active_bolts().is_empty(), "escorts wait before answering the main shot")
	p1.weapons.update_autonomous(p1.loadout.fire_delay * 0.2)
	p1.weapons.update_autonomous(p1.loadout.fire_delay * 0.4)
	materialize_bolts()
	check(active_bolts().size() == UPGRADE.support_count(rank) and get_nodes_in_group(&"escort_drone").size() == UPGRADE.support_count(rank), "each main shot sends exactly one bolt per escort")
	var expected: float = UPGRADE.rank_value(rank) * (2.25 if boosted else 1.0)
	for index in active_bolts().size():
		var bolt = active_bolts()[index]
		check(is_equal_approx(bolt.damage, expected) and is_equal_approx(bolt.hit_snapshot.damage(), expected), "common DAMAGE applies exactly once")
		check(Vector2(bolt.speedX, bolt.speedY).is_equal_approx(Vector2(0, -360)) and is_equal_approx(bolt.remaining_lifetime, 1), "bolts leave straight up and ignore enemies on the side")
	var shot = active_bolts()[0]
	for other in active_bolts().slice(1): ProjectilePool.despawn(other)
	for gun in get_nodes_in_group(&"player_Shot"):
		if gun != shot and not gun.get_meta("pooled", false): ProjectilePool.despawn(gun)
	aside.position = shot.position
	await settle()
	check(is_equal_approx(aside.life, 100 - expected) and aside.last_player_hit_owner == &"player1", "real Area2D contact applies the exact authored direct amount and owner")
	check(shot.get_meta("pooled", false) and effects.get_debug_snapshot().reservations == 0, "impact safely returns the bolt and releases its reservation")
	p1.reset_weapon_input()
	check(p1.weapons.escort == drone, "generic input reset preserves the escort")
	check(drone.find_children("*", "CollisionObject2D", true, false).is_empty(), "support never blocks movement or intercepts projectiles")

func movement_and_reactors() -> void:
	await reset_case()
	for player in [p1, p2]:
		equip(player, 2)
		var first = player.weapons.escort
		player.apply_upgrade(UPGRADE)
		check(player.weapons.escort == first and player.weapons.escorts.size() == 2 and is_equal_approx(player.weapons.escorts[1].position.length(), 96), "rank three adds a second escort further back without replacing the original drone")
		for motion in [Vector2(-1, -1), Vector2(1, 1), Vector2.ZERO]:
			player._motion = motion
			player.effects.update_reactor(motion.y, 1.0)
			for support in player.weapons.escorts:
				support.set_process(false)
				support._last_anchor = support.global_position - motion * 4
				support._lag = Vector2.ZERO
				support._process(0.016)
				var expected_bank := 1 if motion.x < 0 else (2 if motion.x > 0 else 0)
				check(support.bank == expected_bank and int(support.hull.frame / 6.0) == support.team * 3 + expected_bank, "both owners bank through dedicated left/right frames with their own movement")
				check(support._reactors.size() == 2, "every escort has two reduced copies of the Nomad reactors")
				for reactor in support._reactors:
					check(is_equal_approx(reactor.scale.y, player.effects._reactor_length_scale) and is_equal_approx(reactor.modulate.a, player.effects._reactor_brightness), "escort exhaust length and brightness use the player's smoothed reactor state")
					for particles in reactor.get_children():
						check(is_equal_approx(particles.self_modulate.a, player.effects._reactor_amount_ratio) and is_equal_approx(particles.speed_scale, player.effects._reactor_speed_scale), "forward, braking and idle emission match the existing player reactor response")
		player._motion = Vector2.ZERO

func fly(player: Node, step: Vector2, frames: int) -> void:
	for index in frames:
		player.position += step
		player.weapons.follow_escorts()

func trail_following() -> void:
	await reset_case()
	for player in [p1, p2]:
		var start: Vector2 = player.position
		equip(player, 3)
		var near = player.weapons.escorts[0]
		var far = player.weapons.escorts[1]
		var side := 1 if player == p1 else -1
		check(near.position == Vector2(48 * side, 0) and far.position == Vector2(96 * side, 0), "escorts deploy in line toward the roomier side before the ship moves")
		fly(player, Vector2(0, -3), 10)
		check(near.global_position.is_equal_approx(start + Vector2(18 * side, 0)), "escorts advance along the old line by the distance the ship travels")
		fly(player, Vector2(0, -3), 40)
		check(near.position.is_equal_approx(Vector2(0, 48)) and far.position.is_equal_approx(Vector2(0, 96)), "escorts trail behind a ship on a straight course")
		var corner: Vector2 = player.position
		fly(player, Vector2(3 * side, 0), 24)
		check(near.global_position.is_equal_approx(corner + Vector2(24 * side, 0)) and far.global_position.is_equal_approx(corner + Vector2(0, 24)), "escorts take the corner where the ship turned instead of cutting it")
		var parked: Vector2 = far.global_position
		fly(player, Vector2.ZERO, 120)
		check(far.global_position == parked, "a stopped ship leaves its escorts holding their ground")
		fly(player, Vector2(0.05, 0), 400)
		check(player.weapons._trail.size() < 450, "slow flight keeps a bounded trail")
		fly(player, Vector2(2, 0), 200)
		check(player.weapons._trail.size() <= 50, "the trail forgets the path behind the last escort")
		player.position = start
		near._last_anchor = near.global_position - Vector2(100, 0)
		near._process(1.0 / 60.0)
		check(near._lag.length() <= near.MAX_LAG, "sudden relocation cannot create an unbounded hull offset")
		check(near.muzzle.position == near.hull.position + Vector2(0, -7), "the emitter moves with the hull")
		var glide: Vector2 = near._glide
		near._process(0)
		check(near._glide == glide, "zero elapsed time cannot advance the glide")
		near._process(2.0)
		check(near._lag.length() < 0.001 and absf(near._glide.x) <= 0.651 and absf(near._glide.y) <= 1.501, "a held escort settles to the small idle hover without drift")

func capacity() -> void:
	await reset_case()
	for player in [p1, p2]: equip(player, 3)
	check(p2.weapons.escort.team == 1, "P2 has its own blue team frames")
	for index in 14:
		for player in [p1, p2]: player.weapons._fire_escorts()
	check(effects.get_debug_snapshot().reservations == 40, "escort pairs share twenty flying or reserved bolts per owner")
	materialize_bolts()
	for player in [p1, p2]:
		check(active_bolts().filter(func(shot): return shot.player_Id == player.id_Player).size() == 20, "each owner keeps an independent bolt cap")
	for shot in active_bolts(): shot._physics_process(1.01)
	await settle()
	check(active_bolts().is_empty() and effects.get_debug_snapshot().reservations == 0, "expiry clears all root leases and active capacity")
	check(UPGRADE.weapon.active_limit >= ceili(2 * UPGRADE.weapon.projectile_lifetime / p1.STATS.shoot_delay_min), "the cap never starves two escorts at the fastest cadence")

func reply_timing() -> void:
	await reset_case()
	equip(p1, 1)
	var weapons = p1.weapons
	var half: float = p1.loadout.fire_delay * weapons.ESCORT_REPLY
	for shot in 3:
		weapons.fire_primary()
		weapons.update_autonomous(half * 0.9)
		check(effects.get_debug_snapshot().reservations == shot, "an escort holds its bolt until half the fire delay")
		if shot == 1: p1.loadout.apply_foundation(&"fire_rate")
		weapons.update_autonomous(half * 0.2)
		weapons.update_autonomous(half * 0.9)
		check(effects.get_debug_snapshot().reservations == shot + 1, "each main shot is answered exactly once, even when the fire rate changes meanwhile")
	weapons.fire_primary()
	p1.position.x += 40
	weapons.follow_escorts()
	var muzzle: Vector2 = weapons.escort.muzzle.global_position
	weapons.update_autonomous(half * 1.1)
	materialize_bolts()
	check(active_bolts().any(func(bolt): return bolt.global_position.is_equal_approx(muzzle)), "the bolt leaves from where the escort is when it fires")
	var sent: int = effects.get_debug_snapshot().reservations
	weapons.fire_primary()
	weapons.stop_support()
	weapons.sync_support()
	weapons.update_autonomous(half * 1.1)
	check(effects.get_debug_snapshot().reservations == sent, "removing the escorts cancels their pending answer")
	weapons.fire_primary()
	p1.state = p1.State.DYING
	weapons.update_autonomous(half * 1.1)
	check(effects.get_debug_snapshot().reservations == sent, "no escort answers for a dying ship")
	p1.state = p1.State.ACTIVE

func beam_cadence() -> void:
	await reset_case()
	equip(p1, 3)
	p1.beam_active = true
	var volleys := 0
	for frame in 60:
		var before: int = effects.get_debug_snapshot().requests
		p1.weapons.update_autonomous(1.0 / 60.0)
		if effects.get_debug_snapshot().requests > before: volleys += 1
	p1.beam_active = false
	check(volleys >= 5 and volleys <= 6, "escorts keep the manual cadence while the beam is held: %d volleys" % volleys)
	materialize_bolts()

func modifiers_and_contacts() -> void:
	await reset_case()
	equip(p1, 3)
	var one = enemy(&"direct", Vector2(250, 220), 100)
	var two = enemy(&"arc", Vector2(280, 170), 100)
	await settle()
	var seed_state: int = effects.combat_random(&"player1").state
	var trace: Array[bool] = []
	for owner_id in [&"player1", &"player2"]:
		for replay in 2:
			effects.combat_random(owner_id).state = seed_state
			var rolls: Array[bool] = []
			for index in 32:
				var rolled_hit: PlayerHitSnapshot = effects.create_hit(owner_id, 0.9, 0.9, {}, PlayerHitSnapshot.Kind.DRONE, 0.3)
				rolls.append(rolled_hit.is_critical())
				effects.release_root(rolled_hit)
			if trace.is_empty(): trace.assign(rolls)
			else: check(rolls == trace, "personal combat RNG replays the same emission critical trace")
	effects.queue_drone_bolt(&"player1", UPGRADE, 3, Vector2(250, 300), Vector2.UP, 2.25, {&"piercing": 1, &"energy_chains": 1}, 1.0)
	materialize_bolts()
	var shot = active_bolts()[0]
	shot.position = one.position
	await settle()
	check(is_equal_approx(one.life, 96.85) and not shot.get_meta("pooled", false) and shot.remaining_penetrations == 0, "legacy compatible piercing retains emission-time critical damage on its first real contact")
	check(two.life == 100 and accepted.size() == 1 and effects._chain_cooldowns.is_empty() and get_nodes_in_group(&"energy_chain").is_empty(), "drone criticals cannot emit electric chains or consume the cannon cooldown")
	check(not effects.resolve_hit(shot.hit_snapshot, one), "a drone's piercing root cannot hit the same target twice")
	await settle()
	check(two.life == 100 and not shot.get_meta("pooled", false), "rejected duplicate contacts preserve the remaining projectile without damaging nearby enemies")
	var third = enemy(&"penetrated", Vector2(320, 220), 100)
	shot.position = third.position
	await settle()
	check(is_equal_approx(third.life, 97.48) and shot.get_meta("pooled", false), "the next unvisited direct target receives eighty percent of the same critical root")
	effects.queue_drone_bolt(&"player2", UPGRADE, 1, Vector2(450, 300), Vector2.UP, 1, {}, 0)
	materialize_bolts()
	var reused = active_bolts()[0]
	check(reused == shot and reused.remaining_penetrations == 0 and not reused.hit_snapshot.is_critical() and reused.player_Id == "player2" and reused.remaining_lifetime == 1, "pool reuse clears old owner, penetration, critical, damage decay and lifetime")
	ProjectilePool.despawn(reused)
	await settle()
	var data: BossDefinition = load("res://data/bosses/dread_ark.tres")
	var boss = data.scene.instantiate()
	boss.boss_data = data
	var context := EnemySpawnContext.new()
	context.combat_id = &"escort_boss"
	boss.configure_spawn(context)
	boss.position = Vector2(450, 150)
	stage.add_child(boss)
	boss.set_physics_process(false)
	boss.attack = boss.Attack.IDLE
	await settle()
	var packet: PlayerHitSnapshot = effects.create_hit(&"player1", 0.9, 0.9, {}, PlayerHitSnapshot.Kind.DRONE, 1)
	var total: float = boss.life + boss.get_node("PortCannon").life
	check(effects.resolve_hit(packet, boss.get_node("PortCannon")) and not effects.resolve_hit(packet, boss), "one drone root cannot damage another surface of the same multipart boss")
	check(is_equal_approx(boss.life + boss.get_node("PortCannon").life, total - 1.8), "multipart exclusion preserves exact critical damage")
	effects.release_root(packet)
	boss.free()

func chain_exclusion() -> void:
	for owner_id in [&"player1", &"player2"]:
		await reset_case()
		var target = enemy(&"drone_contact", Vector2(240, 200), 100)
		var nearby = enemy(&"chain_candidate", Vector2(280, 150), 100)
		await settle()
		effects.queue_drone_bolt(owner_id, UPGRADE, 3, Vector2(240, 300), Vector2.UP, 2.25, {&"energy_chains": 3}, 1.0)
		materialize_bolts()
		var shot = active_bolts()[0]
		check(shot.hit_snapshot.is_critical() and shot.hit_snapshot.modifier_rank(&"energy_chains") == 0, "drone snapshots retain criticals but discard electric-chain capability")
		shot.position = target.position
		await settle()
		check(is_equal_approx(target.life, 96.85) and target.last_player_hit_owner == owner_id and nearby.life == 100, "each owner's real drone impact deals only its direct critical damage")
		check(get_nodes_in_group(&"energy_chain").is_empty() and effects._chain_cooldowns.is_empty() and effects.get_debug_snapshot().roots == 0, "drone impacts create no lightning, chain cooldown or retained proc root")
		var raw: PlayerHitSnapshot = effects.create_hit(owner_id, 1, 1, {&"energy_chains": 3}, PlayerHitSnapshot.Kind.DRONE)
		check(effects.resolve_hit(raw, target), "a raw drone packet still resolves its direct damage")
		effects.release_root(raw)
		await settle()
		check(nearby.life == 100 and get_nodes_in_group(&"energy_chain").is_empty() and effects._chain_cooldowns.is_empty(), "source-kind exclusion blocks lightning even on an unfiltered drone packet")
		var gun: PlayerHitSnapshot = effects.create_hit(owner_id, 1, 1, {&"energy_chains": 1})
		check(effects.resolve_hit(gun, target), "the same owner's cannon can still trigger its normal chain immediately")
		effects.release_root(gun)
		await settle()
		check(is_equal_approx(nearby.life, 99.55) and get_nodes_in_group(&"energy_chain").size() == 1, "cannon lightning remains available after drone impacts")

func lifecycle() -> void:
	await reset_case()
	equip(p1, 1)
	equip(p2, 1)
	var drone = p1.weapons.escort
	enemy(&"lifecycle", Vector2(224, 200), 100)
	await settle()
	Input.action_press(p1.controller + "_beam")
	p1._update_weapons(0.1)
	p1._update_weapons(0.1)
	Input.action_release(p1.controller + "_beam")
	materialize_bolts()
	check(p1.beam_active and active_bolts().size() == 1, "the escort fires while the beam is held")
	var shot = active_bolts()[0]
	shot.set_physics_process(true)
	drone.set_process(true)
	var at: Vector2 = shot.position
	var lifetime: float = shot.remaining_lifetime
	var age: float = drone.age
	var glide: Vector2 = drone._glide
	paused = true
	await process_frame
	await process_frame
	check(shot.position == at and shot.remaining_lifetime == lifetime and drone.age == age and p1.weapons.escort == drone, "choice pause freezes support and flight without destroying the drone")
	check(drone._glide == glide, "choice pause also preserves the gliding displacement and hover phase")
	paused = false
	shot.set_physics_process(false)
	drone.set_process(false)
	effects.queue_drone_bolt(&"player1", UPGRADE, 1, Vector2(224, 300), Vector2.UP, 1, {}, 0)
	p1.set_state(p1.State.DYING)
	check(p1.weapons.escort == null and is_instance_valid(p2.weapons.escort) and effects.get_debug_snapshot().requests == 0, "DYING removes only the owner's support and cancels reserved emissions")
	var victim = enemy(&"after_death", shot.position, 100)
	await settle()
	check(is_equal_approx(victim.life, 99.6) and shot.get_meta("pooled", false) and not accepted.back().first, "airborne direct bolts may finish after owner death without new procs")
	await reset_case()
	check(get_nodes_in_group(&"escort_drone").is_empty() and active_bolts().is_empty() and effects.get_debug_snapshot().roots == 0, "reset leaves no support or old root behind")
	# Let the retreat pops of the reset drones finish before counting nodes.
	await create_timer(0.3).timeout
	var baseline := get_node_count()
	for cycle in 3:
		var world = load("res://scenes/world/world.tscn").instantiate()
		root.add_child(world)
		world.get_node("waveGenerator").stop_run()
		for player in world.progression.players: player.set_physics_process(false)
		if cycle != 1:
			var pilot = world.progression.players[0]
			pilot.apply_upgrade(UPGRADE)
			world.hit_effects.queue_drone_bolt(&"player1", UPGRADE, 1, Vector2(220, 300), Vector2.UP, 1, {}, 0)
		world.free()
		await settle()
		check(get_node_count() == baseline and get_nodes_in_group(&"escort_drone").is_empty(), "restarting clears supports and deferred requests without node growth: %d / %d" % [get_node_count(), baseline])

func native_presentation() -> void:
	await reset_case()
	stage.visible = false
	for layout in ["solo", "native", "wide"]:
		var wide: bool = layout == "wide"
		globals.coop = layout != "solo"
		root.size = Vector2i(960 if wide else 640, 400)
		var world = load("res://scenes/world/world.tscn").instantiate()
		root.add_child(world)
		world.get_node("waveGenerator").stop_run()
		var previous := stage
		stage = world
		var viewport_offset := maxf((root.size.x - 640.0) * 0.5, 0.0)
		for player in world.progression.players:
			player.set_physics_process(false)
			player.position = Vector2((180 if player.id_Player == "player1" else 460) + viewport_offset, 330)
			equip(player, 3)
			enemy(StringName("native_" + player.id_Player), player.position + Vector2(50 if player.id_Player == "player1" else -50, -120), 100)
			player.weapons.fire_primary()
			player.weapons.update_autonomous(player.loadout.fire_delay)
		stage = previous
		await create_timer(0.1).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_webp(ProjectSettings.globalize_path("res://escort_drone_%s.webp" % layout), true) == OK, "solo, native and wide ownership/aim captures save")
		if layout == "solo":
			var pilot = world.progression.players[0]
			for sample in 48:
				var direction := 1 if sample < 12 else (-1 if sample < 24 else 0)
				pilot.position.x += direction * 3
				pilot._motion = Vector2(direction, 0)
				pilot._update_movement_animation(direction)
				pilot.animation_player.advance(0)
				pilot.weapons.follow_escorts()
				for support in pilot.weapons.escorts: support._process(1.0 / 60.0)
				await process_frame
				if sample in [0, 10, 14, 26, 47]:
					await RenderingServer.frame_post_draw
					check(root.get_texture().get_image().save_webp(ProjectSettings.globalize_path("res://escort_drone_glide_%d.webp" % sample), true) == OK, "native gliding captures show trailing, reversal and settling")
		for motion in [Vector2(-1, -1), Vector2(1, 1), Vector2.ZERO]:
			for player in world.progression.players:
				player._motion = motion
				player._update_movement_animation(motion.x)
				player.animation_player.advance(0)
				player.effects.update_reactor(motion.y, 1.0)
				for support in player.weapons.escorts: support._process(0.016)
			await create_timer(0.2).timeout
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_webp(ProjectSettings.globalize_path("res://escort_drone_motion_%s_%d.webp" % [layout, int(motion.x)]), true) == OK, "banking and matched forward/braking/idle reactors save in each viewport")
		for edge in [false, true]:
			for player in world.progression.players:
				var side_width := maxf((root.size.x - 640.0) * 0.5, 0.0)
				player.position = Vector2(player.STATS.bound_min.x if player.id_Player == "player1" else player.STATS.bound_max.x, player.STATS.bound_min.y if edge else player.STATS.bound_max.y) + Vector2(side_width, 0)
				player.weapons.follow_escorts()
				player.weapons.escort._process(0)
				var drone = player.weapons.escort
				var screen_y: float = drone.get_global_transform_with_canvas().origin.y + drone.hull.position.y
				check(screen_y >= 12 and screen_y <= 388, "escorts stay visible at the edges")
				for support in player.weapons.escorts:
					support._process(0)
					var screen_x: float = support.get_global_transform_with_canvas().origin.x + support.hull.position.x
					check(screen_x >= player.STATS.bound_min.x + side_width and screen_x <= player.STATS.bound_max.x + side_width, "both escorts stay in the arena without covering the HUD at the movement boundaries")
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_webp(ProjectSettings.globalize_path("res://escort_drone_edges_%s_%s.webp" % [layout, "top" if edge else "bottom"]), true) == OK, "support remains visible at upper and lower playfield edges")
		var ui = load("res://scenes/ui/upgrade_selection.tscn").instantiate()
		root.add_child(ui)
		var offers := [UPGRADE.offer_snapshot(2), load("res://data/upgrades/micro_missiles.tres").offer_snapshot(0), load("res://data/upgrades/energy_chains.tres").offer_snapshot(0)]
		var participants := {}
		for player in world.progression.players: participants[StringName(player.id_Player)] = {"build": player.loadout.foundation_snapshot(), "offers": offers}
		ui.open(900, participants, {"level": 4, "xp": 0, "next_threshold": 21})
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_webp(ProjectSettings.globalize_path("res://escort_drone_choices_%s.webp" % layout), true) == OK, "owner cards and miniatures save")
		ui.free()
		world.free()
		await settle()
	root.size = Vector2i(640, 400)
	globals.coop = true
	stage.visible = true
