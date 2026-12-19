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

func _run() -> void:
	_test_wreck()
	_test_wreck_schedule()
	_test_asteroid_field()
	_test_formation_limit()
	await process_frame
	print("Act two pressure: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _test_wreck() -> void:
	var wreck = load("res://scenes/obstacles/wreck.tscn").instantiate()
	root.add_child(wreck)
	wreck.setup(13, Vector2(0, 40), 0.0)
	_check(wreck.armored and wreck.is_in_group(&"asteroid"), "wrecks are armored so shots and the beam stop on them")
	_check(wreck.collision_layer == Layers.ASTEROID and wreck.collision_mask == (Layers.PLAYER | Layers.ENEMY), "wrecks share the asteroid layer and touch players and enemies")
	_check(wreck.get_node("Sprite").region_rect == Rect2(64, 0, 64, 64), "variants wrap around the wreckage sheet")
	wreck._hit_something(999.0)
	_check(not wreck.destroyed and not wreck.is_queued_for_deletion(), "wrecks cannot be destroyed")
	var start: Vector2 = wreck.position
	wreck._physics_process(1.0)
	_check(wreck.position.is_equal_approx(start + Vector2(0, 40)), "wrecks drift down at their set speed")
	var ship := Area2D.new()
	var ship_script := GDScript.new()
	ship_script.source_code = "extends Area2D\nvar taken := 0.0\nfunc _hit_something(damage: float = 0.0, _feedback := true) -> void:\n\ttaken += damage\n"
	ship_script.reload()
	ship.set_script(ship_script)
	ship.add_to_group(&"enemy")
	wreck._on_area_entered(ship)
	_check(is_equal_approx(ship.taken, wreck.CRASH_DAMAGE), "an enemy crashing into a wreck takes damage")
	ship.add_to_group(&"boss")
	wreck._on_area_entered(ship)
	_check(is_equal_approx(ship.taken, wreck.CRASH_DAMAGE), "bosses fly through wrecks untouched")
	ship.free()
	var shot = load("res://scenes/combat/tie_shot.tscn").instantiate()
	root.add_child(shot)
	_check(shot.collision_mask & Layers.ASTEROID != 0, "enemy shots collide with wrecks")
	shot.free()
	wreck.free()

func _wrecks(spawner: Variant) -> int:
	return spawner.get_children().filter(func(child: Node) -> bool: return child.is_in_group(&"wreck")).size()

func _test_wreck_schedule() -> void:
	var spawner = _make_spawner()
	var director: EncounterDirector = spawner.director
	director.encounter = load("res://data/waves/fleet_escort.tres")
	director.elapsed = 400.0
	spawner._physics_process(0.0)
	_check(_wrecks(spawner) == 0, "act 1 has no wrecks")
	director.victories = 1
	director.survival_combat_time = 30.0
	spawner._next_wreck_at = 0.0
	spawner._spawn_wreck()
	_check(_wrecks(spawner) == 1, "act 2 drifts wrecks down the field")
	_check(spawner._next_wreck_at > director.elapsed, "the next wreck waits for its interval")
	director.encounter = load("res://data/waves/asteroid_field.tres")
	spawner._spawn_wreck()
	_check(_wrecks(spawner) == 1, "debris crossings keep their openings free of wrecks")
	spawner.stop_run()
	spawner.free()

func _test_asteroid_field() -> void:
	var spawner = _make_spawner()
	var director: EncounterDirector = spawner.director
	director.victories = 1
	director.elapsed = 400.0
	var field: WaveDefinition = load("res://data/waves/asteroid_field.tres")
	director.encounter = field
	director.encounter_left = field.duration
	spawner._budget_left = 200.0
	var blocker := Area2D.new()
	blocker.add_to_group(&"enemy")
	spawner.add_child(blocker)
	var before: int = spawner._pending.size()
	spawner._schedule_debris(field.rules[0])
	_check(spawner._pending.size() == before, "the crossing waits for a clear field while time remains")
	director.encounter_left = 0.5
	var start := director.elapsed
	spawner._schedule_debris(field.rules[0])
	var early: int = spawner._pending.size()
	_check(early > 0 and early < 8 * field.debris_rows, "the crossing starts once the encounter runs out, queuing only the first walls")
	var rows := {}
	var boulders := 0
	for step in 20:
		for item in spawner._pending:
			var row := roundi((item.at - start) / field.debris_row_gap)
			rows[row] = rows.get(row, 0) + 1
			if item.family == &"asteroid_large": boulders += 1
		spawner._pending.clear()
		spawner._reserved_slots = 0
		director.elapsed += 0.5
		spawner._queue_debris_walls()
	_check(rows.size() == field.debris_rows, "later walls follow until the whole crossing has come through")
	_check(rows.values().all(func(count: int) -> bool: return count == 8), "every wall leaves a four-lane opening")
	_check(boulders > 0 and boulders < 24, "a few boulders break up the walls")
	blocker.free()
	spawner.stop_run()
	spawner.free()

func _test_formation_limit() -> void:
	var spawner = _make_spawner()
	var director: EncounterDirector = spawner.director
	director.victories = 1
	director.elapsed = 400.0
	director.survival_combat_time = 10.0
	director.encounter = load("res://data/waves/pincer_sweep.tres")
	spawner._budget_left = 400.0
	for formation in 2:
		spawner._pending.append({"formation": 900 + formation, "heavy": true, "slots": 0})
	_check(spawner._offensive_formations() == 2, "queued specialist formations count toward the limit")
	spawner._pending.append({"formation": 950, "heavy": false, "slots": 0})
	_check(spawner._offensive_formations() == 2, "fodder and fighter formations never count toward the limit")
	var before: int = spawner._pending.size()
	spawner._schedule_formation()
	_check(spawner._pending.size() > before, "light formations keep coming while specialists hold the limit")
	_check(spawner._pending.slice(before).all(func(item: Dictionary) -> bool: return not item.heavy), "a full limit only lets light formations through")
	spawner._pending.clear()
	spawner.stop_run()
	spawner.free()
