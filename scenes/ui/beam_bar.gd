## Upright beam heat of one pilot, filling upwards above their hull bar like a beam cannon under load.
## The dark red cells past the divider are the red zone: full power, then the overheat.
class_name BeamBar
extends Control

# Inside the frame.
const CELLS := Rect2(8, 12, 14, 76)
const CELL_PITCH := 4.0
const RECESS := Color("06070c")
const DIVIDER := Color("f3ebdd")
const EMPTY := Color("222735")
const EMPTY_RED := Color("3a0d14")
const TEXT := Color("f3ebdd")
const HOT_TEXT := Color("ffd35a")
# Body, highlight and shade of a lit cell.
const WARM := [Color("edb64b"), Color("ffe6a0"), Color("9e6b2d")]
const HOT := [Color("ff9d32"), Color("ffd35a"), Color("bf883d")]
const RED := [Color("ff3d45"), Color("ff6842"), Color("8f1625")]
const FLASH := [Color("fff8e8"), Color("fff8e8"), Color("ffe6a0")]
const LOCKED := [Color("8f1625"), Color("c82436"), Color("621521")]
const BLINK_TIME := 0.2

var heat := 0.0
var full_power := 1.0
var overheated := false
var _blink := 0.0

func setup(team_row: int) -> void:
	var frame := $Frame.texture as AtlasTexture
	frame.region.position.x = frame.region.size.x * team_row

func set_heat(value: float, full_power_heat: float, is_overheated: bool) -> void:
	heat = value
	full_power = full_power_heat
	overheated = is_overheated
	$Plate/Label.text = "OVERHEAT" if overheated else "BEAM"
	$Plate/Label.add_theme_color_override("font_color", HOT_TEXT if overheated else TEXT)
	queue_redraw()

func _process(delta: float) -> void:
	if (overheated or heat >= full_power) and not EffectsQuality.reduced:
		_blink = fposmod(_blink + delta, BLINK_TIME)
		queue_redraw()

func _draw() -> void:
	var area := Rect2($Frame.position + CELLS.position, CELLS.size)
	draw_rect(area, RECESS)
	var count := roundi(area.size.y / CELL_PITCH)
	var red_from := roundi(count * full_power)
	var lit := ceili(count * heat)
	for index in count:
		var cell := Rect2(area.position.x, area.end.y - (index + 1) * CELL_PITCH + 1.0, area.size.x, CELL_PITCH - 1.0)
		if index >= lit:
			draw_rect(cell, EMPTY_RED if index >= red_from else EMPTY)
			continue
		var colors := _cell_colors(index, red_from)
		draw_rect(cell, colors[0])
		draw_rect(Rect2(cell.position, Vector2(cell.size.x, 1)), colors[1])
		draw_rect(Rect2(cell.position.x, cell.end.y - 1, cell.size.x, 1), colors[2])
	draw_rect(Rect2(area.position.x, area.end.y - red_from * CELL_PITCH, area.size.x, 1), DIVIDER)

func _cell_colors(index: int, red_from: int) -> Array:
	var bright := _blink < BLINK_TIME * 0.5
	if overheated:
		return RED if bright else LOCKED
	if index >= red_from:
		return RED if bright else FLASH
	return HOT if index * 2 >= red_from else WARM
