class_name Player
extends Area2D

const STATS: PlayerStats = preload("res://data/player/player_stats.tres")
const WEAPON_PRIMARY: WeaponDefinition = preload("res://data/weapons/primary.tres")
const WEAPON_SIDE: WeaponDefinition = preload("res://data/weapons/side.tres")
const UPGRADE_SPEED: UpgradeDefinition = preload("res://data/upgrades/foundation/speed.tres")
const UPGRADE_DAMAGE: UpgradeDefinition = preload("res://data/upgrades/foundation/damage.tres")
const UPGRADE_SIDE: UpgradeDefinition = preload("res://data/upgrades/foundation/side_shot.tres")
const UPGRADE_FIRE_RATE: UpgradeDefinition = preload("res://data/upgrades/foundation/fire_rate.tres")
const FOUNDATION: UpgradeTable = preload("res://data/upgrades/foundation_catalog.tres")
const PROGRESSION_CONFIG: ProgressionConfig = preload("res://data/progression/progression_config.tres")
const Layers := preload("res://core/collision_layers.gd")
const _EngineSound := preload("res://scenes/player/player_engine_sound.gd")
const PLAYER_TWO_SHOT_SOUND := preload("res://assets/audio/sfx/player/player2_shot_cs4.wav")
const BEAM_STOP_SOUND := preload("res://assets/audio/sfx/player/beam_stop.wav")
const BEAM_OVERHEAT_SOUND := preload("res://assets/audio/sfx/player/beam_overheat.wav")
const PLAYER_TWO_BEAM_START_SOUND := preload("res://assets/audio/sfx/player/player2_beam_start.wav")
const PLAYER_TWO_BEAM_LOOP_SOUND := preload("res://assets/audio/sfx/player/player2_beam_loop.wav")
const PLAYER_TWO_BEAM_HOT_LOOP_SOUND := preload("res://assets/audio/sfx/player/player2_beam_hot_loop.wav")
## A cold beam is thin, so its start is held back too.
const COLD_BEAM_START_DB := -4.0
const PLAYER_TWO_BEAM_STOP_SOUND := preload("res://assets/audio/sfx/player/player2_beam_stop.wav")
const PLAYER_TWO_BEAM_OVERHEAT_SOUND := preload("res://assets/audio/sfx/player/player2_beam_overheat.wav")
const IDLE_ANIMATION := &"idle"
const LEFT_ANIMATION := &"left"
const RIGHT_ANIMATION := &"right"
const EXPLODE_ANIMATION := &"explode"
const TEAM_COLORS := [Color("ff5a4d"), Color("7ad9ff")]
const DEATH_EXPLOSION_SCALE := 1.25
const DEATH_EXPLOSIONS: Array[ExplosionStyle] = [preload("res://data/effects/explosion_player_red.tres"), preload("res://data/effects/explosion_player_blue.tres")]
const HIT_FLASH_MATERIAL := preload("res://scenes/effects/enemy_hit_flash.tres")
const HIT_FLASH_HOLD := 0.1
const HIT_FLASH_FADE := 0.2
const REACTOR_LIGHT_RADIUS := 16.0
const REACTOR_LIGHT_ENERGY := 0.9

@onready var effects: PlayerEffects = $Runtime/Effects
@onready var ship_sprite: Sprite2D = $Visuals/sprite
@onready var animation_player: AnimationPlayer = $Runtime/anim
@onready var touched_reset_timer: Timer = $Runtime/touchedReset
@onready var shooting_delay_timer: Timer = $Runtime/ShootingDelay
@onready var shield: Variant = $shield
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var primary_origin: Marker2D = $Weapons/shootFrom
@onready var left_origin: Marker2D = $Weapons/shootFromLeft
@onready var right_origin: Marker2D = $Weapons/shootFromRight
@onready var continuous_beam: ContinuousBeam = $Weapons/ContinuousBeam
@onready var hit_audio: AudioStreamPlayer2D = $Audio/sound_Hit
@onready var explosion_audio: AudioStreamPlayer2D = $Audio/sound_Explode
@onready var shooting_audio: AudioStreamPlayer2D = $Audio/sound_Shooting
@onready var normal_beam_audio: AudioStreamPlayer2D = $Audio/sound_Beam_normal
@onready var engine_sound: _EngineSound = $Audio/Engine

