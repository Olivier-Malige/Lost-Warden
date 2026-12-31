extends SceneTree

var _failures := 0
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)

func _settle(seconds := 0.5) -> void:
	await create_timer(seconds, true).timeout

func _run() -> void:
	for player_two in [false, true]:
		var player: Node2D = load("res://scenes/player/player.tscn").instantiate()
		player.set_Player_2 = player_two
		root.add_child(player)
		# Drive the engine by hand: the player would write its own input every frame.
		player.process_mode = Node.PROCESS_MODE_DISABLED
		var engine: Node2D = player.engine_sound
		await _settle()
		_check(engine._purr.playing and engine._jet.playing, "the engine must idle as soon as the ship is there")
		_check(engine._purr.stream.resource_path.ends_with("p2.wav" if player_two else "p1.wav"), "each player must have its own engine")
		_check(engine._purr.bus == &"Sounds" and engine._jet.bus == &"Sounds", "the engine must follow the effects slider")
		var idle_pitch: float = engine._purr.pitch_scale
		var idle_db: float = engine._jet.volume_db
		engine.target_thrust = player.effects.engine_thrust(Vector2.UP)
		await _settle()
		_check(engine._purr.pitch_scale > idle_pitch and engine._jet.volume_db > idle_db, "moving up must raise the engine")
		_check(is_equal_approx(engine._purr.pitch_scale, engine._jet.pitch_scale), "both loops must share one pitch")
		engine.target_thrust = player.effects.engine_thrust(Vector2.DOWN)
		await _settle(0.8)
		_check(engine._purr.pitch_scale < idle_pitch and engine._jet.volume_db < idle_db, "backing up must lower the engine")
		_check(player.effects.engine_thrust(Vector2.RIGHT) > player.effects.engine_thrust(Vector2.ZERO), "steering must lift the engine")
		paused = true
		await _settle()
		_check(not engine._purr.playing and not engine._jet.playing, "the engine must fall silent on pause")
		paused = false
		await _settle()
		_check(engine._purr.playing and engine._jet.playing, "the engine must come back after a pause")
		engine.running = false
		await _settle()
		_check(not engine._purr.playing and not engine._jet.playing, "a destroyed ship must have no engine")
		player.free()
	print("Player engine: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
