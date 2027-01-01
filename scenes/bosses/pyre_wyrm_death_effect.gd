extends Node2D

## Prototype death of the Pyre Wyrm: the links go cold and burst one after the other from the tail to the
## head, then the head blows up. Like the Dread Ark's, it holds the reward orbs until that last blast.

const LINK_STYLE := preload("res://data/effects/explosion_m.tres")
const HEAD_STYLE := preload("res://data/effects/explosion_l.tres")
const LINK_SOUND := preload("res://assets/audio/sfx/enemies/ship_explosion_small.wav")
const FINAL_SOUND := preload("res://assets/audio/sfx/enemies/dread_ark_final_blast.wav")
const ArkDeath := preload("res://scenes/bosses/dread_ark_death_effect.gd")
const COLORS: Array[Color] = [Color("fff8e8"), Color("ffe6a0"), Color("ff9d32"), Color("e15a43")]
const START := 0.5
const LINK_GAP := 0.09
const HEAD_DELAY := 0.5
const ASH := Color("74777d")

## Head first, as Transform2D in world space.
var links: Array[Transform2D] = []
var reward_xp := 0
var _elapsed := 0.0
var _next_at := START

func _ready() -> void:
	add_to_group("boss_death_effect")
	z_index = 2

func _process(delta: float) -> void:
	_elapsed += delta
	while not links.is_empty() and _elapsed >= _next_at:
		_burst()
	queue_redraw()
	if links.is_empty():
		queue_free()

func _burst() -> void:
	var at: Vector2 = links.pop_back().origin
	if not links.is_empty():
		_next_at += HEAD_DELAY if links.size() == 1 else LINK_GAP
		if get_viewport_rect().grow(24.0).has_point(at):
			SpriteExplosion.spawn(get_parent(), at, LINK_STYLE, 0.7)
			PixelBurst.spawn(get_parent(), at, PackedColorArray(COLORS), 6, 80.0, 0.35)
			Sfx.play(LINK_SOUND, &"explosion", at)
			Events.screen_shake_requested.emit(5.0, 0.1)
		return
	# A wyrm killed while its head is off screen still leaves its reward in reach.
	at = at.clamp(Vector2(130, 60), get_viewport_rect().size - Vector2(130, 120))
	Sfx.play(FINAL_SOUND, &"boss_blast", at)
	Events.boss_wreck_exploded.emit()
	var pieces: PackedInt32Array = ArkDeath.split_xp(reward_xp, EffectsQuality.reduced)
	for index in pieces.size():
		Events.xp_spawn_requested.emit(pieces[index], at + Vector2.from_angle(index * 2.39996) * (14.0 + 30.0 * sqrt((index + 0.5) / pieces.size())))
	Events.screen_shake_requested.emit(60.0, 1.0)
	Events.screen_flash_requested.emit(Color(1.0, 0.9, 0.7, 0.5), 0.15)
	SpriteExplosion.spawn(get_parent(), at, HEAD_STYLE, 2.0, true)
	PixelLight.flash(get_parent(), at, COLORS[1], 120.0, 2.4, 0.6)

func _draw() -> void:
	for index in range(links.size() - 1, -1, -1):
		draw_set_transform_matrix(global_transform.affine_inverse() * links[index])
		if index == 0:
			PyreWyrm.draw_head(self, false, 0, 0.0, ASH)
		else:
			PyreWyrm.draw_segment(self, false, 0, 0.0, 1.0, ASH)
	draw_set_transform(Vector2.ZERO)
