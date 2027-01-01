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
# Latest rolling-minute pacing from the world's PacingMeter, sent with each heartbeat.
var _pacing := {}
# Pausable like the game, so a paused or backgrounded run stops beating and its last beat dates the abandon.
var _heartbeat := Timer.new()
# Per player id: kills, hits, hull left, beam seconds and survival time, summed into run_ended.
var _players := {}
# Repair cache counts for the run: crates spawned, opened, and hull points restored.
var _repairs := {"spawned": 0, "opened": 0, "hull_restored": 0}
# Run time when act 2 began (first boss victory), or -1 while still in act 1.
var _act_two_started_s := -1
# Frame-rate samples: one-second windows for the current heartbeat and the whole run.
var _fps := {}

func _ready() -> void:
	_heartbeat.wait_time = HEARTBEAT_SECONDS
	_heartbeat.timeout.connect(_on_heartbeat)
	add_child(_heartbeat)
	Events.world_requested.connect(_start_run)
	Events.encounter_started.connect(_on_encounter_started)
	Events.run_time_changed.connect(func(seconds: float): _context.run_time_s = floori(seconds))
	Events.wave_changed.connect(func(wave: int): _context.wave = wave)
	Events.score_changed.connect(func(score: int): _context.score = score)
	Events.progression_changed.connect(func(snapshot: Dictionary): _context.level = int(snapshot.get("level", 0)))
	Events.eliminations_changed.connect(func(count: int): _eliminations = count)
	Events.combo_changed.connect(func(combo: int, _multiplier: float, _left: float): _max_combo = maxi(_max_combo, combo))
	Events.pacing_changed.connect(func(snapshot: Dictionary): _pacing = snapshot)
	Events.build_changed.connect(_on_build_changed)
	Events.upgrade_selection_requested.connect(_on_upgrade_offered)
	# Connected before the progression controller, so the requested id is known when the pick is confirmed.
	Events.upgrade_choice_requested.connect(func(_selection_id: int, player_id: StringName, upgrade_id: StringName): _picks[player_id] = upgrade_id)
	Events.upgrade_choice_applied.connect(_on_upgrade_picked)
	Events.salvage_recovered.connect(func(player_id: StringName): _send("salvage_recovered", {"player_id": String(player_id)}))
	Events.player_damaged.connect(_on_player_damaged)
	Events.energy_changed.connect(func(player_id: String, energy: int): _player(StringName(player_id)).hull = energy)
	Events.kill_credited.connect(func(player_id: StringName): _player(player_id).kills += 1)
	Events.beam_toggled.connect(_on_beam_toggled)
	Events.repair_cache_spawned.connect(func(): _repairs.spawned += 1)
	Events.repair_cache_opened.connect(func(): _repairs.opened += 1)
	Events.repair_collected.connect(func(_player_id: StringName, amount: int): _repairs.hull_restored += amount)
	Events.player_revived.connect(_on_player_revived)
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
	config.before_send = _tag_distribution
	_log("enabled (%s)" % config.host if PostHog.setup(config) else "setup failed")

# Runs on every event, the SDK's own ones included, so preview testers can always be told apart from release players.
func _tag_distribution(event: Dictionary) -> Dictionary:
	event.properties.distribution = str(ProjectSettings.get_setting("application/config/distribution", "release"))
	return event

func _start_run() -> void:
	if not _run_id.is_empty():
		return
	_run_id = "%08x" % randi()
	_run_started_ms = Time.get_ticks_msec()
	_context = {"run_id": _run_id, "mode": "coop" if global.coop else "solo", "run_time_s": 0, "wave": 0,
		"encounter_id": "", "level": 0, "score": 0, "act": 1}
	_eliminations = 0
	_max_combo = 0
	_builds.clear()
	_offers.clear()
	_picks.clear()
	_boss.clear()
	_pacing.clear()
	_players.clear()
	_repairs = {"spawned": 0, "opened": 0, "hull_restored": 0}
	_act_two_started_s = -1
	_fps = {"frames": 0, "elapsed": 0.0, "beat_sum": 0.0, "beat_count": 0, "beat_min": INF,
		"run_sum": 0.0, "run_count": 0, "run_min": INF}
	var config: Dictionary = global.saveData.config
	var properties := {"controls_p1": str(config.get("player1", "")),
		"sound": bool(config.get("sound", true)), "music": bool(config.get("music", true)),
		"fullscreen": bool(config.get("fullscreen", true)), "reduced_effects": bool(config.get("reduced_effects", false))}
	if global.coop:
		properties.controls_p2 = str(config.get("player2", ""))
	_send("run_started", properties)
	_heartbeat.start()

