## Blinking plate in a lost co-op pilot's own HUD column: the button that brings them back, and its cost.
## It stays out of the playfield, which belongs to the partner who is still fighting.
class_name RevivePrompt
extends Control

const SIZE := Vector2(96, 56)
const BAR := Rect2(8, 34, 80, 7)
const BLINK_SECONDS := 0.5
const INK := Color("101522")
const IVORY := Color("f3ebdd")
const GOLD := Color("ffd35a")
const GREEN := Color("72c95c")
const STEEL := Color("b8b6ae")

var player_id := &""
var can_pay := false
var progress := 0.0
var _title: Label
var _action: Label
var _cost: Label
var _age := 0.0

func _init(pilot: StringName) -> void:
	player_id = pilot

func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _label(&"Value", 2, 20)
	_action = _label(&"", 21, 12)
	_cost = _label(&"", 42, 12)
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

func _write() -> void:
	var gamepad := String(global.saveData.config[player_id]).begins_with("gamepad")
	_title.text = "REVIVE"
	_action.text = ("HOLD A" if gamepad else "HOLD SPACE") if can_pay else "ALLY NEEDS"
	_cost.text = "ALLY HULL -%d" % CoopRevive.HULL_COST if can_pay else "%d HULL" % (CoopRevive.HULL_COST + 1)
	_cost.position.y = 42.0 if can_pay else 34.0

func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	var lit := _lit()
	_title.add_theme_color_override("font_color", INK if lit else (GOLD if can_pay else STEEL))
	for label in [_action, _cost]:
		label.add_theme_color_override("font_color", INK if lit else (IVORY if can_pay else STEEL))
	queue_redraw()

# The whole plate flashes gold to catch the eye, then stays lit while the button is down.
func _lit() -> bool:
	return can_pay and (progress > 0.0 or EffectsQuality.reduced or fmod(_age, BLINK_SECONDS * 2.0) < BLINK_SECONDS)

func _draw() -> void:
	var edge := GOLD if can_pay else STEEL
	draw_rect(Rect2(Vector2.ZERO, SIZE), edge)
	draw_rect(Rect2(Vector2.ZERO, SIZE).grow(-2), edge if _lit() else INK)
	if can_pay:
		draw_rect(BAR, STEEL if not _lit() else INK)
		draw_rect(BAR.grow(-1), INK)
		draw_rect(Rect2(BAR.position + Vector2.ONE, Vector2(roundf((BAR.size.x - 2.0) * progress), BAR.size.y - 2.0)), GREEN)

func _label(variation: StringName, top: float, height: float) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(0, top)
	label.size = Vector2(SIZE.x, height)
	add_child(label)
	return label
