extends Node2D

## Dread Ark death: a 3 s agony (seams glowing open, flicker, cannons tearing off, blasts walking
## across the hull), then a layered final blast that throws spinning hull debris. The boss is already
## defeated when this starts, so score and wave timing do not wait for it; only the reward orbs the
## killing hit earned are held back and scattered by the final blast.

const SMALL := preload("res://data/effects/explosion_m.tres")
const TINY := preload("res://data/effects/explosion_s.tres")
const LARGE := preload("res://data/effects/explosion_l.tres")
const SMALL_SOUND := preload("res://assets/audio/sfx/enemies/drone_explode.wav")
const FINAL_SOUND := preload("res://assets/audio/sfx/enemies/mother_ship_explode.wav")
const DAMAGED_HULLS := [
	preload("res://assets/sprites/bosses/dread_ark_port_destroyed_sheet.png"),
	preload("res://assets/sprites/bosses/dread_ark_starboard_destroyed_sheet.png"),
	preload("res://assets/sprites/bosses/dread_ark_both_destroyed_sheet.png"),
]
const FRAME := Vector2(128, 96)
# Time, hull offset and scale of the agony blasts. They start on the wings, walk across the hull and
# tighten on the core; entries marked true are skipped in REDUCED.
const BURSTS := [
	[0.15, Vector2(-30, 8), 0.6, false],
	[0.45, Vector2(34, -6), 0.6, true],
	[0.7, Vector2(-48, 18), 0.7, false],
	[1.2, Vector2(16, 24), 0.6, true],
	[1.45, Vector2(-12, -20), 0.7, false],
	[1.75, Vector2(50, 16), 0.75, true],
	[2.05, Vector2(-36, -10), 0.7, false],
	[2.3, Vector2(26, -24), 0.75, true],
	[2.5, Vector2(-8, 14), 0.8, false],
	[2.65, Vector2(12, -8), 0.8, true],
	[2.78, Vector2(-16, -4), 0.85, false],
	[2.9, Vector2(4, 4), 0.9, true],
]
# Cannon tear-off: time, side (0 port, 1 starboard), joint offset, region of the 128x96 hull frame.
const DETACH := [
	[0.95, 0, Vector2(-40, 22), Rect2(14, 56, 24, 34)],
	[1.95, 1, Vector2(40, 22), Rect2(90, 56, 24, 34)],
]
# Glowing seams, as polylines in hull coordinates. Each opens at its time over 0.4 s.
const SEAMS := [
	[0.2, [Vector2(-6, -30), Vector2(-10, -18), Vector2(-4, -8), Vector2(-12, 4)]],
	[0.6, [Vector2(8, -26), Vector2(14, -14), Vector2(8, 0), Vector2(16, 12)]],
	[1.1, [Vector2(-30, 0), Vector2(-20, 6), Vector2(-26, 18)]],
	[1.5, [Vector2(28, -4), Vector2(20, 6), Vector2(30, 16)]],
	[2.0, [Vector2(-2, 8), Vector2(4, 20), Vector2(-2, 32)]],
	[2.4, [Vector2(-44, 10), Vector2(-34, 14), Vector2(-40, 26)]],
]
# Debris thrown by the final blast: frame of the debris sheet, launch direction, spin in turns per second.
const CHUNKS := [
	[0, Vector2(-0.6, -1.0), 1.6],
	[1, Vector2(0.7, -0.9), -1.3],
	[2, Vector2(0.1, -1.0), 0.9],
	[3, Vector2(-1.0, -0.2), -2.0],
	[4, Vector2(1.0, -0.3), 1.8],
	[5, Vector2(-0.7, 0.8), 1.2],
	[6, Vector2(0.6, 0.9), -1.5],
	[7, Vector2(0.0, 1.0), 2.2],
]
const DEBRIS := preload("res://assets/sprites/bosses/dread_ark_debris_sheet.png")
const DEBRIS_SIZE := 20.0
const FINAL_TIME := 3.0
const FINAL_SCALE := 2.25
const RING_TIME := 0.8
const RING_SPEED := 300.0
const CHUNK_TIME := 1.3
const CHUNK_SPEED := 150.0
const DURATION := 4.4
# A short slow-motion beat on the final blast, in real seconds.
const SLOW_MOTION_TIME := 0.45
const SLOW_MOTION_SCALE := 0.3
# The screen keeps a single flash: the warm afterglow waits for the white flash to end instead of replacing it.
const WHITE_FLASH_TIME := 0.12
const SEAM_COLOR := Color("ff9d32")
const SEAM_CORE := Color("ffe6a0")
const BURST_COLORS := [Color("fff8e8"), Color("ffe6a0"), Color("ff9d32"), Color("f05a9d")]
const PLASMA_CELL := preload("res://scenes/ui/plasma_cell.tscn")
const LARGE_ORB := 4
const LARGE_ORBS := 2
const SMALL_ORBS := 12
const REDUCED_ORBS := 5

