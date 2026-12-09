class_name PixelBurst
extends CPUParticles2D

const MAX_ACTIVE := 40
const MAX_AMOUNT := 32
const SPARK_LIMIT := 28
const IVORY := Color("fff8e8")
static var _active := 0

# One-shot square-pixel burst. CPU particles avoid the GPU particle shaders that fail on some web drivers.
# Small frequent bursts pass a lower limit so they never starve explosions of slots.
static func spawn(parent: Node, at: Vector2, colors: PackedColorArray, count := 8, speed := 60.0, duration := 0.3, limit := MAX_ACTIVE) -> PixelBurst:
	if parent == null or not parent.is_inside_tree() or colors.is_empty():
		return null
	if _active >= mini(limit, MAX_ACTIVE):
		return null
	var burst := PixelBurst.new()
	var scaled := ceili(count * 0.5) if EffectsQuality.reduced else count
	burst.amount = clampi(scaled, 1, MAX_AMOUNT)
	burst.lifetime = duration
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.randomness = 0.4
	burst.local_coords = false
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = speed * 0.35
	burst.initial_velocity_max = speed
	burst.damping_min = speed * 0.7
	burst.damping_max = speed * 1.2
	burst.scale_amount_min = 1.0
	burst.scale_amount_max = 3.0
	burst.color_ramp = fading_ramp(colors)
	parent.add_child(burst)
	burst.global_position = at
	burst.emitting = true
	return burst


# Spreads the colors evenly over the lifetime and appends a transparent stop so pixels fade instead of popping.
static func fading_ramp(colors: PackedColorArray) -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var stops := PackedColorArray()
	for index in colors.size():
		offsets.append(0.8 * float(index) / float(maxi(colors.size() - 1, 1)))
		stops.append(colors[index])
	var last := colors[colors.size() - 1]
	offsets.append(1.0)
	stops.append(Color(last, 0.0))
	gradient.offsets = offsets
	gradient.colors = stops
	return gradient


func _enter_tree() -> void:
	_active += 1


func _exit_tree() -> void:
	_active -= 1


func _ready() -> void:
	add_to_group(&"pixel_burst")
	z_index = 8
	finished.connect(queue_free)
