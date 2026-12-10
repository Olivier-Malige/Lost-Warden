extends SceneTree

# Loaded at run time: the enemy script needs the Events autoload, which is not up yet at parse time.
var BIG: PackedScene
var SMALL: PackedScene

var failures := 0
var checks := 0
var stage: Node2D

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _rock(scene: PackedScene, at: Vector2, velocity: Vector2, formation = null) -> Node:
	var rock = scene.instantiate()
	if formation != null:
		rock.set_meta(&"survival_formation", formation)
	rock.position = at
	stage.add_child(rock)
	rock.set_physics_process(false)
	rock.speedX = velocity.x
	rock.speedY = velocity.y
	rock.speedRotation = 0.0
	rock._rock_age = 1.0
	return rock

func _step(rocks: Array, frames: int) -> void:
	for frame in frames:
		for rock in rocks:
			rock._physics_process(1.0 / 60.0)

func _clear() -> void:
	for child in stage.get_children():
		child.free()

func _run() -> void:
	BIG = load("res://scenes/enemies/big_asteroid.tscn")
	SMALL = load("res://scenes/enemies/asteroid.tscn")
	root.get_node("global").reset_run(77)
	root.size = Vector2i(640, 400)
	stage = Node2D.new()
	root.add_child(stage)

	var big = _rock(BIG, Vector2(300, 100), Vector2(0, 102))
	var small = _rock(SMALL, Vector2(334, 100), Vector2(-60, 102))
	_step([big, small], 1)
	var reach: float = big._rock_radius() + small._rock_radius()
	check(big.global_position.distance_to(small.global_position) >= reach - 0.01, "overlapping rocks are pushed apart")
	check(small.speedX > 0.0, "a small rock driving into a big one bounces back")
	check(absf(big.speedX) < absf(small.speedX), "the big rock barely moves when a small one hits it")
	check(big.speedY > 0.0 and small.speedY > 0.0, "bounced rocks keep falling down the screen")
	_clear()

	var left = _rock(BIG, Vector2(250, 100), Vector2(40, 102))
	var right = _rock(BIG, Vector2(300, 100), Vector2(-40, 102))
	_step([left, right], 1)
	check(left.speedX < 0.0 and right.speedX > 0.0, "equal rocks swap their approach into separation")
	_clear()

	var wall_a = _rock(SMALL, Vector2(300, 100), Vector2(30, 102), 7)
	var wall_b = _rock(SMALL, Vector2(310, 100), Vector2(-30, 102), 7)
	var before: Vector2 = wall_b.global_position
	_step([wall_a, wall_b], 1)
	check(wall_a.speedX > 0.0 and wall_b.speedX < 0.0, "rocks of one debris wall never bounce off each other")
	check(wall_b.global_position.is_equal_approx(before + Vector2(-30, 102) / 60.0), "debris wall rocks keep their authored path")
	_clear()

	var fresh_a = _rock(SMALL, Vector2(300, 100), Vector2(20, 102))
	var fresh_b = _rock(SMALL, Vector2(306, 100), Vector2(-20, 102))
	fresh_a._rock_age = 0.0
	fresh_b._rock_age = 0.0
	_step([fresh_a, fresh_b], 1)
	check(fresh_a.speedX > 0.0 and fresh_b.speedX < 0.0, "fresh fragments ignore each other during their grace time")
	_clear()

	var stacked_a = _rock(BIG, Vector2(140, -30), Vector2(0, 102))
	var stacked_b = _rock(BIG, Vector2(140, -30), Vector2(0, 102))
	stacked_a._rock_age = 0.0
	stacked_b._rock_age = 0.0
	_step([stacked_a, stacked_b], 1)
	var first_gap: float = stacked_a.global_position.distance_to(stacked_b.global_position)
	check(first_gap > 0.0 and first_gap <= 3.01, "rocks stacked at a spawn ease apart instead of popping")
	check(is_zero_approx(stacked_a.speedX) and is_zero_approx(stacked_b.speedX), "spawn overlaps above the screen trade no bounce")
	_step([stacked_a, stacked_b], 40)
	check(stacked_a.global_position.distance_to(stacked_b.global_position) >= stacked_a._rock_radius() * 2.0 - 0.5, "rocks stacked at a spawn end apart")
	_clear()

	var lane_a = _rock(BIG, Vector2(264, -30.5), Vector2(0, 102))
	var lane_b = _rock(BIG, Vector2(301, -30.5), Vector2(0, 102))
	_step([lane_a, lane_b], 1)
	check(is_zero_approx(lane_a.speedX) and is_zero_approx(lane_b.speedX) and lane_a.global_position.distance_to(lane_b.global_position) <= 40.01, "neighbouring spawn lanes separate gently above the screen")
	_clear()

	var runs := []
	for run in 2:
		var a = _rock(BIG, Vector2(240, 60), Vector2(25, 102))
		var b = _rock(SMALL, Vector2(300, 70), Vector2(-35, 90))
		var c = _rock(SMALL, Vector2(270, 110), Vector2(10, 110))
		_step([a, b, c], 90)
		runs.append([a.global_position, b.global_position, c.global_position])
		_clear()
	check(runs[0] == runs[1], "rock bounces replay identically")

	print("Asteroid bounce: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