var hull_texture: Texture2D
var hull_frame := 0
# Rewards the killing hit earned, dropped by the final blast.
var reward_xp := 0
var reward_plasma := 0.0
var _elapsed := 0.0
var _next_burst := 0
var _next_detach := 0
var _final_fired := false
var _afterglow_fired := false
var _torn := [false, false]
var _pieces: Array[Dictionary] = []
var _small_sound := AudioStreamPlayer2D.new()
var _final_sound := AudioStreamPlayer2D.new()

func _ready() -> void:
	add_to_group("boss_death_effect")
	z_index = 10
	_small_sound.stream = SMALL_SOUND
	_small_sound.volume_db = -2.0
	_small_sound.bus = &"Sounds"
	add_child(_small_sound)
	_final_sound.stream = FINAL_SOUND
	_final_sound.volume_db = 6.0
	_final_sound.bus = &"Sounds"
	add_child(_final_sound)
	_torn = [hull_texture in [DAMAGED_HULLS[0], DAMAGED_HULLS[2]], hull_texture in [DAMAGED_HULLS[1], DAMAGED_HULLS[2]]]
	Events.screen_shake_requested.emit(14.0, 0.3)

func _process(delta: float) -> void:
	_elapsed += delta
	while _next_burst < BURSTS.size() and _elapsed >= BURSTS[_next_burst][0]:
		var burst: Array = BURSTS[_next_burst]
		_next_burst += 1
		if burst[3] and EffectsQuality.reduced:
			continue
		_blast(burst[1], SMALL, burst[2], 8.0)
	while _next_detach < DETACH.size() and _elapsed >= DETACH[_next_detach][0]:
		_tear_off(DETACH[_next_detach])
		_next_detach += 1
	if not _final_fired and _elapsed >= FINAL_TIME:
		_final_blast()
	if _final_fired and not _afterglow_fired and _elapsed >= FINAL_TIME + WHITE_FLASH_TIME:
		_afterglow_fired = true
		Events.screen_flash_requested.emit(Color(1.0, 0.72, 0.35, 0.18), 0.4)
	queue_redraw()
	if _elapsed >= DURATION:
		queue_free()

func _blast(offset: Vector2, style: ExplosionStyle, size: float, shake: float) -> void:
	var at := to_global(_hull_offset() + offset)
	_small_sound.position = offset
	_small_sound.play()
	Events.screen_shake_requested.emit(shake, 0.2)
	var blast := SpriteExplosion.spawn(get_parent(), at, style, size)
	# Agony blasts burn on top of the wreck, not under it like ordinary deaths.
	if blast:
		blast.z_index = z_index + 1
	PixelBurst.spawn(get_parent(), at, PackedColorArray(BURST_COLORS), 10, 80.0, 0.4)
	PixelLight.flash(get_parent(), at, BURST_COLORS[2], 36.0, 1.6, 0.28)

