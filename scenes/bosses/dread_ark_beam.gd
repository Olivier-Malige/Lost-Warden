extends Node2D

const TEXTURE := preload("res://assets/sprites/combat/animation_rework/dread_ark_beam_sheet.png")
const ENERGY_SHADER := preload("res://scenes/bosses/dread_ark_beam.gdshader")
# Relative to the damage lane, so the glow hugs the real hitbox instead of the wider sprite tile.
const ENERGY_WIDTH_RATIO := 1.8
const LANE_LIGHT_COLOR := Color("f05a9d")
# The lane light starts this far above the lane top so it also catches the cannon firing it.
const LANE_LIGHT_LEAD := 16.0
const LANE_LIGHT_SPREAD := 1.4

@export var offsets := PackedFloat32Array([0.0])
# Side cannons sit higher than the main muzzle, so their lanes start this far above the beam origin.
@export var side_lane_top := 0.0

var active := false
var warning := false
var width := 12.0
var central_width := 12.0
var damage_interval := 0.35
var _elapsed := 0.0
var _contact_cooldowns: Dictionary[int, float] = {}
var _energy_lines: Array[Line2D] = []
var _muzzle_glows: Array[Sprite2D] = []
var _lane_lights: Array[PixelLight] = []

func warn() -> void:
	active = false
	warning = true
	_elapsed = 0.0
	_contact_cooldowns.clear()
	hide()
	queue_redraw()

func fire() -> void:
	active = true
	warning = false
	_contact_cooldowns.clear()
	show()
	queue_redraw()

func stop() -> void:
	active = false
	warning = false
	_contact_cooldowns.clear()
	hide()

func _physics_process(delta: float) -> void:
	if not visible or get_tree().paused:
		return
	_elapsed += delta
	queue_redraw()
	if not active:
		return
	_sync_energy()
	for id in _contact_cooldowns.keys():
		_contact_cooldowns[id] -= delta
		if _contact_cooldowns[id] <= 0.0:
			_contact_cooldowns.erase(id)
	for player in get_tree().get_nodes_in_group("player"):
		if not player.has_method("_hit_something"):
			continue
		if player.get("state") != null and int(player.state) >= 2:
			continue
		var shape := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not shape or not shape.shape or shape.disabled:
			continue
		var player_rect := shape.global_transform * shape.shape.get_rect()
		for offset in offsets:
			var lane_width := central_width if is_zero_approx(offset) else width
			var top := _lane_top(offset)
			var beam_rect := Rect2(global_position + Vector2(offset - lane_width * 0.5, top), Vector2(lane_width, _length() - top))
			var defenses: Node = player.get("defenses")
			var intersects: bool = defenses.intersects_beam(beam_rect, player_rect) if defenses != null else beam_rect.intersects(player_rect)
			if intersects:
				var id := player.get_instance_id()
				if not _contact_cooldowns.has(id):
					_contact_cooldowns[id] = damage_interval
					if player.has_method("_hit_by_beam"):
						player._hit_by_beam()
					else:
						player._hit_something(1, &"dread_ark_beam")
				break

# The boss's own crackling energy shader, drawn behind the authored beam tiles; lanes follow destroyed cannons.
func _sync_energy() -> void:
	while _energy_lines.size() < offsets.size():
		var line := Line2D.new()
		line.show_behind_parent = true
		line.texture = FlashDisc.white_texture()
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		var material := ShaderMaterial.new()
		material.shader = ENERGY_SHADER
		line.material = material
		add_child(line)
		_energy_lines.append(line)
		var glow := Sprite2D.new()
		FlashDisc.setup_glow(glow)
		glow.modulate = Color("f05a9d", 0.7)
		add_child(glow)
		_muzzle_glows.append(glow)
		var light := PixelLight.create_column(LANE_LIGHT_COLOR, width * ENERGY_WIDTH_RATIO * LANE_LIGHT_SPREAD)
		add_child(light)
		_lane_lights.append(light)
		BloomLayer.mark(line)
		BloomLayer.mark(glow)
	var length := _length()
	for index in _energy_lines.size():
		var used := index < offsets.size()
		_energy_lines[index].visible = used
		_muzzle_glows[index].visible = used
		_lane_lights[index].visible = used
		if not used:
			continue
		var offset := offsets[index]
		var lane_width := central_width if is_zero_approx(offset) else width
		var energy_width := roundf(lane_width * ENERGY_WIDTH_RATIO)
		var top := _lane_top(offset)
		_energy_lines[index].points = PackedVector2Array([Vector2(offset, top), Vector2(offset, length)])
		_energy_lines[index].width = energy_width
		var material := _energy_lines[index].material as ShaderMaterial
		material.set_shader_parameter("length_px", length - top)
		material.set_shader_parameter("width_px", energy_width)
		_muzzle_glows[index].position = Vector2(offset, top)
		FlashDisc.set_glow_radius(_muzzle_glows[index], energy_width * (0.7 + 0.15 * sin(_elapsed * 30.0)))
		_lane_lights[index].position = Vector2(offset, top - LANE_LIGHT_LEAD)
		_lane_lights[index].set_column_width(energy_width * LANE_LIGHT_SPREAD)
		_lane_lights[index].energy = 1.6 + 0.3 * sin(_elapsed * 30.0)

func _lane_top(offset: float) -> float:
	return 0.0 if is_zero_approx(offset) else side_lane_top

func _length() -> float:
	return maxf(get_viewport_rect().end.y - global_position.y, 0.0)

func _draw() -> void:
	if not active:
		return
	var length := _length()
	for offset in offsets:
		var lane_width := central_width if is_zero_approx(offset) else width
		var visual_width := 32.0 * lane_width / 12.0
		var frame := int(_elapsed / 0.075) % 4
		var top := _lane_top(offset)
		for y in range(0, ceili(length - top), 64):
			var height := minf(64, length - top - y)
			draw_texture_rect_region(TEXTURE, Rect2(offset - visual_width * 0.5, top + y, visual_width, height), Rect2(frame * 32, 0, 32, height))
