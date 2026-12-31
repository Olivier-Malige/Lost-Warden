extends Control

enum {
	OPTION_RETURN, OPTION_CONTROLLER, OPTION_PLAYER1, OPTION_PLAYER2, OPTION_MUSIC, OPTION_SOUND,
	OPTION_RESUME, OPTION_RESTART, OPTION_SOLO, OPTION_COOP, OPTION_OPTIONS, OPTION_HISCORE,
	OPTION_EXIT, OPTION_FULLSCREEN, OPTION_EFFECTS, OPTION_DISCORD,
	OPTION_DISPLAY, OPTION_BRIGHTNESS, OPTION_CONTRAST,
	OPTION_LAUNCH, OPTION_SHIP1, OPTION_SHIP2, OPTION_UPDATE
}
enum {MODE_SOLO, MODE_COOP}
enum {MENU_START, MENU_OPTIONS, MENU_PAUSE, MENU_CONTROLLER, MENU_DISPLAY, MENU_SHIPS}

const DISCORD_URL := "https://discord.gg/Yy7BF3DDwq"
const MOVE_SOUND := preload("res://assets/audio/sfx/ui/menu_move.wav")
const CONFIRM_SOUND := preload("res://assets/audio/sfx/ui/menu_confirm.wav")
const CONTROLLERS := ["gamepad1", "gamepad2", "keyboard"]
const BUTTON_GROUP := "Center/Panel/Margin/Content/buttonGroup"
# Each page focuses its first enabled option in this order.
const OPTION_NODES := {
	OPTION_LAUNCH: BUTTON_GROUP + "/launch",
	OPTION_RETURN: BUTTON_GROUP + "/return",
	OPTION_CONTROLLER: BUTTON_GROUP + "/Controller",
	OPTION_PLAYER1: BUTTON_GROUP + "/player1",
	OPTION_PLAYER2: BUTTON_GROUP + "/player2",
	OPTION_MUSIC: BUTTON_GROUP + "/music",
	OPTION_SOUND: BUTTON_GROUP + "/sound",
	OPTION_RESUME: BUTTON_GROUP + "/resume",
	OPTION_RESTART: BUTTON_GROUP + "/restart",
	OPTION_SOLO: BUTTON_GROUP + "/solo",
	OPTION_COOP: BUTTON_GROUP + "/coop",
	OPTION_OPTIONS: BUTTON_GROUP + "/options",
	OPTION_HISCORE: BUTTON_GROUP + "/hiscore",
	OPTION_EXIT: BUTTON_GROUP + "/exit",
	OPTION_FULLSCREEN: BUTTON_GROUP + "/fullscreen",
	OPTION_EFFECTS: BUTTON_GROUP + "/effects",
	OPTION_DISCORD: BUTTON_GROUP + "/discord",
	OPTION_DISPLAY: BUTTON_GROUP + "/display",
	OPTION_BRIGHTNESS: BUTTON_GROUP + "/brightness",
	OPTION_CONTRAST: BUTTON_GROUP + "/contrast",
	OPTION_SHIP1: BUTTON_GROUP + "/ship1",
	OPTION_SHIP2: BUTTON_GROUP + "/ship2",
	OPTION_UPDATE: BUTTON_GROUP + "/update",
}

var config = global.saveData.config
var _first_option: Button
var _menu_mode: int = MENU_START
var _run_mode: int = MODE_SOLO
var _entrance: Tween
# A stick drifting around the action deadzone presses ui_up/ui_down again and again, skipping options.
# The menu reads the left stick itself: one step per push, re-armed only once the stick is back near rest.
# Vertical pushes move the focus, horizontal pushes move a focused volume slider.
const STICK_PRESS := 0.5
const STICK_REARM := 0.3
var _stick_steps: Dictionary = {}
const VOLUME_STEP := 10
const VOLUME_SLIDER_WIDTH := 60.0
const VOLUME_SLIDER_GAP := 12.0
const VOLUME_KINDS := ["music", "sound"]
var _volume_sliders: Dictionary[String, HSlider] = {}