# A cannon still on the hull is torn off: a blast at the joint, the hull switches to its damaged sheet
# and the cannon tumbles away. Cannons already shot off earlier in the fight are skipped.
func _tear_off(entry: Array) -> void:
	var side: int = entry[1]
	if _torn[side]:
		return
	_blast(entry[2], SMALL, 0.9, 16.0)
	var frame_origin := Vector2((hull_frame % 12) * FRAME.x, floori(hull_frame / 12.0) * FRAME.y)
	_pieces.append({"source": Rect2(frame_origin + entry[3].position, entry[3].size), "from": entry[2], "velocity": Vector2(-36.0 if side == 0 else 36.0, 40.0), "spin": -1.4 if side == 0 else 1.4, "born": _elapsed, "life": 1.4, "gravity": 90.0, "texture": hull_texture})
	_torn[side] = true
	hull_texture = DAMAGED_HULLS[2] if _torn[0] and _torn[1] else DAMAGED_HULLS[side]

func _drop_rewards() -> void:
	var pieces := split_xp(reward_xp, EffectsQuality.reduced)
	for index in pieces.size():
		# Golden-angle ring: an even, repeatable scatter that never touches the seeded run random.
		var angle := index * 2.39996
		var radius := 14.0 + 30.0 * sqrt((index + 0.5) / pieces.size())
		Events.xp_spawn_requested.emit(pieces[index], global_position + Vector2.from_angle(angle) * radius)
	if reward_plasma > 0.0:
		var cell := PLASMA_CELL.instantiate() as PlasmaCell
		cell.charge_amount = reward_plasma
		cell.position = position
		get_parent().add_child(cell)

# Splits the boss XP into a scatter of orbs with the same total: two large orbs, the rest small ones, the
# small ones capped so a bigger reward fattens the large orbs instead. REDUCED keeps a few large orbs only.
static func split_xp(total: int, reduced: bool) -> PackedInt32Array:
	var pieces := PackedInt32Array()
	if total <= 0:
		return pieces
	if reduced:
		var count := mini(ceili(total / float(LARGE_ORB)), REDUCED_ORBS)
		for index in count:
			pieces.append(total / count + (1 if index < total % count else 0))
		return pieces
	var large := mini(LARGE_ORBS, total / LARGE_ORB)
	var small := mini(total - large * LARGE_ORB, SMALL_ORBS)
	var extra := total - large * LARGE_ORB - small
	for index in large:
		pieces.append(LARGE_ORB + extra / large + (1 if index < extra % large else 0))
	for index in small:
		pieces.append(1)
	return pieces

func _final_blast() -> void:
	_final_fired = true
	_final_sound.play()
	Events.boss_wreck_exploded.emit()
	_drop_rewards()
	HitStop.trigger(get_tree(), SLOW_MOTION_TIME, SLOW_MOTION_SCALE)
	Events.screen_shake_requested.emit(72.0, 1.2)
	Events.screen_flash_requested.emit(Color(1.0, 0.97, 0.9, 0.55), WHITE_FLASH_TIME)
	var fireball := SpriteExplosion.spawn(get_parent(), global_position, LARGE, FINAL_SCALE, true)
	# The debris tumbles out over the fireball, not hidden inside it.
	if fireball:
		fireball.z_index = z_index - 1
	PixelBurst.spawn(get_parent(), global_position, PackedColorArray(BURST_COLORS), 24, 160.0, 0.6)
	FlashDisc.spawn(get_parent(), global_position, Color("fff8e8", 0.8), 64.0, 0.32)
	PixelLight.flash(get_parent(), global_position, BURST_COLORS[1], 120.0, 2.4, 0.6)
	var count := 4 if EffectsQuality.reduced else CHUNKS.size()
	for index in count:
		var chunk: Array = CHUNKS[index * CHUNKS.size() / count]
		var direction := (chunk[1] as Vector2).normalized()
		_pieces.append({"source": Rect2(chunk[0] * DEBRIS_SIZE, 0.0, DEBRIS_SIZE, DEBRIS_SIZE), "from": direction * 12.0, "velocity": (chunk[1] as Vector2).normalized() * CHUNK_SPEED, "spin": chunk[2], "born": _elapsed, "life": CHUNK_TIME, "gravity": 60.0, "texture": DEBRIS})

