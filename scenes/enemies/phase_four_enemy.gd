extends Enemy

enum Role { DIVER, BOMBER, SNIPER, STALKER, BASTION, COMMANDER }

signal reinforcement_signal

const SHOT := preload("res://scenes/combat/tie_shot.tscn")
# Revs for exactly DIVE_WIND_UP, then rushes with the dive.
const DIVE_SOUND := preload("res://assets/audio/sfx/enemies/dive_rush.wav")
const DIVE_WIND_UP := 0.85
const AIM_LANE := 70.0
const COMMAND_RING := 19.0
# The reinforcement call sends rings out in the arrival blue, tying it to the edge chevrons that follow.
const CALL_TIME := 0.55
const CALL_REACH := 56.0
const CALL_COLOR := Color("42b8ff")
const DIVE_RECOIL := 3.0
const DIVE_SPEED := 230.0
const BOMB_WIND_UP := 1.2
# The hull eases toward its heading: travel while moving, the target while aiming. About 0.3 s for a U-turn.
const TURN_RATE := 9.0
const TURN_MIN_SPEED := 15.0
# Hold positions stay this far inside the playfield edge (the HUD columns are 104 px wide), clear of the
# side arrival chevrons.
const HUD_COLUMN := 104.0
const HOLD_INSET := 72.0
# The Bomber stays on screen until destroyed: it pauses this long after each strike, then marks a new one.
const BOMBER_REARM := 1.8

@export var role: Role
@export var hull_texture: Texture2D
@export var elite_hull_texture: Texture2D
@export var hull_flip_v := true

var _hull_sprite: Sprite2D
var _stage := 0
var _left := 0.0
var _aim := Vector2.DOWN
var _charge := Vector2.DOWN
var _wind_up := 1.0
var _bombs: Array[Vector2] = []
var _entry := Vector2.ZERO
var _stop := Vector2.ZERO
var _horizontal := 1.0
var _started_attack := false
var _charge_sound := 0
var _facing := 0.0
var _last_position := Vector2.ZERO

func _ready() -> void:
	_entry = position
	super._ready()
	position = _entry
	$ShootTimer.stop()
	$Sprite2D.hide()
	_hull_sprite = Sprite2D.new()
	_hull_sprite.texture = elite_hull_texture if elite else hull_texture
	_hull_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hull_sprite.flip_v = hull_flip_v
	_hull_sprite.material = HIT_FLASH_MATERIAL
	add_child(_hull_sprite)
	_hit_sprite = _hull_sprite
	PixelLight.light_up(_hull_sprite)
	if elite:
		_mark_elite_hull()
	var arena := _arena_size()
	_horizontal = 1.0 if position.x < arena.x * 0.5 else -1.0
	var hold_min := HUD_COLUMN + HOLD_INSET
	var hold_max := arena.x - hold_min
	_stop = Vector2(clampf(position.x + _horizontal * 48.0, hold_min, hold_max), 76.0)
	if role == Role.STALKER:
		_stop = Vector2(clampf(position.x, hold_min, hold_max), arena.y * 0.43)
	elif role == Role.SNIPER:
		_stop.x = hold_min if _horizontal > 0.0 else hold_max
	elif role == Role.BOMBER:
		_stop.y = 52.0
	elif role == Role.DIVER:
		_stop.y = clampf(position.y + 35.0, 96.0, 160.0)
	_last_position = position
	if position.distance_squared_to(_stop) > 1.0:
		_facing = (_stop - position).angle() - PI * 0.5
	_hull_sprite.rotation = _facing

func _on_ShootTimer_timeout() -> void:
	pass

func _physics_process(delta: float) -> void:
	if destroyed:
		return
	hitByPlayerShot = false
	_left -= delta
	if _stage == 0:
		position = position.move_toward(_stop, 145.0 * _movement_speed_scale() * delta)
		if position == _stop:
			_begin_attack()
	elif _stage == 1:
		_telegraph(delta)
		if _left <= 0.0:
			_execute()
	elif _stage == 2 and role == Role.BASTION:
		if _left <= 0.0:
			_fire_fan(5, 0.22, 165.0)
			_stage = 3
			_left = 1.5
	elif _stage == 2 and role == Role.BOMBER:
		if _left <= -BOMBER_REARM:
			_begin_attack()
	elif _stage == 3 and role == Role.BASTION and _left > 0.0:
		position.y += 20.0 * delta
	else:
		var velocity := _charge * DIVE_SPEED if role == Role.DIVER else Vector2(_horizontal * 35.0, -95.0)
		if role == Role.STALKER or role == Role.BASTION or role == Role.COMMANDER:
			velocity = Vector2(_horizontal * 22.0, 102.0)
		position += velocity * _movement_speed_scale() * delta
	_update_facing(delta)
	var bounds := Rect2(Vector2.ZERO, _arena_size()).grow(44.0)
	if _started_attack and not bounds.has_point(position):
		_on_screen_exited()
	queue_redraw()

