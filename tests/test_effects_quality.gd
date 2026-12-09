extends SceneTree

const TEST_PATH := "user://effects_quality_test.json"
const TEST_TEMP_PATH := "user://effects_quality_test.json.tmp"

var failures := 0
var _globals: Node
var _events: Node


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	_globals = root.get_node("global")
	_events = root.get_node("Events")
	_check_persistence()
	await _check_menu()
	await _check_live_switch()
	await _check_counters()
	_globals.setReducedEffects(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	print("Effects quality: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _check_persistence() -> void:
	var service = load("res://core/save_service.gd")
	var defaults: Dictionary = _globals.saveData.duplicate(true)
	check(defaults.config.reduced_effects == false, "effects default to FULL")
	for version in [service.SCHEMA_VERSION, 1]:
		var old_save := {"config": {"music": false, "sound": true, "fullscreen": false}}
		old_save[service.SCHEMA_KEY] = version
		var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
		file.store_string(JSON.stringify(old_save))
		file.close()
		var loaded: Dictionary = service.load_data(defaults, TEST_PATH, TEST_TEMP_PATH)
		check(loaded.config.reduced_effects == false and loaded.config.music == false, "a save without the effects entry loads as FULL and keeps its other preferences (schema %d)" % version)
	var reduced := defaults.duplicate(true)
	reduced.config.reduced_effects = true
	service.save_data(reduced, TEST_PATH, TEST_TEMP_PATH)
	var reloaded: Dictionary = service.load_data(defaults, TEST_PATH, TEST_TEMP_PATH)
	check(reloaded.config.reduced_effects == true, "REDUCED survives a save and load")


func _check_menu() -> void:
	var menu = load("res://scenes/menu/menu.tscn").instantiate()
	root.add_child(menu)
	menu.set_mode(menu.MENU_OPTIONS)
	await process_frame
	var button: Button = menu.get_node(menu.BUTTON_GROUP + "/effects")
	check(button.visible and button.text == "EFFECTS : FULL", "the options menu shows the effects entry as FULL by default")
	menu.config.reduced_effects = true
	menu.set_mode(menu.MENU_OPTIONS)
	check(button.text == "EFFECTS : REDUCED", "the effects entry reflects the saved setting")
	menu.config.reduced_effects = false
	menu.set_mode(menu.MENU_START)
	check(not button.visible, "the effects entry only shows in the options menu")
	menu.queue_free()
	await process_frame


func _check_live_switch() -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	var light := PixelLight.create(Color.WHITE, 16.0)
	holder.add_child(light)
	var bloom := BloomLayer.new()
	holder.add_child(bloom)
	var trail_host := Node2D.new()
	holder.add_child(trail_host)
	var trail := PixelTrail.attach(trail_host, PackedColorArray([Color.WHITE]))
	var camera = Camera2D.new()
	var feedback_layer := CanvasLayer.new()
	feedback_layer.name = "FeedbackLayer"
	var flash := ColorRect.new()
	flash.name = "Flash"
	feedback_layer.add_child(flash)
	holder.add_child(feedback_layer)
	camera.set_script(load("res://scenes/world/combat_feedback.gd"))
	holder.add_child(camera)
	await process_frame
	check(light.enabled and bloom.visible, "FULL keeps lights and bloom on")
	trail._process(0.0)
	check(trail.get_point_count() == 1, "FULL keeps trails")
	var full_burst := PixelBurst.spawn(holder, Vector2.ZERO, PackedColorArray([Color.WHITE]), 10)
	_events.screen_shake_requested.emit(10.0, 0.5)
	var full_shake: float = camera._shake_strength
	_events.screen_flash_requested.emit(Color(1, 1, 1, 0.8), 0.2)
	var full_flash := flash.color.a
	camera._shake_time = 0.0
	camera._process(0.0)

	_globals.setReducedEffects(true)
	check(not light.enabled, "REDUCED switches existing lights off at once")
	check(not bloom.visible and bloom._capture.render_target_update_mode == SubViewport.UPDATE_DISABLED, "REDUCED hides the bloom and stops its captures")
	var flash_parent_children := holder.get_child_count()
	PixelLight.flash(holder, Vector2.ZERO, Color.WHITE, 24.0)
	check(holder.get_child_count() == flash_parent_children, "REDUCED skips explosion light flashes")
	var new_light := PixelLight.create(Color.WHITE, 16.0)
	holder.add_child(new_light)
	check(not new_light.enabled, "lights created in REDUCED start switched off")
	trail._process(0.0)
	check(trail.get_point_count() == 0, "REDUCED clears trails")
	var reduced_burst := PixelBurst.spawn(holder, Vector2.ZERO, PackedColorArray([Color.WHITE]), 10)
	check(full_burst.amount == 10 and reduced_burst.amount == 5, "REDUCED halves burst particles")
	_events.screen_shake_requested.emit(10.0, 0.5)
	check(is_equal_approx(camera._shake_strength, full_shake * 0.5), "REDUCED halves screen shake")
	_events.screen_flash_requested.emit(Color(1, 1, 1, 0.8), 0.2)
	check(is_equal_approx(flash.color.a, full_flash * 0.5), "REDUCED halves full-screen flashes")

	_globals.setReducedEffects(false)
	check(light.enabled and new_light.enabled and bloom.visible and bloom._capture.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "switching back to FULL restores lights and bloom at once")
	holder.queue_free()
	await process_frame


func _check_counters() -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	for index in PixelBurst.MAX_ACTIVE + 10:
		PixelBurst.spawn(holder, Vector2.ZERO, PackedColorArray([Color.WHITE]), 4)
	check(get_nodes_in_group(&"pixel_burst").size() == PixelBurst.MAX_ACTIVE, "the burst counter keeps the global cap")
	for index in FlashDisc.MAX_ACTIVE + 10:
		FlashDisc.spawn(holder, Vector2.ZERO, Color.WHITE)
	check(get_nodes_in_group(&"flash_disc").size() == FlashDisc.MAX_ACTIVE, "the flash counter keeps the global cap")
	holder.queue_free()
	await process_frame
	check(PixelBurst._active == 0 and FlashDisc._active == 0, "counters return to zero once effects leave the tree")
