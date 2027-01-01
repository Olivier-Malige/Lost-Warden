## Screen or page title: plain letters between slanted gold bars that fade outwards.
class_name MenuTitle
extends Label

const BARS: Array[Color] = [Color("ffd35a"), Color("bf883d"), Color("9e6b2d"), Color("654325")]

## Bars on each side, and their distance from the text in font pixels; narrow plates use fewer and closer ones.
var bar_count := BARS.size()
var bar_gap := 4

func _draw() -> void:
	if text.is_empty():
		return
	var font_size := get_theme_font_size(&"font_size")
	# The font grid is 8 pixels, so every size below stays on whole font pixels.
	var unit := floori(font_size / 8.0)
	var text_width := get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x - unit
	var height := unit * 5
	var top := floori((size.y - height) * 0.5)
	var gap := floori(text_width * 0.5) + unit * bar_gap
	var center := floori(size.x * 0.5)
	for index in bar_count:
		var inner := gap + index * unit * 4
		for row in height:
			@warning_ignore("integer_division")
			var slant := (height - 1 - row) / 2
			draw_rect(Rect2(center + inner + slant, top + row, unit * 2, 1), BARS[index])
			draw_rect(Rect2(center - inner - slant - unit * 2, top + row, unit * 2, 1), BARS[index])
