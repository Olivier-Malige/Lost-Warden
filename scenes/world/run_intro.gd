class_name RunIntro
extends Node2D

## Start of a run: ships burst in from below at full speed, then brake to the normal pace as the first enemies arrive.
## Input stays locked until the ships have braked. The music waits too, and drops in as the acceleration ends.

const DURATION := 1.8
## The screen is still fading in before this moment, so the ships wait to be seen.
const LAUNCH := 0.15
const BRAKE := 0.95
const PLAYER_TWO_DELAY := 0.1
## The roar follows LAUNCH, BRAKE and DURATION: render it again if they change.
const ROARS: Array[AudioStream] = [preload("res://assets/audio/sfx/player/ship_arrival_p1.wav"), preload("res://assets/audio/sfx/player/ship_arrival_p2.wav")]
const SOUND_START := 0.1
const COOP_ROAR_DB := -3.0
const ENTRY_Y := 450.0
const PEAK_Y := 215.0
const REST_Y := 310.0
const SCROLL_SPEED := 1100.0
const REDUCED_SCROLL_SPEED := 350.0
const LINE_COLOR := Color(0.78, 0.88, 1.0)
const LINES := 44
const REDUCED_LINES := 16
## A slow first frame must not swallow the arrival.
const MAX_STEP := 1.0 / 30.0

var muted := false
var _time := 0.0
var _rush := 1.0
var _braked := false
var _roars_played := 0
var _ships: Array[Player] = []
var _background: Node
var _streaks: CanvasItem
var _music: AudioStreamPlayer
var _lines: Array[Vector3] = []

static func play(world: Node2D, ships: Array[Player]) -> RunIntro:
	var intro := RunIntro.new()
	intro.name = "RunIntro"
	intro._ships = ships
	intro._background = world.get_node("background")
	intro._streaks = world.get_node("ForegroundSpeedParticles")
	intro._music = world.get_node("music")
	world.add_child(intro)
	return intro

func _ready() -> void:
	z_index = -1
	_background.lock_scroll_speed = true
	# The run stays paused until the screen is revealed, but the arrival must already be moving by then.
	_set_mode(PROCESS_MODE_ALWAYS)
	var size := get_viewport_rect().size
	for index in (REDUCED_LINES if EffectsQuality.reduced else LINES):
		# Position, and depth: near lines are longer, faster and brighter.
		_lines.append(Vector3(roundf(randf() * size.x), randf(), randf_range(0.4, 1.0)))
	for ship in _ships:
		ship.begin_arrival()
	_apply()

func _process(delta: float) -> void:
	# From here on the pause menu stops the arrival like everything else.
	if process_mode == PROCESS_MODE_ALWAYS and not get_tree().paused:
		_set_mode(PROCESS_MODE_INHERIT)
	_time += minf(delta, MAX_STEP)
	if _time >= DURATION:
		_finish()
		return
	for index in _lines.size():
		_lines[index].y = fposmod(_lines[index].y + delta * 3.5 * _lines[index].z * _rush, 1.0)
	_apply()

func _apply() -> void:
	_rush = 1.0 - smoothstep(BRAKE * 0.7, DURATION, _time)
	_background.speed_Y = lerpf(_background.BASE_SPEED_Y, REDUCED_SCROLL_SPEED if EffectsQuality.reduced else SCROLL_SPEED, _rush)
	_streaks.modulate.a = 1.0 - _rush
	for index in _ships.size():
		var ship_time := _time - index * PLAYER_TWO_DELAY
		if not muted and index == _roars_played and ship_time >= SOUND_START:
			_roars_played += 1
			Sfx.play(ROARS[int(_ships[index].set_Player_2)], &"ship_arrival", Vector2(_ships[index].position.x, PEAK_Y), COOP_ROAR_DB if _ships.size() > 1 else 0.0)
		_ships[index].position.y = height_at(ship_time)
		_ships[index].set_arrival_thrust(ship_time < BRAKE)
	if _time >= BRAKE and not _braked:
		_braked = true
		_music.play()
		Events.screen_shake_requested.emit(6.0, 0.3)
	queue_redraw()

static func height_at(time: float) -> float:
	if time < BRAKE:
		return lerpf(ENTRY_Y, PEAK_Y, ease(clampf(inverse_lerp(LAUNCH, BRAKE, time), 0.0, 1.0), 0.35))
	return lerpf(PEAK_Y, REST_Y, smoothstep(BRAKE, DURATION - PLAYER_TWO_DELAY, time))

func _finish() -> void:
	_background.speed_Y = _background.BASE_SPEED_Y
	_background.lock_scroll_speed = false
	_streaks.modulate.a = 1.0
	for ship in _ships:
		ship.position.y = REST_Y
		ship.end_arrival()
	queue_free()

func _set_mode(mode: ProcessMode) -> void:
	process_mode = mode
	_background.process_mode = mode
	for ship in _ships:
		ship.process_mode = mode

func _draw() -> void:
	var height := get_viewport_rect().size.y
	for line in _lines:
		var length := roundf(110.0 * line.z * _rush)
		if length < 2.0:
			continue
		var top := roundf(line.y * (height + 220.0) - 110.0)
		var color := Color(LINE_COLOR, 0.38 * line.z * _rush)
		draw_rect(Rect2(line.x, top, 1.0, length), color)
		draw_rect(Rect2(line.x, top + roundf(length * 0.7), 1.0, roundf(length * 0.3)), color)
