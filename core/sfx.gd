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

## Audio rework only: new sound to the one it replaces, so the O debug key can compare them
## in game; null when nothing played there before. Goes away with the old files at the end of the rework.
const OLD_SOUNDS := {
	"res://assets/audio/sfx/player/player_shot_eb4.wav": preload("res://assets/audio/sfx/player/shot.wav"),
	"res://assets/audio/sfx/player/player2_shot_cs4.wav": preload("res://assets/audio/sfx/player/shot.wav"),
	"res://assets/audio/sfx/player/beam_loop.wav": preload("res://assets/audio/sfx/beam.mp3"),
	"res://assets/audio/sfx/player/beam_stop.wav": null,
	"res://assets/audio/sfx/player/beam_overheat.wav": preload("res://assets/audio/sfx/player/beam_stop.wav"),
	"res://assets/audio/sfx/player/player2_beam_start.wav": preload("res://assets/audio/sfx/player/shot.wav"),
	"res://assets/audio/sfx/player/player2_beam_loop.wav": preload("res://assets/audio/sfx/beam.mp3"),
	"res://assets/audio/sfx/player/player2_beam_stop.wav": null,
	"res://assets/audio/sfx/player/player2_beam_overheat.wav": preload("res://assets/audio/sfx/player/player2_beam_stop.wav"),
	"res://assets/audio/sfx/player/missile_launch.wav": null,
	"res://assets/audio/sfx/player/missile_impact.wav": null,
	"res://assets/audio/sfx/player/drone_shot.wav": null,
	"res://assets/audio/sfx/player/player2_drone_shot.wav": null,
	"res://assets/audio/sfx/player/satellite_hit.wav": null,
	"res://assets/audio/sfx/player/ricochet.wav": null,
	"res://assets/audio/sfx/player/energy_chain.wav": null,
	"res://assets/audio/sfx/player/guard_blades.wav": null,
	"res://assets/audio/sfx/player/retaliation_pulse.wav": null,
	"res://assets/audio/sfx/player/shield_reflect.wav": preload("res://assets/audio/sfx/player/shield_throwback.wav"),
	"res://assets/audio/sfx/player/shield_break.wav": null,
	"res://assets/audio/sfx/player/shield_return.wav": null,
	"res://assets/audio/sfx/enemies/dive_rush.wav": null,
	"res://assets/audio/sfx/enemies/shot_charge_0350.wav": null,
	"res://assets/audio/sfx/enemies/shot_charge_0600.wav": null,
	"res://assets/audio/sfx/enemies/shot_charge_0850.wav": null,
	"res://assets/audio/sfx/enemies/shot_charge_1200.wav": null,
	"res://assets/audio/sfx/enemies/enemy_shot_light.wav": preload("res://assets/audio/sfx/enemies/tie_shoot.wav"),
	"res://assets/audio/sfx/enemies/enemy_shot_heavy.wav": preload("res://assets/audio/sfx/enemies/interceptor_shoot.wav"),
	"res://assets/audio/sfx/enemies/asteroid_break_small.wav": preload("res://assets/audio/sfx/enemies/asteroid_explode.wav"),
	"res://assets/audio/sfx/enemies/asteroid_break_large.wav": preload("res://assets/audio/sfx/enemies/big_asteroid_explode.wav"),
	"res://assets/audio/sfx/pickups/repair_cache_open.wav": preload("res://assets/audio/sfx/enemies/asteroid_explode.wav"),
	"res://assets/audio/sfx/ui/boss_warning.wav": preload("res://assets/audio/sfx/ui/menu_start.wav"),
	"res://assets/audio/sfx/ui/menu_move.wav": preload("res://assets/audio/sfx/ui/menu.wav"),
	"res://assets/audio/sfx/ui/menu_confirm.wav": preload("res://assets/audio/sfx/ui/menu_select.wav"),
	"res://assets/audio/sfx/ui/menu_launch.wav": preload("res://assets/audio/sfx/ui/menu_start.wav"),
	"res://assets/audio/sfx/pickups/repair_pickup.wav": preload("res://assets/audio/sfx/pickups/powers_health_up.wav"),
	"res://assets/audio/sfx/pickups/xp_drop.wav": preload("res://assets/audio/sfx/pickups/xp_orb_collect.wav"),
	"res://assets/audio/sfx/ui/level_up.wav": null,
	"res://assets/audio/sfx/ui/upgrade_taken.wav": preload("res://assets/audio/sfx/ui/menu_select.wav"),
	"res://assets/audio/sfx/enemies/dread_ark_shot.wav": preload("res://assets/audio/sfx/enemies/interceptor_shoot.wav"),
	"res://assets/audio/sfx/enemies/dread_ark_spiral_shot.wav": preload("res://assets/audio/sfx/enemies/interceptor_shoot.wav"),
	"res://assets/audio/sfx/enemies/dread_ark_beam.wav": null,
	"res://assets/audio/sfx/enemies/dread_ark_hit.wav": null,
	"res://assets/audio/sfx/enemies/dread_ark_phase.wav": null,
	"res://assets/audio/sfx/enemies/mother_ship_arrival.wav": null,
	"res://assets/audio/sfx/enemies/dread_ark_launch.wav": null,
	"res://assets/audio/sfx/player/impact_explosion.wav": null,
	"res://assets/audio/sfx/pickups/repair_cache_arrival.wav": null,
	"res://assets/audio/sfx/enemies/ship_explosion_small.wav": preload("res://assets/audio/sfx/enemies/drone_explode.wav"),
	"res://assets/audio/sfx/enemies/ship_explosion_medium.wav": preload("res://assets/audio/sfx/enemies/drone_explode.wav"),
	"res://assets/audio/sfx/enemies/dread_ark_final_blast.wav": preload("res://assets/audio/sfx/enemies/mother_ship_explode.wav"),
	"res://assets/audio/sfx/enemies/hull_hit_critical.wav": null,
	"res://assets/audio/sfx/enemies/hull_hit_absorbed.wav": null,
}

