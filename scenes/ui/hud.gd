extends CanvasLayer

const PROGRESSION: ProgressionConfig = preload("res://data/progression/progression_config.tres")

var _feedback_tweens := {}
var _build_controls := {}
var _defense_controls := {}
var _level_label: Label
var _xp_bar: ProgressBar
var _xp_fill: NinePatchRect
var _shown_level := 0
var _level_tween: Tween
const FONT := preload("res://assets/fonts/slkscr.ttf")
const ART := preload("res://assets/sprites/ui/phase_3_upgrade_ui.png")
const MINI_ICONS := preload("res://assets/sprites/ui/upgrade_miniatures.png")

func _ready() -> void:
	Events.eliminations_changed.connect(_on_eliminations_changed)
	_on_eliminations_changed(global.eliminations)
	Events.run_time_changed.connect(_on_run_time_changed)
	Events.energy_changed.connect(_on_energy_changed)
	Events.beam_heat_changed.connect(_on_beam_heat_changed)
	Events.defense_state_changed.connect(_on_defense_state_changed)
	Events.build_changed.connect(_on_build_changed)
	Events.progression_changed.connect(_on_progression_changed)
	Events.upgrade_feedback_requested.connect(_on_upgrade_feedback_requested)
	Events.upgrade_selection_requested.connect(func(_id, _participants, _progression): _show_hulls(false))
	Events.upgrade_selection_finished.connect(func(_id): _show_hulls(true))
	Events.upgrade_selection_cancelled.connect(func(_id): _show_hulls(true))
	add_child(BossBanner.new())
	_play_entrance()

# At run start the side columns slide in from the screen edges, then their rows fade in one after another.
func _play_entrance() -> void:
	for side in [[get_node_or_null("LeftColumn"), -1.0], [get_node_or_null("RightColumn"), 1.0]]:
		var column: Control = side[0]
		if column == null:
			continue
		UiMotion.enter(column, Vector2(side[1] * 40.0, 0.0), 0.1, 0.3)
		var delay := 0.25
		for row in column.get_children():
			if not row is CanvasItem or not row.visible:
				continue
			row.modulate.a = 0.0
			_ui_tween().tween_property(row, "modulate:a", 1.0, 0.15).set_delay(delay)
			delay += 0.05

func _on_eliminations_changed(count: int) -> void:
	$LeftColumn/Eliminations.text = "ELIMINATIONS\n%d" % count

