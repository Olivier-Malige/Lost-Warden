extends Sprite2D

const SHEETS := [
	preload("res://assets/sprites/player/weapons/micro_missile_impact_red.png"),
	preload("res://assets/sprites/player/weapons/micro_missile_impact_blue.png"),
]
const FRAME_ENDS := [0.03, 0.07, 0.11, 0.16, 0.21]
const MAX_ACTIVE := 24
static var _active := 0
static var _rng := RandomNumberGenerator.new()
var age := 0.0
var team := 0

static func spawn(parent: Node, at: Vector2, player_id: StringName) -> void:
	if _active >= MAX_ACTIVE:
		return
	var effect := new()
	effect.team = 1 if player_id == &"player2" else 0
	parent.add_child(effect)
	effect.global_position = at.round()

func _enter_tree() -> void:
	_active += 1

func _exit_tree() -> void:
	_active -= 1

func _ready() -> void:
	add_to_group(&"micro_missile_impact")
	texture = SHEETS[team]
	hframes = FRAME_ENDS.size()
	# A random quarter turn and mirror keep a missile salvo from stamping identical pops.
	rotation = _rng.randi_range(0, 3) * PI * 0.5
	flip_h = _rng.randf() < 0.5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 8

func _process(delta: float) -> void:
	age += delta
	var index := 0
	while index < FRAME_ENDS.size() and age >= FRAME_ENDS[index]:
		index += 1
	if index >= FRAME_ENDS.size():
		queue_free()
	else:
		frame = index
