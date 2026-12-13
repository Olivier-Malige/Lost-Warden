extends SceneTree

const ELITE := preload("res://data/enemies/elite_definition.tres")
const STYLES := ["s", "m", "l", "rock", "rock_l", "energy", "player_red", "player_blue"]
const ENEMIES := ["drone", "drone_hunter", "tie", "interceptor", "turret", "mother_ship", "mother_ship_turret", "asteroid", "big_asteroid", "dive_hunter", "bomber", "sniper", "rear_stalker", "bastion", "assault_commander"]

var failures := 0
var stage: Node2D
var _shakes: Array[float] = []


func _initialize() -> void:
	stage = Node2D.new()
	root.add_child(stage)
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	_check_styles()
	_check_debris_and_order()
	await _check_cap_and_cleanup()
	await _check_enemy_destruction()
	print("Sprite explosion: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func style(id: String) -> ExplosionStyle:
	return load("res://data/effects/explosion_" + id + ".tres")


func _check_styles() -> void:
	for id in STYLES:
		check(style(id).is_valid(), id + ": one duration per square sheet cell")
	check(style("s").duration() < style("m").duration() and style("m").duration() < style("l").duration(), "bigger tiers burn longer")
	check(style("rock_l").sheet.get_height() > style("rock").sheet.get_height(), "the big asteroid breaks into a larger rock burst")
	check(style("s").shake < style("m").shake and style("m").shake < style("l").shake and style("rock").shake < style("rock_l").shake, "bigger explosions shake the camera harder")
	check(style("s").sheet.get_height() < style("m").sheet.get_height() and style("m").sheet.get_height() < style("l").sheet.get_height(), "bigger tiers use bigger cells")
	for kind in ENEMIES:
		var enemy = load("res://scenes/enemies/" + kind + ".tscn").instantiate()
		check(enemy.definition.explosion != null, kind + ": every enemy picks a shared explosion tier")
		var animations: AnimationPlayer = enemy.get_node("anim")
		var explode := animations.get_animation(&"explode")
		for track in explode.get_track_count():
			check(not String(explode.track_get_path(track)).ends_with(":frame"), kind + ": explode no longer drives per-enemy frames")
		enemy.free()


func _check_debris_and_order() -> void:
	var light := SpriteExplosion.spawn(stage, Vector2.ZERO, style("s"))
	var heavy := SpriteExplosion.spawn(stage, Vector2.ZERO, style("l"))
	var rock := SpriteExplosion.spawn(stage, Vector2.ZERO, style("rock"))
	check(light.debris_count() == 1 and heavy.debris_count() == 5 and rock.debris_count() == 0, "debris follows the tier and rocks shed none")
	var tilts := {}
	for index in 6:
		var sample := SpriteExplosion.spawn(stage, Vector2.ZERO, style("m"))
		tilts[snappedf(sample._tilt * sample._mirror, 0.001)] = true
		check(absf(sample._tilt) <= SpriteExplosion.MAX_TILT, "the tilt stays small enough for smoke to keep rising")
		sample.free()
	check(tilts.size() > 1, "repeated explosions turn differently")
	check(heavy.z_index < 0, "fireballs draw below ships and shots so bullets stay readable")
	check(light.current_frame() == 0, "explosions start on their flash frame")
	EffectsQuality.reduced = true
	var reduced := SpriteExplosion.spawn(stage, Vector2.ZERO, style("l"))
	EffectsQuality.reduced = false
	check(reduced.debris_count() == 2, "REDUCED halves debris")
	check(SpriteExplosion.spawn(stage, Vector2.ZERO, null) == null, "a definition without a tier spawns nothing")
	for explosion in [light, heavy, rock, reduced]:
		explosion.free()


func _check_cap_and_cleanup() -> void:
	var spawned := 0
	for index in SpriteExplosion.MAX_ACTIVE + 4:
		if SpriteExplosion.spawn(stage, Vector2.ZERO, style("m")):
			spawned += 1
	check(spawned == SpriteExplosion.MAX_ACTIVE, "the explosion counter keeps the global cap")
	await create_timer(1.2).timeout
	check(SpriteExplosion.active_count() == 0 and get_nodes_in_group(&"sprite_explosion").is_empty(), "explosions free themselves once their frames and debris are gone")


func _make_enemy(kind: String, is_elite := false) -> Variant:
	var enemy = load("res://scenes/enemies/" + kind + ".tscn").instantiate()
	if is_elite:
		var context := EnemySpawnContext.new()
		context.elite = true
		context.elite_definition = ELITE
		enemy.configure_spawn(context)
	stage.add_child(enemy)
	enemy.position = Vector2(300, 100)
	enemy.set_physics_process(false)
	for timer in enemy.find_children("*", "Timer", true, false):
		timer.stop()
	for sound in enemy.find_children("*", "AudioStreamPlayer2D", true, false):
		sound.stream = null
	return enemy


func _on_shake(strength: float, _duration: float) -> void:
	_shakes.append(strength)


func _explosion_of(enemy: Variant) -> SpriteExplosion:
	enemy._destroy()
	for child in stage.get_children():
		if child is SpriteExplosion and child.global_position == enemy.global_position.round():
			return child
	return null


func _check_enemy_destruction() -> void:
	root.get_node("Events").screen_shake_requested.connect(_on_shake)
	var drone = _make_enemy("drone")
	var elite_drone = _make_enemy("drone", true)
	elite_drone.position = Vector2(100, 300)
	var carrier = _make_enemy("mother_ship")
	carrier.position = Vector2(300, 260)
	await process_frame
	var small := _explosion_of(drone)
	var elite := _explosion_of(elite_drone)
	var big := _explosion_of(carrier)
	check(small != null and elite != null and big != null, "every destroyed enemy leaves a shared explosion")
	if small and elite and big:
		check(small.style == drone.definition.explosion and big.style.sheet.get_height() > small.style.sheet.get_height(), "fodder and capital ships use different tiers")
		check(elite.style == small.style and elite.size_scale > small.size_scale, "elites reuse their tier, drawn larger")
	check(_shakes.size() == 3 and _shakes[1] > _shakes[0] and _shakes[2] > _shakes[0] * 2.0, "elites and heavy ships shake the screen harder than fodder")
	await process_frame
	check(not drone._hit_sprite.visible and not carrier._hit_sprite.visible, "the hull disappears into the explosion")
	root.get_node("Events").screen_shake_requested.disconnect(_on_shake)
	for node in stage.get_children():
		node.queue_free()
	await process_frame