enum State { ACTIVE, HIT, DYING, DEAD }

var set_Player_2 := false # set before add_child for P2 colors and stats
var loadout: PlayerLoadout
var weapons: PlayerWeapons
var vitals: PlayerVitals
var defenses: PlayerDefenses
var energy := STATS.starting_energy
var touched := false
var canShooting := true
var malusSpeed := 0.0
var controller := ""
var id_Player := ""
var shooting := false
var beam_active := false
var beam_heat := BeamHeat.new(STATS)
var _shown_beam_heat := Vector2(-1.0, -1.0)
var state := State.ACTIVE
var _recoil_tween: Tween
var _ship_rest_position := Vector2.ZERO
var _motion := Vector2.ZERO
var _movement_animation := StringName()
var _hit_flash_tween: Tween
var _reactor_light: PixelLight
var _arriving := false

func _ready() -> void:
	energy = mini(energy, STATS.energy_max)
	_setup_components()
	_setup_player()
	defenses.setup(self)

func _setup_components() -> void:
	# A revived ship is handed the loadout of the lost one before it enters the tree.
	if loadout == null:
		loadout = PlayerLoadout.new(STATS)
		loadout.initialize_foundation(PROGRESSION_CONFIG, FOUNDATION.upgrades)
	weapons = PlayerWeapons.new(self)
	vitals = PlayerVitals.new(self)
	defenses = PlayerDefenses.new()
	defenses.name = "Defenses"
	$Runtime.add_child(defenses)

func _setup_player() -> void:
	id_Player = "player2" if set_Player_2 else "player1"
	var ship_color := TeamTint.ship_color(id_Player)
	ship_sprite.texture = ship_color.hull
	if set_Player_2:
		shooting_audio.stream = PLAYER_TWO_SHOT_SOUND
		normal_beam_audio.stream = PLAYER_TWO_BEAM_START_SOUND
		continuous_beam.loop_sound = PLAYER_TWO_BEAM_LOOP_SOUND
		continuous_beam.hot_loop_sound = PLAYER_TWO_BEAM_HOT_LOOP_SOUND
	_movement_animation = IDLE_ANIMATION
	animation_player.play(_movement_animation)
	effects.setup(ship_color)
	engine_sound.start(set_Player_2)
	_ship_rest_position = ship_sprite.position
	ship_sprite.material = HIT_FLASH_MATERIAL
	PixelLight.light_up(ship_sprite)
	_reactor_light = PixelLight.create(ship_color.light, REACTOR_LIGHT_RADIUS, REACTOR_LIGHT_ENERGY)
	_reactor_light.position = $Visuals/Reactor.position
	$Visuals.add_child(_reactor_light)
	update_controller()
	update_energy()
	_publish_beam_heat()
	shooting_delay_timer.set_wait_time(loadout.fire_delay)
	add_to_group("player")
	_configure_collision()
	Events.upgrade_choice_applied.connect(_on_upgrade_choice_applied)
	_emit_upgrade_state()

func _configure_collision() -> void:
	collision_layer = Layers.PLAYER
	collision_mask = Layers.ENEMY | Layers.ENEMY_SHOT | Layers.PICKUP | Layers.ASTEROID

