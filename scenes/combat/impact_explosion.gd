extends Node2D

# Sheets by team, then rank: each reach is drawn natively instead of scaled.
const SHEETS := [
	[preload("res://assets/sprites/player/weapons/impact_explosion_red_1.png"),
	preload("res://assets/sprites/player/weapons/impact_explosion_red_2.png"),
	preload("res://assets/sprites/player/weapons/impact_explosion_red_3.png")],
	[preload("res://assets/sprites/player/weapons/impact_explosion_blue_1.png"),
	preload("res://assets/sprites/player/weapons/impact_explosion_blue_2.png"),
	preload("res://assets/sprites/player/weapons/impact_explosion_blue_3.png")],
]
const FRAME_COUNT := 8
const MAX_ACTIVE := 8
const RING_RADII := [24.0, 30.0, 36.0]
static var _active := 0

var owner_id: StringName = &""
var rank := 0
var age := 0.0
var _sprite: Sprite2D
var _ring: Sprite2D

func configure(at: Vector2, player_id: StringName, effect_rank: int) -> void:
	position = at.round()
	owner_id = player_id
	rank = clampi(effect_rank, 1, 3)
	age = 0.0

func _enter_tree() -> void:
	_active += 1

func _exit_tree() -> void:
	_active -= 1

func _ready() -> void:
	if _active > MAX_ACTIVE:
		set_process(false)
		queue_free()
		return
	add_to_group(&"impact_explosion")
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite = Sprite2D.new()
	_sprite.texture = SHEETS[1 if owner_id == &"player2" else 0][rank - 1]
	_sprite.hframes = FRAME_COUNT
	add_child(_sprite)
	var blue := owner_id == &"player2"
	var team := Color("7ad9ff") if blue else Color("ff5a4d")
	_ring = ShockRing.create(self, Color(team, 0.6))
	ShockRing.set_soft_fill(_ring, 0.8)
	ShockRing.set_state(_ring, RING_RADII[rank - 1], 0.0)
	PixelBurst.spawn(get_parent(), global_position, PackedColorArray([PixelBurst.IVORY, Color("216bc2") if blue else Color("ff6842"), team]), 8, 85.0, 0.28)
	PixelLight.flash(get_parent(), global_position, team, RING_RADII[rank - 1] + 8.0, 1.4, 0.25)

# The combat service owns the clock so the bright front and damage cannot drift apart.
func set_elapsed(elapsed: float, lifetime: float) -> void:
	age = elapsed
	if _ring:
		ShockRing.set_state(_ring, RING_RADII[rank - 1], sqrt(clampf(age / lifetime, 0.0, 1.0)))
	_sprite.frame = mini(int(age * FRAME_COUNT / lifetime), FRAME_COUNT - 1)
