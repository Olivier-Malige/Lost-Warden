class_name StudioIntro
extends Control
## Animated Analog Sorcery logo shown inside the loader panel: the sorcerer plays the loader music, one key per note.
## The picture depends only on the time given to `seek`, so it can follow the music and be tested frame by frame.

## The chords stop here; the scene holds until the loader hands over to the title screen.
const MUSIC_END := 6.9

const FIRST_STEP := 0.112
const STEP := 0.1194
## loader.ogg note by note (A3 C D E G, h = A4). "*" is a chord played by the other hand, "." a rest.
const SCORE := "DEG*.GEDCDE*.EDCACD*.GEDCDG*.GhEDEG*.GEDCDE*.EDCACD*.GED"
const MELODY_FRAMES := {"A": 2, "C": 3, "D": 4, "E": 5, "G": 6, "h": 7}
const KEY_X := {"A": 53, "C": 48, "D": 43, "E": 38, "G": 32, "h": 29}
const CHORD_KEYS := [90, 80, 70]
const CHORD_HOLD := 0.3

# The framing never moves: each chord of the music brings the scene one step closer to the full logo.
# Time 0 is the first moment of the music, when the sorcerer starts to play. He appears before it, in silence (negative
# times). Until the eyes open the screen is off, exactly as on the boot splash.
const EYES_OPEN := -3.2
# The engine credit has the dark screen to itself before the eyes open: start of its fade in, start of its fade out.
const CREDIT_IN := -5.9
const CREDIT_OUT := -4.1
const CREDIT_FADE := 0.4
# The screen goes dark again on the last note, before the panel makes way for the title screen.
const SCREEN_OFF := 7.05
const SCREEN_OFF_TIME := 0.3
const DAWN := -1.0
const NEON := 2.38
const GRID := 3.335
const SHINE := 5.245

# Alone in the dark, the eyes wake up, look to each side and blink. Each entry: start time, frame (-1 closed), shift.
const EYES_ALONE := [
	[-3.2, 0, 0], [-3.05, 1, 0], [-2.6, 1, -1], [-2.2, -1, -1], [-2.12, 1, 0], [-1.95, 2, 0],
	[-1.75, 2, 1], [-1.35, -1, 0], [-1.27, 2, 0],
]

const DARK := Color(0.16, 0.14, 0.22)

@onready var _sky: ShaderMaterial = $Screen/Stage/Sky.material
@onready var _floor: ShaderMaterial = $Screen/Stage/Floor.material
@onready var _sun: Sprite2D = $Screen/Stage/Sun
@onready var _skyline: Sprite2D = $Screen/Stage/Skyline
@onready var _body: Node2D = $Screen/Stage/Mage/Body
@onready var _eyes: Sprite2D = $Screen/Stage/Mage/Body/Eyes
@onready var _hat: Sprite2D = $Screen/Stage/Mage/Body/Hat
@onready var _pendant: Sprite2D = $Screen/Stage/Mage/Body/Pendant
@onready var _keyboard: Node2D = $Screen/Stage/Mage/Keyboard
@onready var _wave: Sprite2D = $Screen/Stage/Mage/Keyboard/Wave
@onready var _melody: Sprite2D = $Screen/Stage/Mage/Keyboard/Melody
@onready var _chord: Sprite2D = $Screen/Stage/Mage/Keyboard/Chord
@onready var _sparks: Node2D = $Screen/Stage/Mage/Sparks
@onready var _wordmark: Node2D = $Screen/Stage/Wordmark
@onready var _shine: ShaderMaterial = $Screen/Stage/Wordmark/Shine.material
@onready var _lit_nodes: Array[CanvasItem] = [
	$Screen/Stage/Mage/Hem, $Screen/Stage/Mage/Body/Robe, _hat, _pendant, $Screen/Stage/Mage/Arms, $Screen/Stage/Mage/Glow, _keyboard,
]

var _time := 0.0


func _ready() -> void:
	_sparks.draw.connect(_draw_sparks)
	seek(0.0)


func seek(time: float) -> void:
	_time = time
	$Screen/Cover.color.a = smoothstep(SCREEN_OFF, SCREEN_OFF + SCREEN_OFF_TIME, time)
	$Screen/Stage.visible = time < SCREEN_OFF + SCREEN_OFF_TIME
	$Screen/EngineCredit.modulate.a = smoothstep(CREDIT_IN, CREDIT_IN + CREDIT_FADE, time) - smoothstep(CREDIT_OUT, CREDIT_OUT + CREDIT_FADE, time)
	_light_scene(time)
	_play(time)
	_show_wordmark(time)
	$Presents.modulate.a = smoothstep(SHINE, SHINE + 0.4, time)
	_sparks.queue_redraw()