## Audio rework only: sounds under trial. Scenes keep the old stream until the new one is
## approved, so each enemy still compares against its own old hit.
const NEW_SOUNDS := {
	"res://assets/audio/sfx/player/hit.wav": preload("res://assets/audio/sfx/player/player_hit.wav"),
	"res://assets/audio/sfx/player/explode.wav": preload("res://assets/audio/sfx/player/player_death.wav"),
	"res://assets/audio/sfx/player/shot.wav": preload("res://assets/audio/sfx/player/beam_start.wav"),
	"res://assets/audio/sfx/enemies/enemy_hit.wav": preload("res://assets/audio/sfx/enemies/hull_hit_01.wav"),
	"res://assets/audio/sfx/enemies/enemy_hit_2.wav": preload("res://assets/audio/sfx/enemies/hull_hit_01.wav"),
	"res://assets/audio/sfx/enemies/interceptor_hit.wav": preload("res://assets/audio/sfx/enemies/hull_hit_01.wav"),
	"res://assets/audio/sfx/enemies/mother_ship_hit.wav": preload("res://assets/audio/sfx/enemies/hull_hit_01.wav"),
	"res://assets/audio/sfx/enemies/asteroid_hit.wav": preload("res://assets/audio/sfx/enemies/rock_hit.wav"),
	"res://assets/audio/sfx/enemies/drone_explode.wav": preload("res://assets/audio/sfx/enemies/ship_explosion_small.wav"),
	"res://assets/audio/sfx/enemies/tie_explode.wav": preload("res://assets/audio/sfx/enemies/ship_explosion_small.wav"),
	"res://assets/audio/sfx/enemies/interceptor_explode.wav": preload("res://assets/audio/sfx/enemies/ship_explosion_medium.wav"),
	"res://assets/audio/sfx/enemies/turret_explode.wav": preload("res://assets/audio/sfx/enemies/ship_explosion_medium.wav"),
	"res://assets/audio/sfx/enemies/mother_ship_explode.wav": preload("res://assets/audio/sfx/enemies/ship_explosion_large.wav"),
}

## Takes of the same sound, picked at random on each play so repeated hits do not sound mechanical.
const VARIATIONS := {
	"res://assets/audio/sfx/enemies/hull_hit_01.wav": [
		preload("res://assets/audio/sfx/enemies/hull_hit_01.wav"),
		preload("res://assets/audio/sfx/enemies/hull_hit_02.wav"),
		preload("res://assets/audio/sfx/enemies/hull_hit_03.wav"),
	],
}

var use_old_sounds := false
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
	if mute_target_hits and not use_old_sounds and family in [&"impact", &"boss_hit"]:
		return null
	stream = resolve(stream)
	if stream == null:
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

## Applies the O key choice. Looping sounds keep their own player, so they call this directly.
func resolve(stream: AudioStream) -> AudioStream:
	if stream == null:
		return null
	var swaps := OLD_SOUNDS if use_old_sounds else NEW_SOUNDS
	return swaps.get(stream.resource_path, stream)

func _free_voice(family: StringName, steal: bool) -> AudioStreamPlayer2D:
	var oldest: AudioStreamPlayer2D = null
	for voice: AudioStreamPlayer2D in _voices[family]:
		if not voice.playing:
			return voice
		if oldest == null or voice.get_playback_position() > oldest.get_playback_position():
			oldest = voice
	return oldest if steal else null