func _on_defense_state_changed(player_id: StringName, snapshot: Dictionary) -> void:
	var column := get_node("LeftColumn" if player_id == &"player1" else "RightColumn")
	if not _defense_controls.has(player_id):
		var new_holder := VBoxContainer.new()
		new_holder.name = "Defense" + String(player_id).capitalize().replace(" ", "")
		new_holder.add_theme_constant_override("separation", 1)
		var label := _text("", 8)
		label.name = "State"
		new_holder.add_child(label)
		var new_bar := ProgressBar.new()
		new_bar.name = "Recharge"
		new_bar.custom_minimum_size = Vector2(84, 4)
		new_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		new_bar.show_percentage = false
		for state in ["background", "fill"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("222735") if state == "background" else (Color("ff5a4d") if TeamTint.row(player_id) == 0 else Color("7ad9ff"))
			new_bar.add_theme_stylebox_override(state, style)
		new_holder.add_child(new_bar)
		var repair_label := _text("", 8)
		repair_label.name = "RepairState"
		repair_label.add_theme_color_override("font_color", Color("8ce0b0"))
		new_holder.add_child(repair_label)
		var repair_bar := new_bar.duplicate() as ProgressBar
		repair_bar.name = "RepairProgress"
		var repair_fill := StyleBoxFlat.new()
		repair_fill.bg_color = Color("8ce0b0")
		repair_bar.add_theme_stylebox_override("fill", repair_fill)
		new_holder.add_child(repair_bar)
		column.add_child(new_holder)
		var ranks := column.get_node("ranks_" + String(player_id))
		column.move_child(new_holder, ranks.get_index() + 1)
		_defense_controls[player_id] = new_holder
	var holder: VBoxContainer = _defense_controls[player_id]
	var shield_owned: bool = snapshot.rank > 0
	var repairing: bool = snapshot.get("repair_left", 0.0) > 0.0
	var repaired: bool = snapshot.get("repair_flash_left", 0.0) > 0.0
	holder.visible = snapshot.alive and (shield_owned or repairing or repaired) and (player_id == &"player1" or global.coop)
	var charging: bool = snapshot.recharge_left > 0.0
	holder.get_node("State").visible = shield_owned
	holder.get_node("State").text = "SHIELD RECHARGE" if charging else "SHIELD %d/%d" % [snapshot.charges, snapshot.maximum]
	var bar := holder.get_node("Recharge") as ProgressBar
	bar.visible = shield_owned and charging
	bar.max_value = maxf(snapshot.recharge_duration, 0.001)
	bar.value = snapshot.recharge_duration - snapshot.recharge_left
	var repair_state := holder.get_node("RepairState") as Label
	repair_state.visible = repairing or repaired
	repair_state.text = "REPAIR %.1fS" % snapshot.get("repair_left", 0.0) if repairing else "REPAIRED +1"
	var repair_bar := holder.get_node("RepairProgress") as ProgressBar
	repair_bar.visible = repairing
	repair_bar.max_value = maxf(snapshot.get("repair_duration", 0.0), 0.001)
	repair_bar.value = repair_bar.max_value - snapshot.get("repair_left", 0.0)

func _on_run_time_changed(survival_seconds: float) -> void:
	var text := "SURVIVAL\n" + global.format_survival_time(survival_seconds)
	if $RightColumn/wave.text != text:
		$RightColumn/wave.text = text

func _on_energy_changed(player_id: String, energy: int) -> void:
	var column := "LeftColumn" if player_id == "player1" else "RightColumn"
	var bar := get_node(column + "/energy_" + player_id + "/HullBar") as HullBar
	if not bar.visible:
		bar.setup(TeamTint.row(player_id))
		bar.show()
	bar.set_energy(energy)

func _on_beam_heat_changed(player_id: StringName, heat: float, full_power_heat: float, overheated: bool) -> void:
	var second := player_id == &"player2"
	var bar := get_node("RightColumn/RightSpacer/BeamBar" if second else "LeftColumn/LeftSpacer/BeamBar") as BeamBar
	if not bar.visible:
		bar.setup(TeamTint.row(player_id))
		bar.show()
	bar.set_heat(heat, full_power_heat, overheated)

# The upgrade panels carry their own hull bars and would leave the tips of these ones sticking out.
func _show_hulls(shown: bool) -> void:
	$LeftColumn/energy_player1.visible = shown
	$RightColumn/energy_player2.visible = shown
	$LeftColumn/LeftSpacer.visible = shown
	$RightColumn/RightSpacer.visible = shown

func _on_build_changed(player_id: StringName, snapshot: Dictionary) -> void:
	var column := "LeftColumn" if player_id == "player1" else "RightColumn"
	get_node(column + "/ranks_" + player_id).hide()
	var panel_name := "LeftRankPanel" if player_id == "player1" else "RightRankPanel"
	var panel := get_node_or_null(panel_name) as Panel
	if panel: panel.hide()
	var holder: VBoxContainer = _build_controls.get(player_id)
	if not _build_controls.has(player_id):
		holder = VBoxContainer.new()
		holder.name = "Build" + String(player_id).capitalize().replace(" ", "")
		holder.custom_minimum_size = Vector2(96, 76)
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		holder.add_theme_constant_override("separation", 0)
		get_node(column).add_child(holder)
		get_node(column).move_child(holder, 2)
		_build_controls[player_id] = holder
	for child in holder.get_children():
		child.hide()
		child.queue_free()
	for category in [UpgradeDefinition.Category.OFFENSIVE, UpgradeDefinition.Category.UTILITY]:
		var title := _text("OFFENSE" if category == UpgradeDefinition.Category.OFFENSIVE else "UTILITY", 8)
		holder.add_child(title)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 2)
		holder.add_child(row)
		var equipped := []
		for family in snapshot.families:
			if family.category == category: equipped.append(family)
		var capacity: int = snapshot.get("offensive_capacity", PROGRESSION.offensive_slots) if category == UpgradeDefinition.Category.OFFENSIVE else snapshot.get("utility_capacity", PROGRESSION.utility_slots)
		for index in capacity:
			var slot := TextureRect.new()
			slot.custom_minimum_size = Vector2(18, 24)
			slot.texture = _atlas(Rect2(96 if category == UpgradeDefinition.Category.OFFENSIVE else 112, 32, 16, 16))
			slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			row.add_child(slot)
			if index < equipped.size():
				var icon := TextureRect.new()
				icon.texture = equipped[index].icon
				if TeamTint.row(player_id) == 1 and icon.texture is AtlasTexture and icon.texture.atlas == MINI_ICONS:
					var team_icon := icon.texture.duplicate() as AtlasTexture
					team_icon.region = Rect2(team_icon.region.position + Vector2(0, 16), team_icon.region.size)
					icon.texture = team_icon
				icon.position = Vector2(1, 0)
				icon.size = Vector2(16, 16)
				slot.add_child(icon)
				var rank := _text(str(equipped[index].rank), 8)
				rank.position = Vector2(0, 14)
				rank.size = Vector2(18, 10)
				slot.add_child(rank)
				slot.tooltip_text = equipped[index].display_name