# Samples the frame rate in one-second windows while a run is live; the tree pause stops it with the game.
func _process(delta: float) -> void:
	if _run_id.is_empty() or _fps.is_empty():
		return
	_fps.frames += 1
	_fps.elapsed += delta
	if _fps.elapsed < 1.0:
		return
	var rate: float = _fps.frames / _fps.elapsed
	_fps.frames = 0
	_fps.elapsed = 0.0
	for scope in ["beat", "run"]:
		_fps[scope + "_sum"] += rate
		_fps[scope + "_count"] += 1
		_fps[scope + "_min"] = minf(_fps[scope + "_min"], rate)

func _fps_summary(scope: String) -> Dictionary:
	if _fps.is_empty() or int(_fps[scope + "_count"]) == 0:
		return {}
	return {"fps_avg": roundi(_fps[scope + "_sum"] / _fps[scope + "_count"]), "fps_min": roundi(_fps[scope + "_min"])}

# Unknown or empty owners (uncredited kills) land in a throwaway entry so they never create a fake player.
func _player(player_id: StringName) -> Dictionary:
	if player_id.is_empty():
		return {"kills": 0, "hits": 0, "hull": 0, "beam_s": 0.0}
	if not _players.has(player_id):
		_players[player_id] = {"kills": 0, "hits": 0, "hull": 0, "beam_s": 0.0, "beam_since": -1.0, "death_s": -1}
	return _players[player_id]

func _on_beam_toggled(player_id: StringName, active: bool) -> void:
	var player := _player(player_id)
	if active:
		player.beam_since = global.survival_time
	elif player.get("beam_since", -1.0) >= 0.0:
		player.beam_s += global.survival_time - player.beam_since
		player.beam_since = -1.0

func _on_heartbeat() -> void:
	var properties := {"in_boss": not _boss.is_empty()}
	for key in ["kills_per_min", "xp_per_min", "enemies_avg", "ttk_avg_s"]:
		if _pacing.has(key):
			properties[key] = _pacing[key]
	properties.merge(_fps_summary("beat"))
	if global.coop:
		properties.players_alive = [&"player1", &"player2"].filter(func(id): return int(_players.get(id, {}).get("death_s", -1)) < 0).size()
	_fps.beat_sum = 0.0
	_fps.beat_count = 0
	_fps.beat_min = INF
	_send("run_heartbeat", properties)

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
	var player := _player(player_id)
	player.hits += 1
	player.hull = energy_left
	_send("player_hit", {"player_id": String(player_id), "source": String(source), "energy_left": energy_left, "contact": contact})
	if energy_left == 0:
		player.death_s = int(_context.get("run_time_s", 0))
		var properties := {"player_id": String(player_id), "hit_by": String(source)}
		properties.merge(_builds.get(player_id, {}))
		_send("player_died", properties)

func _on_player_revived(player_id: StringName, donor_id: StringName) -> void:
	_player(player_id).death_s = -1
	_send("player_revived", {"player_id": String(player_id), "donor_id": String(donor_id)})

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
	# The first victory opens act 2; acts after it belong to later phases, so the counter stops there.
	if _act_two_started_s < 0:
		_act_two_started_s = int(_context.get("run_time_s", 0))
		_context.act = 2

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
	properties.merge(_fps_summary("run"))
	properties.act = _context.act
	if _act_two_started_s >= 0:
		properties.act2_time_s = int(_context.get("run_time_s", 0)) - _act_two_started_s
	for key in _repairs:
		properties["repair_caches_" + key if key != "hull_restored" else "repair_hull_restored"] = _repairs[key]
	# One flat set of fields per ship (p1, p2) so solo and co-op runs share the same PostHog columns.
	var run_s := maxf(global.survival_time, 1.0)
	for player_id in _players:
		var player: Dictionary = _players[player_id]
		_on_beam_toggled(player_id, false)
		var suffix := "_p" + String(player_id).trim_prefix("player")
		properties["kills" + suffix] = player.kills
		properties["hits" + suffix] = player.hits
		properties["hull" + suffix] = player.hull
		properties["beam_share" + suffix] = snappedf(player.beam_s / run_s, 0.01)
		if player.death_s >= 0:
			properties["death_s" + suffix] = player.death_s
	if global.coop and properties.has("death_s_p1") and properties.has("death_s_p2"):
		properties.solo_survival_s = absi(int(properties.death_s_p1) - int(properties.death_s_p2))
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
