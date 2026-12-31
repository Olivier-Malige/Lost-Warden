class_name ShotTelegraph
extends Node2D

## Charge cue on an enemy's muzzles before it fires, so every attack is announced: a 2 px ring
## closes on each muzzle in Hazard Orange and turns Flash White just before the shot.
## It either follows a volley timer (the last `lead` seconds of its countdown) or runs an explicit
## charge started by the owner's attack state machine. Faster late-run and elite fire rates never
## shorten the cue below its lead: a shorter volley timer is stretched up to that floor, longer
## timers are left untouched.

const HAZARD := Color("ff9d32")
const FLASH := Color("fff8e8")
const WHITE_PART := 0.3
const LINE_WIDTH := 2.0
const NORMAL_LEAD := 0.35
const HEAVY_LEAD := 0.6

var lead := NORMAL_LEAD
var ring_radius := 7.0
var _timer: Timer
## A turning hull sprite whose rotation carries the muzzles (mounted turrets).
var _turn_sprite: Node2D
var _muzzles: Array[Node2D] = []
var _duration := 0.0
var _left := 0.0
var _aim := Vector2.ZERO
var _radius_scale := 1.0
var _was_drawn := false
var _charge_sound := 0
var _last_time_left := 0.0


static func attach(holder: Node2D, muzzles: Array[Node2D], timer: Timer = null, p_lead := NORMAL_LEAD, p_radius := 7.0, turn_with: Node2D = null) -> ShotTelegraph:
	var telegraph := ShotTelegraph.new()
	telegraph._muzzles = muzzles
	telegraph._timer = timer
	telegraph._turn_sprite = turn_with
	telegraph.lead = p_lead
	telegraph.ring_radius = p_radius
	if timer and timer.wait_time < p_lead:
		timer.wait_time = p_lead
		if not timer.is_stopped():
			timer.start()
	holder.add_child(telegraph)
	return telegraph


## Charge time of an attack whose base delay scales with the owner's fire rate, never under floor_time.
static func lead_time(base: float, fire_delay_multiplier: float, floor_time := NORMAL_LEAD) -> float:
	return maxf(base * fire_delay_multiplier, floor_time)


func _ready() -> void:
	z_index = 2
	# Draws in screen pixels even on scaled hulls, so the ring stays 2 px wide.
	var holder := get_parent() as Node2D
	if holder:
		scale = Vector2.ONE / holder.global_scale


## Starts an explicit charge. aim is a screen-space offset drawn as a short line toward the target.
func charge(duration: float, aim := Vector2.ZERO, radius_scale := 1.0) -> void:
	_duration = maxf(duration, 0.01)
	_left = _duration
	_aim = aim
	_radius_scale = radius_scale
	_play_sound(_duration)
	queue_redraw()


func cancel() -> void:
	_left = 0.0
	_stop_sound()
	queue_redraw()


## Charge progress from 0 to 1, or -1 while nothing is announced.
func progress() -> float:
	# Read untyped so tests can load this class before the autoloads Enemy depends on.
	if get_parent() and get_parent().get("destroyed") == true:
		return -1.0
	if _left > 0.0:
		return 1.0 - _left / _duration
	if _timer and not _timer.is_stopped() and _timer.time_left <= lead:
		return 1.0 - _timer.time_left / lead
	return -1.0


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	var active := progress() >= 0.0
	if not active:
		_stop_sound()
	elif _left <= 0.0:
		# A volley timer as short as the lead never leaves its window, so its restart marks a new volley.
		if not _was_drawn or _timer.time_left > _last_time_left:
			_play_sound(_timer.time_left)
		_last_time_left = _timer.time_left
	if active or _was_drawn:
		queue_redraw()
	_was_drawn = active


func _exit_tree() -> void:
	_stop_sound()


# Looked up by path so tests can load this class before the autoloads exist.
func _play_sound(duration: float) -> void:
	_stop_sound()
	_charge_sound = get_node("/root/Sfx").play_charge(duration, global_position)


func _stop_sound() -> void:
	if _charge_sound > 0:
		get_node("/root/Sfx").stop_held(_charge_sound)
		_charge_sound = 0


func _draw() -> void:
	var amount := progress()
	if amount < 0.0:
		return
	var color := FLASH if amount >= 1.0 - WHITE_PART else HAZARD
	var radius := roundf(lerpf(ring_radius * _radius_scale, 2.0, amount))
	var core := 1.0 if amount < 0.5 else 2.0
	for muzzle in _muzzles:
		var point := muzzle.global_position
		if _turn_sprite:
			point = muzzle.get_parent().to_global(muzzle.position.rotated(_turn_sprite.rotation))
		var at := to_local(point).round()
		draw_arc(at, radius, 0.0, TAU, 20, color, LINE_WIDTH)
		draw_rect(Rect2(at - Vector2.ONE * core, Vector2.ONE * core * 2.0), color)
		if _left > 0.0 and _aim != Vector2.ZERO:
			draw_line(at, at + _aim * amount, color, LINE_WIDTH)
