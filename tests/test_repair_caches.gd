extends SceneTree

const Layers := preload("res://core/collision_layers.gd")

var _failures := 0
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)

func _make_spawner() -> Variant:
	var globals := root.get_node("global")
	globals.coop = false
	globals.reset_run(4096)
	var spawner = load("res://scenes/waves/wave_spawner.gd").new()
	spawner.config = load("res://data/waves/wave_spawner_config.tres")
	spawner.catalog = load("res://data/waves/wave_catalog.tres")
	for index in 12:
		var marker := Marker2D.new()
		marker.name = "spawnPos%d" % index
		marker.position = Vector2(116 + 37 * index, -28)
		spawner.add_child(marker)
	root.add_child(spawner)
	spawner.start_run()
	spawner.set_physics_process(false)
	return spawner

func _caches(spawner: Variant) -> Array:
	return spawner.get_children().filter(func(child: Node) -> bool: return child.is_in_group(&"repair_cache"))

func _test_module_pickup() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var player = load("res://scenes/player/player.tscn").instantiate()
	stage.add_child(player)
	player.global_position = Vector2(200, 300)
	player.set_physics_process(false)
	player.energy = 1
	var module = load("res://scenes/pickups/repair_module.tscn").instantiate()
	module.amount = 1
	module.position = player.global_position
	stage.add_child(module)
	for frame in 6:
		await physics_frame
	await process_frame
	_check(player.energy == 2 and not is_instance_valid(module), "a damaged ship takes the module at once")
	_check(root.get_node("Sfx")._voices[&"repair_pickup"].any(func(voice: Node) -> bool: return voice.playing), "the repair sound rings on after the module is gone")
	stage.free()

func _test_crash() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var player = load("res://scenes/player/player.tscn").instantiate()
	stage.add_child(player)
	player.global_position = Vector2(200, 300)
	var energy: int = player.energy
	var cache = load("res://scenes/pickups/repair_cache.tscn").instantiate()
	cache.position = player.global_position
	stage.add_child(cache)
	for frame in 6:
		await physics_frame
	_check(player.energy == energy - 1 and not cache.destroyed, "ramming a cache costs one hull point and does not open it")
	stage.free()

func _run() -> void:
	await _test_cache()
	_test_schedule()
	await process_frame
	await _test_module_pickup()
	await _test_crash()
	print("Repair caches: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _test_cache() -> void:
	var cache = load("res://scenes/pickups/repair_cache.tscn").instantiate()
	root.add_child(cache)
	cache.setup(10.0, Vector2(0, 26), 3)
	_check(cache.collision_layer == Layers.ASTEROID and cache.is_in_group(&"asteroid") and not cache.armored, "player shots and the beam can hit the cache")
	var notifier = cache.get_node("VisibleOnScreenNotifier2D")
	var arrivals: Array = root.get_node("Sfx")._voices[&"repair_arrival"]
	notifier.screen_entered.emit()
	_check(arrivals[0].playing, "a cache announces its arrival")
	arrivals[0].stop()
	notifier.screen_entered.emit()
	_check(not arrivals[0].playing, "a cache announces itself only once")
	cache._hit_something(999.0)
	_check(not cache.destroyed, "enemy shots never break the cache")
	_check(cache.get_node("Sprite").frame == 0, "an untouched cache shows no cracks")
	_check(cache.receive_player_hit(6.0, &"player1") and not cache.destroyed, "the cache absorbs player damage")
	_check(cache.get_node("Sprite").frame == 1, "a damaged cache shows cracks")
	_check(cache.receive_player_hit(6.0, &"player1") and cache.destroyed, "enough damage breaks the cache open")
	_check(not cache.receive_player_hit(6.0, &"player1"), "a broken cache takes no more hits")
	await process_frame
	var modules := root.get_children().filter(func(child: Node) -> bool: return child.is_in_group(&"repair_module"))
	_check(modules.size() == 3 and modules.all(func(module: Node) -> bool: return module.amount == 1), "a broken cache drops one single-point module per repair point")
	for module in modules:
		_check(module.collision_layer == Layers.PICKUP and module.collision_mask == Layers.PLAYER, "the module is a pickup only players collect")
		module.free()
	_check(not is_instance_valid(cache) or cache.is_queued_for_deletion(), "an opened cache leaves the field at once")

func _test_schedule() -> void:
	var spawner = _make_spawner()
	var director: EncounterDirector = spawner.director
	var config: WaveSpawnerConfig = spawner.config
	director.encounter = load("res://data/waves/fleet_escort.tres")
	director.regular_elapsed = config.repair_cache_interval - 1.0
	spawner._physics_process(0.0)
	_check(_caches(spawner).is_empty(), "no cache before the first interval")
	director.regular_elapsed = config.repair_cache_interval
	spawner._spawn_repair_cache()
	var first: Array = _caches(spawner)
	_check(first.size() == 1 and is_equal_approx(first[0].life, config.repair_cache_health), "a cache arrives once the interval has passed")
	_check(first[0].repair >= 1 and first[0].repair <= 3, "each cache repairs one to three hull points")
	_check(spawner._next_repair_at > director.regular_elapsed, "the next cache waits for its interval")
	director.victories = 1
	spawner._repair_due = true
	spawner._spawn_repair_cache()
	var caches: Array = _caches(spawner)
	_check(caches.size() == 2 and not spawner._repair_due, "a cache follows every boss victory")
	_check(is_equal_approx(caches[1].life, config.repair_cache_health * config.repair_cache_act_two_health_multiplier), "act 2 caches are sturdier")
	var counts := {1: 0, 2: 0, 3: 0}
	for sample in 400:
		spawner._spawn_repair_cache()
	for cache in _caches(spawner).slice(2):
		counts[cache.repair] += 1
	_check(counts[2] > counts[1] and counts[2] > counts[3] and counts[1] > 0 and counts[3] > 0, "two modules is the most common roll, one and three stay possible")
	var coop_spawner = _make_spawner()
	coop_spawner._run_coop = true
	coop_spawner._spawn_repair_cache()
	var pair: Array = _caches(coop_spawner)
	_check(pair.size() == config.coop_repair_cache_count and pair.all(func(cache: Node) -> bool: return is_equal_approx(cache.life, config.repair_cache_health)), "co-op drops one solo-strength cache per player")
	_check(pair.size() == 2 and absf(pair[0].position.x - pair[1].position.x) >= 30.0, "co-op caches take separate lanes")
	coop_spawner.stop_run()
	coop_spawner.free()
	spawner.stop_run()
	spawner.free()
