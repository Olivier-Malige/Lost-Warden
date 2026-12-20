extends Enemy

const SHOT_SPEED_MULTIPLIER := 0.8


func _ready() -> void:
	super._ready()
	if is_inside_tree():
		ShotTelegraph.attach(self, [$shootFrom as Node2D], $ShootTimer, ShotTelegraph.NORMAL_LEAD, 9.0)


func _on_ShootTimer_timeout() -> void:
	Sfx.play_from($sound_Shooting, &"enemy_shot")
	var origin: Vector2 = $shootFrom.global_position
	var shots := [
		_spawn_shot(preload("res://scenes/combat/interceptor_side_shot.tscn"), origin, -75.0),
		_spawn_shot(preload("res://scenes/combat/interceptor_side_shot.tscn"), origin),
		_spawn_shot(preload("res://scenes/combat/interceptor_side_shot.tscn"), origin, 125.0),
	]
	for shot in shots:
		shot.speedX *= SHOT_SPEED_MULTIPLIER
		shot.speedY *= SHOT_SPEED_MULTIPLIER
