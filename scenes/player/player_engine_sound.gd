extends Node2D
## Engine hum of one ship: a purr and a jet loop mixed by thrust, so the sound follows the reactor flame.

const PURR: Array[AudioStream] = [preload("res://assets/audio/sfx/player/engine_purr_p1.wav"), preload("res://assets/audio/sfx/player/engine_purr_p2.wav")]
const JET: Array[AudioStream] = [preload("res://assets/audio/sfx/player/engine_thrust_p1.wav"), preload("res://assets/audio/sfx/player/engine_thrust_p2.wav")]

## Overall level. The engine never stops, so it stays under the music and the shots.
@export var volume_db := -6.0
## Values when backing up (x), idle (y) and at full thrust (z).
@export var pitch := Vector3(0.84, 1.0, 1.26)
@export var purr_db := Vector3(-6.0, -3.0, 0.0)
@export var jet_db := Vector3(-18.0, -9.0, 0.0)
@export var thrust_per_second := 2.0
@export var fade_time := 0.12

## 0 backs up, 0.5 idles, 1 is full thrust.
var target_thrust := 0.5
var running := false
var _thrust := 0.5
var _gain := 0.0
var _purr := AudioStreamPlayer2D.new()
var _jet := AudioStreamPlayer2D.new()

func _ready() -> void:
	# Keeps running on pause and upgrade screens, to fade out there instead of clicking.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for loop in [_purr, _jet]:
		loop.bus = &"Sounds"
		add_child(loop)

func start(player_two: bool) -> void:
	_purr.stream = PURR[int(player_two)]
	_jet.stream = JET[int(player_two)]
	running = true

func _process(delta: float) -> void:
	# The ship itself keeps running through the pause while a run fades in.
	var audible: bool = running and (not get_tree().paused or get_parent().can_process())
	_gain = move_toward(_gain, float(audible), delta / fade_time)
	if _gain <= 0.0:
		_purr.stop()
		_jet.stop()
		return
	_thrust = move_toward(_thrust, target_thrust, thrust_per_second * delta)
	var level_db := volume_db + linear_to_db(_gain)
	_purr.volume_db = _at_thrust(purr_db) + level_db
	_jet.volume_db = _at_thrust(jet_db) + level_db
	_purr.pitch_scale = _at_thrust(pitch)
	_jet.pitch_scale = _purr.pitch_scale
	# Both loops share one length and pitch, so they must also start together.
	if not _purr.playing:
		_purr.play()
		_jet.play()

func _at_thrust(points: Vector3) -> float:
	return lerpf(points.x, points.y, _thrust * 2.0) if _thrust < 0.5 else lerpf(points.y, points.z, _thrust * 2.0 - 1.0)
