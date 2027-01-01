## Arcade-style call in the playfield that tells a lost co-op pilot which button brings them back.
class_name RevivePrompt
extends Control

const LEFT := 104.0
const WIDTH := 432.0
const HEIGHT := 52.0
const TOP := 84.0
const BAR := Rect2(126, 41, 180, 6)
const INK := Color("101522")
const GOLD := Color("ffd35a")
const GREEN := Color("72c95c")
const STEEL := Color("b8b6ae")
# The column keeps saying why the revival is refused, so the playfield is given back to the partner.
const REFUSAL_SECONDS := 3.0

var _title: Label
var _detail: Label
var _player_id := &""
var _ready_to_pay := false
var _progress := 0.0
var _age := 0.0

func _ready() -> void:
	name = "RevivePrompt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(LEFT, TOP)
	size = Vector2(WIDTH, HEIGHT)
	_title = _label(&"Value", 3, 22)
	_detail = _label(&"", 25, 14)
	hide()
	Events.revive_changed.connect(_on_revive_changed)
	Events.upgrade_selection_requested.connect(func(_id, _participants, _progression): _dismiss())

func _on_revive_changed(player_id: StringName, snapshot: Dictionary) -> void:
	if not snapshot.waiting:
		if player_id == _player_id:
			_dismiss()
		return
	if player_id != _player_id or snapshot.ready != _ready_to_pay:
		_player_id = player_id
		_ready_to_pay = snapshot.ready
		_age = 0.0
		_write()
		show()
		UiMotion.pop(self, 1.15, 0.25)
	_progress = snapshot.progress
	queue_redraw()

# Forgetting the pilot lets the next update bring the call back, once the upgrade screen has closed for instance.
func _dismiss() -> void:
	_player_id = &""
	hide()

func _write() -> void:
	var pilot := "PLAYER 1" if _player_id == &"player1" else "PLAYER 2"
	if _ready_to_pay:
		var button := "A" if String(global.saveData.config[_player_id]).begins_with("gamepad") else "SPACE"
		_title.text = "%s: HOLD %s TO REVIVE" % [pilot, button]
		_detail.text = "TAKES %d HULL FROM YOUR ALLY" % CoopRevive.HULL_COST
	else:
		_title.text = "%s: NO REVIVE" % pilot
		_detail.text = "YOUR ALLY NEEDS %d HULL OR MORE" % (CoopRevive.HULL_COST + 1)
	_title.modulate = Color.WHITE if _ready_to_pay else STEEL

func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if not _ready_to_pay and _age >= REFUSAL_SECONDS:
		hide()
	# The call blinks like an arcade continue, then holds still once the button is down.
	var blinking := _ready_to_pay and _progress <= 0.0 and not EffectsQuality.reduced
	_title.self_modulate.a = 0.35 if blinking and fmod(_age, 0.8) >= 0.6 else 1.0

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.6))
	var edge := GOLD if _ready_to_pay else STEEL
	draw_rect(Rect2(0, 0, WIDTH, 2), edge)
	draw_rect(Rect2(0, HEIGHT - 2, WIDTH, 2), edge)
	if _ready_to_pay:
		draw_rect(BAR.grow(1), STEEL)
		draw_rect(BAR, INK)
		draw_rect(Rect2(BAR.position, Vector2(roundf(BAR.size.x * _progress), BAR.size.y)), GREEN)

func _label(variation: StringName, top: float, height: float) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(0, top)
	label.size = Vector2(WIDTH, height)
	add_child(label)
	return label