func get_debug_snapshot() -> Dictionary:
	var upgrade_ranks := {}
	for effect in loadout.ranks:
		upgrade_ranks[UpgradeDefinition.Effect.keys()[effect]] = loadout.ranks[effect]
	return {
		"id": id_Player, "controller": controller, "state": State.keys()[state],
		"position": global_position, "energy": energy, "energy_max": STATS.energy_max,
		"shield": defenses.charges, "defenses": defenses.snapshot(), "touched": touched, "hit_slowdown": malusSpeed,
		"guard_blades": weapons.guard_blades.snapshot() if is_instance_valid(weapons.guard_blades) else {},
		"move_speed": loadout.move_speed(), "weapon_speed_multiplier": STATS.weapon_speed_multiplier,
		"fire_delay": loadout.fire_delay, "can_fire": canShooting,
		"primary_damage": WEAPON_PRIMARY.damage * loadout.direct_damage_multiplier,
		"side_shot": loadout.side_shot, "side_damage": loadout.side_base_damage * loadout.direct_damage_multiplier,
		"beam_damage": _beam_damage(),
		"beam_active": beam_active, "beam_heat": beam_heat.heat, "beam_overheated": beam_heat.overheated,
		"ranks": upgrade_ranks,
	}

func update_controller() -> void:
	if global.coop:
		controller = global.saveData.config.player2 if set_Player_2 else global.saveData.config.player1
	else:
		controller = "all"

func _process(delta: float) -> void:
	if state == State.DYING or state == State.DEAD:
		return
	energy = min(energy, STATS.energy_max)
	_update_effects(_motion, delta)

func _physics_process(delta: float) -> void:
	if state == State.DYING or state == State.DEAD:
		return
	if _arriving:
		return
	_update_weapons(delta)
	_motion = _update_movement(delta)
	weapons.follow_escorts()

func _update_movement(delta: float) -> Vector2:
	var motion := _movement_input()
	_update_movement_animation(motion.x)
	position = clamp_to_bounds(position + motion * delta * _current_move_speed(), get_viewport_rect().size.x)
	Events.player_motion_changed.emit(id_Player, -motion.y)
	return motion

func clamp_to_bounds(at: Vector2, viewport_width: float) -> Vector2:
	var side := Vector2(maxf((viewport_width - 640.0) * 0.5, 0.0), 0.0)
	return at.clamp(STATS.bound_min + side, STATS.bound_max + side)

func _current_move_speed() -> float:
	var speed_multiplier := 1.0
	if beam_active:
		speed_multiplier = beam_heat.speed_multiplier()
	elif shooting:
		speed_multiplier = STATS.weapon_speed_multiplier
	return maxf(loadout.move_speed() * speed_multiplier - malusSpeed, 0.0)

# While RunIntro flies the ship in, it owns the position and the thrust, and input waits.
func begin_arrival() -> void:
	_arriving = true

func set_arrival_thrust(full: bool) -> void:
	_motion = Vector2.UP if full else Vector2.ZERO
	if full:
		effects.flare()

func end_arrival() -> void:
	_arriving = false

func _movement_input() -> Vector2:
	var motion := Vector2.ZERO

	if Input.is_action_pressed(controller + "_up"):
		motion.y -= 1
	if Input.is_action_pressed(controller + "_down"):
		motion.y += 1
	if Input.is_action_pressed(controller + "_left"):
		motion.x -= 1
	if Input.is_action_pressed(controller + "_right"):
		motion.x += 1
	return motion

func _update_movement_animation(horizontal_motion: float) -> void:
	var animation := IDLE_ANIMATION
	if horizontal_motion < 0.0:
		animation = LEFT_ANIMATION
	elif horizontal_motion > 0.0:
		animation = RIGHT_ANIMATION
	if _movement_animation != animation:
		_movement_animation = animation
		animation_player.play(animation)

func _update_weapons(delta: float) -> void:
	weapons.update_autonomous(delta)
	var fire_action := controller + "_fire"
	var beam_action := controller + "_beam"
	_update_beam(Input.is_action_pressed(beam_action))
	_update_beam_heat(delta)
	shooting = Input.is_action_pressed(fire_action) and not beam_active
	if shooting and canShooting:
		weapons.fire_primary()

