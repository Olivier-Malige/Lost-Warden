class_name ContinuousBeam
extends Area2D

const Layers := preload("res://core/collision_layers.gd")
const IMPACT_FEEDBACK := preload("res://scenes/effects/combat_feedback.gd")
const TOP_EDGE := 0.0
const PLAYER_ONE_COLOR := Color(1.0, 0.12, 0.08, 1.0)
const PLAYER_TWO_COLOR := Color(0.12, 0.48, 1.0, 1.0)
const HALO_ALPHA := 0.14
const FLOW_FRAME_DURATION := 0.16
const PIERCING_RETAINED := 0.8
const MAX_EXTRA_TARGETS := 3
const ENERGY_WIDTH_RATIO := 2.0
const BODY_COLORS := [Color("c82436"), Color("216bc2")]
const CORE_COLORS := [Color("ff3d45"), Color("42b8ff")]
const OVERDRIVE_PULSE_SPEED := 28.0
const MUZZLE_LIGHT_RADII := [28.0, 40.0]
const IMPACT_LIGHT_RADII := [32.0, 48.0]

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var halo_line: Line2D = $HaloLine
@onready var outer_line: Line2D = $OuterLine
@onready var energy_line: Line2D = $EnergyLine
@onready var muzzle_glow: Sprite2D = $MuzzleGlow
@onready var impact_glow: Sprite2D = $ImpactGlow
@onready var flow_material: ShaderMaterial = $OuterLine.material
@onready var beam_audio: AudioStreamPlayer2D = $BeamAudio
@onready var hot_audio: AudioStreamPlayer2D = $HotAudio
@onready var _old_beam_volume := beam_audio.volume_db
var _heat_sound := false
@onready var impact_cast: ShapeCast2D = $ImpactCast

## Each player has their own note, so two beams held together stay distinct.
var loop_sound: AudioStream = preload("res://assets/audio/sfx/player/beam_loop.wav")
## Warm, lower layer that fades in with the heat, so the beam grows fuller without changing note.
var hot_loop_sound: AudioStream = preload("res://assets/audio/sfx/player/beam_hot_loop.wav")
## Loop level of a cold, thin beam and of a beam at full power.
@export var heat_volume_db := Vector2(-5.0, -1.0)
var active := false
## Hotter look of the red zone; damage and width come from the player.
var overdrive := false
var damage := 3.0
var damage_interval := 0.1
## Acquired upgrade ranks; the beam only carries energy chains and impact explosions.
var modifiers: Dictionary[StringName, int] = {}
var player_id := "player1"
var beam_width := 8.0
var collision_width_multiplier := 1.2
var _damage_accumulator := 0.0
var _flow_time := 0.0
var _shape := RectangleShape2D.new()
var _impact_target: Area2D
var _impact_point := Vector2.ZERO
var extra_targets := 0
var _segments: Array[Dictionary] = []
var _contacts: Array[Dictionary] = []
var _outer_segments: Array[Line2D] = []
var _halo_segments: Array[Line2D] = []
var _energy_segments: Array[Line2D] = []
var _pulse_time := 0.0
var _collision_segments: Array[CollisionShape2D] = []
var _muzzle_light := PixelLight.new()
var _impact_light := PixelLight.new()
var _spark_probe: MultiMesh

func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.ENEMY | Layers.ASTEROID
	monitoring = false
	monitorable = false
	visible = false
	collision_shape.shape = _shape
	collision_shape.disabled = true
	impact_cast.collision_mask = collision_mask
	_outer_segments.append(outer_line)
	_halo_segments.append(halo_line)
	_energy_segments.append(energy_line)
	for glow in [muzzle_glow, impact_glow]:
		FlashDisc.setup_glow(glow)
	_muzzle_light.position = muzzle_glow.position
	add_child(_muzzle_light)
	add_child(_impact_light)
	BloomLayer.mark(self)
	_collision_segments.append(collision_shape)
	for index in MAX_EXTRA_TARGETS:
		var outer := outer_line.duplicate() as Line2D
		outer.name = "PiercingOuter%d" % index
		outer.material = flow_material.duplicate()
		add_child(outer)
		_outer_segments.append(outer)
		var halo := halo_line.duplicate() as Line2D
		halo.name = "PiercingHalo%d" % index
		add_child(halo)
		_halo_segments.append(halo)
		var energy := energy_line.duplicate() as Line2D
		energy.name = "PiercingEnergy%d" % index
		energy.material = energy_line.material.duplicate()
		add_child(energy)
		move_child(energy, outer.get_index())
		_energy_segments.append(energy)
		var collision := CollisionShape2D.new()
		collision.name = "PiercingCollision%d" % index
		collision.shape = RectangleShape2D.new()
		collision.disabled = true
		add_child(collision)
		_collision_segments.append(collision)
	set_physics_process(false)
	_warm_up()

