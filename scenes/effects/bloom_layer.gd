class_name BloomLayer
extends CanvasLayer

# The Compatibility renderer has no 2D glow, so marked items (shots, missiles, beams) are drawn
# again into a low-resolution capture, blurred there, and added back over the world.
const GLOW_LAYER := 1 << 9
const DOWNSCALE := 4.0
const BLUR_SHADER := preload("res://scenes/effects/bloom_blur.gdshader")

@export var intensity := 0.8
@export var spread := 0.85

var _capture := SubViewport.new()
var _blur := SubViewport.new()
var _blur_rect := ColorRect.new()
var _composite := TextureRect.new()


# The capture culls whole branches, so the item's ancestors carry the glow bit as well; they
# draw nothing themselves except the wave spawner's entry warnings, which may glow too.
static func mark(item: CanvasItem) -> void:
	if not item.visibility_layer & GLOW_LAYER:
		_mark_tree(item)
	var parent := item.get_parent() as CanvasItem
	while parent and not parent.visibility_layer & GLOW_LAYER:
		parent.visibility_layer |= GLOW_LAYER
		parent = parent.get_parent() as CanvasItem


static func _mark_tree(node: Node) -> void:
	var item := node as CanvasItem
	if item:
		item.visibility_layer |= GLOW_LAYER
	for child in node.get_children():
		_mark_tree(child)


func _ready() -> void:
	name = "BloomLayer"
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capture.transparent_bg = true
	_capture.world_2d = get_viewport().world_2d
	_capture.canvas_cull_mask = GLOW_LAYER
	_capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_capture)
	_blur.transparent_bg = true
	_blur.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_blur)
	var blur_material := ShaderMaterial.new()
	blur_material.shader = BLUR_SHADER
	blur_material.set_shader_parameter("source", _capture.get_texture())
	blur_material.set_shader_parameter("intensity", intensity)
	blur_material.set_shader_parameter("spread", spread)
	_blur_rect.material = blur_material
	_blur.add_child(_blur_rect)
	var add_material := CanvasItemMaterial.new()
	add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_composite.material = add_material
	_composite.texture = _blur.get_texture()
	_composite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_composite.stretch_mode = TextureRect.STRETCH_SCALE
	_composite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_composite)
	get_viewport().size_changed.connect(_resize)
	_resize()
	add_to_group(EffectsQuality.GROUP)
	apply_effects_quality(EffectsQuality.reduced)


# Follows the world camera, including screen shake, at the capture's lower resolution.
func _process(_delta: float) -> void:
	_capture.canvas_transform = Transform2D().scaled(Vector2.ONE / DOWNSCALE) * get_viewport().canvas_transform


# Hiding the layer alone would keep both captures rendering every frame, which is the actual cost.
func apply_effects_quality(reduced: bool) -> void:
	visible = not reduced
	set_process(not reduced)
	var mode := SubViewport.UPDATE_DISABLED if reduced else SubViewport.UPDATE_ALWAYS
	_capture.render_target_update_mode = mode
	_blur.render_target_update_mode = mode


func _resize() -> void:
	var small := Vector2i((get_viewport().get_visible_rect().size / DOWNSCALE).ceil())
	_capture.size = small
	_blur.size = small
	_blur_rect.size = Vector2(small)
	_composite.size = Vector2(small) * DOWNSCALE
