extends Control


func _ready() -> void:
	if $music.stream:
		$music.stream.loop = true

	game_over()
	var rec: Dictionary = global.saveData.coop if global.coop else global.saveData.solo
	$Center/Panel/Margin/Content/BestScore.set_text("HISCORE : " + str(rec.hiscore))
	$Center/Panel/Margin/Content/HigherWave.set_text("BEST SURVIVAL : " + global.format_survival_time(rec.get("bestTime", 0)))
	$Center/Panel/Margin/Content/wave.set_text("SURVIVAL : " + global.format_survival_time(global.survival_time))
	$Center/Panel/Margin/Content/Score.set_text("SCORE : " + str(global.score))
	$Center/Panel/Margin/Content.modulate.a = 0.0
	call_deferred("_play_entrance")

# The title stamps down, then the stats appear one by one, all inside the 750 ms input lock.
# Deferred so the title has its laid-out size before the pivot is taken.
func _play_entrance() -> void:
	var content: Control = $Center/Panel/Margin/Content
	content.modulate.a = 1.0
	var title: Control = content.get_node("GameOver")
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(1.8, 1.8)
	title.modulate.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	tween.tween_property(title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(title, "modulate:a", 1.0, 0.12)
	var delay := 0.3
	for row in content.get_children():
		if row == title or not row is Control:
			continue
		row.modulate.a = 0.0
		tween.tween_property(row, "modulate:a", 1.0, 0.12).set_delay(delay)
		delay += 0.08

func game_over() -> void:
	global.update_Data()