func _light_scene(time: float) -> void:
	var powered := time >= GRID
	var dawn := smoothstep(DAWN, 1.425, time)
	var pulse := _chord_pulse(time)
	_sky.set_shader_parameter("glow", dawn * (1.0 + 0.10 * pulse))
	_sky.set_shader_parameter("stars", 1.0 if time >= DAWN else 0.0)
	_sky.set_shader_parameter("time", time)
	_sun.visible = time >= DAWN
	_sun.position.y = roundf(lerpf(-32.0, -88.0, dawn))
	_skyline.visible = time >= DAWN
	_skyline.modulate = Color.WHITE if powered else DARK
	$Screen/Stage/Floor.visible = time >= DAWN
	$Screen/Stage/Mage/Shadow.visible = time >= DAWN
	_floor.set_shader_parameter("time", maxf(time - GRID, 0.0))
	_floor.set_shader_parameter("reveal", (time - GRID) * 1500.0 if powered else 0.0)
	_floor.set_shader_parameter("rings", Vector2(_ring_radius(time, 0), _ring_radius(time, 1)))
	var body_light := Color(0, 0, 0, 0)
	if time >= DAWN:
		body_light = DARK.lerp(Color.WHITE, smoothstep(DAWN + 0.1, 0.0, time))
	for node in _lit_nodes:
		node.modulate = body_light
	_eyes.visible = time >= EYES_OPEN
	_eyes.position.x = 48
	if time < DAWN:
		for look in EYES_ALONE:
			if time >= look[0]:
				_eyes.visible = look[1] >= 0
				_eyes.frame = maxi(look[1], 0)
				_eyes.position.x = 48 + look[2]
	else:
		_eyes.frame = 3 if pulse > 0.45 else 2


func _play(time: float) -> void:
	var playing := time >= 0.0 and time < MUSIC_END
	var step := _step_at(time)
	var note := SCORE[step] if playing and step >= 0 and step < SCORE.length() else "."
	var into := time - FIRST_STEP - step * STEP
	_melody.frame = 0
	if MELODY_FRAMES.has(note) and into < STEP * 0.75:
		_melody.frame = MELODY_FRAMES[note]
	elif note == "*":
		_melody.frame = 1
	_chord.frame = 0
	_chord.position.y = 68
	var chord := _last_chord(time)
	var since := time - _chord_time(chord)
	if since < 0.0:
		since = INF
	if playing and since < CHORD_HOLD:
		_chord.frame = 2 + chord % 3
	elif playing and since > 7.0 * STEP and chord < 6:
		_chord.frame = 1
		_chord.position.y = 66
	# The whole body nods on the beat, two pixels on a chord and one in between; the hat tip follows late.
	var nod := 0
	if playing:
		if since < 0.12:
			nod = 2
		elif since < 0.2 or (since > 4.0 * STEP and since < 4.0 * STEP + 0.12):
			nod = 1
	_body.position.y = nod
	_hat.frame = 1 if nod > 0 else 2 if playing and since < 0.32 else 0
	_keyboard.position.y = roundf(sin(time * TAU / (8.0 * STEP) + PI)) if playing else 0.0
	_pendant.frame = int(time * 14.0) % 8 if playing else 0
	var loudness := 2 if since < 0.25 else 1
	_wave.frame = loudness * 9 + int(time * 30.0) % 9 if playing else 9


## The sign blinks once when it is switched on, like a neon tube.
func _show_wordmark(time: float) -> void:
	var lit := time - NEON
	_wordmark.visible = lit >= 0.0 and (lit < 0.06 or lit > 0.14)
	_shine.set_shader_parameter("sweep", clampf(inverse_lerp(SHINE, SHINE + 0.55, time), 0.0, 1.0))


## A few embers leave each key as it is struck.
func _draw_sparks() -> void:
	if _time < 0.0:
		return
	var current := _step_at(_time)
	for step in range(maxi(current - 6, 0), mini(current + 1, SCORE.length())):
		var note := SCORE[step]
		var age := _time - FIRST_STEP - step * STEP
		if MELODY_FRAMES.has(note):
			_spark(KEY_X[note], step, age, Color("72e0d1"), Color("287f88"))
		elif note == "*":
			for key in CHORD_KEYS:
				_spark(key, step + key, age, Color("f05a9d"), Color("963758"))


func _spark(key: int, id: int, age: float, bright: Color, faded: Color) -> void:
	for i in 2:
		var life := 0.42 + 0.16 * ((id + i) % 3)
		if age < 0.04 or age > life:
			continue
		var x := key + (i * 5 - 2) + roundi(sin(age * 9.0 + id + i * 2.0) * 2.0)
		var y := 78 - roundi(age * (34.0 + 9.0 * ((id * 3 + i) % 4)))
		_sparks.draw_rect(Rect2(x, y, 1, 2 if age < life * 0.4 else 1), bright if age < life * 0.6 else faded)


func _step_at(time: float) -> int:
	return floori((time - FIRST_STEP) / STEP)


## Chords fall every eight steps, the first one on step 3.
func _last_chord(time: float) -> int:
	return clampi(floori((time - _chord_time(0)) / (8.0 * STEP)), 0, 6)


func _chord_time(chord: int) -> float:
	return FIRST_STEP + (3 + chord * 8) * STEP


func _chord_pulse(time: float) -> float:
	var since := time - _chord_time(_last_chord(time))
	return exp(-since * 5.0) if since >= 0.0 else 0.0


func _ring_radius(time: float, back: int) -> float:
	var chord := _last_chord(time) - back
	var start := _chord_time(chord)
	if chord < 0 or start < GRID - 0.05:
		return -1000.0
	return 30.0 + (time - start) * 620.0
