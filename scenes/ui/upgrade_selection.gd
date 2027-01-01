class_name UpgradeSelection
extends CanvasLayer

signal closed()

const HUD := preload("res://scenes/ui/hud.gd")
const HULL_BAR := preload("res://scenes/ui/hull_bar.tscn")
const MENU_ICONS := preload("res://assets/sprites/ui/upgrade_icons_64.png")
const CONFIRM_ICON := preload("res://data/ui/confirm_icon.tres")
const MINI_ICONS := preload("res://assets/sprites/ui/upgrade_miniatures.png")
const PROGRESSION: ProgressionConfig = preload("res://data/progression/progression_config.tres")
# Icon lists follow the atlas cell order, so the retired beam_recharge keeps its cell.
const MENU_ICON_IDS: Array[StringName] = [
	&"speed", &"damage", &"fire_rate", &"orb_magnet", &"side_shot", &"energy", &"shield", &"score",
	&"beam_power", &"beam_recharge",
	&"beam_piercing", &"critical_hits",
	&"energy_chains",
	&"micro_missiles",
	&"escort_drone",
	&"orbiting_satellites",
	&"impact_explosions",
	&"reactive_armor", &"retaliation_pulse",
	&"guard_blades",
	&"ricochet",
]
const WHITE := Color("f3ebdd")
const GOLD := Color("ffd35a")
const TEAM := [Color("ff5a4d"), Color("7ad9ff")]
# Row 0: panel of each pilot. Row 1: idle, selected and ready cards of each pilot.
const FRAMES := preload("res://assets/sprites/ui/upgrade_frames.png")
const FRAME_CELL := 24.0
const CARD_OUTLINE_SHADER := preload("res://scenes/ui/upgrade_card_select.gdshader")
const OUTLINE_MARGIN := 3.0
# Holding fire confirms, so a tap or the stream of shots that opened the menu never picks a card.
const HOLD_CONFIRM_MS := 500
const STICK_PRESS := 0.5
const STICK_REARM := 0.3
const ICON_IDS: Array[StringName] = [
	&"speed", &"damage", &"fire_rate", &"orb_magnet", &"side_shot", &"energy", &"shield", &"score",
	&"piercing", &"critical_hits", &"micro_missiles", &"escort_drone", &"orbiting_satellites",
	&"impact_explosions", &"energy_chains", &"ricochet",
	&"beam_power", &"beam_recharge",
	&"beam_piercing",
	&"reactive_armor", &"retaliation_pulse",
	&"guard_blades",
]

var selection_id := 0
var participants := {}
var cursors := {}
var ready_players := {}
var opening_count := 0
var audio: UpgradeSelectionAudio
var suspended := false
var _root: Control
var _dim: ColorRect
var _flash: ColorRect
var _panels: Dictionary = {}
var _blocked: Dictionary = {}
var _stick_held: Dictionary = {}
var _holds: Dictionary = {}
var _pending := {}
var _bindings := {}
var _armed_at := 0
var _closing := false
var _tweens: Array[Tween] = []
var _title: Label
var _progress: Label
var _art: Texture2D
var _card_outline: ShaderMaterial

