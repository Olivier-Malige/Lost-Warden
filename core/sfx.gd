extends Node

## Plays frequent one-shot sound effects through small per-family voice pools.
## Dense scenes would otherwise stack dozens of identical sounds into noise, and web
## builds skip bus effects, so voice limits are the only mix control that works everywhere.

const BUS := &"Sounds"
## voices: simultaneous sounds kept for the family.
## pitch: random spread applied to each play. Kept at 1% at most: more makes a sound feel inconsistent.
## cooldown_ms: the same stream replayed this soon is dropped, as it only adds volume.
## steal: when every voice is busy, restart the oldest instead of dropping the new sound.
## The player's own shots steal so the firing rhythm never has holes.
const FAMILIES := {
	&"player_shot": {voices = 3, pitch = 0.01, cooldown_ms = 0, steal = true},
	&"ship_arrival": {voices = 2, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"player_hit": {voices = 2, pitch = 0.01, cooldown_ms = 0, steal = true},
	&"player_death": {voices = 2, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"beam": {voices = 4, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"missile": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"missile_impact": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"drone_shot": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"satellite": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"ricochet": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"impact_explosion": {voices = 2, pitch = 0.01, cooldown_ms = 60, steal = false},
	&"energy_chain": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"guard_blades": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"retaliation": {voices = 2, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"shield": {voices = 2, pitch = 0.0, cooldown_ms = 40, steal = true},
	&"impact": {voices = 4, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"critical": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"explosion": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"asteroid_break": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"repair_cache": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"repair_arrival": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"repair_pickup": {voices = 2, pitch = 0.0, cooldown_ms = 40, steal = true},
	&"shot_charge": {voices = 2, pitch = 0.0, cooldown_ms = 60, steal = false},
	&"dive_rush": {voices = 2, pitch = 0.0, cooldown_ms = 60, steal = false},
	&"level_up": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"menu": {voices = 2, pitch = 0.0, cooldown_ms = 60, steal = true},
	&"upgrade_taken": {voices = 2, pitch = 0.0, cooldown_ms = 40, steal = true},
	&"boss_shot": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"boss_spiral_shot": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = true},
	&"mother_ship_arrival": {voices = 1, pitch = 0.0, cooldown_ms = 300, steal = true},
	&"boss_phase": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"boss_launch": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"boss_hit": {voices = 2, pitch = 0.01, cooldown_ms = 60, steal = false},
	&"boss_blast": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"boss_beam": {voices = 1, pitch = 0.0, cooldown_ms = 0, steal = true},
	&"enemy_shot": {voices = 3, pitch = 0.01, cooldown_ms = 40, steal = false},
	&"enemy_shot_heavy": {voices = 2, pitch = 0.01, cooldown_ms = 40, steal = true},
}

## The same charge at several lengths, so any wind-up needs only a small pitch change to end on its shot.
const SHOT_CHARGES: Array[AudioStream] = [
	preload("res://assets/audio/sfx/enemies/shot_charge_0350.wav"),
	preload("res://assets/audio/sfx/enemies/shot_charge_0600.wav"),
	preload("res://assets/audio/sfx/enemies/shot_charge_0850.wav"),
	preload("res://assets/audio/sfx/enemies/shot_charge_1200.wav"),
]

## Takes of the same sound, picked at random on each play so repeated hits do not sound mechanical.
const VARIATIONS := {
	"res://assets/audio/sfx/enemies/hull_hit_01.wav": [
		preload("res://assets/audio/sfx/enemies/hull_hit_01.wav"),
		preload("res://assets/audio/sfx/enemies/hull_hit_02.wav"),
		preload("res://assets/audio/sfx/enemies/hull_hit_03.wav"),
	],
}

## Set around a hit whose weapon has its own contact sound, so the target's hit does not cover it.
var mute_target_hits := false
var _voices: Dictionary[StringName, Array] = {}
var _last_played: Dictionary[AudioStream, int] = {}
var _rng := RandomNumberGenerator.new()
var _last_ticket := 0

func _ready() -> void:
	# Sounds must finish during pause and screen fades instead of freezing mid-play.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for family: StringName in FAMILIES:
		var pool: Array[AudioStreamPlayer2D] = []
		for index in int(FAMILIES[family].voices):
			var voice := AudioStreamPlayer2D.new()
			voice.name = "%s_%d" % [family, index]
			voice.bus = BUS
			add_child(voice)
			pool.append(voice)
		_voices[family] = pool

## Plays the stream, volume and position held by a scene's AudioStreamPlayer2D, which stays
## the place where each enemy or weapon declares its sound.
func play_from(source: AudioStreamPlayer2D, family: StringName) -> bool:
	if source == null:
		return false
	return play(source.stream, family, source.global_position, source.volume_db)

func play(stream: AudioStream, family: StringName, at: Vector2, volume_db := 0.0) -> bool:
	return _start(stream, family, at, volume_db) != null

## Plays an interface sound from the middle of the screen. It survives the menu that asked for it.
func play_ui(stream: AudioStream, family: StringName) -> bool:
	var view := get_viewport()
	return play(stream, family, view.get_canvas_transform().affine_inverse() * view.get_visible_rect().get_center())

## Plays the charge that ends with a wind-up of this duration. Same ticket as play_held().
func play_charge(duration: float, at: Vector2) -> int:
	if duration <= 0.0:
		return 0
	var best := SHOT_CHARGES[0]
	for stream in SHOT_CHARGES:
		if absf(log(stream.get_length() / duration)) < absf(log(best.get_length() / duration)):
			best = stream
	return play_held(best, &"shot_charge", at, best.get_length() / duration)

## Plays a sound that must end early if its enemy dies. Returns a ticket for stop_held(),
## or 0 when nothing played: enemies still off screen stay silent.
func play_held(stream: AudioStream, family: StringName, at: Vector2, pitch := 1.0) -> int:
	var view := get_viewport()
	if not view.get_visible_rect().has_point(view.get_canvas_transform() * at):
		return 0
	var voice := _start(stream, family, at, 0.0, pitch)
	if voice == null:
		return 0
	_last_ticket += 1
	voice.set_meta(&"ticket", _last_ticket)
	return _last_ticket

## The ticket keeps an enemy from cutting a voice that another one has taken over since.
func stop_held(ticket: int) -> void:
	if ticket <= 0:
		return
	for pool: Array in _voices.values():
		for voice: AudioStreamPlayer2D in pool:
			if voice.get_meta(&"ticket", 0) == ticket:
				voice.stop()

func _start(stream: AudioStream, family: StringName, at: Vector2, volume_db: float, pitch := 1.0) -> AudioStreamPlayer2D:
	if stream == null or not _voices.has(family):
		return null
	if mute_target_hits and family in [&"impact", &"boss_hit"]:
		return null
	var settings: Dictionary = FAMILIES[family]
	var now := Time.get_ticks_msec()
	var cooldown: int = settings.cooldown_ms
	if cooldown > 0 and now - _last_played.get(stream, -cooldown) < cooldown:
		return null
	var voice := _free_voice(family, settings.steal)
	if voice == null:
		return null
	_last_played[stream] = now
	var spread: float = settings.pitch
	var takes: Array = VARIATIONS.get(stream.resource_path, [stream])
	voice.stream = takes[_rng.randi() % takes.size()]
	voice.volume_db = volume_db
	voice.pitch_scale = pitch + _rng.randf_range(-spread, spread)
	voice.global_position = at
	voice.play()
	return voice

func _free_voice(family: StringName, steal: bool) -> AudioStreamPlayer2D:
	var oldest: AudioStreamPlayer2D = null
	for voice: AudioStreamPlayer2D in _voices[family]:
		if not voice.playing:
			return voice
		if oldest == null or voice.get_playback_position() > oldest.get_playback_position():
			oldest = voice
	return oldest if steal else null
