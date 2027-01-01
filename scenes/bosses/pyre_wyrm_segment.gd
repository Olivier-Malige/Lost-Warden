class_name PyreWyrmSegment
extends Area2D

## One plated link of the Pyre Wyrm. It has no health of its own: open links pass damage to the wyrm,
## closed ones are armor that stops every shot. Touching either hurts.

const Layers := preload("res://core/collision_layers.gd")

var wyrm: PyreWyrm
var index := 0
var armored := true
var destroyed := false
var _flash := 0.0

func _ready() -> void:
	add_to_group("boss_hit_zone")
	collision_layer = Layers.ENEMY
	collision_mask = Layers.PLAYER
	area_entered.connect(wyrm._on_area_entered)

func set_open(open: bool) -> void:
	if armored == not open:
		return
	armored = not open
	queue_redraw()

func get_combat_identity() -> StringName:
	return StringName("%s/%s" % [wyrm.get_combat_identity(), name])

func player_damage_group() -> Node:
	return wyrm

func can_receive_player_hit() -> bool:
	return not armored and not destroyed and is_inside_tree() and wyrm.can_be_hurt()

func receive_player_hit(amount: float, owner_id: StringName = &"", feedback := true) -> bool:
	if not can_receive_player_hit() or not wyrm.receive_segment_hit(amount, owner_id, feedback):
		return false
	flash()
	return true

func play_critical_feedback() -> void:
	flash()

func flash() -> void:
	_flash = 1.0
	queue_redraw()

func _hit_something(_damage: float = 0.0, _feedback := true) -> void:
	pass

func disable_collision() -> void:
	destroyed = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)

func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 8.0, 0.0)
		queue_redraw()

func _draw() -> void:
	PyreWyrm.draw_segment(self, not armored, wyrm.phase, _flash, 1.0 - 0.35 * index / float(wyrm.segments.size()))
