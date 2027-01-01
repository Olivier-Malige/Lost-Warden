class_name XpOrb
extends Area2D

const Layers := preload("res://core/collision_layers.gd")
const HALO_SHADER := preload("res://scenes/progression/xp_orb_halo.gdshader")
const BRIGHT := Color("72c95c")
const DEEP := Color("5b984c")

static var _halo_material: ShaderMaterial

var value := 0
var pool: Node
var target: WeakRef
var collected := false
var entry: Dictionary = {}
@onready var _glow: Sprite2D = $XpGlow
var _trail: PixelTrail

func _ready() -> void:
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	if _halo_material == null:
		_halo_material = ShaderMaterial.new()
		_halo_material.shader = HALO_SHADER
	_glow.texture = FlashDisc.white_texture()
	_glow.material = _halo_material
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_trail = PixelTrail.attach(self, PackedColorArray([DEEP, BRIGHT]), 5, 2.0)
	_trail.visible = false

func prepare(amount: int, owner_pool: Node, reservation: Dictionary) -> void:
	value = amount
	pool = owner_pool
	entry = reservation
	target = null
	collected = false
	set_meta("pooled", false)
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	set_physics_process(true)
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	$CollisionShape2D.set_deferred("disabled", false)
	# A reused orb must not draw a streak from where it was parked.
	_trail.reset()
	_trail.visible = false
	_update_sprite()

func _physics_process(delta: float) -> void:
	if collected or get_meta("pooled", true):
		return
	var player: Player = target.get_ref() if target else null
	if not _eligible(player):
		player = _nearest_player()
		target = weakref(player) if player else null
	# The trail only shows while the orb is pulled toward a ship, so falling orbs stay calm.
	if (player != null) != _trail.visible:
		_trail.reset()
		_trail.visible = player != null
	if player:
		global_position = global_position.move_toward(player.global_position, 260.0 * delta)
		if global_position.distance_to(player.global_position) <= 8.0:
			_collect(player)
	else:
		position.y += 60.0 * delta
	if not get_meta("pooled", true) and global_position.y > get_viewport_rect().size.y + 16.0:
		pool.release(self)

func _eligible(player: Player) -> bool:
	return is_instance_valid(player) and player.state in [Player.State.ACTIVE, Player.State.HIT]

func _nearest_player() -> Player:
	var nearest: Player
	var distance := INF
	for player in pool.living_players():
		var separation := global_position.distance_squared_to(player.global_position)
		var nearer: bool = separation < distance or (separation == distance and player.id_Player == "player1")
		if separation <= pow(player.loadout.attraction_radius, 2) and nearer:
			nearest = player
			distance = separation
	return nearest

func _on_area_entered(area: Area2D) -> void:
	if area is Player and _eligible(area):
		var retained: Player = target.get_ref() if target else null
		if not _eligible(retained) or retained == area:
			_collect(area)

func _collect(player: Player) -> void:
	if collected or get_meta("pooled", true):
		return
	collected = true
	PixelBurst.spawn(get_parent(), global_position, PackedColorArray([PixelBurst.IVORY, BRIGHT, DEEP]), 7 if value >= 4 else 5, 55.0, 0.22, PixelBurst.SPARK_LIMIT)
	FlashDisc.spawn(get_parent(), global_position, Color(BRIGHT, 0.7), 7.0 if value >= 4 else 5.0, 0.12, FlashDisc.IMPACT_LIMIT)
	pool.collect(self, StringName(player.id_Player))

func _update_sprite() -> void:
	$Sprite2D.frame = 1 if value >= 4 else 0
	FlashDisc.set_glow_radius(_glow, 13.0 if value >= 4 else 10.0)
	# Derived from the spawn point rather than a random roll, so cosmetics never consume seeded gameplay randomness.
	_glow.set_instance_shader_parameter(&"phase", fposmod(global_position.x * 0.37 + global_position.y * 0.13, TAU))

func _on_screen_exited() -> void:
	if not get_meta("pooled", true):
		pool.release(self)