# Shaders compile the first time they are drawn, which froze the first beam of a run. Drawing every
# layer for one frame while the world is still behind the black fade moves that cost into loading.
func _warm_up() -> void:
	_apply_player_color()
	_update_width()
	_segments = [{"start": 0.0, "length": maxf(global_position.y - TOP_EDGE, 1.0), "width": beam_width}]
	_apply_segments()
	_segments.clear()
	impact_glow.visible = true
	_spark_probe = _create_spark_probe()
	visible = true
	queue_redraw()
	RenderingServer.frame_post_draw.connect(_end_warm_up, CONNECT_ONE_SHOT)

# Contact sparks are particles, which the engine draws as a multimesh. Real ones would stay blank here,
# because the pause during the fade holds back their first step.
func _create_spark_probe() -> MultiMesh:
	var probe := MultiMesh.new()
	probe.mesh = QuadMesh.new()
	probe.use_colors = true
	probe.use_custom_data = true
	probe.instance_count = 1
	probe.set_instance_transform_2d(0, Transform2D.IDENTITY)
	return probe

# Only draws during the warm-up: one contact spark and one line of the hit feedback.
func _draw() -> void:
	if _spark_probe:
		draw_multimesh(_spark_probe, null)
		draw_line(Vector2.ZERO, Vector2.UP, PLAYER_ONE_COLOR, 1.0)

func _end_warm_up() -> void:
	_spark_probe = null
	queue_redraw()
	impact_glow.visible = active and not _contacts.is_empty()
	visible = active

func activate(p_player_id: String, p_damage: float, p_overdrive: bool) -> void:
	player_id = p_player_id
	damage = p_damage
	overdrive = p_overdrive
	_damage_accumulator = 0.0
	_impact_target = null
	active = true
	_flow_time = 0.0
	for line in _outer_segments:
		(line.material as ShaderMaterial).set_shader_parameter("frame_index", 0.0)
	_apply_player_color()
	_update_width()
	_update_geometry()
	visible = true
	if beam_audio.stream != null and not beam_audio.playing:
		var sfx := get_node("/root/Sfx")
		beam_audio.stream = sfx.resolve(loop_sound)
		# The new loop is already mixed at its game level; the old one relied on the scene volume.
		_heat_sound = not sfx.use_old_sounds
		beam_audio.volume_db = heat_volume_db.x if _heat_sound else _old_beam_volume
		beam_audio.play()
		if _heat_sound:
			hot_audio.stream = hot_loop_sound
			hot_audio.volume_db = -80.0
			hot_audio.play()
	set_physics_process(true)
	collision_shape.set_deferred("disabled", false)
	set_deferred("monitoring", true)

func deactivate() -> void:
	active = false
	_impact_target = null
	overdrive = false
	_contacts.clear()
	_segments.clear()
	_damage_accumulator = 0.0
	visible = false
	beam_audio.stop()
	hot_audio.stop()
	set_physics_process(false)
	collision_shape.set_deferred("disabled", true)
	for collision in _collision_segments: collision.set_deferred("disabled", true)
	set_deferred("monitoring", false)

func set_overdrive(enabled: bool) -> void:
	if overdrive == enabled:
		return
	overdrive = enabled
	_update_width()
	_update_geometry()

## The climb takes seconds, so following it each tick is smooth enough to never click.
func set_heat_sound(power: float) -> void:
	if not _heat_sound:
		return
	beam_audio.volume_db = lerpf(heat_volume_db.x, heat_volume_db.y, power)
	hot_audio.volume_db = heat_volume_db.y + linear_to_db(maxf(power, 0.0001))

func set_power(p_damage: float, p_width: float, p_overdrive: bool) -> void:
	damage = p_damage
	if beam_width == p_width and overdrive == p_overdrive:
		return
	beam_width = p_width
	overdrive = p_overdrive
	_update_width()