func _begin_attack() -> void:
	_started_attack = true
	_stage = 1
	_aim = _target_direction()
	match role:
		Role.DIVER:
			_left = DIVE_WIND_UP
			_charge = Vector2(_aim.x, maxf(_aim.y, 0.3)).normalized()
		Role.BOMBER:
			_left = BOMB_WIND_UP
			var center := clampf(position.x + randf_range(-96.0, 96.0), 128.0, _arena_size().x - 128.0)
			var spread := randf_range(60.0, 96.0)
			_bombs.assign([Vector2(center - spread, randf_range(230.0, 320.0)), Vector2(center + spread, randf_range(230.0, 320.0))])
			for bomb in _bombs:
				BomberMissile.salvo(self, _projectile_parent(), global_position, _bomb_world_position(bomb))
		Role.SNIPER:
			_left = 1.15
		Role.STALKER:
			_left = 0.35
		Role.BASTION:
			_left = 0.65
		Role.COMMANDER:
			_left = 0.7
	_wind_up = _left
	if role == Role.DIVER:
		_charge_sound = Sfx.play_held(DIVE_SOUND, &"dive_rush", global_position)
	else:
		_charge_sound = Sfx.play_charge(_wind_up, global_position)

func _telegraph(delta: float) -> void:
	if role == Role.DIVER:
		# Visual wind-up only: the hull sprite backs off, the collider stays put.
		_hull_sprite.position = (-_charge * DIVE_RECOIL * _wind_progress()).round()
	elif role == Role.SNIPER and _left > 0.8:
		_aim = _target_direction()
	elif role == Role.BOMBER:
		position.x += _horizontal * 82.0 * delta
		var edge := HUD_COLUMN * 0.5
		if position.x < edge or position.x > _arena_size().x - edge:
			_horizontal = signf(_arena_size().x * 0.5 - position.x)

func _wind_progress() -> float:
	return clampf(1.0 - _left / _wind_up, 0.0, 1.0)

func _execute() -> void:
	_stage = 2
	_hull_sprite.position = Vector2.ZERO
	match role:
		Role.BOMBER:
			for player in get_tree().get_nodes_in_group(&"player"):
				if player is Player:
					for bomb in _bombs:
						if player.global_position.distance_to(_bomb_world_position(bomb)) <= 36.0:
							player.vitals.hit(1, false, false, PlayerVitals.source_of(self))
							break
			_left = 0.18
		Role.SNIPER:
			_fire_fan(1, 0.0, 335.0)
		Role.STALKER:
			_fire_fan(3, 0.26, 185.0)
		Role.BASTION:
			_fire_fan(5, 0.22, 165.0)
			_left = 0.45 * fire_delay_multiplier
		Role.COMMANDER:
			Sfx.play_from($sound_Shooting, &"enemy_shot_heavy")
			_flash_hit(true)
			reinforcement_signal.emit()

func _arena_size() -> Vector2:
	return get_viewport_rect().size - Vector2(2.0 * _playfield_side_width(), 0.0)

func _bomb_world_position(center: Vector2) -> Vector2:
	return (get_parent() as Node2D).to_global(center)

func _target_direction() -> Vector2:
	var nearest := INF
	var direction := Vector2.DOWN
	for player in get_tree().get_nodes_in_group(&"player"):
		if player is Player and int(player.state) < 2:
			var distance := global_position.distance_squared_to(player.global_position)
			if distance < nearest and distance > 1.0:
				nearest = distance
				direction = global_position.direction_to(player.global_position)
	return direction

