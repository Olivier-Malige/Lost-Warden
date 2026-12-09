class_name HitStop
extends RefCounted

const SLOW_SCALE := 0.05

static var _until_msec := 0
static var _resume_scale := 1.0

# Nearly freezes the game for a few real-time milliseconds so a hit lands with weight; overlapping calls keep the longest stop.
static func trigger(tree: SceneTree, duration: float) -> void:
	var now := Time.get_ticks_msec()
	var until := now + roundi(duration * 1000.0)
	if until <= _until_msec:
		return
	if not is_equal_approx(Engine.time_scale, SLOW_SCALE):
		_resume_scale = Engine.time_scale
	_until_msec = until
	Engine.time_scale = SLOW_SCALE
	tree.create_timer(duration, true, false, true).timeout.connect(_release.bind(until))


static func _release(until: int) -> void:
	if until == _until_msec:
		Engine.time_scale = _resume_scale