func _physics_process(delta: float) -> void:
	if not active:
		return
	_update_geometry()
	_flow_time = fmod(_flow_time + delta, FLOW_FRAME_DURATION * 4.0)
	for line in _outer_segments:
		(line.material as ShaderMaterial).set_shader_parameter("frame_index", floorf(_flow_time / FLOW_FRAME_DURATION))
	_update_pulse(delta)
	_damage_accumulator += delta
	while _damage_accumulator >= damage_interval:
		_damage_accumulator -= damage_interval
		_damage_overlaps()

func _damage_overlaps() -> void:
	_update_geometry()
	var effects := PlayerHitEffects.find_service(self)
	var hit := effects.create_hit(StringName(player_id), damage, damage, modifiers, PlayerHitSnapshot.Kind.PLASMA) if effects and not _contacts.is_empty() else null
	var changed := false
	for index in _contacts.size():
		var contact: Dictionary = _contacts[index]
		var target: Area2D = contact.target.get_ref()
		if not is_instance_valid(target) or target.get("destroyed") == true:
			continue
		var color := Color("96a5b5") if target.get("armored") == true else (PLAYER_ONE_COLOR if TeamTint.row(player_id) == 0 else PLAYER_TWO_COLOR)
		IMPACT_FEEDBACK.spawn(target.get_parent(), to_global(contact.point), color)
		PixelBurst.spawn(target.get_parent(), to_global(contact.point), PackedColorArray([PixelBurst.IVORY, color]), 12 if overdrive else 7, 140.0 if overdrive else 95.0, 0.24, PixelBurst.SPARK_LIMIT)
		if index < _segments.size() - 1:
			_spawn_pierce_spray(target.get_parent(), to_global(contact.point), color)
		if effects:
			if hit: effects.resolve_hit(hit.scaled_direct(contact.scale), target, false, to_global(contact.point))
		elif target.has_method("receive_player_hit"):
			target.receive_player_hit(damage * contact.scale, StringName(player_id), false)
		changed = changed or not is_instance_valid(target) or target.get("destroyed") == true
	if effects: effects.release_root(hit)
	if changed:
		_update_geometry()

# The beam carries on past this target: a narrow spray thrown along the beam marks the pass-through.
func _spawn_pierce_spray(parent: Node, at: Vector2, color: Color) -> void:
	var spray := PixelBurst.spawn(parent, at, PackedColorArray([PixelBurst.IVORY, color]), 6, 160.0, 0.2, PixelBurst.SPARK_LIMIT)
	if spray:
		spray.direction = Vector2.UP.rotated(global_rotation)
		spray.spread = 14.0

func _update_geometry() -> void:
	var length := maxf(global_position.y - TOP_EDGE, 1.0)
	var width := beam_width
	impact_cast.clear_exceptions()
	_impact_target = null
	_contacts.clear()
	_segments.clear()
	var previous := 0.0
	var scale_factor := 1.0
	var groups := {}
	for probe in 64:
		impact_cast.shape.size = Vector2(width * scale_factor * collision_width_multiplier, 0.1)
		var origin_blocked := _cast_first_obstacle(length)
		if not impact_cast.is_colliding():
			_segments.append({"start": previous, "length": maxf(length - previous, 0.01), "width": width * scale_factor})
			break
		var collider = impact_cast.get_collider(0)
		if collider is Area2D and collider.get("destroyed") == true:
			impact_cast.add_exception(collider)
			continue
		if not collider is Area2D:
			break
		var point := Vector2.ZERO if origin_blocked else to_local(impact_cast.get_collision_point(0))
		var distance := 1.0 if origin_blocked else clampf(-point.y, previous, length)
		var group := CombatTargeting.damage_group(collider)
		var blocking: bool = collider.get("armored") == true or not collider.has_method("can_receive_player_hit") or not collider.can_receive_player_hit()
		if not blocking and groups.has(group):
			impact_cast.add_exception(collider)
			continue
		if _impact_target == null:
			_impact_target = collider
			_impact_point = point
		_segments.append({"start": previous, "length": maxf(distance - previous, 0.01), "width": width * scale_factor})
		_contacts.append({"target": weakref(collider), "point": point, "scale": scale_factor})
		if blocking or groups.size() >= clampi(extra_targets, 0, MAX_EXTRA_TARGETS):
			break
		groups[group] = true
		impact_cast.add_exception(collider)
		previous = distance
		scale_factor *= PIERCING_RETAINED
	_apply_segments()

