extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func spawn(second: bool) -> Node:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	player.set_Player_2 = second
	root.add_child(player)
	return player

func run() -> void:
	var global := root.get_node("global")
	var original: Dictionary = global.saveData.duplicate(true)
	var config: Dictionary = global.saveData.config
	for choice in ["red", "blue"]:
		config.player1_color = choice
		global.apply_ship_colors()
		for second in [false, true]:
			var row := int((choice == "blue") != second)
			var expected: ShipColor = TeamTint.SHIP_COLORS[row]
			var player := spawn(second)
			check(player.ship_sprite.texture == expected.hull, "the ship wears the chosen color")
			check(player.get_node("Visuals/Reactor/CoreParticles").color_ramp == expected.core_ramp, "the flame core matches the hull")
			check(player.get_node("Visuals/Reactor/EmberParticles").color_ramp == expected.ember_ramp, "the embers match the hull")
			check(player.team_color() == player.TEAM_COLORS[row], "weapons and effects match the hull")
			var shot: Node = load("res://scenes/player/player_shot.tscn").instantiate()
			shot.player_Id = player.id_Player
			check(shot._animation_prefix() == "player%d" % (row + 1), "shots match the hull while keeping their owner")
			shot.free()
			player.free()

	config.player1_color = "red"
	global.apply_ship_colors()
	var menu: Control = load("res://scenes/menu/menu.tscn").instantiate()
	root.add_child(menu)
	for run_mode in [menu.MODE_SOLO, menu.MODE_COOP]:
		config.player1_color = "red"
		global.apply_ship_colors()
		await menu._choose_ships(run_mode)
		await process_frame
		await process_frame
		var is_coop: bool = run_mode == menu.MODE_COOP
		var first: Button = menu.get_node(menu.BUTTON_GROUP + "/ship1")
		var second: Button = menu.get_node(menu.BUTTON_GROUP + "/ship2")
		check(root.gui_get_focus_owner() == menu.get_node(menu.BUTTON_GROUP + "/launch"), "the choice page is ready to start the run")
		check(first.visible and second.visible == is_coop, "only co-op shows the second ship")
		first.button_down.emit()
		check(config.player1_color == "blue" and first.text == ("PLAYER 1 : BLUE" if is_coop else "NOMAD : BLUE"), "the button saves and names the other color")
		check(second.text.ends_with("RED"), "the partner takes the color left free")
	menu.free()

	global.saveData = original
	global.apply_ship_colors()
	global.save_Data()
	print("Ship colors: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