func _input(event: InputEvent) -> void:
	if visible and event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		get_viewport().set_input_as_handled()
		_stick_step(event)
		return
	if (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")) and not event.is_echo():
		$sound_switch.play()
	var horizontal := int(event.is_action_pressed("ui_right", true)) - int(event.is_action_pressed("ui_left", true))
	if visible and horizontal != 0 and _step_focused_volume(horizontal):
		get_viewport().set_input_as_handled()


func _stick_step(event: InputEventJoypadMotion) -> void:
	var key := Vector2i(event.device, event.axis)
	var latched: int = _stick_steps.get(key, 0)
	var value := event.axis_value
	if latched != 0 and (absf(value) < STICK_REARM or signf(value) != latched):
		latched = 0
	if latched == 0 and absf(value) >= STICK_PRESS:
		latched = int(signf(value))
		if event.axis == JOY_AXIS_LEFT_X:
			_step_focused_volume(latched)
		else:
			var focused := get_viewport().gui_get_focus_owner()
			var next := focused.find_valid_focus_neighbor(SIDE_BOTTOM if latched > 0 else SIDE_TOP) if focused else null
			if next:
				next.grab_focus()
				$sound_switch.play()
	_stick_steps[key] = latched


func _step_focused_volume(direction: int) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	for kind in _volume_sliders:
		if focused == get_node(BUTTON_GROUP + "/" + kind):
			_volume_sliders[kind].value += direction * VOLUME_STEP
			global.save_Data()
			return true
	return false


func _ready() -> void:
	hide()
	for kind in VOLUME_KINDS:
		_add_volume_slider(kind)


# The slider sits inside its option button so focus, navigation and the entrance fade stay unchanged:
# left/right on the focused button moves it, and the mouse can drag it directly.
func _add_volume_slider(kind: String) -> void:
	var button: Button = get_node(BUTTON_GROUP + "/" + kind)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		button.add_theme_stylebox_override(state, button.get_theme_stylebox(state).duplicate())
	var slider := HSlider.new()
	slider.name = "Slider"
	slider.max_value = 100
	slider.step = VOLUME_STEP
	slider.focus_mode = Control.FOCUS_NONE
	slider.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0627451, 0.0823529, 0.133333, 0.9)
	track.content_margin_top = 2.0
	track.content_margin_bottom = 2.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.882353, 0.352941, 0.262745, 1)
	fill.content_margin_top = 2.0
	fill.content_margin_bottom = 2.0
	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", fill)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	var grabber_image := Image.create(4, 10, false, Image.FORMAT_RGBA8)
	grabber_image.fill(Color(0.839216, 0.839216, 0.32549, 1))
	var grabber := ImageTexture.create_from_image(grabber_image)
	for icon in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		slider.add_theme_icon_override(icon, grabber)
	slider.value_changed.connect(_on_volume_changed.bind(kind))
	slider.drag_ended.connect(func(_changed: bool) -> void: global.save_Data())
	button.add_child(slider)
	_volume_sliders[kind] = slider
	button.resized.connect(_center_volume_option.bind(kind))


# Centers the label and its slider as one group, since their combined width changes with the label.
func _center_volume_option(kind: String) -> void:
	var button: Button = get_node(BUTTON_GROUP + "/" + kind)
	var font := button.get_theme_font(&"font")
	var text_width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size(&"font_size")).x
	var left := floorf((button.size.x - text_width - VOLUME_SLIDER_GAP - VOLUME_SLIDER_WIDTH) * 0.5)
	for state in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		button.get_theme_stylebox(state).content_margin_left = left
	var slider := _volume_sliders[kind]
	slider.offset_left = left + text_width + VOLUME_SLIDER_GAP
	slider.offset_right = slider.offset_left + VOLUME_SLIDER_WIDTH


