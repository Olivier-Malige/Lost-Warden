extends Node
## Single bridge between the game and PostHog; gameplay code never calls PostHog directly.
## Turns Events signals into readable run events that all share the same context properties.

const CONFIG: PostHogConfig = preload("res://data/telemetry/telemetry_config.tres")
# Git-ignored so the project key never lands in the repo; export presets include it explicitly.
const KEY_PATH := "res://data/telemetry/posthog_key.cfg"
const HEARTBEAT_SECONDS := 60.0

var _run_id := ""
var _run_started_ms := 0
var _context := {}
var _eliminations := 0
var _max_combo := 0
# Per player id: readable build string plus flat counts, refreshed on every build_changed.
var _builds := {}
# Per player id: offered upgrade ids and when the hand was shown.
var _offers := {}
# Per player id: the upgrade requested just before the controller confirms it.
var _picks := {}
var _boss := {}
# Pausable like the game, so a paused or backgrounded run stops beating and its last beat dates the abandon.
var _heartbeat := Timer.new()

func _ready() -> void:
	_heartbeat.wait_time = HEARTBEAT_SECONDS
	_heartbeat.timeout.connect(_send.bind("run_heartbeat"))
	add_child(_heartbeat)
	Events.world_requested.connect(_start_run)
	Events.encounter_started.connect(_on_encounter_started)
	Events.run_time_changed.connect(func(seconds: float): _context.run_time_s = floori(seconds))
	Events.wave_changed.connect(func(wave: int): _context.wave = wave)
	Events.score_changed.connect(func(score: int): _context.score = score)
	Events.progression_changed.connect(func(snapshot: Dictionary): _context.level = int(snapshot.get("level", 0)))
	Events.eliminations_changed.connect(func(count: int): _eliminations = count)
	Events.combo_changed.connect(func(combo: int, _multiplier: float, _left: float): _max_combo = maxi(_max_combo, combo))
	Events.build_changed.connect(_on_build_changed)
	Events.upgrade_selection_requested.connect(_on_upgrade_offered)
	# Connected before the progression controller, so the requested id is known when the pick is confirmed.
	Events.upgrade_choice_requested.connect(func(_selection_id: int, player_id: StringName, upgrade_id: StringName): _picks[player_id] = upgrade_id)
	Events.upgrade_choice_applied.connect(_on_upgrade_picked)
	Events.salvage_recovered.connect(func(player_id: StringName): _send("salvage_recovered", {"player_id": String(player_id)}))
	Events.player_damaged.connect(_on_player_damaged)
	Events.boss_started.connect(_on_boss_started)
	Events.boss_health_changed.connect(_on_boss_health_changed)
	Events.boss_defeated.connect(_on_boss_defeated)
	Events.game_over_requested.connect(_end_run.bind("death"))
	Events.start_screen_requested.connect(_end_run.bind("quit_to_menu"))
	Events.restart_requested.connect(_end_run.bind("restart"))
	Events.quit_requested.connect(_quit)
	# Deferred because this autoload sits before PostHog, so it hears the window close request first.
	_setup_posthog.call_deferred()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_end_run("app_closed")

func _setup_posthog() -> void:
	# Editor runs and debug exports only print events, so playtests never pollute player data.
	if OS.is_debug_build():
		_log("disabled: debug build, events are printed only")
		return
	var file := ConfigFile.new()
	if file.load(KEY_PATH) != OK:
		_log("disabled: no project key at %s" % KEY_PATH)
		return
	var key := str(file.get_value("posthog", "api_key", "")).strip_edges()
	# Never call setup() without a real project key: the SDK would still queue events on disk.
	if not key.begins_with("phc_"):
		_log("disabled: api_key missing or not a project key (phc_...)")
		return
	var config: PostHogConfig = CONFIG.duplicate()
	config.api_key = key
	_log("enabled (%s)" % config.host if PostHog.setup(config) else "setup failed")

func _start_run() -> void:
	if not _run_id.is_empty():
		return
	_run_id = "%08x" % randi()
	_run_started_ms = Time.get_ticks_msec()
	_context = {"run_id": _run_id, "mode": "coop" if global.coop else "solo", "run_time_s": 0, "wave": 0,
		"encounter_id": "", "level": 0, "score": 0}
	_eliminations = 0
	_max_combo = 0
	_builds.clear()
	_offers.clear()
	_picks.clear()
	_boss.clear()
	_send("run_started")
	_heartbeat.start()

func _on_encounter_started(encounter_id: StringName, encounter_number: int) -> void:
	_context.encounter_id = String(encounter_id)
	_send("encounter_started", {"encounter_number": encounter_number})

