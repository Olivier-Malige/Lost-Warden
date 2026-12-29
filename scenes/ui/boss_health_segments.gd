extends Control

const STUD := preload("res://assets/sprites/ui/boss_health_stud.png")
const CELL := 8.0
const EMPTY := Color("3a0d14")
const FILL: Array[Color] = [Color("c82436"), Color("ff3d45"), Color("8f1625")]
const FINAL_FILL: Array[Color] = [Color("ff6842"), Color("ff9d32"), Color("c82436")]
const TRAIL := Color("ffe6a0")
const FLASH := Color("fff8e8")
const MARKER := Color("ffd35a")
const MARKER_EDGE := Color("06070c")
const INTRO_TIME := 0.9
const TRAIL_DELAY := 0.3
const FLASH_TIME := 0.35

var thresholds := PackedFloat32Array()
var _ratio := 0.0
var _trail := 0.0
var _trail_delay := 0.0
var _intro := 1.0
var _flash := 0.0
var _final_phase := false

func _ready() -> void:
	resized.connect(queue_redraw)

func set_thresholds(values: PackedFloat32Array) -> void:
	thresholds = values.duplicate()
	queue_redraw()

func start() -> void:
	_ratio = 1.0
	_trail = 1.0
	_trail_delay = 0.0
	_intro = 0.0
	_flash = 0.0
	_final_phase = false
	queue_redraw()

# The delay starts with the first hit only, so the trail keeps draining under continuous fire.
func set_health(ratio: float, phase: int) -> void:
	if ratio < _ratio and is_equal_approx(_trail, _ratio):
		_trail_delay = TRAIL_DELAY
	_ratio = ratio
	_trail = maxf(_trail, ratio)
	var final_phase := not thresholds.is_empty() and phase > thresholds.size()
	if final_phase and not _final_phase and not EffectsQuality.reduced:
		_flash = 1.0
	_final_phase = final_phase
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or (_intro >= 1.0 and _flash <= 0.0 and _trail <= _ratio):
		return
	_intro = minf(_intro + delta / INTRO_TIME, 1.0)
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	if _trail_delay > 0.0:
		_trail_delay -= delta
	else:
		_trail = move_toward(_trail, _ratio, maxf(0.15, (_trail - _ratio) * 5.0) * delta)
	queue_redraw()

func _draw() -> void:
	var inner := Rect2(Vector2.ONE, size - Vector2(2, 2))
	var fill := roundf(inner.size.x * minf(_ratio, _intro))
	var trail := roundf(inner.size.x * minf(_trail, _intro))
	var colors := FINAL_FILL if _final_phase else FILL
	draw_rect(inner, EMPTY)
	draw_rect(Rect2(inner.position, Vector2(trail, inner.size.y)), TRAIL)
	draw_rect(Rect2(inner.position, Vector2(fill, inner.size.y)), colors[0].lerp(FLASH, _flash))
	if _flash <= 0.0:
		draw_rect(Rect2(inner.position, Vector2(fill, 1)), colors[1])
		draw_rect(Rect2(1, inner.end.y - 1, fill, 1), colors[2])
	# Cells are laid out from the center so both ends stay symmetrical.
	var x := fposmod(size.x * 0.5, CELL) - 1.0
	while x < inner.end.x:
		if x >= inner.position.x:
			draw_rect(Rect2(x, inner.position.y, 1, inner.size.y), colors[2] if x < fill else MARKER_EDGE)
		x += CELL
	for threshold in thresholds:
		var marker := 1.0 + roundf(inner.size.x * threshold)
		draw_rect(Rect2(marker - 2, 0, 4, size.y), MARKER_EDGE)
		draw_rect(Rect2(marker - 1, 0, 2, size.y), MARKER)
		draw_texture(STUD, Vector2(marker - 5, size.y - 3))