func _on_volume_changed(value: float, kind: String) -> void:
	global.set_volume(kind, int(value))
	Sfx.play_ui(MOVE_SOUND, &"menu")
	_set_volume_label(kind)


func set_mode(menu_mode: int) -> void:
	_menu_mode = menu_mode
	var enabled: Array[int] = []
	match menu_mode:
		MENU_START:
			enabled = [OPTION_SOLO, OPTION_COOP, OPTION_OPTIONS, OPTION_HISCORE, OPTION_DISCORD, OPTION_EXIT]
			if not UpdateCheck.available.is_empty():
				enabled.append(OPTION_UPDATE)
		MENU_OPTIONS:
			enabled = [OPTION_MUSIC, OPTION_SOUND, OPTION_RETURN, OPTION_CONTROLLER, OPTION_EFFECTS, OPTION_DISPLAY]
			_set_volume_label("music")
			_set_volume_label("sound")
			_set_effects_label()
		MENU_PAUSE:
			enabled = [OPTION_RESUME, OPTION_OPTIONS, OPTION_RESTART, OPTION_EXIT]
		MENU_CONTROLLER:
			enabled = [OPTION_RETURN, OPTION_PLAYER1, OPTION_PLAYER2]
			get_node(BUTTON_GROUP + "/player1").set_text("PLAYER 1 : " + config.player1.to_upper())
			get_node(BUTTON_GROUP + "/player2").set_text("PLAYER 2 : " + config.player2.to_upper())
		MENU_DISPLAY:
			enabled = [OPTION_RETURN, OPTION_FULLSCREEN, OPTION_BRIGHTNESS, OPTION_CONTRAST]
			_set_toggle(BUTTON_GROUP + "/fullscreen", _fullscreen_label().to_upper(), config.fullscreen)
			for key in ["brightness", "contrast"]:
				get_node(BUTTON_GROUP + "/" + key).percent = config[key]
		MENU_SHIPS:
			enabled = [OPTION_LAUNCH, OPTION_RETURN, OPTION_SHIP1]
			if _run_mode == MODE_COOP:
				enabled.append(OPTION_SHIP2)
			_show_ship_colors()
	get_node(BUTTON_GROUP + "/gauge").visible = menu_mode == MENU_DISPLAY
	_set_presentation(menu_mode)
	_show_options(enabled)


func _show_options(enabled: Array[int]) -> void:
	var first: Button = null
	for option in OPTION_NODES:
		var node: Button = get_node(OPTION_NODES[option])
		var on: bool = option in enabled
		node.visible = on
		node.disabled = true
		node.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
		if on and first == null:
			first = node
	show()
	_first_option = first
	call_deferred("_enable_visible_options")
	$Center/Panel.modulate.a = 0.0
	call_deferred("_play_entrance")


# Each menu page grows in from its center while its buttons fade in one after another.
# Deferred so the panel has its final size before the pivot is taken.
func _play_entrance() -> void:
	if _entrance:
		_entrance.kill()
	var panel: Control = $Center/Panel
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.94, 0.94)
	_entrance = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	_entrance.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_entrance.tween_property(panel, "modulate:a", 1.0, 0.12)
	var delay := 0.06
	for button in get_node(BUTTON_GROUP).get_children():
		if button is Control and button.visible:
			button.modulate.a = 0.0
			_entrance.tween_property(button, "modulate:a", 1.0, 0.12).set_delay(delay)
			delay += 0.04


func _enable_visible_options() -> void:
	for option in OPTION_NODES:
		var node: Button = get_node(OPTION_NODES[option])
		node.disabled = not node.visible
	if _first_option:
		_first_option.grab_focus()


