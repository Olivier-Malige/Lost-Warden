## Notched hull gauge of one pilot: one cell per hull point, framed like the pilot's own ship.
## Cells up to the starting hull wear the ship color; the extra ones repairs can add are a lighter shade, past a steel divider.
class_name HullBar
extends Control

const STATS := preload("res://data/player/player_stats.tres")
const CELLS := Rect2(10, 14, 76, 10)
const GAP := 2.0
const RECESS := Color("06070c")
const LOST := Color("ffe6a0")
const FLASH := Color("fff8e8")
const LOW := Color("ffd35a")
# Body, highlight, shade and empty cell for the red (0) and blue (1) ships.
const RAMPS := [
	[Color("c82436"), Color("ff5a4d"), Color("8f1625"), Color("3a0d14")],
	[Color("216bc2"), Color("7ad9ff"), Color("113a75"), Color("102a4a")],
]
const BONUS_RAMPS := [
	[Color("ff5a4d"), Color("ffa5c6"), Color("c82436"), Color("171c2a")],
	[Color("7ad9ff"), Color("b4f1df"), Color("216bc2"), Color("171c2a")],
]
const DIVIDER := Color("b8b6ae")
const LOW_RAMP := [Color("ff6842"), Color("ff9d32"), Color("c82436")]
const CHANGE_TIME := 0.45
const LOW_PULSE_TIME := 0.8

var row := 0
var energy := -1
var _change_from := 0
var _change := 0.0
var _pulse := 0.0

func setup(team_row: int) -> void:
	row = team_row
	var frame := $Frame.texture as AtlasTexture
	frame.region.position.y = frame.region.size.y * row
	queue_redraw()

func set_energy(value: int) -> void:
	if value == energy:
		return
	if energy >= 0:
		_change_from = energy
		_change = 1.0
	energy = value
	_pulse = 0.0
	$Plate/Label.text = "HULL %d/%d" % [energy, STATS.energy_max]
	$Plate/Label.add_theme_color_override("font_color", LOW if energy <= 1 else Color("f3ebdd"))
	queue_redraw()

func _process(delta: float) -> void:
	var pulsing := energy == 1 and not EffectsQuality.reduced
	if _change <= 0.0 and not pulsing:
		return
	_change = maxf(_change - delta / CHANGE_TIME, 0.0)
	_pulse = fposmod(_pulse + delta / LOW_PULSE_TIME, 1.0) if pulsing else 0.0
	queue_redraw()

func _draw() -> void:
	draw_rect(CELLS, RECESS)
	var width := (CELLS.size.x + GAP) / STATS.energy_max
	for index in STATS.energy_max:
		var left := roundf(index * width)
		var cell := Rect2(CELLS.position.x + left, CELLS.position.y, roundf((index + 1) * width) - left - GAP, CELLS.size.y)
		var ramp: Array = RAMPS[row] if index < STATS.starting_energy else BONUS_RAMPS[row]
		if index == STATS.starting_energy:
			draw_rect(Rect2(cell.position.x - GAP, cell.position.y, GAP, cell.size.y), DIVIDER)
		if index < energy:
			_draw_full_cell(cell, LOW_RAMP if energy == 1 else ramp, index >= _change_from)
		else:
			draw_rect(cell, ramp[3])
			# A lost cell burns pale, then drains downwards, so the eye catches what the hit cost.
			if index < _change_from and _change > 0.0:
				var height := ceilf(cell.size.y * minf(_change * 1.6, 1.0))
				draw_rect(Rect2(cell.position.x, cell.end.y - height, cell.size.x, height), LOST)

func _draw_full_cell(cell: Rect2, colors: Array, gained: bool) -> void:
	var glow := _change if gained else 0.0
	if energy == 1:
		glow = maxf(glow, 0.5 - 0.5 * cos(_pulse * TAU))
	draw_rect(cell, colors[0].lerp(FLASH, glow))
	draw_rect(Rect2(cell.position, Vector2(cell.size.x, 2)), colors[1].lerp(FLASH, glow))
	draw_rect(Rect2(cell.position.x, cell.end.y - 2, cell.size.x, 2), colors[2].lerp(FLASH, glow))