# The wreck sinks and trembles harder as the agony builds.
func _hull_offset() -> Vector2:
	var strain := clampf(_elapsed / FINAL_TIME, 0.0, 1.0)
	var tremble := roundf(sin(_elapsed * 61.0) * strain * 2.0)
	return Vector2(tremble, roundf(strain * strain * 6.0))

func _draw() -> void:
	var shade := Color(Color.WHITE - PixelLight.AMBIENT_SHADE, 1.0)
	if hull_texture and _elapsed < FINAL_TIME:
		var source := Rect2((hull_frame % 12) * FRAME.x, floori(hull_frame / 12.0) * FRAME.y, FRAME.x, FRAME.y)
		var offset := _hull_offset()
		# Keeps the ambience shade of the live hull, so the wreck does not brighten when it takes over.
		draw_texture_rect_region(hull_texture, Rect2(offset - FRAME * 0.5, FRAME), source, shade)
		var flicker := _flicker()
		if flicker > 0.0:
			draw_texture_rect_region(hull_texture, Rect2(offset - FRAME * 0.5, FRAME), source, Color(1.0, 1.0, 1.0, flicker * 0.55))
		for seam in SEAMS:
			var open := clampf((_elapsed - seam[0]) / 0.4, 0.0, 1.0)
			if open > 0.0:
				_draw_seam(seam[1], offset, open)
	for piece in _pieces:
		var age: float = _elapsed - piece.born
		if age >= piece.life:
			continue
		var source: Rect2 = piece.source
		var at: Vector2 = piece.from + piece.velocity * age + Vector2(0.0, piece.gravity * age * age * 0.5)
		draw_set_transform(at.round(), piece.spin * TAU * age)
		var fade := 1.0 - clampf((age - piece.life * 0.6) / (piece.life * 0.4), 0.0, 1.0)
		draw_texture_rect_region(piece.texture, Rect2(-source.size * 0.5, source.size), source, Color(shade, fade))
		draw_set_transform(Vector2.ZERO)
	var final_age := _elapsed - FINAL_TIME
	if final_age >= 0.0 and final_age < RING_TIME:
		var fade := 1.0 - final_age / RING_TIME
		var radius := 24.0 + final_age * RING_SPEED
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(1.0, 0.62, 0.3, fade * 0.7), 3.0)
		draw_arc(Vector2.ZERO, radius * 0.82, 0.0, TAU, 96, Color(1.0, 0.9, 0.63, fade * 0.35), 1.0)

# White flicker that quickens toward the final blast: a short pulse every 0.45 s at first, every 0.1 s at the end.
func _flicker() -> float:
	if EffectsQuality.reduced:
		return 0.0
	var strain := clampf(_elapsed / FINAL_TIME, 0.0, 1.0)
	var period := lerpf(0.45, 0.1, strain)
	return 1.0 if fmod(_elapsed, period) < 0.04 else 0.0

func _draw_seam(points: Array, offset: Vector2, open: float) -> void:
	var count := maxi(2, ceili(points.size() * open))
	var shown := PackedVector2Array(points.slice(0, count))
	for index in shown.size():
		shown[index] = (shown[index] + offset).round()
	var pulse := 0.7 + 0.3 * sin(_elapsed * 14.0)
	draw_polyline(shown, Color(SEAM_COLOR, pulse), 3.0)
	draw_polyline(shown, Color(SEAM_CORE, pulse), 1.0)
