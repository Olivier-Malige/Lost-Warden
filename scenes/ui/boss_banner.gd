class_name BossBanner
extends Control

const FONT := preload("res://assets/fonts/slkscr.ttf")
const WARNING_SOUND := preload("res://assets/audio/sfx/ui/boss_warning.wav")
# The playfield between the HUD rails (see world.gd), so the banner never covers the side columns.
const LEFT := 104.0
const WIDTH := 432.0
const HEIGHT := 56.0
const BAND := 6.0
const STRIPE_STEP := 12.0
const HOLD := 1.5
const INK := Color("101522")
const ALERT := Color("e15a43")
const GOLD := Color("ffd35a")

var _title: Label
var _subtitle: Label
var _audio: AudioStreamPlayer
var _tween: Tween
var _boss_name := ""
var _stripe_color := ALERT
var _slide := 1.0
var _age := 0.0
var _blinking := false

# Hazard bands slide in from opposite sides around the boss name, hold, then slide out.
func _ready() -> void:
	name = "BossBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	position = Vector2(LEFT, 150)
	size = Vector2(WIDTH, HEIGHT)
	hide()
	_title = _label(16, BAND + 5)
	_subtitle = _label(10, BAND + 27)
	_audio = AudioStreamPlayer.new()
	_audio.bus = &"Sounds"
	add_child(_audio)
	Events.boss_started.connect(_on_boss_started)
	# DESTROYED waits for the final blast of the death sequence, not the killing hit.
	Events.boss_wreck_exploded.connect(_on_boss_wreck_exploded)
	Events.game_over_requested.connect(hide)

func _on_boss_started(_id: StringName, display_name: String, _maximum: float) -> void:
	_boss_name = display_name.to_upper()
	_play("WARNING", ALERT, _boss_name, true)
	_audio.stream = Sfx.resolve(WARNING_SOUND)
	_audio.play()

func _on_boss_wreck_exploded() -> void:
	# The act 2 debug shortcut emits this without any boss.
	if _boss_name.is_empty():
		return
	_play(_boss_name, GOLD, "DESTROYED", false)

func _play(title: String, color: Color, subtitle: String, blinking: bool) -> void:
	if _tween:
		_tween.kill()
	_title.text = title
	_title.add_theme_color_override("font_color", color)
	_subtitle.text = subtitle
	_stripe_color = color
	_blinking = blinking
	_age = 0.0
	modulate.a = 1.0
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	_set_slide(1.0)
	show()
	_tween = create_tween().set_parallel()
	_tween.tween_method(_set_slide, 1.0, 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_title, "modulate:a", 1.0, 0.1).set_delay(0.15)
	_tween.tween_property(_subtitle, "modulate:a", 1.0, 0.1).set_delay(0.25)
	_tween.chain().tween_interval(HOLD)
	_tween.chain().tween_method(_set_slide, 0.0, -1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	_tween.chain().tween_callback(hide)

func _set_slide(value: float) -> void:
	_slide = value
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	# Classic shmup alert: the warning title blinks while the hazard stripes keep scrolling.
	_title.self_modulate.a = 0.35 if _blinking and fmod(_age, 0.3) >= 0.2 else 1.0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, BAND, WIDTH, HEIGHT - BAND * 2.0), Color(INK, 0.6 * (1.0 - absf(_slide))))
	var scroll := fposmod(floorf(_age * 40.0), STRIPE_STEP)
	# The top band enters from the left and the bottom band from the right.
	for band in [[0.0, -_slide], [HEIGHT - BAND, _slide]]:
		var top: float = band[0]
		var shift := roundf(band[1] * WIDTH)
		draw_rect(Rect2(shift, top, WIDTH, BAND), INK)
		var x := scroll - STRIPE_STEP
		while x < WIDTH:
			var left := shift + x
			draw_colored_polygon(PackedVector2Array([
				Vector2(left, top + BAND), Vector2(left + BAND, top),
				Vector2(left + BAND + 5.0, top), Vector2(left + 5.0, top + BAND),
			]), _stripe_color)
			x += STRIPE_STEP

func _label(font_size: int, top: float) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f3ebdd"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(0, top)
	label.size = Vector2(WIDTH, font_size + 6)
	add_child(label)
	return label
