extends Enemy

const MountedTurretScene := preload("res://scenes/enemies/mother_ship_turret.tscn")
const STARBOARD_TURRET_TEXTURE := preload("res://assets/sprites/enemies/carrier_starboard_turret.png")
const MotherShipShot := preload("res://scenes/combat/mother_ship_shot.tscn")
const GLOW_SHADER := preload("res://scenes/enemies/carrier_glow.gdshader")
# Its blow is placed at TELEGRAPH_TIME, when the hull snaps open.
const ARRIVAL_SOUND := preload("res://assets/audio/sfx/enemies/mother_ship_arrival.wav")
const TELEGRAPH_TIME := 0.28
const MATERIALIZE_TIME := 0.12
const WARP_COLOR := Color(0.5, 1.6, 1.8, 0.8)
const WARP_FLASH := Color("72e0d1")
const WARP_STREAK := Vector2(0.12, 2.6)
const ANCHOR_HEIGHT_RATIO := 0.27
const ANCHOR_HORIZONTAL_OFFSET := 112.0
const HULL_SHOT_SPEED := 200.0
const HULL_FAN_ANGLES := [-24.0, -12.0, 0.0, 12.0, 24.0]
# One attack at a time: the hull fan, then the port turret, then the starboard turret, then a breather.
# Each entry is the pause after that step, before fire-rate scaling.
const ATTACK_STEPS := [1.3, 1.1, 1.9]

enum ArrivalState { TELEGRAPH, MATERIALIZING, ACTIVE }

var anchor_index := -1
var _arrival_state := ArrivalState.TELEGRAPH
var _arrival_elapsed := 0.0
var _arrival_sound := 0
var _mounted_turrets: Array[TurretEnemy] = []
var _fan_side_reversed := false
var _attack_step := 0
var _fan_charging := false
var _hull_telegraph: ShotTelegraph
var _glow: Sprite2D

@onready var _teleport_timer: Timer = $TeleportTimer
@onready var _left_front_cannon: Marker2D = $LeftFrontCannon
@onready var _right_front_cannon: Marker2D = $RightFrontCannon
@onready var _left_turret_mount: Marker2D = $LeftTurretMount
@onready var _right_turret_mount: Marker2D = $RightTurretMount
@onready var _shoot_timer: Timer = $shootTimer

func _ready() -> void:
	add_to_group("mother_ship")
	super._ready()
	if not is_inside_tree():
		return
	anchor_index = _claim_anchor()
	if anchor_index < 0:
		_discard_without_reward()
		return
	speedX = 0.0
	speedY = 0.0
	global_position = _anchor_positions()[anchor_index]
	_teleport_timer.timeout.connect(_on_teleport_timer_timeout)
	_spawn_mounted_turrets()
	_add_glow()
	_hull_telegraph = ShotTelegraph.attach(self, [_left_front_cannon as Node2D, _right_front_cannon as Node2D], null, ShotTelegraph.HEAVY_LEAD, 8.0)
	_begin_teleport()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _glow:
		_glow.visible = not destroyed
		_glow.set_instance_shader_parameter(&"charge", maxf(_hull_telegraph.progress(), 0.0) if _hull_telegraph else 0.0)
	if destroyed or _arrival_state != ArrivalState.TELEGRAPH:
		return
	_arrival_elapsed += delta
	var progress := clampf(_arrival_elapsed / TELEGRAPH_TIME, 0.0, 1.0)
	$Sprite2D.scale = WARP_STREAK.lerp(Vector2(0.35, 1.6), progress * progress)
	modulate.a = WARP_COLOR.a * (0.6 + 0.4 * signf(sin(_arrival_elapsed * 70.0)))

func _on_ShootTimer_timeout() -> void:
	if destroyed or _arrival_state != ArrivalState.ACTIVE:
		return
	if _fan_charging:
		_fan_charging = false
		_hull_telegraph.charge(ShotTelegraph.HEAVY_LEAD)
		_shoot_timer.start(ShotTelegraph.HEAVY_LEAD)
		return
	var step := _attack_step
	_attack_step = (_attack_step + 1) % ATTACK_STEPS.size()
	_queue_next_attack(ATTACK_STEPS[step] * fire_delay_multiplier)
	if step > 0:
		var turret: TurretEnemy = _mounted_turrets[step - 1] if step - 1 < _mounted_turrets.size() else null
		if is_instance_valid(turret) and not turret.destroyed:
			turret.trigger_burst()
		return
	Sfx.play_from($sound_Shooting, &"enemy_shot_heavy")
	for index in HULL_FAN_ANGLES.size():
		var muzzle := _left_front_cannon if (index + int(_fan_side_reversed)) % 2 == 0 else _right_front_cannon
		var velocity := Vector2.DOWN.rotated(deg_to_rad(HULL_FAN_ANGLES[index])) * HULL_SHOT_SPEED
		_spawn_shot_velocity(MotherShipShot, muzzle.global_position, velocity)
	_fan_side_reversed = not _fan_side_reversed

# The hull fan is announced by its cannons charging for the last moments of the pause before it.
func _queue_next_attack(pause: float) -> void:
	_fan_charging = _attack_step == 0
	_shoot_timer.start(maxf(pause - ShotTelegraph.HEAVY_LEAD, 0.05) if _fan_charging else pause)

