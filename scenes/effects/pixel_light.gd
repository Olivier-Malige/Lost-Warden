class_name PixelLight
extends PointLight2D

# Only canvas items carrying this light-mask bit are shaded by the ambience and lit, so shots,
# pickups and effects keep their full brightness and threats stay readable.
const LIT_MASK := 2
# Background clouds, planets and debris (set in background.tscn) catch the lights without the ambience.
const BACKDROP_MASK := 4
const BACKDROP_LAYER := -1
const AMBIENT_SHADE := Color(0.3, 0.3, 0.2)
const MAX_FLASHES := 6
const STEPS := 4.0
const CELL := 2
const COLUMN_HEIGHT := 512
const COLUMN_FADE := 32.0
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _round_textures: Dictionary[int, ImageTexture] = {}
static var _column_textures: Dictionary[int, ImageTexture] = {}
static var _flashes := 0


static func light_up(item: CanvasItem, lit := true) -> void:
	if lit:
		item.light_mask |= LIT_MASK
	else:
		item.light_mask &= ~LIT_MASK


# A flat subtractive light instead of CanvasModulate, which would also dim shots and effects.
static func create_ambience() -> PixelLight:
	var light := PixelLight.new()
	light.name = "Ambience"
	var image := Image.create(4, 4, false, Image.FORMAT_L8)
	image.fill(Color.WHITE)
	light.texture = ImageTexture.create_from_image(image)
	# 4096 px wide, so any expanded viewport and the shake margin stay covered.
	light.texture_scale = 1024.0
	light.blend_mode = Light2D.BLEND_MODE_SUB
	light.color = AMBIENT_SHADE
	light.range_item_cull_mask = LIT_MASK
	return light


static func create(color: Color, radius: float, energy := 1.0) -> PixelLight:
	var light := PixelLight.new()
	light.color = color
	light.energy = energy
	light.set_radius(radius)
	return light


# Lights a vertical lane from the node position downwards, for beams.
static func create_column(color: Color, half_width: float, energy := 1.0) -> PixelLight:
	var light := PixelLight.new()
	light.color = color
	light.energy = energy
	light.offset = Vector2(0.0, COLUMN_HEIGHT * 0.5)
	light.set_column_width(half_width)
	return light


# Short light that fades out, for explosions; capped so a dense wave cannot pile lights up.
static func flash(parent: Node, at: Vector2, color: Color, radius: float, energy := 1.0, duration := 0.25) -> void:
	if parent == null or not parent.is_inside_tree() or _flashes >= MAX_FLASHES or EffectsQuality.reduced:
		return
	var light := create(color, radius, energy)
	_flashes += 1
	light.tree_exited.connect(_on_flash_exited)
	parent.add_child(light)
	light.global_position = at.round()
	var tween := light.create_tween()
	tween.tween_property(light, "energy", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


static func _on_flash_exited() -> void:
	_flashes -= 1


# Radii snap to 4 px so a handful of cached textures cover every light.
func set_radius(radius: float) -> void:
	var key := maxi(4, roundi(radius / 4.0) * 4)
	if not _round_textures.has(key):
		_round_textures[key] = _build(Vector2i(key * 2, key * 2), _round_level.bind(float(key)))
	texture = _round_textures[key]


func set_column_width(half_width: float) -> void:
	var key := maxi(4, roundi(half_width / 4.0) * 4)
	if not _column_textures.has(key):
		_column_textures[key] = _build(Vector2i(key * 2, COLUMN_HEIGHT), _column_level.bind(float(key)))
	texture = _column_textures[key]


func _init() -> void:
	range_item_cull_mask = LIT_MASK | BACKDROP_MASK
	range_layer_min = BACKDROP_LAYER
	texture_scale = 1.0


# Reduced effects switch every light off, the ambience included, so ships return to full brightness.
func _ready() -> void:
	add_to_group(EffectsQuality.GROUP)
	apply_effects_quality(EffectsQuality.reduced)


func apply_effects_quality(reduced: bool) -> void:
	enabled = not reduced


static func _round_level(at: Vector2, radius: float) -> float:
	return 1.0 - (at - Vector2(radius, radius)).length() / radius


static func _column_level(at: Vector2, half_width: float) -> float:
	return (1.0 - absf(at.x - half_width) / half_width) * minf(at.y / COLUMN_FADE, 1.0)


# Flat brightness steps with an ordered dither between them, in 2 px cells, instead of a smooth
# gradient; the texture is drawn at 1:1 so the cells stay on the pixel grid.
static func _build(size: Vector2i, level_at: Callable) -> ImageTexture:
	var data := PackedByteArray()
	data.resize(size.x * size.y)
	var cells := size / CELL
	for cy in cells.y:
		for cx in cells.x:
			var level := clampf(level_at.call(Vector2(cx + 0.5, cy + 0.5) * CELL), 0.0, 1.0) * STEPS
			var threshold: float = BAYER[(cy % 4) * 4 + cx % 4] / 16.0
			var band := floorf(level) + (1.0 if threshold < level - floorf(level) else 0.0)
			var value := roundi(band / STEPS * 255.0)
			for y in CELL:
				for x in CELL:
					data[(cy * CELL + y) * size.x + cx * CELL + x] = value
	return ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, data))
