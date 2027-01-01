extends SceneTree

const REST_Y := 310.0

var _failures := 0
var _globals: Node
# Loaded at run time: its dependents need the autoloads, which do not exist yet when this script compiles.
var _quality: GDScript

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _run() -> void:
	_globals = root.get_node("global")
	_quality = load("res://scenes/effects/effects_quality.gd")
	for coop in [false, true]:
		for reduced in [false, true]:
			await _check_arrival(coop, reduced)
	await _check_pause()
	await _check_warm_up()
	_globals.coop = false
	_quality.reduced = false
	print("Run intro: ", "PASS" if _failures == 0 else "FAIL")
	quit(0 if _failures == 0 else 1)

func _new_world() -> Node:
	var world = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	world.play_intro()
	return world

func _ships(world: Node) -> Array:
	return world.get_children().filter(func(child: Node) -> bool: return child.is_in_group("player"))

func _check_arrival(coop: bool, reduced: bool) -> void:
	_globals.coop = coop
	_quality.reduced = reduced
	# Main fades the world in while the tree is paused.
	paused = true
	var world := _new_world()
	var ships := _ships(world)
	_check(ships.size() == (2 if coop else 1), "every ship must arrive")
	var background := world.get_node("background")
	for ship in ships:
		_check(ship.position.y > 400.0, "ships must start below the screen")
	_check(background.speed_Y > 300.0, "the run must open at full speed")
	Input.action_press("all_fire")
	Input.action_press("keyboard_fire")
	# The first frame loads shaders and can take a while, so wait on the ship instead of the clock.
	var fade_deadline := Time.get_ticks_msec() + 3000
	while ships[0].position.y >= 400.0 and Time.get_ticks_msec() < fade_deadline:
		await process_frame
	_check(ships[0].position.y < 400.0, "the arrival must already play while the screen fades in")
	_check(root.get_node("Sfx")._voices[&"ship_arrival"][0].playing, "the full-power roar must play with the arrival")
	_check(not ships[0].shooting, "weapons must wait for the ship to brake")
	_check(not world.get_node("music").playing, "the music must wait for the end of the acceleration")
	paused = false
	await create_timer(0.1).timeout
	_check(background.process_mode == Node.PROCESS_MODE_INHERIT and ships[0].process_mode == Node.PROCESS_MODE_INHERIT, "normal pause behavior must return after the fade")
	var deadline := Time.get_ticks_msec() + 5000
	while world.has_node("RunIntro") and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not world.has_node("RunIntro"), "the arrival must end")
	_check(world.get_node("music").playing, "the music must play once the ship has braked")
	for ship in ships:
		_check(is_equal_approx(ship.position.y, REST_Y), "ships must settle at the same height")
	_check(background.speed_Y <= 50.0 and not background.lock_scroll_speed, "the scroll must return to its normal speed")
	await physics_frame
	await physics_frame
	_check(coop or ships[0].shooting, "a held trigger must fire as soon as the ship has braked")
	Input.action_release("all_fire")
	Input.action_release("keyboard_fire")
	world.queue_free()
	await process_frame
	await process_frame

func _check_pause() -> void:
	_globals.coop = false
	_quality.reduced = false
	var world := _new_world()
	await create_timer(0.3).timeout
	paused = true
	await process_frame
	var height: float = _ships(world)[0].position.y
	await create_timer(0.3).timeout
	_check(is_equal_approx(_ships(world)[0].position.y, height), "the pause menu must freeze the arrival")
	paused = false
	world.queue_free()
	await process_frame
	await process_frame

func _check_warm_up() -> void:
	_globals.saveData.config.fullscreen = false
	for voice in root.get_node("Sfx")._voices[&"ship_arrival"]:
		voice.stop()
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	_check(main.has_node("RunWarmUp"), "the first run must warm up behind the boot splash")
	await process_frame
	_check(is_zero_approx(main.get_node("loader")._elapsed), "the studio intro must wait for the warm-up")
	var deadline := Time.get_ticks_msec() + 5000
	while main.has_node("RunWarmUp") and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not main.has_node("RunWarmUp") and get_nodes_in_group("player").is_empty(), "the throwaway world must be gone")
	_check(not root.get_node("Sfx")._voices[&"ship_arrival"].any(func(voice: Node) -> bool: return voice.playing), "the warm-up must stay silent")
	main.queue_free()
	await process_frame
