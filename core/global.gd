extends Node

const _Save := preload("res://core/save_service.gd")

var Debug := OS.is_debug_build()
var score := 0
var eliminations := 0
var combo := 0
var combo_time_left := 0.0
var wave := 0
var survival_time := 0.0
var run_random := RunRandom.new()
var hiscoreSolo := 0
var hiscoreCoop := 0
var saveData := {
	solo = {
		hiscore = 0,
		bestWave = 0,
		bestTime = 0,
	},
	coop = {
		hiscore = 0,
		bestWave = 0,
		bestTime = 0,
	},
	config = {
		music = true,
		sound = true,
		music_volume = 100,
		sound_volume = 100,
		fullscreen = true,
		reduced_effects = false,
		brightness = 100,
		contrast = 100,
		player1 = "gamepad1",
		player2 = "keyboard",
		player1_color = "red",
	}
}
var coop := false
var _base_bus_db: Dictionary[StringName, float] = {}
var sav_path := "user://data.json"

func _process(delta: float) -> void:
	if combo <= 0:
		return
	combo_time_left = maxf(combo_time_left - delta, 0.0)
	if combo_time_left <= 0.0:
		combo = 0
		Events.combo_changed.emit(combo, 1.0, combo_time_left)

func _ready() -> void:
	saveData = _Save.load_data(saveData)
	for bus_name in [&"Sounds", &"Music"]:
		_base_bus_db[bus_name] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name))
	apply_audio_config()
	EffectsQuality.reduced = saveData.config.reduced_effects
	apply_ship_colors()

## kind is "sound" or "music". The on/off flag stays in the save so older saves keep their mute.
func volume_percent(kind: String) -> int:
	return int(saveData.config[kind + "_volume"]) if saveData.config[kind] else 0

func set_volume(kind: String, percent: int) -> void:
	saveData.config[kind + "_volume"] = clampi(percent, 0, 100)
	saveData.config[kind] = percent > 0
	apply_audio_config()

## Mutes, or restores the last audible level (full volume if the slider was left at 0).
func toggle_mute(kind: String) -> void:
	if volume_percent(kind) > 0:
		saveData.config[kind] = false
	else:
		saveData.config[kind] = true
		if int(saveData.config[kind + "_volume"]) <= 0:
			saveData.config[kind + "_volume"] = 100
	apply_audio_config()

func apply_audio_config() -> void:
	_apply_bus_volume(&"Sounds", volume_percent("sound"))
	_apply_bus_volume(&"Music", volume_percent("music"))

func _apply_bus_volume(bus_name: StringName, percent: int) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(bus, percent <= 0)
	AudioServer.set_bus_volume_db(bus, _base_bus_db[bus_name] + linear_to_db(maxf(percent, 1) / 100.0))

func setReducedEffects(state: bool) -> void:
	EffectsQuality.reduced = state
	get_tree().call_group(EffectsQuality.GROUP, &"apply_effects_quality", state)

func apply_display_config() -> void:
	get_tree().call_group(ScreenAdjust.GROUP, &"apply_display_config")

func apply_ship_colors() -> void:
	TeamTint.player_one_blue = saveData.config.player1_color == "blue"

func save_Data() -> void:
	_Save.save_data(saveData)

func update_Data() -> void:
	var mode: Dictionary = saveData.coop if coop else saveData.solo
	var changed := false
	var seconds := maxi(floori(survival_time), 0)
	if not mode.has("bestTime") or seconds > int(mode.bestTime):
		mode.bestTime = seconds
		changed = true
	if score > mode.hiscore:
		mode.hiscore = score
		changed = true
	if changed:
		save_Data()

func reset_run(run_seed: int = -1) -> void:
	if run_seed < 0:
		var seed_source := RandomNumberGenerator.new()
		seed_source.randomize()
		run_seed = seed_source.randi()
	run_random = RunRandom.new(run_seed)
	wave = 0
	survival_time = 0.0
	if Debug:
		print("Run seed: %d" % run_seed)
	score = 0
	eliminations = 0
	Events.eliminations_changed.emit(eliminations)
	combo = 0
	combo_time_left = 0.0
	Events.combo_changed.emit(combo, 1.0, combo_time_left)

func format_survival_time(seconds: float) -> String:
	var total := maxi(floori(seconds), 0)
	return "%02d:%02d" % [floori(float(total) / 60.0), total % 60]

func register_kill(points: int, count_elimination := true) -> int:
	combo = mini(combo + 1, 99)
	combo_time_left = 2.0
	var multiplier := combo_multiplier(combo)
	var awarded_points := roundi(float(points) * multiplier)
	score += awarded_points
	Events.score_changed.emit(score)
	Events.combo_changed.emit(combo, multiplier, combo_time_left)
	if count_elimination:
		eliminations += 1
		Events.eliminations_changed.emit(eliminations)
	return awarded_points

func add_score(points: int) -> void:
	score += points
	Events.score_changed.emit(score)

func combo_multiplier(combo_count: int) -> float:
	if combo_count >= 12:
		return 2.0
	if combo_count >= 8:
		return 1.75
	if combo_count >= 5:
		return 1.5
	if combo_count >= 2:
		return 1.25
	return 1.0
