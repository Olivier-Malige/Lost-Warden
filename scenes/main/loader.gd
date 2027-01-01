extends Control

const DURATION := 13.8
# The engine credit, the eyes, then the sorcerer appear in silence: the music starts when he begins to play.
const SILENCE := 6.0
# The web page already shows the engine credit while it downloads the game, so the web loader starts after it.
const ENGINE_CREDIT := 2.2
# The panel fades out over the last moments, so the title screen follows the studio logo directly.
const FADE_OUT := 0.4
const BOOT_MESSAGES := [
	"INITIALIZING FLIGHT SYSTEMS...",
	"CALIBRATING NAVIGATION GRID...",
	"CHARGING REACTOR CORE...",
	"LINKING WEAPON CONTROL...",
	"SCANNING THE DREAD ARK...",
	"LAUNCH CLEARANCE GRANTED",
]

var _start := 0.0
var _elapsed := 0.0
var _finished := false
var _music_started := false

@onready var _music: AudioStreamPlayer = $music
@onready var _intro: StudioIntro = $Center/Panel/Margin/Content/Reveal/StudioIntro


func _ready() -> void:
	if OS.has_feature("web"):
		_start = ENGINE_CREDIT
		_elapsed = _start
		$Timer.start(DURATION - _start)
	$background/b3.modulate.a = 0.0
	$background/b2.modulate.a = 0.0
	$background/PlanetsLayer.modulate.a = 0.0
	$background/b1.modulate.a = 0.0


func _process(delta: float) -> void:
	# The boot splash picture holds until the first run is warmed up, so the freeze eats no part of the intro.
	if get_parent().has_node("RunWarmUp"):
		delta = 0.0
		$Timer.start(DURATION - _start)
	_elapsed = minf(_elapsed + delta, DURATION)
	if _elapsed >= SILENCE and not _music_started:
		_music_started = true
		_music.play(_elapsed - SILENCE)
	_follow_music()
	_intro.seek(_elapsed - SILENCE)
	var ratio := (_elapsed - _start) / (DURATION - _start)
	$background/b3.modulate.a = smoothstep(0.05, 0.35, ratio)
	$background/b2.modulate.a = smoothstep(0.3, 0.65, ratio)
	$background/PlanetsLayer.modulate.a = smoothstep(0.3, 0.65, ratio)
	$background/b1.modulate.a = smoothstep(0.6, 0.95, ratio)
	$Center.modulate.a = 1.0 - smoothstep(DURATION - FADE_OUT, DURATION - 0.05, _elapsed)
	$Dim.modulate.a = $Center.modulate.a
	$Center/Panel/Margin/Content/Progress.value = ease(ratio, 1.35) * 100.0
	var message_index := mini(int(ratio * BOOT_MESSAGES.size()), BOOT_MESSAGES.size() - 1)
	$Center/Panel/Margin/Content/BootStatus.text = BOOT_MESSAGES[message_index]
	$Center/Panel/Margin/Content/CyanLine.modulate.a = 0.65 + sin(_elapsed * 8.0) * 0.35
	$Center/Panel/Margin/Content/MagentaLine.modulate.a = 0.65 + sin(_elapsed * 8.0 + PI) * 0.35
	# The first frame is also the boot splash, where Start does nothing yet.
	$Center/Panel/Margin/Content/SkipHint.modulate.a = (0.45 + sin(_elapsed * 5.0) * 0.35) * smoothstep(0.1, 0.5, _elapsed - _start)


# Any key, gamepad button, click or tap skips; the mouse wheel also reports buttons, but scrolling is no press.
# The press stops here so it cannot also reach a button of the title screen.
func _input(event: InputEvent) -> void:
	var is_button: bool = event is InputEventKey or event is InputEventJoypadButton \
			or (event is InputEventMouseButton and event.button_index < MOUSE_BUTTON_WHEEL_UP)
	if is_button and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_finish()


# The sorcerer must strike the keys with the notes, so a slow first frame cannot leave the picture behind.
# A large gap means that the music has not started (web browsers mute it until a first click): keep our own time.
func _follow_music() -> void:
	if not _music.playing:
		return
	var heard := _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var gap := absf(heard - (_elapsed - SILENCE))
	if heard > 0.0 and gap > 0.04 and gap < 0.5:
		_elapsed = heard + SILENCE


func _finish() -> void:
	if _finished:
		return
	_finished = true
	get_parent().go_Start_Screen()
	queue_free()
