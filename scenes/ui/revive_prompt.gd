## Steel plate in a lost co-op pilot's own HUD column: the button that brings them back, and its cost.
## It stays out of the playfield, which belongs to the partner who is still fighting.
class_name RevivePrompt
extends Control

const SIZE := Vector2(96, 57)
const ACTION_PLATE := Rect2(7, 19, 82, 14)
const BLINK_SECONDS := 0.45
const IVORY := Color("f3ebdd")
const GOLD := Color("ffd35a")
const STEEL := Color("b8b6ae")

var player_id := &""
var can_pay := false
var progress := 0.0
var _title := MenuTitle.new()
var _action := Label.new()
var _cost := Label.new()
var _gauge: ProgressBar
var _age := 0.0

func _init(pilot: StringName, gauge: ProgressBar) -> void:
	player_id = pilot
	_gauge = gauge

func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.theme_type_variation = &"Value"
	_title.text = "REVIVE"
	# The column is narrow: one bar per side, close to the letters.
	_title.bar_count = 1
	_title.bar_gap = 3
	_place(_title, Rect2(0, 3, SIZE.x, 15))
	_place(_action, ACTION_PLATE)
	_place(_cost, Rect2(0, 44, SIZE.x, 10))
	_gauge.max_value = 1.0
	_gauge.step = 0.0
	_gauge.position = Vector2(6, 34)
	add_child(_gauge)
	hide()
	Events.revive_changed.connect(_on_revive_changed)

func _on_revive_changed(pilot: StringName, snapshot: Dictionary) -> void:
	if pilot != player_id:
		return
	if not snapshot.waiting:
		hide()
		return
	if not visible or snapshot.ready != can_pay:
		can_pay = snapshot.ready
		_age = 0.0
		_write()
		show()
	progress = snapshot.progress
	_gauge.value = progress

func _write() -> void:
	var gamepad := String(global.saveData.config[player_id]).begins_with("gamepad")
	_action.text = ("HOLD A" if gamepad else "HOLD SPACE") if can_pay else "ALLY NEEDS"
	_cost.text = "ALLY HULL -%d" % CoopRevive.HULL_COST if can_pay else "%d HULL" % (CoopRevive.HULL_COST + 1)
	_cost.position.y = 44.0 if can_pay else 35.0
	_gauge.visible = can_pay
	_title.bar_count = 1 if can_pay else 0
	_title.add_theme_color_override("font_color", GOLD if can_pay else STEEL)
	for label: Label in [_action, _cost]:
		label.add_theme_color_override("font_color", IVORY if can_pay else STEEL)

func _process(delta: float) -> void:
	if visible:
		_age += delta
		queue_redraw()

# The frame flashes gold and the button bright red to catch the eye, then both stay lit while it is down.
func _lit() -> bool:
	return can_pay and (progress > 0.0 or EffectsQuality.reduced or fmod(_age, BLINK_SECONDS * 2.0) < BLINK_SECONDS)

func _draw() -> void:
	var lit := _lit()
	draw_style_box(get_theme_stylebox(&"panel", &"PanelContainer"), Rect2(Vector2.ZERO, SIZE))
	if lit:
		_draw_gold_edge()
	if can_pay:
		draw_style_box(get_theme_stylebox(&"hover" if lit else &"normal", &"ActionButton"), ACTION_PLATE)

# Follows the cut corners of the steel frame, over its light line.
func _draw_gold_edge() -> void:
	var far := SIZE - Vector2(2, 2)
	for edge in [Rect2(3, 1, SIZE.x - 6, 1), Rect2(3, far.y, SIZE.x - 6, 1), Rect2(1, 3, 1, SIZE.y - 6), Rect2(far.x, 3, 1, SIZE.y - 6)]:
		draw_rect(edge, GOLD)
	for corner in [Vector2(2, 2), Vector2(far.x - 1, 2), Vector2(2, far.y - 1), far - Vector2.ONE]:
		draw_rect(Rect2(corner, Vector2.ONE), GOLD)

func _place(label: Label, rect: Rect2) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.position = rect.position
	label.size = rect.size
