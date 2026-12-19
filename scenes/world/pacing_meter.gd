class_name PacingMeter
extends Node
## Rolling one-minute pacing figures (kills, XP, enemies on screen, time to kill) shared through Events,
## so the debug overlay and telemetry read the same numbers the Phase 7 targets are set against.

const WINDOW_SECONDS := 60

var _second := -1
var _elapsed := 0.0
# Per run second: player kills, summed kill lifetimes, collected XP and the live enemy count sampled once.
var _kills: Dictionary[int, int] = {}
var _lifetimes: Dictionary[int, float] = {}
var _xp: Dictionary[int, int] = {}
var _enemies: Dictionary[int, int] = {}
var _total_kills := 0
# Per family id: [summed lifetime, kills] over the whole run, to spot the ships that take too long to die.
var _families := {}

func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.xp_collected.connect(_on_xp_collected)
	Events.run_time_changed.connect(_on_run_time_changed)

func snapshot() -> Dictionary:
	var kills := _sum(_kills)
	var lifetimes := 0.0
	for value in _lifetimes.values():
		lifetimes += value
	# Before the first full minute, rates are scaled from the time actually played.
	var window := clampf(_elapsed, 1.0, WINDOW_SECONDS)
	var families := {}
	for id in _families:
		families[id] = snappedf(_families[id][0] / _families[id][1], 0.1)
	return {
		"kills_per_min": roundi(kills * 60.0 / window),
		"xp_per_min": roundi(_sum(_xp) * 60.0 / window),
		"enemies_avg": snappedf(float(_sum(_enemies)) / maxf(_enemies.size(), 1.0), 0.1),
		"enemies_now": _enemies.get(_second, 0),
		"ttk_avg_s": snappedf(lifetimes / kills, 0.1) if kills > 0 else 0.0,
		"kills_total": _total_kills,
		"run_kills_per_min": roundi(_total_kills * 60.0 / maxf(_elapsed, 1.0)),
		"family_ttk_s": families,
	}

func _on_enemy_killed(family_id: StringName, lifetime: float) -> void:
	var second := maxi(_second, 0)
	_kills[second] = _kills.get(second, 0) + 1
	_lifetimes[second] = _lifetimes.get(second, 0.0) + lifetime
	_total_kills += 1
	var family: Array = _families.get(family_id, [0.0, 0])
	_families[family_id] = [family[0] + lifetime, family[1] + 1]

func _on_xp_collected(amount: int, _collector_id: StringName) -> void:
	var second := maxi(_second, 0)
	_xp[second] = _xp.get(second, 0) + amount

func _on_run_time_changed(seconds: float) -> void:
	_elapsed = seconds
	var second := floori(seconds)
	if second == _second:
		return
	_second = second
	_enemies[second] = _live_enemies()
	for buckets: Dictionary in [_kills, _lifetimes, _xp, _enemies]:
		for key in buckets.keys():
			if key <= second - WINDOW_SECONDS:
				buckets.erase(key)
	Events.pacing_changed.emit(snapshot())

func _live_enemies() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group(&"enemy"):
		if not enemy.destroyed:
			count += 1
	return count

func _sum(buckets: Dictionary) -> int:
	var total := 0
	for value in buckets.values():
		total += value
	return total