func _on_build_changed(player_id: StringName, snapshot: Dictionary) -> void:
	var ranks: Dictionary = snapshot.get("ranks", {})
	_builds[player_id] = {"build": ", ".join(ranks.keys().map(func(id): return "%s:%d" % [id, ranks[id]])),
		"build_offensive_count": int(snapshot.get("offensive_count", 0)), "build_utility_count": int(snapshot.get("utility_count", 0))}

func _on_upgrade_offered(_selection_id: int, participants: Dictionary, progression: Dictionary) -> void:
	for player_id in participants:
		var ids: Array = participants[player_id]["offers"].map(func(offer): return String(offer.id))
		_offers[player_id] = {"ids": ids, "shown_ms": Time.get_ticks_msec()}
		_send("upgrade_offered", {"player_id": String(player_id), "offers": ", ".join(ids),
			"selection_level": int(progression.get("selection_level", 0))})

func _on_upgrade_picked(_selection_id: int, player_id: StringName) -> void:
	var picked := String(_picks.get(player_id, ""))
	var offer: Dictionary = _offers.get(player_id, {"ids": [], "shown_ms": Time.get_ticks_msec()})
	var properties := {"player_id": String(player_id), "picked": picked,
		"rejected": ", ".join(offer.ids.filter(func(id): return id != picked)),
		"choice_time_s": snappedf((Time.get_ticks_msec() - offer.shown_ms) / 1000.0, 0.1)}
	properties.merge(_builds.get(player_id, {}))
	_send("upgrade_picked", properties)

func _on_player_damaged(player_id: StringName, source: StringName, energy_left: int, contact: bool) -> void:
	_send("player_hit", {"player_id": String(player_id), "source": String(source), "energy_left": energy_left, "contact": contact})
	if energy_left == 0:
		var properties := {"player_id": String(player_id), "hit_by": String(source)}
		properties.merge(_builds.get(player_id, {}))
		_send("player_died", properties)

func _on_boss_started(boss_id: StringName, _display_name: String, _maximum_health: float) -> void:
	_boss = {"boss_id": String(boss_id), "phase": 1, "started_s": int(_context.get("run_time_s", 0))}
	_send("boss_started", {"boss_id": _boss.boss_id})

func _on_boss_health_changed(_health: float, _maximum_health: float, phase: int) -> void:
	if _boss.is_empty() or phase <= _boss.phase:
		return
	_boss.phase = phase
	_send("boss_phase_changed", {"boss_id": _boss.boss_id, "phase": phase, "boss_time_s": _boss_time_s()})

func _on_boss_defeated(boss_id: StringName) -> void:
	_send("boss_defeated", {"boss_id": String(boss_id), "boss_time_s": _boss_time_s()})
	_boss.clear()

func _boss_time_s() -> int:
	return int(_context.get("run_time_s", 0)) - int(_boss.get("started_s", 0))

func _end_run(reason: String) -> void:
	if _run_id.is_empty():
		return
	_heartbeat.stop()
	var properties := {"reason": reason, "eliminations": _eliminations, "max_combo": _max_combo,
		"real_time_s": roundi((Time.get_ticks_msec() - _run_started_ms) / 1000.0)}
	# Records are saved after the game-over screen opens, so the saved bests are still the previous ones here.
	if reason == "death":
		var best: Dictionary = global.saveData.coop if global.coop else global.saveData.solo
		properties.is_new_record = global.score > int(best.hiscore) or floori(global.survival_time) > int(best.get("bestTime", 0))
	# Solo keeps the plain build fields; co-op names each ship's build so both stay readable.
	if global.coop:
		for player_id in _builds:
			properties["build_" + String(player_id)] = _builds[player_id].build
	else:
		properties.merge(_builds.get(&"player1", {}))
	_send("run_ended", properties)
	_run_id = ""

# Lets PostHog flush the final run events before closing; quits directly when telemetry is off.
func _quit() -> void:
	_end_run("app_closed")
	if PostHog.is_initialized:
		PostHog.quit()
	else:
		get_tree().quit()

# Events outside a run (menus, leftover signals after game over) are dropped so every event has a run context.
func _send(event: String, properties := {}) -> void:
	if _run_id.is_empty():
		return
	var props := _context.duplicate()
	props.merge(properties, true)
	_log("%s %s" % [event, " ".join(props.keys().map(func(key): return "%s=%s" % [key, props[key]]))])
	PostHog.capture(event, props)

func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[telemetry] ", message)