func _set_presentation(menu_mode: int) -> void:
	var title := ""
	var top := 50.0
	var bottom := -50.0
	var exit_label := "EXIT"
	if OS.has_feature("web"):
		exit_label = "RETURN TO TITLE" if menu_mode == MENU_PAUSE else "RETURN TO ITCH.IO"
	get_node(BUTTON_GROUP + "/exit").text = exit_label
	match menu_mode:
		MENU_START:
			top = 148.0
			bottom = -17.5
		MENU_PAUSE:
			top = 160.0
			bottom = -30.0
		MENU_OPTIONS:
			top = 160.0
			bottom = -15.0
			title = "OPTIONS"
		MENU_CONTROLLER:
			top = 160.0
			bottom = -15.0
			title = "CONTROLS"
		MENU_DISPLAY:
			top = 160.0
			bottom = -15.0
			title = "DISPLAY"
		MENU_SHIPS:
			top = 160.0
			bottom = -15.0
			title = "SOLO RUN" if _run_mode == MODE_SOLO else "CO-OP RUN"
	$Center.offset_top = top
	$Center.offset_bottom = bottom
	$Center/Panel/Margin/Content/MenuTitle.visible = not title.is_empty()
	$Center/Panel/Margin/Content/MenuLine.visible = not title.is_empty()
	$Center/Panel/Margin/Content/MenuTitle.text = title


func start_game(game_mode: int) -> void:
	global.coop = game_mode != MODE_SOLO
	Events.world_requested.emit()


func _on_Solo_button_down() -> void:
	_choose_ships(MODE_SOLO)


func _on_Coop_button_down() -> void:
	_choose_ships(MODE_COOP)


func _choose_ships(run_mode: int) -> void:
	await _play_select()
	_run_mode = run_mode
	set_mode(MENU_SHIPS)


func _on_launch_button_down() -> void:
	if await _play_start():
		start_game(_run_mode)


func _on_Exit_button_down() -> void:
	if OS.has_feature("web"):
		Sfx.play_ui(CONFIRM_SOUND, &"menu")
		if _menu_mode == MENU_PAUSE:
			Events.start_screen_requested.emit()
			queue_free()
			return
		_release_gameplay_input()
		JavaScriptBridge.eval("""
			const target = document.referrer;
			if (target && target !== window.location.href) {
				window.open(target, '_top');
			} else if (document.fullscreenElement) {
				document.exitFullscreen();
			}
		""")
		config.fullscreen = false
		get_window().mode = Window.MODE_WINDOWED
		global.save_Data()
		return
	await _play_select()
	Events.quit_requested.emit()


func _on_Resume_button_down() -> void:
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	Events.resume_requested.emit()
	queue_free()


func _on_Restart_button_down() -> void:
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	Events.restart_requested.emit()
	queue_free()


func _on_Hiscore_button_down() -> void:
	await _play_select()
	Events.hiscore_requested.emit()
	queue_free()


# Browsers only allow a new tab right after a user action, so the link opens without waiting for the sound.
func _on_discord_button_down() -> void:
	$sound_select.play()
	_release_gameplay_input()
	OS.shell_open(DISCORD_URL)


# The version check can answer while the start page is already open: add the button without moving the focus.
func show_update() -> void:
	if _menu_mode != MENU_START:
		return
	var button: Button = get_node(OPTION_NODES[OPTION_UPDATE])
	button.focus_mode = Control.FOCUS_ALL
	button.disabled = false
	button.show()


func _on_update_button_down() -> void:
	$sound_select.playing = true
	_release_gameplay_input()
	OS.shell_open(UpdateCheck.PAGE_URL)


func _on_options_button_down() -> void:
	await _play_select()
	set_mode(MENU_OPTIONS)


func _on_return_button_down() -> void:
	await _play_select()
	var game := get_tree().get_first_node_in_group("game")
	if game.worldScreen:
		set_mode(MENU_PAUSE)
	elif game.startScreen:
		set_mode(MENU_START)


func _on_sound_button_down() -> void:
	global.toggle_mute("sound")
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	_set_volume_label("sound")
	global.save_Data()