func _update_beam(beam_held: bool) -> void:
	if not beam_held or beam_heat.overheated:
		_stop_beam()
		return
	if not beam_active:
		_start_beam()
	_sync_beam_power()
	continuous_beam.extra_targets = loadout.beam_extra_targets
	continuous_beam.modifiers = loadout.acquired_ranks

func _update_beam_heat(delta: float) -> void:
	beam_heat.extra_time = loadout.beam_red_zone_bonus
	if beam_heat.tick(delta, beam_active):
		_overheat_beam()
	_publish_beam_heat()

# A lost ship must not leave a hot bar behind on the HUD.
func cool_beam() -> void:
	beam_heat.heat = 0.0
	beam_heat.overheated = false
	_publish_beam_heat()

func _publish_beam_heat() -> void:
	var shown := Vector2(beam_heat.heat, beam_heat.full_power_heat())
	if shown == _shown_beam_heat:
		return
	_shown_beam_heat = shown
	Events.beam_heat_changed.emit(StringName(id_Player), beam_heat.heat, beam_heat.full_power_heat(), beam_heat.overheated)

# The overheat costs the beam only: the cannon and full speed come back at once, so it never dooms the ship.
func _overheat_beam() -> void:
	_stop_beam(PLAYER_TWO_BEAM_OVERHEAT_SOUND if set_Player_2 else BEAM_OVERHEAT_SOUND)
	play_shot_recoil(3.0, 0.2)
	FlashDisc.spawn(self, primary_origin.global_position, Color("ff9d32"), 18.0, 0.25)
	PixelBurst.spawn(self, primary_origin.global_position, PackedColorArray([PixelBurst.IVORY, Color("ff9d32"), Color("c82436")]), 16, 90.0, 0.45)
	Events.screen_shake_requested.emit(3.0, 0.2)

func _beam_damage() -> float:
	return (STATS.beam_damage + loadout.damage_bonus) * loadout.beam_damage_multiplier

# Width grows by whole pairs of pixels, so the beam stays centred and crisp on the pixel grid.
func _sync_beam_power() -> void:
	continuous_beam.set_power(
		_beam_damage() * beam_heat.damage_scale(),
		snappedf(STATS.beam_width * loadout.beam_width_multiplier * beam_heat.width_scale(), 2.0),
		beam_heat.in_red_zone()
	)
	continuous_beam.set_heat_sound(beam_heat.power())

func _start_beam() -> void:
	beam_active = true
	Events.beam_toggled.emit(StringName(id_Player), true)
	continuous_beam.damage_interval = STATS.beam_damage_interval
	_sync_beam_power()
	continuous_beam.collision_width_multiplier = STATS.beam_collision_width_multiplier
	continuous_beam.extra_targets = loadout.beam_extra_targets
	continuous_beam.modifiers = loadout.acquired_ranks
	continuous_beam.activate(id_Player, continuous_beam.damage, beam_heat.in_red_zone())
	var start_db := lerpf(COLD_BEAM_START_DB, 0.0, beam_heat.power())
	Sfx.play(normal_beam_audio.stream, &"beam", global_position, normal_beam_audio.volume_db + start_db)
	play_shot_recoil(2.0, 0.1)
	Events.screen_shake_requested.emit(2.0, 0.1)

func _stop_beam(sound: AudioStream = PLAYER_TWO_BEAM_STOP_SOUND if set_Player_2 else BEAM_STOP_SOUND) -> void:
	if not beam_active:
		return
	beam_active = false
	Events.beam_toggled.emit(StringName(id_Player), false)
	continuous_beam.deactivate()
	Sfx.play(sound, &"beam", global_position)

func reset_weapon_input() -> void:
	shooting = false
	_stop_beam()

