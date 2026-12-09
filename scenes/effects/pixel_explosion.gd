class_name PixelExplosion
extends Node2D

const MAX_ACTIVE := 16
const SMOKE_START := 0.62
# Gunmetal and Hull Shadow: every fireball cools into the same dark smoke before it collapses.
const SMOKE := [Color("464a52"), Color("222735")]
const DEBRIS_SHEETS: Array[Texture2D] = [
	preload("res://assets/sprites/effects/animation_rework/debris_hull_sheet.png"),
	preload("res://assets/sprites/effects/animation_rework/debris_mechanical_sheet.png"),
	preload("res://assets/sprites/effects/animation_rework/debris_wing_sheet.png"),
]
const DEBRIS_CELL := 32
const DEBRIS_POSES := 8
const DEBRIS_DRAG := 2.5
const MAX_RADIUS := 48

static var _active := 0
static var _discs: ImageTexture
# Cosmetic scatter only, kept apart from the seeded run random streams.
static var _rng := RandomNumberGenerator.new()

var _age := 0.0
var _duration := 0.0
var _steps := PackedColorArray()
var _fire_steps := 0
var _offsets := PackedVector2Array()
var _delays := PackedFloat32Array()
var _lives := PackedFloat32Array()
var _radii := PackedFloat32Array()
var _debris_sheets := PackedInt32Array()
var _debris_poses := PackedInt32Array()
var _debris_spins := PackedFloat32Array()
var _debris_velocities := PackedVector2Array()
var _debris_lives := PackedFloat32Array()


# A cluster of hard-edged fire puffs that cool into smoke, plus spinning hull debris. Radius is the
# destroyed ship's half-size and weight (0 to 1) its threat, so heavy ships burn bigger and longer.
static func spawn(parent: Node, at: Vector2, colors: PackedColorArray, radius: float, weight: float, debris := true) -> PixelExplosion:
	if parent == null or not parent.is_inside_tree() or colors.is_empty() or _active >= MAX_ACTIVE:
		return null
	var explosion := PixelExplosion.new()
	explosion._build(colors, radius, clampf(weight, 0.0, 1.0), debris)
	parent.add_child(explosion)
	explosion.global_position = at.round()
	return explosion


# Every disc radius sits in one white atlas, so all puffs share a texture and draw as a single
# batch; draw_circle would cost one draw call per disc.
static func disc_atlas() -> ImageTexture:
	if _discs == null:
		var image := Image.create(MAX_RADIUS * (MAX_RADIUS + 1), MAX_RADIUS * 2, false, Image.FORMAT_LA8)
		for radius in range(1, MAX_RADIUS + 1):
			var left := radius * (radius - 1)
			for row in radius * 2:
				var rise := row + 0.5 - radius
				var half := floori(sqrt(radius * radius - rise * rise) + 0.5)
				image.fill_rect(Rect2i(left + radius - half, row, half * 2, 1), Color.WHITE)
		_discs = ImageTexture.create_from_image(image)
	return _discs


func puff_count() -> int:
	return _radii.size()


func debris_count() -> int:
	return _debris_lives.size()


