## Brings a lost co-op pilot back: holding fire takes one hull cell from the partner and returns the ship with its build.
class_name CoopRevive
extends Node

const HULL_COST := 1
const HOLD_SECONDS := 0.8
const PROTECTION_SECONDS := 2.0
const ARRIVAL_OFFSET := 30.0
const PULSE_COLOR := Color("72c95c")
const REVIVE_SOUND := preload("res://assets/audio/sfx/pickups/repair_pickup.wav")
const ENERGY_LINK := preload("res://scenes/combat/energy_chain.tscn")

# Per lost pilot id: kept loadout, seconds held, and whether fire was released since the death.
var _fallen: Dictionary[StringName, Dictionary] = {}
@onready var _world: Node2D = get_parent()

func _ready() -> void:
	Events.player_died.connect(_on_player_died)

func cancel() -> void:
	for id in _fallen.keys():
		Events.revive_changed.emit(id, {"waiting": false})
	_fallen.clear()
	set_physics_process(false)

func _on_player_died() -> void:
	if not is_physics_processing():
		return
	for child in _world.get_children():
		if child is Player and child.state == Player.State.DEAD:
			_fallen[StringName(child.id_Player)] = {"loadout": child.loadout, "held": 0.0, "released": false}

func _physics_process(delta: float) -> void:
	for id in _fallen.keys():
		var entry := _fallen[id]
		var donor := _donor()
		# The trigger is often still held from the fight, so that press must never spend the partner's hull.
		if not Input.is_action_pressed(String(global.saveData.config[id]) + "_fire"):
			entry.released = true
			entry.held = 0.0
		elif donor == null:
			entry.held = 0.0
		elif entry.released:
			entry.held += delta
		if entry.held >= HOLD_SECONDS:
			_revive(id, donor)
		else:
			Events.revive_changed.emit(id, {"waiting": true, "ready": donor != null, "progress": entry.held / HOLD_SECONDS})

# The partner must keep at least one cell: a revival never costs the last ship of the run.
func _donor() -> Player:
	for child in _world.get_children():
		if child is Player and child.state < Player.State.DYING and child.energy > HULL_COST:
			return child
	return null

func _revive(id: StringName, donor: Player) -> void:
	var loadout: PlayerLoadout = _fallen[id].loadout
	_fallen.erase(id)
	Events.revive_changed.emit(id, {"waiting": false})
	donor.energy -= HULL_COST
	donor.update_energy()
	var side := 1.0 if donor.position.x < _world.get_viewport_rect().size.x * 0.5 else -1.0
	var ship: Player = _world.return_player(id, loadout, HULL_COST, donor.position + Vector2(side * ARRIVAL_OFFSET, 0.0))
	ship.defenses.protect(PROTECTION_SECONDS)
	ship.play_return()
	var link := ENERGY_LINK.instantiate()
	var path: Array[PackedVector2Array] = [PackedVector2Array([donor.global_position, ship.global_position])]
	var anchors: Array[Dictionary] = [{"target": weakref(donor), "offset": Vector2.ZERO}, {"target": weakref(ship), "offset": Vector2.ZERO}]
	link.configure(path, id, anchors)
	_world.add_child(link)
	ShockRing.pulse(ship, ship.global_position, PULSE_COLOR, 24.0, 0.5)
	Sfx.play(REVIVE_SOUND, &"repair_pickup", ship.global_position)
	Events.upgrade_feedback_requested.emit(donor.id_Player, "HULL -%d" % HULL_COST, false)
	Events.upgrade_feedback_requested.emit(String(id), "REVIVED", false)
	Events.player_revived.emit(id, StringName(donor.id_Player))
