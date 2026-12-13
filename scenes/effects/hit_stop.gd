class_name HitStop
extends RefCounted

const SLOW_SCALE := 0.05

static var _until_msec := 0
static var _resume_scale := 1.0
static var _active := false

# Slows the game for a few real-time milliseconds so a hit lands with weight; overlapping calls keep the
# longest stop. A scale near zero is a freeze; a larger one is a short slow-motion beat.
# The resume scale is only read while no stop runs: the clock alone cannot tell, because the release timer
# fires a little after its deadline and a call in between would save the slowed scale for good.
static func trigger(tree: SceneTree, duration: float, scale := SLOW_SCALE) -> void:
	var now := Time.get_ticks_msec()
	var until := now + roundi(duration * 1000.0)
	if _active and until <= _until_msec:
		return
	if not _active:
		_resume_scale = Engine.time_scale
	_active = true
	_until_msec = until
	Engine.time_scale = scale
	tree.create_timer(duration, true, false, true).timeout.connect(_release.bind(until))


static func _release(until: int) -> void:
	if until == _until_msec:
		_active = false
		Engine.time_scale = _resume_scale