func _add_glow() -> void:
	var hull := $Sprite2D as Sprite2D
	_glow = Sprite2D.new()
	_glow.name = "Glow"
	_glow.texture = hull.texture
	_glow.flip_v = hull.flip_v
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var glow_material := ShaderMaterial.new()
	glow_material.shader = GLOW_SHADER
	_glow.material = glow_material
	hull.add_child(_glow)


func _claim_anchor() -> int:
	var occupied: Dictionary[int, bool] = {}
	for candidate in get_tree().get_nodes_in_group("mother_ship"):
		if candidate == self or candidate is not Enemy:
			continue
		var candidate_anchor: int = candidate.get("anchor_index")
		if candidate_anchor >= 0:
			occupied[candidate_anchor] = true
	for index in range(3):
		if not occupied.has(index):
			return index
	return -1

func _anchor_positions() -> Array[Vector2]:
	var viewport_rect := get_viewport_rect()
	var center := viewport_rect.position + Vector2(viewport_rect.size.x * 0.5, viewport_rect.size.y * ANCHOR_HEIGHT_RATIO)
	var offset := ANCHOR_HORIZONTAL_OFFSET
	return [center, center + Vector2(-offset, 0.0), center + Vector2(offset, 0.0)]

func _spawn_mounted_turrets() -> void:
	var health_multiplier := float(max_life) / float(definition.max_health)
	var mounts: Array[Marker2D] = [_left_turret_mount, _right_turret_mount]
	for index in range(mounts.size()):
		var turret := MountedTurretScene.instantiate() as TurretEnemy
		if index == 1:
			turret.get_node("Sprite2D").texture = STARBOARD_TURRET_TEXTURE
		var context := EnemySpawnContext.new()
		context.combat_id = StringName("%s/turret_%d" % [_spawn_context.combat_id, index])
		context.health_multiplier = health_multiplier
		context.fire_delay_multiplier = fire_delay_multiplier
		context.movement_seed = _derived_seed(_spawn_context.movement_seed, index + 1)
		context.formation_seed = _spawn_context.formation_seed
		turret.configure_spawn(context)
		add_child(turret)
		turret.position = mounts[index].position
		_mounted_turrets.append(turret)

func _begin_teleport() -> void:
	_arrival_state = ArrivalState.TELEGRAPH
	_arrival_elapsed = 0.0
	_set_hull_combat_enabled(false)
	modulate = WARP_COLOR
	$Sprite2D.scale = WARP_STREAK
	_set_turrets_visible(false)
	_teleport_timer.start(TELEGRAPH_TIME)
	_arrival_sound = Sfx.play_held(ARRIVAL_SOUND, &"mother_ship_arrival", global_position)

# A thin warp streak flickers on the anchor, then the hull snaps open to full size in a flash.
func _on_teleport_timer_timeout() -> void:
	if destroyed:
		return
	if _arrival_state == ArrivalState.TELEGRAPH:
		_arrival_state = ArrivalState.MATERIALIZING
		modulate = Color(2.0, 2.2, 2.4, 1.0)
		var snap := create_tween().set_parallel()
		snap.tween_property($Sprite2D, "scale", Vector2.ONE, MATERIALIZE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		snap.tween_property(self, "modulate", Color.WHITE, MATERIALIZE_TIME * 1.5)
		FlashDisc.spawn(get_parent(), global_position, WARP_FLASH, 40.0, 0.2)
		PixelBurst.spawn(get_parent(), global_position, PackedColorArray([WARP_FLASH, Color("f3ebdd")]), 16, 140.0, 0.3)
		Events.screen_shake_requested.emit(2.0, 0.12)
		_set_turrets_visible(true)
		_teleport_timer.start(MATERIALIZE_TIME)
		return
	_arrival_state = ArrivalState.ACTIVE
	$Sprite2D.scale = Vector2.ONE
	modulate = Color.WHITE
	_set_hull_combat_enabled(true)
	for turret in _mounted_turrets:
		if is_instance_valid(turret):
			turret.activate_patterns()
	_attack_step = 0
	_queue_next_attack(_shoot_timer.wait_time * 0.5)

func _set_hull_combat_enabled(enabled: bool) -> void:
	$CollisionShape2D.set_deferred("disabled", not enabled)
	set_deferred("monitoring", enabled)
	set_deferred("monitorable", enabled)

func _discard_without_reward() -> void:
	_report_debug_removal("other")
	destroyed = true
	set_physics_process(false)
	_shoot_timer.stop()
	_teleport_timer.stop()
	_set_hull_combat_enabled(false)
	call_deferred("queue_free")

func _destroy() -> void:
	if destroyed:
		return
	Sfx.stop_held(_arrival_sound)
	_shoot_timer.stop()
	_teleport_timer.stop()
	for turret in _mounted_turrets:
		if is_instance_valid(turret):
			turret.shutdown_from_parent()
	super._destroy()

func _hit_something(dmg: float = 0.0, impact_feedback := true) -> void:
	var anchor_position := position
	super._hit_something(dmg, impact_feedback)
	position = anchor_position

func _on_anim_animation_finished(n: StringName) -> void:
	if n == "explode" or $anim.current_animation == "explode":
		for p in [$droneReactorParticles, $droneReactorParticles2, $droneReactorParticles3, $droneReactorParticles4]:
			p.queue_free()
		set_physics_process(false)
		queue_free()
	else:
		$anim.play("start")

func _set_turrets_visible(shown: bool) -> void:
	for turret in _mounted_turrets:
		if is_instance_valid(turret):
			turret.visible = shown
