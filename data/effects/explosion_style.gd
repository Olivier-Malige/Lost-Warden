class_name ExplosionStyle
extends Resource

## One shared explosion tier: a single-row sheet of square cells, its frame timings and how much
## hull debris it throws. Enemies pick a tier through their definition instead of owning frames.

@export var sheet: Texture2D
@export var frame_durations := PackedFloat32Array()
@export_range(0, 8, 1) var debris := 0
## Camera kick of one explosion of this tier, before the elite boost. Close deaths stack in the camera.
@export var shake := 12.0
@export var shake_time := 0.25


func is_valid() -> bool:
	return sheet != null and sheet.get_height() > 0 and frame_durations.size() == sheet.get_width() / sheet.get_height()


func duration() -> float:
	var total := 0.0
	for value in frame_durations:
		total += value
	return total
