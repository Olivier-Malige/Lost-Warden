extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func stick(value: float, axis := JOY_AXIS_LEFT_Y) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = 0
	motion.axis = axis
	motion.axis_value = value
	Input.parse_input_event(motion)
	await process_frame

func run() -> void:
	var menu: Control = load("res://scenes/menu/menu.tscn").instantiate()
	root.add_child(menu)
	menu.set_mode(0)
	await process_frame
	await process_frame
	var buttons: Array = menu.get_node("Center/Panel/Margin/Content/buttonGroup").get_children().filter(func(b): return b is Button and b.visible)
	check(root.gui_get_focus_owner() == buttons[0], "the start menu focuses its first option")
	for value in [0.52, 0.48, 0.53, 0.47, 0.9]:
		await stick(value)
	check(root.gui_get_focus_owner() == buttons[1], "a stick wobbling around the deadzone moves the focus one step")
	await stick(0.1)
	await stick(0.8)
	check(root.gui_get_focus_owner() == buttons[2], "a stick back near rest moves again on the next push")
	await stick(0.1)
	for value in [-0.6, -0.45, -0.7]:
		await stick(value)
	check(root.gui_get_focus_owner() == buttons[1], "pushing up moves one step up")
	await stick(0.0)
	await _check_volume_stick(menu)
	await _check_sounds(menu)
	await _check_silent_actions(menu)
	if is_instance_valid(menu): menu.free()
	print("Menu stick: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _check_sounds(menu: Control) -> void:
	var sfx := root.get_node("Sfx")
	for old in [false, true, false]:
		sfx.use_old_sounds = old
		menu._play_sound(menu.get_node("sound_select"))
		check(menu.get_node("sound_select").stream.resource_path.ends_with("menu_select.wav" if old else "menu_confirm.wav"), "the O key swaps the menu sounds both ways")
	var started := Time.get_ticks_msec()
	await menu._play_select()
	var waited := Time.get_ticks_msec() - started
	check(waited > 200 and waited < 600, "a menu page waits for its sound, then opens")
	await process_frame

func _playing(file: String) -> int:
	return root.get_node("Sfx")._voices[&"menu"].filter(func(voice: Node) -> bool: return voice.playing and voice.stream.resource_path.ends_with(file)).size()

func _hush() -> void:
	var sfx := root.get_node("Sfx")
	for voice in sfx._voices[&"menu"]:
		voice.stop()
	sfx._last_played.clear()

func _check_silent_actions(menu: Control) -> void:
	var globals := root.get_node("global")
	var saved: Dictionary = globals.saveData.config.duplicate()
	_hush()
	menu._on_volume_changed(40.0, "music")
	menu._on_volume_changed(50.0, "music")
	check(_playing("menu_move.wav") == 1, "a dragged slider ticks without stacking its steps")
	globals.saveData.config.merge(saved, true)
	globals.apply_audio_config()
	_hush()
	var resumed := [false]
	root.get_node("Events").resume_requested.connect(func() -> void: resumed[0] = true, CONNECT_ONE_SHOT)
	menu._on_Resume_button_down()
	check(resumed[0], "resuming never waits for its sound")
	await process_frame
	await process_frame
	check(not is_instance_valid(menu) and _playing("menu_confirm.wav") == 1, "the sound outlives the closed menu")

func _check_volume_stick(menu: Control) -> void:
	var globals := root.get_node("global")
	var saved: Dictionary = globals.saveData.config.duplicate()
	globals.set_volume("music", 50)
	menu.set_mode(1)
	await process_frame
	await process_frame
	var music: Button = menu.get_node("Center/Panel/Margin/Content/buttonGroup/music")
	music.grab_focus()
	for value in [0.52, 0.48, 0.53, 0.9]:
		await stick(value, JOY_AXIS_LEFT_X)
	check(globals.volume_percent("music") == 60, "pushing the stick right raises the focused volume one step")
	await stick(0.1, JOY_AXIS_LEFT_X)
	for value in [-0.6, -0.45, -0.7, -0.55]:
		await stick(value, JOY_AXIS_LEFT_X)
	check(globals.volume_percent("music") == 50, "a stick wobbling left lowers the volume one step only")
	check(root.gui_get_focus_owner() == music, "horizontal pushes keep the focus on the slider")
	await stick(0.0, JOY_AXIS_LEFT_X)
	globals.saveData.config.merge(saved, true)
	globals.apply_audio_config()
	# Slider steps save the options, so the real save must get its own values back.
	globals.save_Data()
