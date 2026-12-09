extends Control

# The dim fades in and the PAUSED header drops into place; the tree is paused, so the tween must ignore it.
func _ready() -> void:
	var dim_alpha: float = $Dim.color.a
	$Dim.color.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property($Dim, "color:a", dim_alpha, 0.15)
	UiMotion.enter($HeaderArea, Vector2(0, -16), 0.05, 0.25)
