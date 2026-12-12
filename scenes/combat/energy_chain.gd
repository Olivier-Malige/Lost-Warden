extends Node2D

const SHEET := preload("res://assets/sprites/combat/energy_chain.png")
const FRAME_SECONDS := 0.06
const FRAME_COUNT := 4
const MAX_ACTIVE := 16
const BOLT_SHADER := preload("res://scenes/combat/lightning_bolt.gdshader")
const BOLT_WIDTH := 14.0
# Each jump lights up a little after the previous one, so the arc reads as travelling along the chain.
const LINK_DELAY := 0.02
static var _active := 0

var links: Array[PackedVector2Array] = []
var owner_id: StringName
var age := 0.0
var _textures: Array[AtlasTexture] = []
var _anchors: Array[Sprite2D] = []
var _lines: Array[Line2D] = []
var _cores: Array[Line2D] = []
var _sparks: Array[Line2D] = []
var _halos: Array[Line2D] = []
var _tracked_anchors: Array[Dictionary] = []
var _team_color: Color
var _revealed := 0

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
	_team_color = Color("ff5a4d") if row == 0 else Color("7ad9ff")
	for link in links:
		var start := to_local(link[0]).round()
		var finish := to_local(link[1]).round()
		# A wide soft halo under the bolt feeds the bloom pass, so the arc glows instead of reading as a thin line.
		var halo := Line2D.new()
		halo.width = 7
		halo.default_color = Color(_team_color, 0.4)
		halo.joint_mode = Line2D.LINE_JOINT_ROUND
		halo.begin_cap_mode = Line2D.LINE_CAP_ROUND
		halo.end_cap_mode = Line2D.LINE_CAP_ROUND
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		halo.material = add
		add_child(halo)
		_halos.append(halo)
		var line := Line2D.new()
		line.width = BOLT_WIDTH
		line.texture = FlashDisc.white_texture()
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		var bolt := ShaderMaterial.new()
		bolt.shader = BOLT_SHADER
		bolt.set_shader_parameter("bolt_color", _team_color)
		bolt.set_shader_parameter("width_px", BOLT_WIDTH)
		bolt.set_shader_parameter("length_px", maxf(start.distance_to(finish), 1.0))
		bolt.set_shader_parameter("seed", float(_lines.size()) * 17.0 + float(get_instance_id() % 997))
		line.material = bolt
		add_child(line)
		_lines.append(line)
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
	BloomLayer.mark(self)
	_process(0.0)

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
		_halos[index].points = points
		_sparks[index].points = points
		_anchors[index * 2].position = start
		_anchors[index * 2 + 1].position = finish

func _process(delta: float) -> void:
	age += delta
	if age >= FRAME_SECONDS * FRAME_COUNT + LINK_DELAY * maxi(links.size() - 1, 0):
		links.clear()
		_tracked_anchors.clear()
		queue_free()
		return
	_update_links()
	_reveal(age)
	for index in _lines.size():
		var link_age := age - index * LINK_DELAY
		var shown := link_age >= 0.0 and link_age < FRAME_SECONDS * FRAME_COUNT
		var frame := clampi(int(link_age / FRAME_SECONDS), 0, FRAME_COUNT - 1)
		_lines[index].visible = shown
		_halos[index].visible = shown
		_halos[index].modulate.a = clampf(1.0 - link_age / (FRAME_SECONDS * FRAME_COUNT), 0.0, 1.0)
		_sparks[index].visible = shown
		_cores[index].visible = shown and frame < 3
		_anchors[index * 2].visible = shown
		_anchors[index * 2 + 1].visible = shown
		_textures[index].region.position.x = frame * 48
		_anchors[index * 2].region_rect.position.x = frame * 48 + 32
		_anchors[index * 2 + 1].region_rect.position.x = frame * 48 + 32
		(_lines[index].material as ShaderMaterial).set_shader_parameter("fade", clampf(1.0 - link_age / (FRAME_SECONDS * FRAME_COUNT), 0.0, 1.0))

# Sparks, a flash and a short light pop at each target as the arc reaches it.
func _reveal(at_age: float) -> void:
	while _revealed < links.size() and at_age >= _revealed * LINK_DELAY:
		var hit := links[_revealed][1]
		PixelBurst.spawn(get_parent(), hit, PackedColorArray([PixelBurst.IVORY, _team_color]), 8, 90.0, 0.25, PixelBurst.SPARK_LIMIT)
		FlashDisc.spawn(get_parent(), hit, _team_color, 8.0, 0.16, FlashDisc.IMPACT_LIMIT)
		PixelLight.flash(get_parent(), hit, _team_color, 28.0, 1.2, 0.18)
		_revealed += 1