func _on_progression_changed(snapshot: Dictionary) -> void:
	if _level_label == null:
		var holder := VBoxContainer.new()
		holder.name = "Progression"
		holder.custom_minimum_size = Vector2(96, 28)
		holder.add_theme_constant_override("separation", 1)
		$LeftColumn.add_child(holder)
		$LeftColumn.move_child(holder, 1)
		_level_label = _text("", 12)
		holder.add_child(_level_label)
		_xp_bar = ProgressBar.new()
		_xp_bar.name = "LevelProgress"
		_xp_bar.custom_minimum_size = Vector2(84, 5)
		_xp_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_xp_bar.show_percentage = false
		var style := StyleBoxTexture.new()
		style.texture = ART
		style.region_rect = Rect2(0, 48, 8, 4)
		style.texture_margin_left = 2
		style.texture_margin_right = 2
		_xp_bar.add_theme_stylebox_override("background", style)
		# The colored fill is its own node so it can zoom on XP gain without moving the empty track.
		_xp_bar.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
		_xp_fill = NinePatchRect.new()
		_xp_fill.name = "Fill"
		_xp_fill.texture = ART
		_xp_fill.region_rect = Rect2(8, 48, 8, 4)
		_xp_fill.patch_margin_left = 2
		_xp_fill.patch_margin_right = 2
		_xp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_xp_bar.add_child(_xp_fill)
		_xp_bar.resized.connect(_sync_xp_fill)
		holder.add_child(_xp_bar)
	var level := int(snapshot.level)
	var leveled := _shown_level > 0 and level > _shown_level
	var gained: bool = not leveled and snapshot.xp > _xp_bar.value
	_shown_level = level
	_level_label.text = "LEVEL %d" % level
	_xp_bar.max_value = snapshot.next_threshold
	_xp_bar.value = snapshot.xp
	_sync_xp_fill()
	if leveled:
		_play_level_up()
	elif gained and (_level_tween == null or not _level_tween.is_running()):
		_xp_fill.scale = Vector2(1.06, 1.75)
		_xp_fill.self_modulate = Color(1.7, 1.7, 1.7)
		_level_tween = _ui_tween().set_parallel()
		_level_tween.tween_property(_xp_fill, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_level_tween.tween_property(_xp_fill, "self_modulate", Color.WHITE, 0.18)

# Matches ProgressBar's own fill width (minimum patch width plus the filled share of the rest), centered for the zoom.
func _sync_xp_fill() -> void:
	var filled := roundf(_xp_bar.ratio * (_xp_bar.size.x - 4.0))
	_xp_fill.visible = filled > 0.0
	_xp_fill.size = Vector2(filled + 4.0, _xp_bar.size.y)
	_xp_fill.pivot_offset = _xp_fill.size * 0.5

# The bar burns white and the label pops in gold; tweens keep running while the upgrade screen pauses the game.
func _play_level_up() -> void:
	if _level_tween:
		_level_tween.kill()
	_xp_fill.scale = Vector2.ONE
	_xp_fill.self_modulate = Color.WHITE
	_level_label.pivot_offset = _level_label.size * 0.5
	_level_label.scale = Vector2.ONE * 1.4
	_level_label.add_theme_color_override("font_color", Color("ffd35a"))
	_xp_bar.modulate = Color(3.0, 3.0, 3.0)
	_level_tween = _ui_tween().set_parallel()
	_level_tween.tween_property(_level_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_level_tween.tween_property(_xp_bar, "modulate", Color.WHITE, 0.45)
	_level_tween.chain().tween_callback(_level_label.add_theme_color_override.bind("font_color", Color("f3ebdd")))

func _ui_tween() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

func _text(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f3ebdd"))
	return label

func _atlas(region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ART
	texture.region = region
	return texture

func _on_upgrade_feedback_requested(player_id: String, text: String, capped: bool) -> void:
	var label := get_node_or_null("Feedback_" + player_id) as Label
	if label == null:
		return
	if _feedback_tweens.has(player_id):
		_feedback_tweens[player_id].kill()
	label.text = text
	label.modulate = Color(0.9, 0.78, 0.2) if capped else Color(0.95, 0.92, 0.87)
	label.visible = true
	label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): label.visible = false)
	_feedback_tweens[player_id] = tween
