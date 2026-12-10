class_name SpriteExplosion
extends Node2D

const MAX_ACTIVE := 16
# One row per chunk shape (plate, strut, shard), one column per 45-degree spin pose.
const DEBRIS := preload("res://assets/sprites/effects/explosions/explosion_debris.png")
const DEBRIS_SHAPES := 3
const DEBRIS_CELL := 16
const DEBRIS_POSES := 8
const DEBRIS_DRAG := 2.5
# Each blast turns and mirrors its sheet so repeats differ; the tilt stays small enough that
# smoke still rises and the top-down light still reads.
const MAX_TILT := deg_to_rad(50.0)

static var _active := 0
# Cosmetic scatter only, kept apart from the seeded run random streams.
static var _rng := RandomNumberGenerator.new()

var style: ExplosionStyle
var size_scale := 1.0
var _age := 0.0
var _tilt := 0.0
var _mirror := 1.0
var _duration := 0.0
var _frame_ends := PackedFloat32Array()
var _debris_shapes := PackedInt32Array()
var _debris_poses := PackedInt32Array()
var _debris_spins := PackedFloat32Array()
var _debris_velocities := PackedVector2Array()
var _debris_lives := PackedFloat32Array()


# Plays one shared tier sheet once, with spinning hull debris. size_scale enlarges elites.
# Essential blasts (a player death) ignore the cap so they always show.
static func spawn(parent: Node, at: Vector2, p_style: ExplosionStyle, p_scale := 1.0, essential := false) -> SpriteExplosion:
	if parent == null or not parent.is_inside_tree() or p_style == null or not p_style.is_valid() or (_active >= MAX_ACTIVE and not essential):
		return null
	var explosion := SpriteExplosion.new()
	explosion.style = p_style
	explosion.size_scale = p_scale
	explosion._build()
	parent.add_child(explosion)
	explosion.global_position = at.round()
	return explosion


static func active_count() -> int:
	return _active


func current_frame() -> int:
	for index in _frame_ends.size():
		if _age < _frame_ends[index]:
			return index
	return _frame_ends.size() - 1


func debris_count() -> int:
	return _debris_lives.size()


func _build() -> void:
	var elapsed := 0.0
	for value in style.frame_durations:
		elapsed += value
		_frame_ends.append(elapsed)
	_duration = elapsed
	_tilt = _rng.randf_range(-MAX_TILT, MAX_TILT)
	_mirror = -1.0 if _rng.randf() < 0.5 else 1.0
	var chunks := style.debris / 2 if EffectsQuality.reduced else style.debris
	for index in chunks:
		_debris_shapes.append(_rng.randi_range(0, DEBRIS_SHAPES - 1))
		_debris_poses.append(_rng.randi_range(0, DEBRIS_POSES - 1))
		_debris_spins.append(_rng.randf_range(10.0, 18.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
		_debris_velocities.append(Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 130.0) * size_scale)
		_debris_lives.append(_rng.randf_range(0.55, 0.8))
		_duration = maxf(_duration, _debris_lives[index])


func _enter_tree() -> void:
	_active += 1


func _exit_tree() -> void:
	_active -= 1


# Below ships and shots, so a big fireball never hides a bullet heading for the player.
func _ready() -> void:
	add_to_group(&"sprite_explosion")
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _age < _frame_ends[_frame_ends.size() - 1]:
		var cell := float(style.sheet.get_height())
		var drawn := (Vector2.ONE * cell * size_scale).round()
		draw_set_transform(Vector2.ZERO, _tilt, Vector2(_mirror, 1.0))
		draw_texture_rect_region(style.sheet, Rect2((-drawn * 0.5).round(), drawn), Rect2(current_frame() * cell, 0.0, cell, cell))
		draw_set_transform(Vector2.ZERO)
	for index in _debris_lives.size():
		_draw_debris(index)


func _draw_debris(index: int) -> void:
	var life := _debris_lives[index]
	# Debris blinks out over its last quarter, the pixel-art way to retire it without blending.
	if _age >= life or (_age > life * 0.75 and int(_age * 20.0) % 2 == 1):
		return
	var travel := _debris_velocities[index] * (1.0 - exp(-DEBRIS_DRAG * _age)) / DEBRIS_DRAG
	var pose := posmod(_debris_poses[index] + int(_age * _debris_spins[index]), DEBRIS_POSES)
	var cell := Vector2.ONE * DEBRIS_CELL
	draw_texture_rect_region(DEBRIS, Rect2(travel.round() - cell * 0.5, cell), Rect2(Vector2(pose, _debris_shapes[index]) * DEBRIS_CELL, cell))