func _ready() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0, 0, 0, 0)
	add_child(_dim)
	_root = Control.new()
	_root.name = "Core"
	_root.size = Vector2(640, 400)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_title = MenuTitle.new()
	_title.text = "LEVEL UP"
	_title.theme_type_variation = &"Title"
	_title.position = Vector2(16, 2)
	_title.size = Vector2(608, 38)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(_title)
	_progress = _label(_root, "", Rect2(16, 42, 608, 12))
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash = ColorRect.new()
	_flash.name = "OpeningPulse"
	_flash.color = Color(GOLD, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	audio = UpgradeSelectionAudio.new()
	audio.name = "SelectionAudio"
	add_child(audio)
	if ResourceLoader.exists("res://assets/sprites/ui/phase_3_upgrade_ui.png"):
		_art = load("res://assets/sprites/ui/phase_3_upgrade_ui.png")
	Events.upgrade_choice_applied.connect(mark_ready)
	Events.energy_changed.connect(_on_energy_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	_root.position = Vector2(floorf((get_viewport().get_visible_rect().size.x - 640) * 0.5), 0)
	_dim.size = get_viewport().get_visible_rect().size
	_flash.size = _dim.size

func open(id: int, snapshots: Dictionary, progression: Dictionary, gameplay_music: AudioStreamPlayer = null) -> void:
	_kill_tweens()
	_closing = false
	selection_id = id
	participants = snapshots.duplicate(true)
	cursors.clear()
	ready_players.clear()
	_pending.clear()
	_blocked.clear()
	refresh_bindings()
	for player_id in participants:
		cursors[player_id] = 0
		ready_players[player_id] = false
		_pending[player_id] = false
	_progress.text = "LEVEL %d  /  XP %d / %d" % [progression.get("selection_level", progression.level), progression.xp, progression.next_threshold]
	if progression.get("selection_level", progression.level) != progression.level:
		_progress.text = "LEVEL %d CHOICE / RUN LEVEL %d / %d QUEUED" % [progression.selection_level, progression.level, progression.get("pending_count", 0)]
	var initial := opening_count == 0
	_armed_at = Time.get_ticks_msec() + (300 if initial else 120)
	var old_panels := _panels.values()
	_panels.clear()
	for index in 2:
		var player_id := StringName("player%d" % (index + 1))
		if participants.has(player_id):
			_build_panel(player_id, index, participants.size() == 1)
	if initial:
		opening_count += 1
		audio.begin(gameplay_music)
		_dim.color.a = 0
		_flash.color.a = 0.18
		var effect := _tween().set_parallel(true)
		effect.tween_property(_dim, "color:a", 0.65, 0.14)
		effect.tween_property(_flash, "color:a", 0.0, 0.18)
		for panel in _panels.values():
			panel.scale = Vector2(0.96, 0.96)
			panel.modulate.a = 0
			effect.tween_property(panel, "scale", Vector2.ONE, 0.18)
			effect.tween_property(panel, "modulate:a", 1.0, 0.18)
			var cards: Array = panel.get_meta("cards")
			for card_index in cards.size():
				UiMotion.enter(cards[card_index], Vector2(0, 10), 0.06 + card_index * 0.05, 0.24)
	else:
		var transition := _tween().set_parallel(true)
		for panel in old_panels:
			transition.tween_property(panel, "modulate:a", 0.0, 0.12)
		for panel in _panels.values():
			panel.modulate.a = 0
			transition.tween_property(panel, "modulate:a", 1.0, 0.12)
		transition.finished.connect(func():
			for panel in old_panels:
				if is_instance_valid(panel): panel.queue_free()
		)

func refresh_bindings() -> void:
	_stick_held.clear()
	_holds.clear()
	for player_id in participants:
		_bindings[player_id] = String(global.saveData.config.player1 if player_id == &"player1" else global.saveData.config.player2) if global.coop else "all"
		_blocked[player_id] = []
		for suffix in ["upgrade_confirm", "up", "down", "left", "right"]:
			var action := StringName(_bindings[player_id] + "_" + suffix)
			if Input.is_action_pressed(action):
				_blocked[player_id].append(action)
		if _panels.has(player_id):
			var hint := _panels[player_id].get_node_or_null("ControlsHint") as Label
			if hint: hint.text = _controls_hint(player_id)

func _controls_hint(player_id: StringName) -> String:
	if _bindings[player_id] == "all": return "ARROWS / STICK: CHOOSE\nHOLD SPACE / A: CONFIRM"
	return "STICK: CHOOSE\nHOLD A: CONFIRM" if _bindings[player_id].begins_with("gamepad") else "ARROWS: CHOOSE\nHOLD SPACE: CONFIRM"

# An unassigned controller must not turn a confirmation press into a nested pause menu.
func is_confirmation_event(event: InputEvent) -> bool:
	for prefix in ["all", "keyboard", "gamepad1", "gamepad2"]:
		if event.is_action_pressed(prefix + "_upgrade_confirm"):
			return true
	return false

func set_suspended(value: bool, menu_open := false) -> void:
	suspended = value
	visible = not menu_open

func handle_input(event: InputEvent) -> void:
	if suspended or _closing or event.is_echo():
		return
	for player_id in participants:
		for action in _blocked[player_id].duplicate():
			if event.is_action_released(action):
				_blocked[player_id].erase(action)
		var prefix: String = _bindings[player_id]
		if event.is_action_released(prefix + "_fire"):
			_cancel_hold(player_id)
		if not _can_interact(player_id):
			continue
		if event.is_action_pressed(prefix + "_fire"):
			_holds[player_id] = Time.get_ticks_msec()
			continue
		if event is InputEventJoypadMotion:
			var step := _stick_step(player_id, prefix, event)
			if step != 0:
				select_card(player_id, posmod(int(cursors[player_id]) + step, participants[player_id].offers.size()))
			continue
		if event.is_action_pressed(prefix + "_up") or event.is_action_pressed(prefix + "_left"):
			select_card(player_id, posmod(int(cursors[player_id]) - 1, participants[player_id].offers.size()))
		elif event.is_action_pressed(prefix + "_down") or event.is_action_pressed(prefix + "_right"):
			select_card(player_id, posmod(int(cursors[player_id]) + 1, participants[player_id].offers.size()))
		elif event.is_action_pressed(prefix + "_upgrade_confirm"):
			confirm_choice(selection_id, player_id, participants[player_id].offers[cursors[player_id]].id)

# One step per push, re-armed only near rest, so a stick wobbling around the deadzone cannot skip cards.
func _stick_step(player_id: StringName, prefix: String, event: InputEventJoypadMotion) -> int:
	var mine := false
	for suffix in ["up", "down", "left", "right"]:
		mine = mine or event.is_action(prefix + "_" + suffix)
	if not mine:
		return 0
	var key := "%s:%d" % [player_id, event.axis]
	var latched: int = _stick_held.get(key, 0)
	if latched != 0 and (absf(event.axis_value) < STICK_REARM or signf(event.axis_value) != latched):
		latched = 0
	var step := 0
	if latched == 0 and absf(event.axis_value) >= STICK_PRESS:
		latched = int(signf(event.axis_value))
		step = latched
	_stick_held[key] = latched
	return step

func _process(_delta: float) -> void:
	for player_id in _holds.keys():
		if not _can_interact(player_id) or not Input.is_action_pressed(StringName(_bindings[player_id] + "_fire")):
			_cancel_hold(player_id)
			continue
		var progress := clampf(float(Time.get_ticks_msec() - int(_holds[player_id])) / HOLD_CONFIRM_MS, 0.0, 1.0)
		_set_hold_fill(player_id, progress)
		if progress >= 1.0:
			_cancel_hold(player_id)
			confirm_choice(selection_id, player_id, participants[player_id].offers[cursors[player_id]].id)

func _cancel_hold(player_id: StringName) -> void:
	_holds.erase(player_id)
	_set_hold_fill(player_id, 0.0)

func _set_hold_fill(player_id: StringName, progress: float) -> void:
	if not _panels.has(player_id):
		return
	var confirm: Button = _panels[player_id].get_node("Confirm")
	var fill := confirm.get_node("HoldFill") as ColorRect
	fill.size = Vector2((confirm.size.x - 2.0) * progress, confirm.size.y - 2.0)

func _can_interact(player_id: StringName) -> bool:
	return participants.has(player_id) and not suspended and not _closing and not ready_players.get(player_id, false) and not _pending.get(player_id, false) and Time.get_ticks_msec() >= _armed_at and _blocked.get(player_id, []).is_empty() and not participants[player_id].offers.is_empty()

func select_card(player_id: StringName, index: int) -> void:
	if not _can_interact(player_id) or index < 0 or index >= participants[player_id].offers.size():
		return
	cursors[player_id] = index
	_cancel_hold(player_id)
	_refresh_panel(player_id)
	UiMotion.pop(_panels[player_id].get_meta("cards")[index], 1.04)
	audio.navigate()

func confirm_choice(id: int, player_id: StringName, upgrade_id: StringName) -> bool:
	if id != selection_id or not _can_interact(player_id):
		return false
	var found := false
	for offer in participants[player_id].offers:
		found = found or offer.id == upgrade_id
	if not found:
		return false
	_pending[player_id] = true
	Events.upgrade_choice_requested.emit(id, player_id, upgrade_id)
	return true

func mark_ready(id: int, player_id: StringName) -> void:
	if id != selection_id or not participants.has(player_id) or ready_players[player_id]:
		return
	ready_players[player_id] = true
	audio.confirm()
	_refresh_panel(player_id)

func close() -> void:
	if _closing:
		return
	_closing = true
	_kill_tweens()
	audio.finish()
	var effect := _tween().set_parallel(true)
	effect.tween_property(_root, "modulate:a", 0.0, 0.15)
	effect.tween_property(_dim, "color:a", 0.0, 0.15)
	effect.finished.connect(func(): closed.emit())

func cancel() -> void:
	_closing = true
	_kill_tweens()
	audio.finish(false)

func _build_panel(player_id: StringName, slot_side: int, solo: bool) -> void:
	var team := TeamTint.row(player_id)
	var panel_selection_id := selection_id
	var panel := Panel.new()
	panel.name = "Player%dPanel" % (slot_side + 1)
	panel.position = Vector2(16 if solo else 16 + slot_side * 310, 60)
	panel.size = Vector2(608 if solo else 298, 328)
	panel.pivot_offset = panel.size * 0.5
	panel.add_theme_stylebox_override("panel", _style(Vector2(team, 0)))
	_root.add_child(panel)
	_panels[player_id] = panel
	_label(panel, "PLAYER %d" % (slot_side + 1), Rect2(12, 7, 130, 18), &"MenuText", TEAM[team])
	_label(panel, "NOMAD", Rect2(panel.size.x - 62, 10, 50, 12)).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if participants[player_id].has("energy"):
		var hull: HullBar = HULL_BAR.instantiate()
		hull.position = Vector2(floorf((panel.size.x - hull.custom_minimum_size.x) * 0.5) if solo else 146.0, 10)
		panel.add_child(hull)
		hull.setup(team)
		hull.set_energy(participants[player_id].energy)
		hull.show()
	var build: Dictionary = participants[player_id].get("build", {})
	var family_ranks: Dictionary = build.get("ranks", {})
	var slot_index := 0
	for category in [UpgradeDefinition.Category.OFFENSIVE, UpgradeDefinition.Category.UTILITY]:
		var capacity: int = build.get("offensive_capacity", PROGRESSION.offensive_slots) if category == UpgradeDefinition.Category.OFFENSIVE else build.get("utility_capacity", PROGRESSION.utility_slots)
		var equipped := []
		for family in build.get("families", []):
			if family.category == category:
				equipped.append(family.id)
		for cell in capacity:
			var x := 12 + slot_index * 20 + (6 if category == UpgradeDefinition.Category.UTILITY else 0)
			var slot := Panel.new()
			slot.name = "BuildSlot%d" % slot_index
			slot.position = Vector2(x, 29)
			slot.size = Vector2(18, 24)
			var socket := StyleBoxTexture.new()
			socket.texture = HUD.build_slot(category)
			slot.add_theme_stylebox_override("panel", socket)
			panel.add_child(slot)
			if cell < equipped.size():
				_icon(slot, equipped[cell], Rect2(1, 0, 16, 16), false, team)
				_label(slot, str(family_ranks[equipped[cell]]), Rect2(0, 15, 18, 10)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_index += 1
	_label(panel, "OFFENSE", Rect2(12, 54, 58, 10))
	_label(panel, "UTILITY", Rect2(18 + int(build.get("offensive_capacity", PROGRESSION.offensive_slots)) * 20, 54, 58, 10))
	var cards: Array[Button] = []
	var offers: Array = participants[player_id].offers
	for index in offers.size():
		var offer: Dictionary = offers[index]
		var card := Button.new()
		card.name = "Card%d" % (index + 1)
		card.focus_mode = Control.FOCUS_NONE
		card.position = Vector2(12 + index * 196, 70) if solo else Vector2(12, 70 + index * 74)
		card.size = Vector2(188, 196) if solo else Vector2(274, 66)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.add_child(card)
		card.pressed.connect(func():
			if selection_id == panel_selection_id: select_card(player_id, index)
		)
		_icon(card, offer.id, Rect2(62, 12, 64, 64) if solo else Rect2(6, 1, 64, 64), true, team)
		var left := 12 if solo else 76
		var width := card.size.x - left - (8 if solo else 6)
		var title := _label(card, offer.display_name, Rect2(left, 78 if solo else 3, width, 36 if solo else 18), &"MenuText")
		# The longest names take two lines on the narrow solo cards.
		title.autowrap_mode = TextServer.AUTOWRAP_WORD if solo else TextServer.AUTOWRAP_OFF
		title.add_theme_constant_override("line_spacing", 0)
		title.size.x = width
		title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if solo else VERTICAL_ALIGNMENT_TOP
		var rank_text := "NEW" if offer.current_rank == 0 else "%d > %d" % [offer.current_rank, offer.next_rank]
		if offer.repeatable: rank_text = ""
		var category_color: Color = GOLD if offer.category == UpgradeDefinition.Category.OFFENSIVE else TEAM[team] if offer.category == UpgradeDefinition.Category.UTILITY else WHITE
		var category := _label(card, _category_text(offer.category), Rect2(left, 122 if solo else 50, width, 12), &"", category_color)
		category.name = "Category"
		var rank := _label(card, rank_text, Rect2(left, 122 if solo else 50, width, 12), &"", GOLD)
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_label(card, _effect_lines(offer), Rect2(left, 146 if solo else 23, width, 26))
		cards.append(card)
	panel.set_meta("cards", cards)
	var outline := ColorRect.new()
	outline.name = "SelectOutline"
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.material = _outline_material()
	panel.add_child(outline)
	panel.set_meta("outline", outline)
	var confirm := Button.new()
	confirm.name = "Confirm"
	confirm.text = "CONFIRM"
	confirm.theme_type_variation = &"ActionButton"
	confirm.icon = CONFIRM_ICON
	# Ends flush with the cards above.
	confirm.size = Vector2(116, 23)
	confirm.position = Vector2((592.0 if solo else 286.0) - confirm.size.x, 291)
	confirm.focus_mode = Control.FOCUS_NONE
	panel.add_child(confirm)
	var fill := ColorRect.new()
	fill.name = "HoldFill"
	# Added light brightens the plate up to its pressed red and leaves the label readable.
	fill.color = Color("660f15")
	fill.material = CanvasItemMaterial.new()
	fill.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fill.position = Vector2.ONE
	fill.size = Vector2.ZERO
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm.add_child(fill)
	confirm.pressed.connect(func():
		if not offers.is_empty(): confirm_choice(panel_selection_id, player_id, offers[cursors[player_id]].id)
	)
	var hint := _label(panel, _controls_hint(player_id), Rect2(12, 290, panel.size.x - 140, 26), &"Hint")
	hint.name = "ControlsHint"
	_refresh_panel(player_id)

# A repair picked here shows on the pilot's bar while the partner is still choosing.
func _on_energy_changed(player_id: String, energy: int) -> void:
	if _panels.has(StringName(player_id)):
		var hull := _panels[StringName(player_id)].get_node_or_null("HullBar") as HullBar
		if hull: hull.set_energy(energy)

func _refresh_panel(player_id: StringName) -> void:
	var team := TeamTint.row(player_id)
	var panel: Panel = _panels[player_id]
	var cards: Array = panel.get_meta("cards")
	for index in cards.size():
		var selected: bool = cursors[player_id] == index
		var style := _style(Vector2(team * 3 + ((2 if ready_players[player_id] else 1) if selected else 0), 1))
		for state in ["normal", "hover", "pressed", "disabled"]:
			cards[index].add_theme_stylebox_override(state, style)
		cards[index].disabled = ready_players[player_id]
	if not cards.is_empty():
		_place_outline(panel.get_meta("outline"), cards[cursors[player_id]], GOLD if ready_players[player_id] else TEAM[team])
	panel.get_node("Confirm").text = "READY" if ready_players[player_id] else "CONFIRM"
	panel.get_node("Confirm").disabled = ready_players[player_id]
	panel.get_node("Confirm").icon = null if ready_players[player_id] else CONFIRM_ICON

# One animated outline per panel follows the cursor; it sits just outside the card so it never covers card text.
func _place_outline(outline: ColorRect, card: Control, color: Color) -> void:
	if outline.get_parent() != card:
		if outline.get_parent():
			outline.get_parent().remove_child(outline)
		card.add_child(outline)
	outline.position = -Vector2.ONE * OUTLINE_MARGIN
	outline.size = card.size + Vector2.ONE * OUTLINE_MARGIN * 2.0
	outline.color = color
	outline.set_instance_shader_parameter(&"size_px", outline.size)

func _outline_material() -> ShaderMaterial:
	if _card_outline == null:
		_card_outline = ShaderMaterial.new()
		_card_outline.shader = CARD_OUTLINE_SHADER
	return _card_outline

func _category_text(category: UpgradeDefinition.Category) -> String:
	match category:
		UpgradeDefinition.Category.OFFENSIVE: return "OFFENSIVE"
		UpgradeDefinition.Category.UTILITY: return "UTILITY"
		UpgradeDefinition.Category.REWARD: return "RECOVERY"
	return "BONUS"

func _effect_lines(offer: Dictionary) -> String:
	match offer.id:
		&"speed": return "+15 MOVEMENT SPEED\n%d PX/S" % (180 + offer.next_value)
		&"damage": return "+25%% DIRECT DAMAGE\nx%.2f DAMAGE" % (1.0 + offer.next_value)
		&"fire_rate": return "DELAY -0.016 SEC\n%.3f SEC / SHOT" % (0.2 - offer.next_value)
		&"orb_magnet": return "+24 PX ATTRACTION\n%d PX RADIUS" % (24 + offer.next_value)
		&"side_shot":
			if offer.next_projectile_count < 4: return "2 SHOTS / %.2f DMG\nPAIRED SIDE CANNONS" % offer.next_value
			var outer_size := "SMALL" if offer.next_secondary_visual_tier == 0 else "MEDIUM" if offer.next_secondary_visual_tier < 4 else "FULL"
			return "4 SHOTS / PAIR %.2f\n%s OUTER / %.2f DMG" % [offer.next_value, outer_size, offer.next_value * offer.secondary_damage_scale]
		&"energy": return "RESTORE %d HP\nUP TO %d HP" % [roundi(offer.next_value), PROGRESSION.energy_max]
		&"shield": return "PROJECTILES ONLY / %d SHOTS\nBODY BREAKS / %.0fS RELOAD" % [roundi(offer.next_value), offer.next_recharge]
		&"reactive_armor": return "HULL HIT: REPAIR 1 HP\nAFTER %.0fS WITHOUT DAMAGE" % offer.next_interval
		&"retaliation_pulse": return "BODY CONTACT / %.1fS SAFE\n%.0f DMG / %.0fPX / %.0fS CD" % [offer.protection_duration, offer.next_value, offer.next_range, offer.next_recharge]
		&"beam_power": return "+%d%% BEAM DAMAGE\n+%.1fS AT FULL POWER" % [roundi(offer.next_value * 100.0), offer.next_interval]
		&"piercing": return "%d EXTRA TARGETS\n80%% DAMAGE RETAINED" % roundi(offer.next_value)
		&"beam_piercing": return "%d EXTRA TARGETS\n+%d%% DAMAGE / +%s%% WIDTH" % [roundi(offer.next_value), roundi(offer.next_damage_bonus * 100.0), str(snappedf(offer.next_width_bonus * 100.0, 0.1)).trim_suffix(".0")]
		&"critical_hits": return "%d%% CRITICAL CHANCE\nx2 DIRECT DAMAGE" % roundi(offer.next_value * 100.0)
		&"energy_chains": return "MAIN: %d JUMPS / %d PX\n%d%% DAMAGE / %.1f SEC" % [roundi(offer.next_value), roundi(offer.next_range), roundi(offer.secondary_damage_scale * 100.0), offer.proc_cooldown]
		&"ricochet": return "%d SHARDS / %d BOUNCES\n%d%% DMG / %d%% RETAINED" % [offer.next_projectile_count, roundi(offer.next_value), roundi(offer.secondary_damage_scale * 100), roundi(offer.secondary_damage_retention * 100)]
		&"micro_missiles": return "%d MISSILES / VOLLEY\n%.1f DMG / %.2f SEC" % [offer.next_projectile_count, offer.next_value, offer.next_interval]
		&"escort_drone": return "%d ESCORT%s ON YOUR TRAIL\n%.1f DMG / FIRES WITH YOU" % [offer.next_support_count, "S" if offer.next_support_count > 1 else "", offer.next_value]
		&"guard_blades": return "%d DMG / %.1f SEC\nREACH +%d%% / CLEAR SHOTS" % [roundi(offer.next_value), offer.next_interval, roundi(offer.next_range_bonus * 100)]
		&"orbiting_satellites": return "%d SATELLITES / %s\n%.2f DMG / %.2f SEC" % [offer.next_support_count, "BASE SIZE" if is_equal_approx(offer.next_size_scale, 1.0) else "SIZE +%d%%" % roundi((offer.next_size_scale - 1.0) * 100), offer.next_value, offer.contact_cooldown]
		&"impact_explosions":
			var radius_text := "+%d%% RADIUS" % roundi(offer.next_range_bonus * 100.0) if offer.next_range_bonus > 0.0 else "BASE BLAST"
			return "%s / AREA\n%d%% DAMAGE / %.2f SEC" % [radius_text, roundi(offer.next_value * 100.0), offer.proc_cooldown]
	return offer.description

func _icon(parent: Control, id: StringName, rect: Rect2, menu_icon := false, team := 0) -> void:
	var index := ICON_IDS.find(id)
	if _art == null or index < 0:
		return
	var texture := AtlasTexture.new()
	var menu_index := MENU_ICON_IDS.find(id)
	var cell_size := 64 if menu_icon and menu_index >= 0 else 16
	if menu_index >= 0:
		texture.atlas = MENU_ICONS if menu_icon else MINI_ICONS
		texture.region = Rect2(menu_index * cell_size, team * cell_size, cell_size, cell_size)
	else:
		texture.atlas = _art
		texture.region = Rect2((index % 8) * 16, floori(index / 8.0) * 16, 16, 16)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = rect.position
	icon.size = rect.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)

func _style(cell: Vector2) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = FRAMES
	style.region_rect = Rect2(cell * FRAME_CELL, Vector2.ONE * FRAME_CELL)
	style.set_texture_margin_all(8)
	return style

func _label(parent: Control, text: String, rect: Rect2, variation := &"", color := Color.TRANSPARENT) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	if color.a > 0.0:
		label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.text = text
	label.position = rect.position
	label.size = rect.size
	return label

func _tween() -> Tween:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tweens.append(tween)
	return tween

func _kill_tweens() -> void:
	for tween in _tweens:
		if tween.is_valid(): tween.kill()
	_tweens.clear()

func _exit_tree() -> void:
	_kill_tweens()
