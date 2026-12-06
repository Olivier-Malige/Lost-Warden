class_name UiMotion
extends RefCounted

# Shared entrance and pop animations for screens and HUD; every tween keeps running while the game is paused.

# Slides a control from an offset back to where the layout put it, fading it in on the way.
static func enter(node: CanvasItem, offset: Vector2, delay := 0.0, duration := 0.25) -> Tween:
	var rest: Vector2 = node.position
	node.position = rest + offset
	node.modulate.a = 0.0
	var tween := _tween(node).set_parallel()
	tween.tween_property(node, "position", rest, duration).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 1.0, duration * 0.6).set_delay(delay)
	return tween


# A quick swell around the control's center that settles back with a small overshoot.
static func pop(node: Control, amount := 1.06, duration := 0.16) -> Tween:
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * amount
	var tween := _tween(node)
	tween.tween_property(node, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


static func _tween(node: Node) -> Tween:
	return node.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