func _update_effects(motion: Vector2, delta: float) -> void:
	effects.update_reactor(motion.y, delta, loadout.rank_for(UpgradeDefinition.Effect.SPEED))
	engine_sound.target_thrust = effects.engine_thrust(motion)

func death_explosion() -> ExplosionStyle:
	return DEATH_EXPLOSIONS[TeamTint.row(id_Player)]

func team_color() -> Color:
	return TEAM_COLORS[TeamTint.row(id_Player)]

# Gold sparks rise from the ship that took the upgrade, so each co-op player sees whose build changed.
func _on_upgrade_choice_applied(_selection_id: int, player_id: StringName) -> void:
	if player_id != StringName(id_Player) or state >= State.DYING:
		return
	var sparks := PixelBurst.spawn(self, global_position, PackedColorArray([PixelBurst.IVORY, Color("ffd35a"), Color("ff9d32")]), 18, 70.0, 0.6)
	if sparks == null:
		return
	# Local coordinates keep the column on the ship while it moves.
	sparks.local_coords = true
	sparks.position = Vector2(0, 4)
	sparks.direction = Vector2.UP
	sparks.spread = 10.0
	sparks.gravity = Vector2(0, -90)
	sparks.damping_min = 0.0
	sparks.damping_max = 0.0
	sparks.explosiveness = 0.5
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(9, 3)

