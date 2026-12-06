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


static func shared_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material
