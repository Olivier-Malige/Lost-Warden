extends SceneTree

var _failures := 0
var _sfx: Node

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
	_check(_sfx.process_mode == Node.PROCESS_MODE_ALWAYS, "effects must keep playing through pause and fades")
	for voice: AudioStreamPlayer2D in _sfx.get_children():
		_check(voice.bus == &"Sounds", "%s must play on the Sounds bus" % voice.name)

	_check(not _sfx.play(null, &"impact", Vector2.ZERO), "a missing stream must be ignored")
	_check(not _sfx.play(_tone(1.0), &"unknown", Vector2.ZERO), "an unknown family must be ignored")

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

	print("sfx: ", "PASS" if _failures == 0 else "FAIL")
	quit(0 if _failures == 0 else 1)
