extends SceneTree

const FIRE := [Color("fff8e8"), Color("ff9d32"), Color("e15a43"), Color("9c2020")]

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
	_check_scaling()
	_check_disc_atlas()
	await _check_cap_and_cleanup()
	await _check_enemy_destruction()
	print("Pixel explosion: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _check_scaling() -> void:
	var colors := PackedColorArray(FIRE)
	var light := PixelExplosion.spawn(stage, Vector2.ZERO, colors, 10.0, 0.0)
	var heavy := PixelExplosion.spawn(stage, Vector2.ZERO, colors, 24.0, 1.0)
	var rock := PixelExplosion.spawn(stage, Vector2.ZERO, colors, 13.0, 0.0, false)
	check(light.puff_count() == 5 and light.debris_count() == 1, "fodder explodes in a few puffs with one chunk of debris")
	check(heavy.puff_count() == 14 and heavy.debris_count() == 5, "heavy ships explode in more puffs and debris")
	check(heavy._duration > light._duration, "heavy explosions burn longer")
	check(rock.debris_count() == 0, "rocks shed no hull debris")
	check(heavy.z_index < 0, "fireballs draw below ships and shots so bullets stay readable")
	EffectsQuality.reduced = true
	var reduced := PixelExplosion.spawn(stage, Vector2.ZERO, colors, 24.0, 1.0)
	EffectsQuality.reduced = false
	check(reduced.puff_count() == 7 and reduced.debris_count() == 2, "REDUCED halves puffs and debris")
	for explosion in [light, heavy, rock, reduced]:
		explosion.free()


func _check_disc_atlas() -> void:
	var image := PixelExplosion.disc_atlas().get_image()
	var radius := 6
	var left := radius * (radius - 1)
	check(image.get_pixel(left, radius).a > 0.5 and image.get_pixel(left + radius * 2 - 1, radius).a > 0.5, "a disc spans its full width at the middle row")
	check(image.get_pixel(left, 0).a < 0.5 and image.get_pixel(left + radius * 2 - 1, radius * 2 - 1).a < 0.5, "a disc leaves its cell corners empty")


func _check_cap_and_cleanup() -> void:
	var spawned := 0
	for index in PixelExplosion.MAX_ACTIVE + 4:
		if PixelExplosion.spawn(stage, Vector2.ZERO, PackedColorArray(FIRE), 12.0, 0.5):
			spawned += 1
	check(spawned == PixelExplosion.MAX_ACTIVE, "the explosion counter keeps the global cap")
	await create_timer(1.5).timeout
	check(PixelExplosion._active == 0 and get_nodes_in_group(&"pixel_explosion").is_empty(), "explosions free themselves once their puffs and debris are gone")


func _make_enemy(kind: String) -> Variant:
	var enemy = load("res://scenes/enemies/" + kind + ".tscn").instantiate()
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


func _explosion_of(enemy: Variant) -> PixelExplosion:
	enemy._destroy()
	for child in stage.get_children():
		if child is PixelExplosion and child.global_position == enemy.global_position.round():
			return child
	return null


func _check_enemy_destruction() -> void:
	root.get_node("Events").screen_shake_requested.connect(_on_shake)
	var drone = _make_enemy("drone")
	var mother_ship = _make_enemy("mother_ship")
	mother_ship.position = Vector2(300, 260)
	var asteroid = _make_enemy("big_asteroid")
	asteroid.position = Vector2(100, 100)
	await process_frame
	var small := _explosion_of(drone)
	var big := _explosion_of(mother_ship)
	var rock := _explosion_of(asteroid)
	check(small != null and big != null and rock != null, "every destroyed enemy leaves a fireball")
	check(_shakes.size() == 3 and _shakes[0] >= 8.0 and _shakes[1] > _shakes[0] * 2.0, "kills shake the screen, heavy ships much harder than fodder")
	if small and big and rock:
		check(big.puff_count() > small.puff_count() and big._radii[0] > small._radii[0] * 1.5, "a heavy hull explodes visibly bigger than fodder")
		check(rock.debris_count() == 0 and small.debris_count() > 0, "ships shed hull debris but asteroids do not")
	root.get_node("Events").screen_shake_requested.disconnect(_on_shake)
	for node in stage.get_children():
		node.queue_free()
	await process_frame
