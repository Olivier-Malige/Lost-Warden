extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _run() -> void:
	root.get_node("global").saveData.config.fullscreen = false
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	# The loader holds its first picture while this runs.
	main.get_node("RunWarmUp").free()
	var loader = main.get_node("loader")
	loader.get_node("Timer").stop()
	loader.set_process(false)
	var intro: StudioIntro = loader.get_node("Center/Panel/Margin/Content/Reveal/StudioIntro")
	_check_score()
	_check_first_frame(loader, intro)
	_check_music_start(loader, intro)
	_check_eyes_alone(intro)
	_check_playing(intro)
	_check_logo(intro)
	_check_end(loader)
	_check_skip(main, loader)
	main.queue_free()
	await process_frame
	print("Studio intro: ", "PASS" if _failures == 0 else "FAIL")
	quit(0 if _failures == 0 else 1)

func _check_skip(main: Node, loader: Control) -> void:
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	var held_key := InputEventKey.new()
	held_key.keycode = KEY_SPACE
	held_key.pressed = true
	held_key.echo = true
	for event: InputEvent in [release, wheel, held_key, InputEventMouseMotion.new()]:
		root.push_input(event)
		_check(not loader._finished, "%s must not skip the intro" % event.as_text())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	for event: InputEvent in [click, key, pad]:
		event.pressed = true
		loader._finished = false
		root.push_input(event)
		_check(loader._finished, "%s must skip the intro" % event.as_text())
	_check(main.has_node("start"), "skipping the intro must open the title screen")

func _check_score() -> void:
	for step in StudioIntro.SCORE.length():
		var is_chord := StudioIntro.SCORE[step] == "*"
		_check(is_chord == (step % 8 == 3), "chords must fall every eight steps, step %d" % step)

# The boot splash image is this very frame: any difference would show as a jump at startup.
func _check_first_frame(loader: Control, intro: StudioIntro) -> void:
	intro.seek(-loader.SILENCE)
	for path in ["Wordmark", "Sun", "Floor", "Skyline", "Mage/Shadow", "Mage/Body/Eyes"]:
		_check(not intro.get_node("Screen/Stage/" + path).visible, "the screen must start switched off, but %s shows" % path)
	_check(is_zero_approx(intro.get_node("Screen/Stage/Mage/Keyboard").modulate.a), "the sorcerer must only appear through the animation")
	var credit: Control = intro.get_node("Screen/EngineCredit")
	_check(is_zero_approx(credit.modulate.a), "the engine credit must fade in from the dark screen")
	intro.seek(-5.0)
	_check(is_equal_approx(credit.modulate.a, 1.0), "the engine credit must show before the sorcerer")
	intro.seek(StudioIntro.EYES_OPEN)
	_check(is_zero_approx(credit.modulate.a), "the engine credit must be gone when the eyes open")
	_check(ProjectSettings.get_setting("application/boot_splash/image") == "res://assets/ui/boot_splash.png", "the loader frame must replace the engine splash")

func _check_music_start(loader: Control, intro: StudioIntro) -> void:
	var music: AudioStreamPlayer = loader.get_node("music")
	var keyboard: Node2D = intro.get_node("Screen/Stage/Mage/Keyboard")
	loader._elapsed = loader.SILENCE - 0.01
	loader._process(0.0)
	_check(not music.playing and keyboard.modulate.a > 0.9, "the sorcerer must appear before the music")
	loader._process(0.01)
	_check(music.playing, "the music must start when the sorcerer begins to play")

func _check_eyes_alone(intro: StudioIntro) -> void:
	intro.seek(-1.7)
	_check(intro.get_node("Screen/Stage/Mage/Body/Eyes").visible, "the eyes must show before anything else")
	_check(not intro.get_node("Screen/Stage/Sun").visible and is_zero_approx(intro.get_node("Screen/Stage/Mage/Keyboard").modulate.a), "only the eyes may show before dawn")

func _check_playing(intro: StudioIntro) -> void:
	for step in range(StudioIntro.SCORE.length()):
		intro.seek(StudioIntro.FIRST_STEP + (step + 0.3) * StudioIntro.STEP)
		var note: String = StudioIntro.SCORE[step]
		if StudioIntro.MELODY_FRAMES.has(note):
			_check(intro.get_node("Screen/Stage/Mage/Keyboard/Melody").frame == StudioIntro.MELODY_FRAMES[note], "step %d must press %s" % [step, note])
		elif note == "*":
			_check(intro.get_node("Screen/Stage/Mage/Keyboard/Chord").frame >= 2, "step %d must strike a chord" % step)

func _check_logo(intro: StudioIntro) -> void:
	intro.seek(6.5)
	var stage: Node2D = intro.get_node("Screen/Stage")
	_check(intro.get_node("Screen/Stage/Wordmark").visible and intro.get_node("Screen/Stage/Sun").visible, "the logo must end up complete")
	_check(is_equal_approx(intro.get_node("Presents").modulate.a, 1.0), "PRESENTS must accompany the complete logo")
	_check(stage.scale == Vector2.ONE, "the logo must keep its native size")

func _check_end(loader: Control) -> void:
	_check(is_equal_approx(loader.get_node("Timer").wait_time, loader.DURATION), "the title screen must open when the loader ends")
	loader._elapsed = loader.DURATION
	loader._process(0.0)
	_check(is_zero_approx(loader.get_node("Center").modulate.a), "the panel must have faded out when the title screen opens")
