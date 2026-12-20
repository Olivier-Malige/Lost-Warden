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

func stick(value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = 0
	motion.axis = JOY_AXIS_LEFT_Y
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
	print("Menu stick: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
