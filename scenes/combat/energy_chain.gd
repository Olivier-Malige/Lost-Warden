extends Node2D

const SHEET := preload("res://assets/sprites/combat/energy_chain.png")
const FRAME_SECONDS := 0.06
const FRAME_COUNT := 4
const MAX_ACTIVE := 16
const BOLT_SHADER := preload("res://scenes/combat/lightning_bolt.gdshader")
const BOLT_WIDTH := 14.0
static var _active := 0

var links: Array[PackedVector2Array] = []
var owner_id: StringName
var age := 0.0
var _textures: Array[AtlasTexture] = []
var _anchors: Array[Sprite2D] = []
var _lines: Array[Line2D] = []
var _cores: Array[Line2D] = []
var _sparks: Array[Line2D] = []
var _tracked_anchors: Array[Dictionary] = []

func configure(segments: Array[PackedVector2Array], player_id: StringName, tracked: Array[Dictionary] = []) -> void:
	links.assign(segments.duplicate(true))
	owner_id = player_id
	_tracked_anchors.assign(tracked.duplicate(true))

func _enter_tree() -> void:
	_active += 1

func _exit_tree() -> void:
	_active -= 1

func _ready() -> void:
	if _active > MAX_ACTIVE:
		set_process(false)
		queue_free()
		return
	add_to_group(&"energy_chain")
	z_index = 7
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var row := 16 if owner_id == &"player2" else 0
	for link in links:
		var start := to_local(link[0]).round()
		var finish := to_local(link[1]).round()
		var team_color := Color("ff5a4d") if row == 0 else Color("7ad9ff")
		var line := Line2D.new()
		line.width = BOLT_WIDTH
		line.texture = FlashDisc.white_texture()
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		var bolt := ShaderMaterial.new()
		bolt.shader = BOLT_SHADER
		bolt.set_shader_parameter("bolt_color", team_color)
		bolt.set_shader_parameter("width_px", BOLT_WIDTH)
		bolt.set_shader_parameter("length_px", maxf(start.distance_to(finish), 1.0))
		bolt.set_shader_parameter("seed", float(_lines.size()) * 17.0 + float(get_instance_id() % 997))
		line.material = bolt
		add_child(line)
		_lines.append(line)
		PixelBurst.spawn(get_parent(), link[1], PackedColorArray([PixelBurst.IVORY, team_color]), 8, 90.0, 0.25, PixelBurst.SPARK_LIMIT)
		FlashDisc.spawn(get_parent(), link[1], team_color, 8.0, 0.16, FlashDisc.IMPACT_LIMIT)
		var core := Line2D.new()
		core.width = 1
		core.default_color = Color("fff8e8")
		add_child(core)
		_cores.append(core)
		var sparks := Line2D.new()
		sparks.width = 8
		sparks.default_color = Color.WHITE
		sparks.texture_mode = Line2D.LINE_TEXTURE_TILE
		var texture := AtlasTexture.new()
		texture.atlas = SHEET
		texture.region = Rect2(0, row, 32, 8)
		_textures.append(texture)
		sparks.texture = texture
		add_child(sparks)
		_sparks.append(sparks)
		for at in [start, finish]:
			var anchor := Sprite2D.new()
			anchor.texture = SHEET
			anchor.region_enabled = true
			anchor.region_rect = Rect2(32, row, 16, 16)
			anchor.position = at
			add_child(anchor)
			_anchors.append(anchor)
	_update_links()

# Visual attachment never reacquires targets or changes the already resolved damage path.
func _update_links() -> void:
	for index in links.size():
		var link := links[index]
		for endpoint in 2:
			var anchor_index := index + endpoint
			if anchor_index >= _tracked_anchors.size():
				continue
			var anchor := _tracked_anchors[anchor_index]
			var target: Node2D = anchor.target.get_ref()
			if is_instance_valid(target) and target.is_inside_tree() and not target.is_queued_for_deletion():
				link[endpoint] = target.to_global(anchor.offset)
		links[index] = link
		var start := to_local(link[0]).round()
		var finish := to_local(link[1]).round()
		var direction := finish - start
		var normal := direction.normalized().orthogonal()
		var points := PackedVector2Array([start, (start + direction * 0.25 + normal * 3).round(), (start + direction * 0.5 - normal * 3).round(), (start + direction * 0.75 + normal * 2).round(), finish])
		_lines[index].points = points
		(_lines[index].material as ShaderMaterial).set_shader_parameter("length_px", maxf(start.distance_to(finish), 1.0))
		_cores[index].points = points
		_sparks[index].points = points
		_anchors[index * 2].position = start
		_anchors[index * 2 + 1].position = finish

func _process(delta: float) -> void:
	age += delta
	var index := int(age / FRAME_SECONDS)
	if index >= FRAME_COUNT:
		links.clear()
		_tracked_anchors.clear()
		queue_free()
		return
	_update_links()
	for texture in _textures:
		texture.region.position.x = index * 48
	for anchor in _anchors:
		anchor.region_rect.position.x = index * 48 + 32
	for line in _lines:
		(line.material as ShaderMaterial).set_shader_parameter("fade", 1.0 - age / (FRAME_SECONDS * FRAME_COUNT))
	for core in _cores:
		core.visible = index < 3
