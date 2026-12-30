extends SceneTree

var _failures := 0
var _sfx: Node
var _global: Node

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _tone(seconds: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(int(8000 * seconds))
	stream.data = data
	return stream

func _playing(family: StringName) -> int:
	var count := 0
	for voice: AudioStreamPlayer2D in _sfx._voices[family]:
		count += int(voice.playing)
	return count

func _run() -> void:
	_sfx = root.get_node("Sfx")
	_global = root.get_node("global")
	_check(_sfx.process_mode == Node.PROCESS_MODE_ALWAYS, "effects must keep playing through pause and fades")
	for voice: AudioStreamPlayer2D in _sfx.get_children():
		_check(voice.bus == &"Sounds", "%s must play on the Sounds bus" % voice.name)

	_check(not _sfx.play(null, &"impact", Vector2.ZERO), "a missing stream must be ignored")
	_check(not _sfx.play(_tone(1.0), &"unknown", Vector2.ZERO), "an unknown family must be ignored")

	var enemies := "res://assets/audio/sfx/enemies/"
	for pair in [["tie_explode", "ship_explosion_small"], ["interceptor_explode", "ship_explosion_medium"], ["mother_ship_explode", "ship_explosion_large"], ["asteroid_hit", "rock_hit"], ["enemy_hit_2", "hull_hit_01"]]:
		var old: AudioStream = load(enemies + pair[0] + ".wav")
		_check(_sfx.resolve(old).resource_path == enemies + pair[1] + ".wav", "%s must play its new sound" % pair[0])
		_sfx.use_old_sounds = true
		_check(_sfx.resolve(old) == old, "the O key must give back %s" % pair[0])
		_sfx.use_old_sounds = false

	var hit := _tone(1.0)
	_check(_sfx.play(hit, &"impact", Vector2.ZERO), "the first impact must play")
	_check(not _sfx.play(hit, &"impact", Vector2.ZERO), "the same impact replayed at once must be dropped")

	var limit: int = _sfx.FAMILIES[&"explosion"].voices
	for index in limit + 2:
		_sfx.play(_tone(1.0), &"explosion", Vector2.ZERO)
	_check(_playing(&"explosion") == limit, "explosions must stop at %d voices" % limit)

	var shot := _tone(1.0)
	var shot_limit: int = _sfx.FAMILIES[&"player_shot"].voices
	for index in shot_limit:
		_check(_sfx.play(shot, &"player_shot", Vector2.ZERO), "player shots must not be held back by the repeat cooldown")
	_check(_sfx.play(shot, &"player_shot", Vector2.ZERO), "a player shot past the limit must steal the oldest voice")
	_check(_playing(&"player_shot") == shot_limit, "stealing must not add voices")

	var source := AudioStreamPlayer2D.new()
	source.stream = _tone(1.0)
	source.volume_db = -6.0
	root.add_child(source)
	source.global_position = Vector2(40.0, 12.0)
	_check(_sfx.play_from(source, &"enemy_shot"), "a scene player must lend its stream to the pool")
	var voice: AudioStreamPlayer2D = _sfx._voices[&"enemy_shot"][0]
	_check(voice.stream == source.stream and is_equal_approx(voice.volume_db, -6.0) and voice.global_position == source.global_position, "the pool must reuse the scene player's stream, volume and position")
	_check(not source.playing, "the scene player itself must stay silent")
	source.free()

	_check_volume_cycle()
	print("sfx: ", "PASS" if _failures == 0 else "FAIL")
	quit(0 if _failures == 0 else 1)

func _check_volume_cycle() -> void:
	var config: Dictionary = _global.saveData.config
	var saved := config.duplicate()
	var bus := AudioServer.get_bus_index(&"Music")
	_global.set_volume("music", 100)
	var full_db := AudioServer.get_bus_volume_db(bus)
	_global.set_volume("music", 40)
	_check(AudioServer.get_bus_volume_db(bus) < full_db and not AudioServer.is_bus_mute(bus), "40% must lower the music bus without muting it")
	_global.toggle_mute("music")
	_check(_global.volume_percent("music") == 0 and not config.music and AudioServer.is_bus_mute(bus), "muting must silence music and keep the legacy flag in sync")
	_global.toggle_mute("music")
	_check(_global.volume_percent("music") == 40, "unmuting must restore the last level")
	_global.set_volume("music", 0)
	_check(AudioServer.is_bus_mute(bus) and not config.music, "a slider at 0 must mute")
	_global.toggle_mute("music")
	_check(_global.volume_percent("music") == 100 and is_equal_approx(AudioServer.get_bus_volume_db(bus), full_db), "unmuting from 0 must restore full volume")
	config.music = false
	_check(_global.volume_percent("music") == 0, "a legacy save with music off must read as OFF")
	config.music = true

	var menu: Control = load("res://scenes/menu/menu.tscn").instantiate()
	root.add_child(menu)
	menu.set_mode(menu.MENU_OPTIONS)
	var button: Button = menu.get_node(menu.BUTTON_GROUP + "/music")
	var slider: HSlider = button.get_node("Slider")
	_check(slider.value == 100 and button.text == "MUSIC", "the music slider must show the saved level")
	slider.value = 60
	_check(_global.volume_percent("music") == 60, "moving the slider must set the music volume")
	slider.value = 0
	_check(button.text == "MUSIC : OFF", "a muted option must say so")
	menu.free()
	config.merge(saved, true)
	_global.apply_audio_config()
