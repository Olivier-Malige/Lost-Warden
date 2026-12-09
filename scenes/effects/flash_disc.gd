class_name FlashDisc
extends Sprite2D

const MAX_ACTIVE := 24
const IMPACT_LIMIT := 12
const TEXTURE_SIZE := 64.0
const PIXEL_GLOW := preload("res://scenes/effects/pixel_glow.gdshader")

static var _white_texture: ImageTexture
static var _material: ShaderMaterial
static var _active := 0

# Brief pixelated glow that grows while fading out, so explosions get a hot core without new sprites.
static func spawn(parent: Node, at: Vector2, color: Color, radius := 16.0, duration := 0.18, limit := MAX_ACTIVE) -> FlashDisc:
	if parent == null or not parent.is_inside_tree():
		return null
	if _active >= mini(limit, MAX_ACTIVE):
		return null
	var disc := FlashDisc.new()
	disc.modulate = color
	parent.add_child(disc)
	disc.global_position = at
	disc.set_radius(radius)
	var tween := disc.create_tween().set_parallel()
	tween.tween_method(disc.set_radius, radius, radius * 1.8, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(disc, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(disc.queue_free)
	return disc


# Prepares any Sprite2D (beam muzzle, impact, shock rings) to draw with the shared pixel glow.
static func setup_glow(sprite: Sprite2D) -> void:
	sprite.texture = white_texture()
	sprite.material = pixel_material()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func set_glow_radius(sprite: Sprite2D, radius: float) -> void:
	var diameter := maxf(roundf(radius * 2.0), 2.0)
	sprite.scale = Vector2.ONE * diameter / TEXTURE_SIZE
	sprite.set_instance_shader_parameter(&"size_px", diameter)


# The shader computes the glow itself; a plain white texture keeps a texture gradient out of it.
static func white_texture() -> ImageTexture:
	if _white_texture == null:
		var image := Image.create(int(TEXTURE_SIZE), int(TEXTURE_SIZE), false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white_texture = ImageTexture.create_from_image(image)
	return _white_texture


static func pixel_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = PIXEL_GLOW
	return _material


func set_radius(radius: float) -> void:
	set_glow_radius(self, radius)


func _enter_tree() -> void:
	_active += 1


func _exit_tree() -> void:
	_active -= 1


func _ready() -> void:
	add_to_group(&"flash_disc")
	z_index = 7
	setup_glow(self)
