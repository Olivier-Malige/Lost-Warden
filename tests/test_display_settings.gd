extends SceneTree

const SAVE_PATH := "user://test_display_settings.json"
const TEMP_PATH := "user://test_display_settings.json.tmp"

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame

func stick(value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = value
	Input.parse_input_event(motion)
	await process_frame

func run() -> void:
	var globals := root.get_node("global")
	var service = load("res://core/save_service.gd")
	service.save_data({"config": {"music": false}}, SAVE_PATH, TEMP_PATH)
	var loaded: Dictionary = service.load_data(globals.saveData, SAVE_PATH, TEMP_PATH)
	check(loaded.config.has("brightness") and loaded.config.has("contrast"), "older saves gain the display settings")
	check(loaded.config.music == false, "older saves keep their other settings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	var original: Dictionary = globals.saveData.config.duplicate()
	globals.saveData.config.brightness = 100
	globals.saveData.config.contrast = 100
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	var adjust: CanvasLayer = main.get_node("ScreenAdjust")
	var filter: ShaderMaterial = adjust.get_node("Filter").material
	# The filter alone is needed here; the loader and title flow have their own tests.
	main.remove_child(adjust)
	main.free()
	root.add_child(adjust)
	check(not adjust.visible, "the default picture skips the screen filter")

	var menu: Control = load("res://scenes/menu/menu.tscn").instantiate()
	root.add_child(menu)
	menu.set_mode(menu.MENU_OPTIONS)
	var group: Node = menu.get_node("Center/Panel/Margin/Content/buttonGroup")
	check(group.get_node("display").visible and not group.get_node("gauge").visible, "the options page links to the display page")
	menu.set_mode(menu.MENU_DISPLAY)
	await process_frame
	await process_frame
	check(group.get_node("gauge").visible, "the display page shows the brightness gauge")
	var brightness: Button = group.get_node("brightness")
	brightness.grab_focus()
	await press(&"ui_right")
	check(globals.saveData.config.brightness == 105, "right raises the focused setting by one step")
	check(adjust.visible and is_equal_approx(filter.get_shader_parameter("brightness"), 1.05), "a change reaches the screen filter at once")
	for value in [-0.52, -0.48, -0.53]:
		await stick(value)
	check(globals.saveData.config.brightness == 100 and not adjust.visible, "a wobbling stick moves the setting one step, back to the default picture")
	await stick(0.0)
	for step in 15:
		await press(&"ui_left")
	check(globals.saveData.config.brightness == 50 and brightness.text == "BRIGHTNESS 50", "brightness stops at its lower bound")
	group.get_node("contrast").grab_focus()
	await press(&"ui_right")
	check(globals.saveData.config.contrast == 105 and globals.saveData.config.brightness == 50, "only the focused setting moves")

	globals.saveData.config.merge(original, true)
	globals.save_Data()
	menu.queue_free()
	adjust.queue_free()
	await process_frame
	print("Display settings: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