# Solid white silhouette, shared with enemies, so a hull hit reads at a glance.
func play_hit_flash() -> void:
	if _hit_flash_tween:
		_hit_flash_tween.kill()
	_set_hit_flash(1.0)
	_hit_flash_tween = create_tween()
	_hit_flash_tween.tween_interval(HIT_FLASH_HOLD)
	_hit_flash_tween.tween_method(_set_hit_flash, 1.0, 0.0, HIT_FLASH_FADE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_hit_flash(amount: float) -> void:
	ship_sprite.set_instance_shader_parameter(&"hit_flash", amount)

# The ship blinks for as long as nothing can hurt it; reduced effects keep it steadily see-through instead.
func show_protection(time_left: float) -> void:
	var faded := time_left > 0.0 and (EffectsQuality.reduced or fmod(time_left, 0.2) < 0.1)
	$Visuals.modulate.a = 0.4 if faded else 1.0

func play_return() -> void:
	play_hit_flash()
	effects.flare()

func play_shot_recoil(amount := 1.0, duration := 0.07) -> void:
	if _recoil_tween:
		_recoil_tween.kill()
	ship_sprite.position = _ship_rest_position + Vector2(0, amount)
	_recoil_tween = create_tween()
	_recoil_tween.tween_property(ship_sprite, "position", _ship_rest_position, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _hit_something(dmg := 1, source: StringName = &"") -> void:
	defenses.take_hit(dmg, false, false, source)

# Continuous hazards enforce their own cadence instead of the ordinary hit grace period.
func _hit_by_beam() -> void:
	defenses.take_hit(1, true, false, &"dread_ark_beam")

func _on_touchedReset_timeout() -> void:
	malusSpeed = 0
	if defenses.grace_left <= 0.0:
		touched = false
		if state == State.HIT: state = State.ACTIVE
	ship_sprite.set_modulate(Color(1, 1, 1, 1))

func setShootingDelay() -> void:
	shooting_delay_timer.set_wait_time(loadout.fire_delay)

func _on_ShootingDelay_timeout() -> void:
	canShooting = true

func update_energy() -> void:
	Events.energy_changed.emit(id_Player, energy)

func apply_upgrade(upgrade: UpgradeDefinition) -> UpgradeResult:
	if upgrade == null or state not in [State.ACTIVE, State.HIT]:
		return UpgradeResult.new(false, 0, 0, false)
	var canonical: UpgradeDefinition
	for entry in FOUNDATION.upgrades:
		if entry.id == upgrade.id: canonical = entry
	if canonical == null:
		return UpgradeResult.new(false, 0, 0, false)
	var applied := loadout.apply_foundation(canonical.id, {"energy": energy})
	var result := UpgradeResult.new(applied.applied, applied.rank, canonical.max_rank, applied.capped)
	if result.applied and canonical.category == UpgradeDefinition.Category.REWARD:
		if canonical.effect == UpgradeDefinition.Effect.ENERGY:
			energy = applied.reward.value
			update_energy()
	setShootingDelay()
	weapons.sync_support()
	defenses.sync_loadout()
	if result.applied:
		effects.upgrade_applied(canonical.effect, self, loadout.attraction_radius)
	_publish_upgrade_result(canonical, result)
	publish_build()
	return result

func publish_build() -> void:
	Events.build_changed.emit(StringName(id_Player), loadout.foundation_snapshot())

func _publish_upgrade_result(upgrade: UpgradeDefinition, result: UpgradeResult) -> void:
	Events.upgrade_changed.emit(id_Player, upgrade.effect, result.rank, result.max_rank)
	Events.upgrade_feedback_requested.emit(id_Player, _upgrade_feedback_text(upgrade, result), result.capped)

func _upgrade_feedback_text(upgrade: UpgradeDefinition, result: UpgradeResult) -> String:
	if not result.applied and not result.capped:
		return "SLOTS / VITALS FULL"
	if upgrade.repeatable:
		return upgrade.display_name
	if result.capped:
		return "MAX +500"
	if result.rank >= result.max_rank:
		return String(upgrade.hud_label) + " MAX"
	return String(upgrade.hud_label) + " " + str(result.rank) + "/" + str(result.max_rank)

func _emit_upgrade_state() -> void:
	for upgrade in [UPGRADE_SPEED, UPGRADE_DAMAGE, UPGRADE_SIDE, UPGRADE_FIRE_RATE]:
		Events.upgrade_changed.emit(id_Player, upgrade.effect, loadout.rank_for(upgrade.effect), upgrade.max_rank)
	publish_build()

func increase_Speed() -> void:
	apply_upgrade(UPGRADE_SPEED)

func increase_SideShot() -> void:
	apply_upgrade(UPGRADE_SIDE)

func increase_Shot() -> void:
	apply_upgrade(UPGRADE_DAMAGE)

func increase_Shield() -> void:
	apply_upgrade(preload("res://data/upgrades/foundation/shield.tres"))

func debug_increase_fire_rate() -> void:
	apply_upgrade(UPGRADE_FIRE_RATE)

func debug_max_stats() -> void:
	for upgrade in [UPGRADE_SPEED, UPGRADE_DAMAGE, UPGRADE_SIDE, UPGRADE_FIRE_RATE]:
		for rank in upgrade.max_rank:
			if not loadout.apply_foundation(upgrade.id).applied: break
	energy = STATS.energy_max
	defenses.sync_loadout()
	setShootingDelay()
	update_energy()
	_emit_upgrade_state()
	Events.upgrade_feedback_requested.emit(id_Player, "DEBUG MAX", false)

func _on_anim_animation_finished(n: StringName) -> void:
	if n == EXPLODE_ANIMATION:
		state = State.DEAD
		Events.player_died.emit()
		queue_free()

func play_death_effect() -> void:
	_reactor_light.hide()
	PixelLight.flash(get_parent(), global_position, team_color(), 56.0, 2.0, 0.4)
	ship_sprite.visible = false
	# The team-colored blast sits above ships, so a downed player reads even in co-op chaos.
	var blast := SpriteExplosion.spawn(get_parent(), global_position, death_explosion(), DEATH_EXPLOSION_SCALE, true)
	if blast:
		blast.z_index = 1

func set_state(next_state: State) -> void:
	state = next_state
	if state >= State.DYING:
		engine_sound.running = false
		defenses.shutdown()
		weapons.stop_support()
		var hit_effects := PlayerHitEffects.find_service(self)
		if hit_effects:
			hit_effects.stop_owner(StringName(id_Player))