func _fire_fan(count: int, angle: float, speed: float) -> void:
	var active := 0
	for projectile in get_tree().get_nodes_in_group(&"enemy_Shot"):
		if not projectile.get_meta(&"pooled", false):
			active += 1
	var cap := 128 if global.coop else 96
	if active + count > cap:
		return
	Sfx.play_from($sound_Shooting, &"enemy_shot" if role == Role.STALKER else &"enemy_shot_heavy")
	for index in count:
		var direction := _aim.rotated((index - (count - 1) * 0.5) * angle)
		var shot := _spawn_shot_velocity(SHOT, global_position + direction * 10.0, direction * speed) as Node2D
		shot.rotation = direction.angle() - PI * 0.5

func _destroy() -> void:
	super._destroy()
	Sfx.stop_held(_charge_sound)
	_hull_sprite.hide()
	queue_redraw()

func _exit_tree() -> void:
	super._exit_tree()
	Sfx.stop_held(_charge_sound)

func _draw() -> void:
	if destroyed or not is_node_ready():
		return
	if role == Role.BOMBER and (_stage == 1 or (_stage == 2 and _left > 0.0)):
		for bomb in _bombs:
			var center := to_local(_bomb_world_position(bomb))
			var zone_color := ShotTelegraph.FLASH if _stage == 2 else _telegraph_color(bomb_progress())
			draw_circle(center, 36.0, Color(zone_color, 0.12 if _stage == 1 else 0.45))
			draw_arc(center, 36.0, 0.0, TAU, 40, zone_color, 2.0)
	elif _stage == 1:
		match role:
			Role.DIVER:
				_draw_aim_lane(_charge)
			Role.SNIPER, Role.STALKER, Role.BASTION:
				_draw_aim_lane(_aim)
			_:
				var amount := _wind_progress()
				draw_arc(Vector2.ZERO, lerpf(COMMAND_RING, COMMAND_RING * 0.6, amount), 0.0, TAU, 24, _telegraph_color(amount), 2.0)
	elif _stage == 2 and role == Role.COMMANDER and -_left < CALL_TIME:
		for ring in (1 if EffectsQuality.reduced else 2):
			var amount := clampf((-_left - ring * 0.12) / (CALL_TIME - 0.12), 0.0, 1.0)
			if amount > 0.0 or ring == 0:
				var reach := lerpf(COMMAND_RING * 0.6, CALL_REACH, 1.0 - pow(1.0 - amount, 2.0))
				draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, Color(CALL_COLOR, 1.0 - amount), 2.0)

# Charge or aim lane in the shared telegraph style: 2 px dashes marching along the attack, Hazard Orange
# turning Flash White for the last part of the wind-up, with an arrow head at the far end.
func _draw_aim_lane(direction: Vector2) -> void:
	var amount := _wind_progress()
	var color := _telegraph_color(amount)
	var start := 14.0
	var length := lerpf(AIM_LANE * 0.4, AIM_LANE, minf(amount * 2.0, 1.0))
	var march := fmod(amount * 40.0, 10.0)
	var along := start + march
	while along < length:
		draw_line((direction * along).round(), (direction * minf(along + 6.0, length)).round(), color, 2.0)
		along += 10.0
	var tip := (direction * (length + 2.0)).round()
	var side := direction.orthogonal() * 3.0
	draw_polyline(PackedVector2Array([tip - direction * 3.0 + side, tip, tip - direction * 3.0 - side]), color, 2.0)

func _telegraph_color(amount: float) -> Color:
	return ShotTelegraph.FLASH if amount >= 1.0 - ShotTelegraph.WHITE_PART else ShotTelegraph.HAZARD

## Strike wind-up from 0 to 1 while the Bomber's zones are marked, -1 once they have struck.
func bomb_progress() -> float:
	if _stage != 1:
		return -1.0
	return clampf(1.0 - _left / BOMB_WIND_UP, 0.0, 1.0)

# Ships fly nose first along their path, turn to face their target while they aim and fire, then
# swing round into their exit. Very slow drifts keep the last heading so the hull never flickers.
func _update_facing(delta: float) -> void:
	var velocity := (position - _last_position) / delta
	_last_position = position
	if role == Role.DIVER and _stage >= 1:
		_facing = _charge.angle() - PI * 0.5
	elif _stage == 1 or (role == Role.BASTION and _stage == 2):
		_facing = _aim.angle() - PI * 0.5
	elif velocity.length() > TURN_MIN_SPEED:
		_facing = velocity.angle() - PI * 0.5
	_hull_sprite.rotation = lerp_angle(_hull_sprite.rotation, _facing, 1.0 - exp(-TURN_RATE * delta))