func _build(colors: PackedColorArray, radius: float, weight: float, debris: bool) -> void:
	_steps = colors.duplicate()
	_fire_steps = colors.size()
	_steps.append_array(PackedColorArray(SMOKE))
	var puffs := roundi(lerpf(5.0, 14.0, weight))
	var chunks := roundi(lerpf(1.0, 5.0, weight)) if debris else 0
	if EffectsQuality.reduced:
		puffs = ceili(puffs * 0.5)
		chunks = chunks / 2
	var spread := radius * lerpf(0.9, 1.4, weight)
	var size := radius * lerpf(0.75, 1.0, weight)
	var window := lerpf(0.06, 0.4, weight)
	var life_scale := lerpf(1.0, 1.3, weight)
	for index in puffs:
		# The first puff is the full-size core; the others pop around it, smaller and later.
		var core := index == 0
		_offsets.append(Vector2.ZERO if core else Vector2.from_angle(_rng.randf() * TAU) * spread * sqrt(_rng.randf()))
		_delays.append(0.0 if core else _rng.randf() * window)
		_lives.append(_rng.randf_range(0.3, 0.45) * life_scale)
		_radii.append(size if core else size * _rng.randf_range(0.5, 0.85))
		_duration = maxf(_duration, _delays[index] + _lives[index])
	for index in chunks:
		_debris_sheets.append(_rng.randi_range(0, DEBRIS_SHEETS.size() - 1))
		_debris_poses.append(_rng.randi_range(0, DEBRIS_POSES - 1))
		_debris_spins.append(_rng.randf_range(10.0, 18.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
		_debris_velocities.append(Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(50.0, 110.0) * (1.0 + 0.5 * weight))
		_debris_lives.append(_rng.randf_range(0.55, 0.8))
		_duration = maxf(_duration, _debris_lives[index])


func _enter_tree() -> void:
	_active += 1


func _exit_tree() -> void:
	_active -= 1


# Below ships and shots, so a big fireball never hides a bullet heading for the player.
func _ready() -> void:
	add_to_group(&"pixel_explosion")
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	# Smoke first, so younger fire puffs always sit on top of cooling ones.
	for smoke_pass in [true, false]:
		for index in _radii.size():
			var progress := (_age - _delays[index]) / _lives[index]
			if progress >= 0.0 and progress < 1.0 and (progress >= SMOKE_START) == smoke_pass:
				_draw_puff(index, progress)
	for index in _debris_lives.size():
		_draw_debris(index)


func _draw_puff(index: int, progress: float) -> void:
	var grow := minf(progress / 0.15, 1.0)
	var radius := _radii[index] * (0.45 + 0.55 * grow) * (1.0 + 0.15 * progress)
	if progress > SMOKE_START:
		radius *= 1.0 - smoothstep(SMOKE_START, 1.0, progress)
	radius = roundf(radius)
	if radius < 1.0:
		return
	var center := (_offsets[index] * (1.0 + 0.5 * progress)).round()
	var step := mini(int(progress / SMOKE_START * _fire_steps), _fire_steps)
	_draw_disc(center, radius, _steps[step + 1])
	# Smaller, hotter discs toward the top-left shade each puff like a lit sphere.
	_draw_disc(center + (Vector2(-0.2, -0.25) * radius).round(), radius * 0.68, _steps[step])
	if radius >= 4.0:
		_draw_disc(center + (Vector2(-0.35, -0.42) * radius).round(), radius * 0.3, _steps[maxi(step - 1, 0)])


func _draw_disc(center: Vector2, radius: float, color: Color) -> void:
	var size := clampi(roundi(radius), 1, MAX_RADIUS)
	var source := Rect2(size * (size - 1), 0, size * 2, size * 2)
	draw_texture_rect_region(disc_atlas(), Rect2(center - Vector2.ONE * size, source.size), source, color)


func _draw_debris(index: int) -> void:
	var life := _debris_lives[index]
	# Debris blinks out over its last quarter, the pixel-art way to retire it without blending.
	if _age >= life or (_age > life * 0.75 and int(_age * 20.0) % 2 == 1):
		return
	var travel := _debris_velocities[index] * (1.0 - exp(-DEBRIS_DRAG * _age)) / DEBRIS_DRAG
	var pose := posmod(_debris_poses[index] + int(_age * _debris_spins[index]), DEBRIS_POSES)
	var cell := Vector2.ONE * DEBRIS_CELL
	draw_texture_rect_region(DEBRIS_SHEETS[_debris_sheets[index]], Rect2(travel.round() - cell * 0.5, cell), Rect2(Vector2(pose * DEBRIS_CELL, 0), cell))
