class_name BomberMissile
extends Node2D

## Cosmetic shell that shows a Bomber's area strike: a salvo arcs from the Bomber onto each marked
## zone and lands exactly when the zone deals its damage. Shells have no hitbox and read the
## Bomber's own countdown, so the strike's timing, zones and damage stay those of the Bomber.

const SHEET := preload("res://assets/sprites/combat/bomber_missile_sheet.png")
const LEAD_IMPACT := preload("res://data/effects/explosion_strike_m.tres")
const IMPACT := preload("res://data/effects/explosion_strike_s.tres")
const LEAD_SCALE := 0.9
# Strike blasts are cosmetic: they stop at half the shared SpriteExplosion cap (16), so the ten shells
# of a strike never leave enemy deaths without a fireball.
const BLAST_LIMIT := 8
const FLICKER := 0.06
# Per shell of a salvo: landing offset inside the 36 px zone, share of the wind-up waited before
# launch, and arc height. Fixed values keep the salvo identical on every strike.
const SALVO: Array[Array] = [
	[Vector2(0, 0), 0.0, 46.0],
	[Vector2(-19, -11), 0.12, 62.0],
	[Vector2(18, 10), 0.22, 38.0],
	[Vector2(-6, 21), 0.32, 54.0],
	[Vector2(14, -18), 0.4, 70.0],
]

var _bomber: Node2D
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _control := Vector2.ZERO
var _delay := 0.0
var _lead := false
var _sprite: Sprite2D
var _flicker := 0.0


static func salvo(bomber: Node2D, parent: Node, from: Vector2, zone: Vector2) -> void:
	# REDUCED keeps the first three shells, lead included.
	for index in (3 if EffectsQuality.reduced else SALVO.size()):
		var shell: Array = SALVO[index]
		var missile := BomberMissile.new()
		missile._bomber = bomber
		missile._from = from
		missile._to = zone + shell[0]
		missile._delay = shell[1]
		missile._lead = index == 0
		# Rises above the launch point first, then dives onto the zone.
		missile._control = Vector2(lerpf(from.x, missile._to.x, 0.35), minf(from.y, missile._to.y) - shell[2])
		parent.add_child(missile)
		missile.global_position = from.round()


func _ready() -> void:
	z_index = 2
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.hframes = 2
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.visible = _delay <= 0.0
	add_child(_sprite)


func _process(delta: float) -> void:
	if not is_instance_valid(_bomber) or _bomber.destroyed:
		queue_free()
		return
	var progress: float = _bomber.bomb_progress()
	if progress < 0.0:
		_land()
		return
	if progress < _delay:
		return
	_sprite.visible = true
	var local := (progress - _delay) / (1.0 - _delay)
	var t := local * local
	var point := _bezier(t)
	if t < 1.0:
		rotation = Vector2.UP.angle_to(_bezier(minf(t + 0.02, 1.0)) - point)
	global_position = point.round()
	_flicker += delta
	if _flicker >= FLICKER:
		_flicker = 0.0
		_sprite.frame = 1 - _sprite.frame


func _land() -> void:
	var room := SpriteExplosion.active_count() < BLAST_LIMIT
	if _lead:
		if room:
			SpriteExplosion.spawn(get_parent(), _to, LEAD_IMPACT, LEAD_SCALE)
		# Looked up at runtime so test scripts can load this class before the autoloads.
		get_node("/root/Events").screen_shake_requested.emit(LEAD_IMPACT.shake * 0.5, LEAD_IMPACT.shake_time)
	elif room:
		SpriteExplosion.spawn(get_parent(), _to, IMPACT)
	queue_free()


func _bezier(t: float) -> Vector2:
	return _from.lerp(_control, t).lerp(_control.lerp(_to, t), t)
