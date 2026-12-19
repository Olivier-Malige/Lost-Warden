class_name Wreck
extends Area2D

## Indestructible hulk drifting through act 2. It soaks up every shot, both ways, and hurts players and
## enemies that crash into it, so everyone steers around it instead of shooting through.

const Layers := preload("res://core/collision_layers.gd")
const CELL := 64
const VARIANTS := 12
## Damage dealt to a ship or rock that crashes into the wreck; it earns no score or XP.
const CRASH_DAMAGE := 10.0

## Read by shots, the beam and area effects: armored targets block them and take no damage.
var armored := true
var destroyed := false
var velocity := Vector2(0.0, 35.0)
var spin := 0.0

func _ready() -> void:
	add_to_group(&"asteroid")
	add_to_group(&"wreck")
	collision_layer = Layers.ASTEROID
	collision_mask = Layers.PLAYER | Layers.ENEMY
	area_entered.connect(_on_area_entered)
	$VisibleOnScreenNotifier2D.screen_exited.connect(queue_free)

func setup(variant: int, drift: Vector2, rotation_speed: float) -> void:
	$Sprite.region_rect = Rect2(posmod(variant, VARIANTS) * CELL, 0, CELL, CELL)
	velocity = drift
	spin = rotation_speed
	$Sprite.set_instance_shader_parameter(&"phase", float(variant))

func _physics_process(delta: float) -> void:
	position += velocity * delta
	rotation += spin * delta

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group(&"player") and area.get("defenses") != null:
		area.defenses.contact_body(self)
	elif area.is_in_group(&"enemy") and not area.is_in_group(&"boss") and area.has_method("_hit_something"):
		area._hit_something(CRASH_DAMAGE)

# Enemy shots call this on anything in the asteroid group; a wreck shrugs every hit off.
func _hit_something(_damage: float = 0.0, _feedback := true) -> void:
	pass
