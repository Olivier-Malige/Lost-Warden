extends Node2D

const SMALL := preload("res://data/effects/explosion_m.tres")
const LARGE := preload("res://data/effects/explosion_l.tres")
const SMALL_SOUND := preload("res://assets/audio/sfx/enemies/drone_explode.wav")
const FINAL_SOUND := preload("res://assets/audio/sfx/enemies/mother_ship_explode.wav")
# Time, hull offset and explosion scale of each secondary blast, walking inward before the core goes.
const BURSTS := [
	[0.0, Vector2(-40, 20), 0.7],
	[0.12, Vector2(40, 18), 0.75],
	[0.24, Vector2(-50, -4), 0.8],
	[0.36, Vector2(48, -8), 0.8],
	[0.48, Vector2(-18, -26), 0.85],
	[0.60, Vector2(18, -28), 0.85],
	[0.72, Vector2(0, 10), 1.0],
	[0.84, Vector2(0, -14), 1.1],
]
const FINAL_TIME := 0.96
const FINAL_SCALE := 2.25
const RING_TIME := 0.8
const RING_SPEED := 300.0
const DURATION := 1.9
const BURST_COLORS := [Color("fff8e8"), Color("ffe6a0"), Color("ff9d32"), Color("f05a9d")]

var hull_texture: Texture2D
var hull_frame := 0
var _elapsed := 0.0
var _next_burst := 0
var _final_fired := false
var _small_sound := AudioStreamPlayer2D.new()
var _final_sound := AudioStreamPlayer2D.new()

func _ready() -> void:
	add_to_group("boss_death_effect")
	z_index = 10
	_small_sound.stream = SMALL_SOUND
	_small_sound.volume_db = -2.0
	add_child(_small_sound)
	_final_sound.stream = FINAL_SOUND
	_final_sound.volume_db = 6.0
	add_child(_final_sound)

func _process(delta: float) -> void:
	_elapsed += delta
	while _next_burst < BURSTS.size() and _elapsed >= BURSTS[_next_burst][0]:
		var at := to_global(BURSTS[_next_burst][1])
		_small_sound.position = BURSTS[_next_burst][1]
		_small_sound.play()
		Events.screen_shake_requested.emit(10.0, 0.22)
		var blast := SpriteExplosion.spawn(get_parent(), at, SMALL, BURSTS[_next_burst][2])
		# Secondary blasts burn on top of the fading wreck, not under it like ordinary deaths.
		if blast:
			blast.z_index = z_index + 1
		PixelBurst.spawn(get_parent(), at, PackedColorArray(BURST_COLORS), 12, 90.0, 0.45)
		PixelLight.flash(get_parent(), at, BURST_COLORS[2], 40.0, 1.8, 0.3)
		_next_burst += 1
	if not _final_fired and _elapsed >= FINAL_TIME:
		_final_fired = true
		_final_sound.play()
		Events.screen_shake_requested.emit(72.0, 1.2)
		Events.screen_flash_requested.emit(Color(1.0, 0.72, 0.35, 0.18), 0.24)
		SpriteExplosion.spawn(get_parent(), global_position, LARGE, FINAL_SCALE)
		PixelBurst.spawn(get_parent(), global_position, PackedColorArray(BURST_COLORS), 24, 160.0, 0.6)
		FlashDisc.spawn(get_parent(), global_position, Color("ffe6a0", 0.6), 56.0, 0.32)
		PixelLight.flash(get_parent(), global_position, BURST_COLORS[1], 120.0, 2.4, 0.6)
	queue_redraw()
	if _elapsed >= DURATION:
		queue_free()

func _draw() -> void:
	if hull_texture and _elapsed < FINAL_TIME:
		var source := Rect2((hull_frame % 12) * 128, floori(hull_frame / 12.0) * 96, 128, 96)
		var alpha := 1.0 - clampf((_elapsed - 0.6) / 0.36, 0.0, 1.0)
		# Keeps the ambience shade of the live hull, so the wreck does not brighten when it takes over.
		var shade := Color.WHITE - PixelLight.AMBIENT_SHADE
		draw_texture_rect_region(hull_texture, Rect2(-64, -48, 128, 96), source, Color(shade, alpha))
	var final_age := _elapsed - FINAL_TIME
	if final_age >= 0.0 and final_age < RING_TIME:
		var fade := 1.0 - final_age / RING_TIME
		var radius := 24.0 + final_age * RING_SPEED
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(1.0, 0.62, 0.3, fade * 0.7), 3.0)
		draw_arc(Vector2.ZERO, radius * 0.82, 0.0, TAU, 96, Color(1.0, 0.9, 0.63, fade * 0.35), 1.0)
