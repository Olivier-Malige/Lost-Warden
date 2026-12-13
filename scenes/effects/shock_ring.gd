class_name ShockRing
extends RefCounted

const SHADER := preload("res://scenes/effects/shock_ring.gdshader")

static var _material: ShaderMaterial

# Builds a sprite that draws an expanding pixel ring; drive it with set_state().
static func create(parent: Node, color: Color) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = FlashDisc.white_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.material = shared_material()
	sprite.modulate = color
	parent.add_child(sprite)
	return sprite


static func set_state(sprite: Sprite2D, radius: float, progress: float) -> void:
	var diameter := maxf(roundf(radius * 2.0), 2.0)
	sprite.scale = Vector2.ONE * diameter / FlashDisc.TEXTURE_SIZE
	sprite.set_instance_shader_parameter(&"size_px", diameter)
	sprite.set_instance_shader_parameter(&"progress", clampf(progress, 0.0, 1.0))


# Soft mode: a flat see-through fill and a smoothly fading ring on a finer pixel grid, instead of dithers.
static func set_soft_fill(sprite: Sprite2D, strength: float, block_px := 1.0, thickness_px := 1.5) -> void:
	sprite.set_instance_shader_parameter(&"soft_fill", strength)
	sprite.set_instance_shader_parameter(&"block_px", block_px)
	sprite.set_instance_shader_parameter(&"thickness_px", thickness_px)


# One-shot soft ring that grows to its radius and fades, for feedback that has no damage clock.
static func pulse(parent: Node, at: Vector2, color: Color, radius: float, duration := 0.4) -> Sprite2D:
	if parent == null or not parent.is_inside_tree():
		return null
	var ring := create(parent, color)
	ring.global_position = at
	ring.show_behind_parent = true
	set_soft_fill(ring, 0.25)
	set_state(ring, radius, 0.0)
	var tween := ring.create_tween()
	tween.tween_method(func(progress: float): set_state(ring, radius, progress), 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ring.queue_free)
	return ring


static func shared_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material