func _on_music_button_down() -> void:
	global.toggle_mute("music")
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	_set_volume_label("music")
	global.save_Data()


func _on_Controller_button_down() -> void:
	await _play_select()
	set_mode(MENU_CONTROLLER)


# Two colors for two pilots: changing either ship swaps them, so co-op pilots never match.
func _swap_ship_colors() -> void:
	config.player1_color = TeamTint.ship_color(&"player2").id
	global.apply_ship_colors()
	_show_ship_colors()
	$sound_switch.play()
	global.save_Data()


func _show_ship_colors() -> void:
	for player in [1, 2]:
		var ship_color := TeamTint.ship_color("player%d" % player)
		var button: Button = get_node(BUTTON_GROUP + "/ship%d" % player)
		var label := "SHIP" if _run_mode == MODE_SOLO else "PLAYER %d" % player
		button.text = "%s : %s" % [label, ship_color.id.to_upper()]
		button.icon = ship_color.preview()


func _on_fullscreen_button_down() -> void:
	_release_gameplay_input()
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	config.fullscreen = not config.fullscreen
	get_window().mode = Window.MODE_FULLSCREEN if config.fullscreen else Window.MODE_WINDOWED
	_set_toggle(BUTTON_GROUP + "/fullscreen", _fullscreen_label().to_upper(), config.fullscreen)
	global.save_Data()
	call_deferred("_release_gameplay_input")


func _on_effects_button_down() -> void:
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	config.reduced_effects = not config.reduced_effects
	_set_effects_label()
	global.setReducedEffects(config.reduced_effects)
	global.save_Data()


func _on_display_button_down() -> void:
	await _play_select()
	set_mode(MENU_DISPLAY)


func _on_picture_changed(percent: int, key: String) -> void:
	Sfx.play_ui(MOVE_SOUND, &"menu")
	config[key] = percent
	global.apply_display_config()


func _on_picture_committed() -> void:
	global.save_Data()


func _on_player1_button_down() -> void:
	_cycle_controller(1)


func _on_player2_button_down() -> void:
	_cycle_controller(2)


func _cycle_controller(player: int) -> void:
	Sfx.play_ui(CONFIRM_SOUND, &"menu")
	var key := "player%d" % player
	var other := "player%d" % (2 if player == 1 else 1)
	config[key] = _next_controller(config[key])
	if config[key] == config[other]:
		config[key] = _next_controller(config[key])
	get_node(BUTTON_GROUP + "/" + key).set_text("PLAYER %d : %s" % [player, config[key].to_upper()])
	global.save_Data()


func _next_controller(current: String) -> String:
	return CONTROLLERS[(CONTROLLERS.find(current) + 1) % CONTROLLERS.size()]


func _set_toggle(path: String, prefix: String, on: bool) -> void:
	get_node(path).set_text(prefix + ("ON" if on else "OFF"))


func _set_volume_label(kind: String) -> void:
	var percent := global.volume_percent(kind)
	_volume_sliders[kind].set_value_no_signal(percent)
	get_node(BUTTON_GROUP + "/" + kind).set_text(kind.to_upper() if percent > 0 else kind.to_upper() + " : OFF")
	_center_volume_option(kind)


func _fullscreen_label() -> String:
	return "BROWSER FULLSCREEN : " if OS.has_feature("web") else "FULLSCREEN : "


func _set_effects_label() -> void:
	get_node(BUTTON_GROUP + "/effects").set_text("EFFECTS : " + ("REDUCED" if config.reduced_effects else "FULL"))


func _release_gameplay_input() -> void:
	var game := get_tree().get_first_node_in_group("game")
	if game and game.has_method("release_gameplay_input"):
		game.release_gameplay_input()


func _play_start() -> bool:
	if $sound_start.is_playing():
		return false
	$sound_start.play()
	await $sound_start.finished
	return true


func _play_select() -> void:
	$sound_select.play()
	await $sound_select.finished
