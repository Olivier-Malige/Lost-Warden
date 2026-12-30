extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	var music := AudioStreamPlayer.new()
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 8000
	var samples := PackedByteArray()
	samples.resize(32000)
	stream.data = samples
	music.stream = stream
	music.bus = &"Music"
	root.add_child(music)
	music.play(0.5)
	await create_timer(0.05).timeout
	var before := music.get_playback_position()
	var original_process_mode := music.process_mode
	var audio := UpgradeSelectionAudio.new()
	root.add_child(audio)
	var sfx := root.get_node("Sfx")
	audio.begin(music)
	check(sfx._voices[&"level_up"][0].playing, "opening the choices must play the level-up sound")
	check(music.process_mode == Node.PROCESS_MODE_ALWAYS and not music.stream_paused and audio.session_count == 1, "power-up choices must keep gameplay music active")
	paused = true
	await create_timer(0.12).timeout
	check(music.get_playback_position() > before, "gameplay music must continue during choices")
	sfx._voices[&"level_up"][0].stop()
	audio.begin(music)
	check(not sfx._voices[&"level_up"][0].playing, "queued levels must not repeat the level-up sound")
	check(audio.session_count == 1, "a second player or queued level must not restart the musical session")
	check(audio._voices.Sting.bus == &"Music" and audio._voices.Navigate.bus == &"Sounds", "musical and UI streams must use independent buses")
	var globals := root.get_node("global")
	globals.saveData.config.music = false
	globals.saveData.config.sound = true
	globals.apply_audio_config()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Sounds")), "independent mute settings must remain honored")
	audio.finish()
	check(music.process_mode == Node.PROCESS_MODE_ALWAYS and not music.stream_paused and music.playing, "music must stay active through the selection closing animation")
	paused = false
	await create_timer(0.02, true, true, true).timeout
	check(music.process_mode == original_process_mode and not music.stream_paused and music.playing and music.get_playback_position() > before, "closing choices must restore the music player mode without rewinding")
	globals.saveData.config.music = true
	globals.apply_audio_config()
	audio.begin(music)
	audio.finish(false)
	check(music.process_mode == original_process_mode and not music.stream_paused and music.playing, "navigation cancellation must restore the gameplay music mode")
	var loop = load("res://assets/audio/music/loader.ogg")
	var original_loop: bool = loop.loop
	audio.loop_stream = loop
	audio.begin(music)
	check(audio._voices.Loop.stream != loop and audio._voices.Loop.stream.loop and loop.loop == original_loop, "selection must loop a local stream without mutating a shared supplied master")
	audio.finish(false)
	paused = false
	music.stream_paused = false
	music.stop()
	audio.begin(music)
	audio.confirm()
	audio.finish()
	audio.queue_free()
	await process_frame
	await process_frame
	check(sfx._voices[&"upgrade_taken"].any(func(voice: Node) -> bool: return voice.playing), "the choice sound must ring on after its screen is gone")
	music.queue_free()
	var stopped_at := Time.get_ticks_msec()
	while Time.get_ticks_msec() - stopped_at < 80:
		await process_frame
	print("Selection presentation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
