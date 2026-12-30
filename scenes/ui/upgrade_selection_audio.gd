class_name UpgradeSelectionAudio
extends Node

@export var sting_stream: AudioStream
@export var loop_stream: AudioStream
@export var return_stream: AudioStream
@export var navigate_stream: AudioStream = preload("res://assets/audio/sfx/ui/menu_move.wav")
@export var confirm_stream: AudioStream = preload("res://assets/audio/sfx/ui/upgrade_taken.wav")
@export var level_up_stream: AudioStream = preload("res://assets/audio/sfx/ui/level_up.wav")

var session_count := 0
var _gameplay: AudioStreamPlayer
var _previous_process_mode: Node.ProcessMode
var _restore_process_mode_after_unpause := false
var _session := false
var _voices: Dictionary[StringName, AudioStreamPlayer] = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in [&"Sting", &"Loop", &"Return", &"Navigate"]:
		var voice := AudioStreamPlayer.new()
		voice.name = id
		voice.bus = &"Sounds" if id == &"Navigate" else &"Music"
		voice.volume_db = 0.0 if id == &"Navigate" else -8.0
		add_child(voice)
		_voices[id] = voice
	_voices.Sting.finished.connect(_start_loop)

func _process(_delta: float) -> void:
	if _restore_process_mode_after_unpause and not get_tree().paused:
		_restore_gameplay_process_mode()

func begin(gameplay: AudioStreamPlayer) -> void:
	if _session:
		return
	_session = true
	session_count += 1
	_gameplay = gameplay
	if is_instance_valid(_gameplay):
		_previous_process_mode = _gameplay.process_mode
		_gameplay.process_mode = Node.PROCESS_MODE_ALWAYS
	_play_reward(level_up_stream, &"level_up")
	if sting_stream:
		_play(&"Sting", sting_stream)
	else:
		_start_loop()

func _start_loop() -> void:
	if _session and loop_stream:
		var playback := loop_stream.duplicate() as AudioStream
		if playback is AudioStreamOggVorbis or playback is AudioStreamMP3:
			playback.loop = true
		_play(&"Loop", playback)

func navigate() -> void:
	_play(&"Navigate", get_node("/root/Sfx").resolve(navigate_stream))

func confirm() -> void:
	_play_reward(confirm_stream, &"upgrade_taken")

# The screen is freed right after the last choice, so Sfx holds these voices and lets them ring out.
func _play_reward(stream: AudioStream, family: StringName) -> void:
	var center := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect().get_center()
	get_node("/root/Sfx").play(stream, family, center)

func finish(resume_gameplay := true) -> void:
	_session = false
	for voice in _voices.values():
		voice.stop()
		voice.stream = null
	if is_instance_valid(_gameplay):
		if get_tree().paused:
			_restore_process_mode_after_unpause = true
		else:
			_restore_gameplay_process_mode()
	if resume_gameplay:
		_play(&"Return", return_stream)

func _restore_gameplay_process_mode() -> void:
	_restore_process_mode_after_unpause = false
	if is_instance_valid(_gameplay):
		_gameplay.process_mode = _previous_process_mode
	_gameplay = null

func _play(id: StringName, stream: AudioStream) -> void:
	if stream != null and _voices.has(id):
		_voices[id].stream = stream
		_voices[id].play()

func _exit_tree() -> void:
	finish(false)
	_restore_gameplay_process_mode()