# Each rendered segment and its physical query use the same attenuated width.
func _apply_segments() -> void:
	for index in _outer_segments.size():
		var used := index < _segments.size()
		_outer_segments[index].visible = used
		_halo_segments[index].visible = used
		_energy_segments[index].visible = used
		_collision_segments[index].set_deferred("disabled", not (used and active))
		if not used: continue
		var segment := _segments[index]
		var points := PackedVector2Array([Vector2(0, -segment.start), Vector2(0, -segment.start - segment.length)])
		_outer_segments[index].points = points
		_halo_segments[index].points = points
		_energy_segments[index].points = points
		_outer_segments[index].width = segment.width
		_halo_segments[index].width = segment.width * 1.35
		var energy_width := roundf(segment.width * ENERGY_WIDTH_RATIO)
		_energy_segments[index].width = energy_width
		var energy_material := _energy_segments[index].material as ShaderMaterial
		energy_material.set_shader_parameter("length_px", segment.length)
		energy_material.set_shader_parameter("width_px", energy_width)
		var segment_material := _outer_segments[index].material as ShaderMaterial
		segment_material.set_shader_parameter("flow_length", segment.length * (16.0 if overdrive else 8.0) / segment.width)
		_collision_segments[index].shape.size = Vector2(segment.width * collision_width_multiplier, segment.length)
		_collision_segments[index].position = Vector2(0, -segment.start - segment.length * 0.5)

# A moving shape query can skip an obstacle already overlapping the emitter.
func _cast_first_obstacle(length: float) -> bool:
	impact_cast.target_position = Vector2.ZERO
	impact_cast.force_shapecast_update()
	if impact_cast.is_colliding():
		return true
	impact_cast.target_position = Vector2(0, -length)
	impact_cast.force_shapecast_update()
	return false

func _update_width() -> void:
	var width := beam_width
	halo_line.width = width * 1.35
	outer_line.width = width
	for line in _outer_segments:
		(line.material as ShaderMaterial).set_shader_parameter("overdrive", overdrive)
	_muzzle_light.set_radius(MUZZLE_LIGHT_RADII[int(overdrive)])
	_impact_light.set_radius(IMPACT_LIGHT_RADII[int(overdrive)])

# Overdrive pulses the halo and whitens the core so a beam about to overheat never reads as an ordinary one.
func _update_pulse(delta: float) -> void:
	_pulse_time += delta
	var wave := 0.5 + 0.5 * sin(_pulse_time * OVERDRIVE_PULSE_SPEED)
	var color := PLAYER_ONE_COLOR if TeamTint.row(player_id) == 0 else PLAYER_TWO_COLOR
	var halo_alpha := HALO_ALPHA * (lerpf(2.0, 3.2, wave) if overdrive else 1.0)
	for halo in _halo_segments: halo.modulate = Color(color, halo_alpha)
	var energy := lerpf(0.75, 1.0, wave) if overdrive else 0.0
	for line in _energy_segments:
		(line.material as ShaderMaterial).set_shader_parameter("energy", energy)
	var width := beam_width
	var flicker := 1.0 + 0.15 * sin(_pulse_time * 40.0)
	FlashDisc.set_glow_radius(muzzle_glow, width * 2.0 * flicker)
	impact_glow.visible = not _contacts.is_empty()
	_muzzle_light.energy = lerpf(1.6, 2.2, wave) if overdrive else 1.2
	_impact_light.visible = impact_glow.visible
	if impact_glow.visible:
		impact_glow.position = _contacts.back().point
		FlashDisc.set_glow_radius(impact_glow, width * (1.7 + 0.5 * wave))
		_impact_light.position = impact_glow.position.round()
		_impact_light.energy = lerpf(2.0, 2.6, wave) if overdrive else 1.5

func _apply_player_color() -> void:
	var color := PLAYER_ONE_COLOR if TeamTint.row(player_id) == 0 else PLAYER_TWO_COLOR
	var team := TeamTint.row(player_id)
	_pulse_time = 0.0
	for halo in _halo_segments: halo.modulate = Color(color.r, color.g, color.b, HALO_ALPHA)
	for line in _energy_segments:
		(line.material as ShaderMaterial).set_shader_parameter("body_color", BODY_COLORS[team])
		(line.material as ShaderMaterial).set_shader_parameter("core_color", CORE_COLORS[team])
	muzzle_glow.modulate = Color(CORE_COLORS[team], 0.8)
	impact_glow.modulate = Color(CORE_COLORS[team], 0.8)
	_muzzle_light.color = CORE_COLORS[team]
	_impact_light.color = CORE_COLORS[team]
	for line in _outer_segments:
		(line.material as ShaderMaterial).set_shader_parameter("team_row", float(team))
