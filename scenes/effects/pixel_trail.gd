class_name PixelTrail
extends Line2D

var max_points := 8
var min_step := 2.0

# A short fading trail that follows its parent in world space; it clears itself while the parent is pooled.
static func attach(host: Node2D, colors: PackedColorArray, points := 8, trail_width := 2.0) -> PixelTrail:
	var trail := PixelTrail.new()
	trail.max_points = points
	trail.width = trail_width
	trail.set_colors(colors)
	host.add_child(trail)
	return trail


# The oldest point is first, so the gradient starts transparent and ends on the head color.
func set_colors(colors: PackedColorArray) -> void:
	var ramp := Gradient.new()
	var offsets := PackedFloat32Array([0.0])
	var stops := PackedColorArray([Color(colors[0], 0.0)])
	for index in colors.size():
		offsets.append(float(index + 1) / float(colors.size()))
		stops.append(colors[index])
	ramp.offsets = offsets
	ramp.colors = stops
	gradient = ramp


func reset() -> void:
	clear_points()


func _ready() -> void:
	top_level = true
	show_behind_parent = true
	antialiased = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	joint_mode = Line2D.LINE_JOINT_SHARP
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.3))
	taper.add_point(Vector2(1.0, 1.0))
	width_curve = taper


func _process(_delta: float) -> void:
	var host := get_parent() as Node2D
	if EffectsQuality.reduced or host == null or not host.is_visible_in_tree() or host.get_meta("pooled", false):
		if get_point_count() > 0:
			clear_points()
		return
	var at := host.global_position.round()
	var count := get_point_count()
	if count == 0 or get_point_position(count - 1).distance_to(at) >= min_step:
		add_point(at)
		if get_point_count() > max_points:
			remove_point(0)
	else:
		set_point_position(count - 1, at)
