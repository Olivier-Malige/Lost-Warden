extends Control

const GOLD := Color("ffd35a")
const COUNT_DELAY := 0.35
const COUNT_DURATION := 0.6

var _new_hiscore := false
var _new_best_time := false

@onready var _content: Control = $Center/Panel/Margin/Content
@onready var _score: Label = $Center/Panel/Margin/Content/Score/Value
@onready var _record: Control = $Center/Panel/Margin/Content/Record


func _ready() -> void:
	if $music.stream:
		$music.stream.loop = true

	var record: Dictionary = global.saveData.coop if global.coop else global.saveData.solo
	var old_score := int(record.hiscore)
	var old_time := int(record.get("bestTime", 0))
	global.update_Data()
	_new_hiscore = int(record.hiscore) > old_score
	_new_best_time = int(record.bestTime) > old_time
	_score.text = str(global.score)
	# A beaten record shows the one it replaces, since the run already displays the new one.
	var score_beaten := _new_hiscore and old_score > 0
	_content.get_node("BestScore").text = "PREVIOUS HISCORE : %d" % old_score if score_beaten else "HISCORE : %d" % record.hiscore
	var time_beaten := _new_best_time and old_time > 0
	_content.get_node("Times/Run/Value").text = global.format_survival_time(global.survival_time)
	_content.get_node("Times/Best/Caption").text = "PREVIOUS BEST" if time_beaten else "BEST SURVIVAL"
	_content.get_node("Times/Best/Value").text = global.format_survival_time(old_time if time_beaten else int(record.bestTime))
	_record.visible = _new_hiscore or _new_best_time
	_record.get_node("Label").text = "NEW HISCORE" if _new_hiscore else "NEW BEST SURVIVAL"
	for side in ["TrophyLeft", "TrophyRight"]:
		_content.get_node("Score/" + side).visible = _new_hiscore
	if _new_best_time:
		_content.get_node("Times/Run/Value").add_theme_color_override("font_color", GOLD)
	_content.modulate.a = 0.0
	call_deferred("_play_entrance")

# The title stamps down, the score counts up, then a beaten record gets its own moment.
# Deferred so every row has its laid-out size before the pivots are taken.
func _play_entrance() -> void:
	_content.modulate.a = 1.0
	var title: Control = _content.get_node("GameOver")
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(1.8, 1.8)
	title.modulate.a = 0.0
	# The final width is kept while counting, so the trophies do not drift.
	_score.custom_minimum_size.x = _score.size.x
	_score.text = "0"
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	tween.tween_property(title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(title, "modulate:a", 1.0, 0.12)
	var delay := 0.3
	for row in _content.get_children():
		if row == title:
			continue
		row.modulate.a = 0.0
		if row == _record:
			continue
		tween.tween_property(row, "modulate:a", 1.0, 0.12).set_delay(delay)
		delay += 0.06
	tween.tween_method(func(value: float) -> void: _score.text = str(roundi(value)), 0.0, float(global.score), COUNT_DURATION).set_delay(COUNT_DELAY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _record.visible:
		tween.chain().tween_callback(_celebrate)

func _celebrate() -> void:
	_record.modulate.a = 1.0
	UiMotion.pop(_record, 1.8, 0.3)
	UiMotion.pop(_content.get_node("Score" if _new_hiscore else "Times/Run"), 1.25, 0.3)
	if not EffectsQuality.reduced:
		$Burst.position = _record.get_global_rect().get_center() - global_position
		$Burst.emitting = true
	var glow := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_loops()
	glow.tween_property(_record, "self_modulate", Color(1.0, 0.82, 0.6), 0.5).set_trans(Tween.TRANS_SINE)
	glow.tween_property(_record, "self_modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE)
