class_name RepairCache
extends Area2D

## Spiked supply crate drifting through the run. Shooting it open drops repair modules, the only way to
## regain hull energy without an upgrade. Ramming it hurts like an asteroid. Enemies ignore it, but it
## soaks up their shots.

const Layers := preload("res://core/collision_layers.gd")
const MODULE_SCENE := preload("res://scenes/pickups/repair_module.tscn")
const ARRIVAL_SOUND := preload("res://assets/audio/sfx/pickups/repair_cache_arrival.wav")
const OPEN_SOUND := preload("res://assets/audio/sfx/pickups/repair_cache_open.wav")
const HALO_SHADER := preload("res://scenes/progression/xp_orb_halo.gdshader")
const AURA_RADIUS := 16.0
const BAR_SIZE := Vector2(24, 5)
const DAMAGE_FRAMES := 3
const SHAKE := 2.0
var _burst_colors := PackedColorArray([Color("72e0d1"), Color("f3ebdd"), Color("74777d")])

var armored := false
var destroyed := false
var life := 16.0
var max_life := 16.0
## Repair modules released when the crate breaks, one hull point each; hidden until then.
var repair := 2
## Seeds the module scatter so a run replays identically.
var scatter_seed := 0
var velocity := Vector2(0.0, 26.0)
var _flash := 0.0

func _ready() -> void:
	add_to_group(&"asteroid")
	add_to_group(&"repair_cache")
	collision_layer = Layers.ASTEROID
	collision_mask = 0
	$VisibleOnScreenNotifier2D.screen_entered.connect(_on_screen_entered, CONNECT_ONE_SHOT)
	$VisibleOnScreenNotifier2D.screen_exited.connect(_on_screen_exited)
	_add_aura()

# An ember take on the XP halo: the crate is a hazard until it breaks, only its cyan core hints at the reward.
func _add_aura() -> void:
	var aura := Sprite2D.new()
	aura.name = "Aura"
	aura.z_index = -1
	aura.modulate = Color(1.8, 1.8, 1.8)
	aura.texture = FlashDisc.white_texture()
	aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var aura_material := ShaderMaterial.new()
	aura_material.shader = HALO_SHADER
	aura_material.set_shader_parameter(&"outer_color", Color("e15a43"))
	aura_material.set_shader_parameter(&"inner_color", Color("ff9d32"))
	aura_material.set_shader_parameter(&"pulse_period", 1.6)
	aura.material = aura_material
	add_child(aura)
	move_child(aura, 0)
	FlashDisc.set_glow_radius(aura, AURA_RADIUS)

func setup(health: float, drift: Vector2, repair_amount := 2, seed_value := 0) -> void:
	life = health
	max_life = health
	velocity = drift
	repair = repair_amount
	scatter_seed = seed_value
	queue_redraw()

# The bar tells players the crate breaks; how many modules it holds stays a surprise.
func _draw() -> void:
	if destroyed:
		return
	var bar := Rect2(Vector2(-BAR_SIZE.x * 0.5, -19.0), BAR_SIZE)
	draw_rect(bar, Color("74777d"))
	draw_rect(bar.grow(-1.0), Color("06070c"))
	var fill := bar.grow(-1.0)
	fill.size.x *= clampf(life / max_life, 0.0, 1.0)
	draw_rect(fill, Color("72e0d1"))

func _physics_process(delta: float) -> void:
	if destroyed:
		return
	position += velocity * delta
	_flash = maxf(_flash - delta * 6.0, 0.0)
	$Sprite.modulate = Color.WHITE.lerp(Color(2.0, 2.0, 2.0), _flash)
	$Sprite.position.x = roundf(sin(_flash * TAU * 2.0) * _flash * SHAKE)

func get_combat_identity() -> StringName:
	return StringName("repair_cache_%d" % get_instance_id())

func player_damage_group() -> Node:
	return self

func can_receive_player_hit() -> bool:
	return not destroyed and is_inside_tree() and not is_queued_for_deletion()

func receive_player_hit(amount: float, _owner_id: StringName = &"", _impact_feedback := true) -> bool:
	if not is_finite(amount) or amount <= 0.0 or not can_receive_player_hit():
		return false
	life -= amount
	_flash = 1.0
	_show_damage()
	queue_redraw()
	if life <= 0.0:
		_break_open()
	return true

# Cracks spread as the crate weakens, so players see that shooting it works.
func _show_damage() -> void:
	$Sprite.frame = clampi(int((1.0 - life / max_life) * DAMAGE_FRAMES), 0, DAMAGE_FRAMES - 1)

# Enemy shots call this on anything in the asteroid group; the crate blocks them unharmed.
func _hit_something(_damage: float = 0.0, _feedback := true) -> void:
	pass

func _break_open() -> void:
	destroyed = true
	get_node("/root/Events").repair_cache_opened.emit()
	queue_redraw()
	$CollisionShape2D.set_deferred("disabled", true)
	set_deferred("monitorable", false)
	$Sprite.visible = false
	$Aura.visible = false
	FlashDisc.spawn(get_parent(), global_position, Color("72e0d1"), 22.0, 0.2)
	PixelBurst.spawn(get_parent(), global_position, _burst_colors, 14, 110.0, 0.35)
	get_node("/root/Sfx").play(OPEN_SOUND, &"repair_cache", global_position)
	call_deferred("_release_module")

func _release_module() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = scatter_seed
	for index in repair:
		var module := MODULE_SCENE.instantiate()
		module.position = position + Vector2(random.randf_range(-6.0, 6.0), random.randf_range(-4.0, 4.0))
		module.amount = 1
		get_parent().add_child(module)
		module.launch(Vector2.UP.rotated(random.randf_range(-1.4, 1.4)) * random.randf_range(40.0, 90.0))
	queue_free()

func _on_screen_entered() -> void:
	get_node("/root/Sfx").play(ARRIVAL_SOUND, &"repair_arrival", global_position)

func _on_screen_exited() -> void:
	if not destroyed:
		queue_free()
