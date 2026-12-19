extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	var globals := root.get_node("global")
	var events := root.get_node("Events")
	globals.Debug = false
	globals.coop = false
	root.size = Vector2i(640, 400)
	var world: Node2D = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	world.get_node("waveGenerator").stop_run()
	for player in world.progression.players: player.set_physics_process(false)
	var meter: Node = world.pacing
	var beats: Array[Dictionary] = []
	events.pacing_changed.connect(func(snapshot: Dictionary): beats.append(snapshot))

	globals.survival_time = 10.0
	var drone = load("res://scenes/enemies/drone.tscn").instantiate()
	drone.definition = drone.definition.duplicate()
	drone.definition.xp_drop_chance = 0
	drone.position = Vector2(320, 150)
	world.add_child(drone)
	drone.set_physics_process(false)
	for timer in drone.find_children("*", "Timer", true, false): timer.stop()
	for sound in drone.find_children("*", "AudioStreamPlayer2D", true, false): sound.stream = null
	events.run_time_changed.emit(10.0)
	check(beats.size() == 1 and beats[0].enemies_now == 1, "a new second samples the live enemy count once")
	events.run_time_changed.emit(10.5)
	check(beats.size() == 1, "the same second does not publish again")

	var killed := []
	events.enemy_killed.connect(func(id: StringName, lifetime: float): killed.append([id, lifetime]))
	globals.survival_time = 12.5
	check(drone.receive_player_hit(30.0, &"player1"), "the drone dies to a player hit")
	check(killed.size() == 1 and killed[0][0] == drone.definition.id and is_equal_approx(killed[0][1], 2.5), "player kills report their family and spawn-to-kill time")
	events.xp_collected.emit(4, &"player1")
	events.run_time_changed.emit(15.0)
	var snap: Dictionary = beats.back()
	check(snap.kills_total == 1 and snap.kills_per_min == 4, "rates scale from the time played before a full minute (1 kill in 15 s)")
	check(snap.xp_per_min == 16 and is_equal_approx(snap.ttk_avg_s, 2.5), "XP rate and average spawn-to-kill time follow the window")
	check(snap.enemies_now == 0, "destroyed enemies no longer count as live")
	check(snap.family_ttk_s.has(drone.definition.id), "spawn-to-kill time is kept per family")

	var uncredited = load("res://scenes/enemies/drone.tscn").instantiate()
	uncredited.position = Vector2(200, 150)
	world.add_child(uncredited)
	uncredited.set_physics_process(false)
	uncredited._hit_something(30.0, false)
	check(killed.size() == 1, "uncredited deaths are not player kills")

	events.run_time_changed.emit(80.0)
	snap = beats.back()
	check(snap.kills_per_min == 0 and snap.xp_per_min == 0 and snap.kills_total == 1, "kills older than one minute leave the rolling window but stay in the run total")
	check(snap.run_kills_per_min == 1, "the run average spans the whole run")

	var telemetry := root.get_node("Telemetry")
	check(telemetry._pacing == snap, "telemetry keeps the latest pacing for its heartbeat")
	check(world.get_node_or_null("PacingMeter") == meter, "the world owns one pacing meter")
	world.free()
	await process_frame
	print("Pacing meter: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
