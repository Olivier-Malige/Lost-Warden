class_name RunWarmUp
extends SubViewport

## Shaders compile the first time they are drawn, which froze the screen in the dark for over a second before
## the first run. Playing a few frames of a throwaway world off screen moves that cost to the first loader frame,
## which looks the same as the boot splash.

## Lights, blur and particles each need their own frame before they are drawn.
const FRAMES := 5

var _frames := 0

func _ready() -> void:
	name = "RunWarmUp"
	size = Vector2i(640, 400)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_2d = World2D.new()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	# A spawner that believes it already started leaves the world empty and announces no encounter.
	world.get_node("waveGenerator")._started = true
	add_child(world)
	world.play_intro().muted = true

func _process(_delta: float) -> void:
	_frames += 1
	if _frames > FRAMES:
		queue_free()
