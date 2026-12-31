extends Enemy


func _ready() -> void:
	super._ready()
	if is_inside_tree():
		ShotTelegraph.attach(self, [$shootFrom as Node2D], $shootTimer)


func shoot() -> void:
	_spawn_shot(preload("res://scenes/combat/tie_shot.tscn"), $shootFrom.global_position)
	Sfx.play_from($sound_Shooting, &"enemy_shot")

func _on_shootTimer_timeout() -> void:
	shoot()
