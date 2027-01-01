extends SceneTree

var checks := 0
var failures := 0
var globals: Node
var events: Node

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func ship(world: Node, id: String) -> Node:
	for player in get_nodes_in_group(&"player"):
		if player.id_Player == id and world.is_ancestor_of(player) and not player.is_queued_for_deletion():
			return player
	return null

func new_world() -> Node:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	world.get_node("waveGenerator").stop_run()
	# stop_run() alone lets the opening formations start, and a stray hit would change the hull counts.
	world.get_node("waveGenerator").process_mode = Node.PROCESS_MODE_DISABLED
	return world

func frames(count: int) -> void:
	for index in count:
		await physics_frame

func kill(target: Node) -> void:
	target.defenses.grace_left = 0.0
	target.touched = false
	target.energy = 1
	target.vitals.hit()
	target.animation_player.advance(2.1)
	await frames(3)

func run() -> void:
	globals = root.get_node("global")
	events = root.get_node("Events")
	globals.saveData.config.player1 = "gamepad1"
	globals.saveData.config.player2 = "keyboard"
	globals.coop = false
	var solo := new_world()
	check(solo.revive == null, "a solo run has no revival")
	solo.free()
	globals.coop = true
	for fallen_id in ["player1", "player2"]:
		await check_revival(fallen_id)
	await check_limits()
	globals.coop = false
	print("Co-op revive: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check_revival(fallen_id: String) -> void:
	var donor_id := "player2" if fallen_id == "player1" else "player1"
	var fire := String(globals.saveData.config[fallen_id]) + "_fire"
	var donor_fire := String(globals.saveData.config[donor_id]) + "_fire"
	var world := new_world()
	var fallen := ship(world, fallen_id)
	var donor := ship(world, donor_id)
	for upgrade in [load("res://data/upgrades/foundation/damage.tres"), load("res://data/upgrades/foundation/shield.tres")]:
		check(fallen.apply_upgrade(upgrade).applied, "the build is set up")
	fallen.defenses.charges = 0
	var ranks: Dictionary = fallen.loadout.acquired_ranks.duplicate()
	Input.action_press(fire)
	await kill(fallen)
	var column := "LeftColumn" if fallen_id == "player1" else "RightColumn"
	var prompt: Control = world.get_node("hud/%s/Revive%s" % [column, fallen_id.capitalize().replace(" ", "")])
	check(world.nbr_Player == 1 and ship(world, fallen_id) == null, "the lost ship leaves the run")
	check(prompt.visible and prompt.get_node("Hold").visible, "the prompt shows in the lost pilot's column")
	var call_out: Control = world.get_node("hud/RevivePrompt")
	var button := "SPACE" if fallen_id == "player2" else "HOLD A"
	check(call_out.visible and call_out._title.text.contains(button) and call_out._title.text.contains(fallen_id.right(1)), "the playfield names the pilot and their button")
	check(call_out._title.get_minimum_size().x <= call_out.size.x, "the call fits in the playfield")
	await frames(70)
	check(world.nbr_Player == 1 and donor.energy == 3, "a trigger still held from the fight never spends hull")
	Input.action_release(fire)
	Input.action_press(donor_fire)
	await frames(70)
	Input.action_release(donor_fire)
	check(world.nbr_Player == 1, "only the lost pilot can ask for the revival")
	Input.action_press(fire)
	await frames(20)
	check(prompt.get_node("Hold").value > 0.1, "the hold fills the gauge")
	Input.action_release(fire)
	await frames(2)
	check(donor.energy == 3 and prompt.get_node("Hold").value == 0.0, "a short press costs nothing")
	Input.action_press(fire)
	await frames(55)
	Input.action_release(fire)
	var back := ship(world, fallen_id)
	check(back != null and world.nbr_Player == 2, "holding fire brings the ship back")
	check(donor.energy == 2 and back.energy == 1, "one hull cell moves from the partner to the revived ship")
	check(not prompt.visible and not call_out.visible, "the prompts leave with the revival")
	check(back.loadout.acquired_ranks == ranks and back.loadout.direct_damage_multiplier > 1.0, "the build survives")
	check(back.set_Player_2 == (fallen_id == "player2") and back.controller == globals.saveData.config[fallen_id], "the pilot keeps their ship and controller")
	check(world.progression.living_players().map(func(player): return player.id_Player) == ["player1", "player2"], "both pilots get upgrade choices again")
	check(world.hit_effects.owner_alive(StringName(fallen_id)), "the revived ship's hits count again")
	var charges: int = back.defenses.charges
	back.defenses.take_hit()
	back._hit_by_beam()
	check(back.energy == 1 and back.defenses.charges == charges, "nothing hurts a ship that has just returned")
	await frames(125)
	check(back.defenses.protection_left == 0.0 and back.get_node("Visuals").modulate.a == 1.0, "the protection ends and the blinking with it")
	# The same pilot can be lost and revived again while the partner can pay.
	back.defenses.charges = 0
	await kill(back)
	await frames(2)
	Input.action_press(fire)
	await frames(55)
	Input.action_release(fire)
	check(world.nbr_Player == 2 and donor.energy == 1, "a second revival takes the next cell")
	world.free()
	await process_frame

func check_limits() -> void:
	var world := new_world()
	var game_overs := [0]
	var count := func(): game_overs[0] += 1
	events.game_over_requested.connect(count)
	var donor := ship(world, "player1")
	await kill(ship(world, "player2"))
	donor.energy = 1
	Input.action_press("keyboard_fire")
	await frames(70)
	var prompt: Control = world.get_node("hud/RightColumn/RevivePlayer2")
	check(world.nbr_Player == 1 and donor.energy == 1, "the partner never gives the last cell")
	check(prompt.visible and not prompt.get_node("Hold").visible, "the prompt says the partner needs more hull")
	var call_out: Control = world.get_node("hud/RevivePrompt")
	check(call_out.visible and call_out._title.text.contains("NO REVIVE"), "the playfield says why nothing happens")
	await create_timer(3.0).timeout
	check(not call_out.visible and prompt.visible, "a refusal gives the playfield back to the partner")
	Input.action_release("keyboard_fire")
	donor.energy = 3
	await frames(2)
	check(call_out.visible, "the call returns as soon as the partner can pay")
	paused = true
	events.upgrade_selection_requested.emit(1, {}, {})
	check(not call_out.visible, "the call leaves room for the upgrade screen")
	Input.action_press("keyboard_fire")
	await frames(70)
	check(world.nbr_Player == 1, "a pause stops the revival")
	Input.action_release("keyboard_fire")
	paused = false
	events.upgrade_selection_finished.emit(1)
	await frames(2)
	check(call_out.visible, "the call returns after the upgrade screen")
	check(game_overs[0] == 0, "one lost ship never ends the run")
	# The partner is exploding while the lost pilot asks: too late.
	donor.energy = 1
	donor.vitals.hit()
	Input.action_press("keyboard_fire")
	await frames(70)
	check(world.nbr_Player == 1, "an exploding partner cannot pay")
	donor.animation_player.advance(2.1)
	await frames(3)
	check(world.nbr_Player == 0 and game_overs[0] == 1 and not prompt.visible and not call_out.visible, "losing both ships ends the run once")
	await frames(70)
	Input.action_release("keyboard_fire")
	check(get_nodes_in_group(&"player").is_empty(), "nobody comes back after the game over")
	events.game_over_requested.disconnect(count)
	world.free()
