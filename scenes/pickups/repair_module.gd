class_name RepairModule
extends Area2D

## White med kit dropped by a repair cache. It falls slowly, is pulled in by the XP attraction radius, and
## restores hull energy to the first ship that needs it; a full ship lets it drift on for its partner.

const Layers := preload("res://core/collision_layers.gd")

const FALL_SPEED := 40.0
const PULL_SPEED := 260.0
const POP_DRAG := 5.0

var collected := false
## Hull energy restored, set by the cache that dropped it.
var amount := 2
var _age := 0.0
var _pop := Vector2.ZERO

func _ready() -> void:
	add_to_group(&"repair_module")
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	area_entered.connect(_on_area_entered)
	$VisibleOnScreenNotifier2D.screen_exited.connect(_on_screen_exited)

func _physics_process(delta: float) -> void:
	if collected:
		return
	_age += delta
	$Sprite.scale = Vector2.ONE * (1.0 + sin(_age * 6.0) * 0.08)
	position += _pop * delta
	_pop = _pop.move_toward(Vector2.ZERO, _pop.length() * POP_DRAG * delta)
	var player := _needy_player_in_reach()
	if player:
		global_position = global_position.move_toward(player.global_position, PULL_SPEED * delta)
	else:
		position.y += FALL_SPEED * delta

# Scatters the modules out of the broken crate before they settle into their fall.
func launch(velocity: Vector2) -> void:
	_pop = velocity

func _needy_player_in_reach() -> Area2D:
	for player in get_tree().get_nodes_in_group(&"player"):
		if _can_repair(player) and global_position.distance_to(player.global_position) <= player.loadout.attraction_radius:
			return player
	return null

# Duck-typed on purpose: naming Player here would compile it before autoloads during data preloads.
# States 0 and 1 are ACTIVE and HIT.
func _can_repair(player: Node) -> bool:
	return player is Area2D and player.get("vitals") != null and player.energy < player.STATS.energy_max and player.state <= 1

func _on_area_entered(area: Area2D) -> void:
	if collected or not _can_repair(area) or not area.vitals.repair_hull(amount):
		return
	collected = true
	$CollisionShape2D.set_deferred("disabled", true)
	set_deferred("monitoring", false)
	$Sprite.visible = false
	FlashDisc.spawn(get_parent(), global_position, Color("72e0d1"), 14.0, 0.18)
	# Reached through the tree: this script is preloaded by wave data before autoloads register.
	get_node("/root/Events").upgrade_feedback_requested.emit(area.id_Player, "HULL +%d" % amount, false)
	get_node("/root/Events").repair_collected.emit(StringName(area.id_Player), amount)
	get_node("/root/Sfx").play_from($PickupAudio, &"repair_pickup")
	call_deferred("queue_free")

func _on_screen_exited() -> void:
	if not collected:
		queue_free()
