class_name OptionSlider
extends Button
## A menu option holding a percentage. The button keeps the focus; left/right or the mouse moves its slider.

signal percent_changed(percent: int)
signal percent_committed()

const STICK_PRESS := 0.5
const STICK_REARM := 0.3
const LABEL_MARGIN := 8.0

@export var label := ""
var percent: int:
	get:
		return int(_slider.value)
	set(value):
		_slider.set_value_no_signal(value)
		_refresh_text()
var _stick_steps: Dictionary[int, int] = {}
@onready var _slider: HSlider = $Slider

func _ready() -> void:
	# The styles are shared with the centered options, which must keep their own margins.
	for state in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := get_theme_stylebox(state).duplicate()
		style.content_margin_left = LABEL_MARGIN
		add_theme_stylebox_override(state, style)
	_slider.value_changed.connect(_on_value_changed)
	_slider.drag_started.connect(grab_focus)
	_slider.drag_ended.connect(func(_changed: bool) -> void: percent_committed.emit())
	_refresh_text()

func _input(event: InputEvent) -> void:
	if not has_focus() or not is_visible_in_tree():
		return
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		get_viewport().set_input_as_handled()
		_stick_step(event)
		return
	var direction := int(event.is_action_pressed("ui_right", true)) - int(event.is_action_pressed("ui_left", true))
	if direction != 0:
		get_viewport().set_input_as_handled()
		_step(direction)

# One step per push, like the vertical stick navigation in menu.gd.
func _stick_step(event: InputEventJoypadMotion) -> void:
	var latched: int = _stick_steps.get(event.device, 0)
	var value := event.axis_value
	if latched != 0 and (absf(value) < STICK_REARM or signf(value) != latched):
		latched = 0
	if latched == 0 and absf(value) >= STICK_PRESS:
		latched = int(signf(value))
		_step(latched)
	_stick_steps[event.device] = latched

func _step(direction: int) -> void:
	_slider.value += direction * _slider.step
	percent_committed.emit()

func _on_value_changed(value: float) -> void:
	_refresh_text()
	percent_changed.emit(int(value))

func _refresh_text() -> void:
	text = "%s %d" % [label, percent]
