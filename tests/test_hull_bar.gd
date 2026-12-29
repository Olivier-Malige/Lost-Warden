extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	var globals := root.get_node("global")
	var events := root.get_node("Events")
	root.size = Vector2i(640, 400)
	for ramp in HullBar.RAMPS + HullBar.BONUS_RAMPS:
		check(ramp[0].get_luminance() > ramp[3].get_luminance() + 0.03, "full cells stand out from empty ones")
	for row in 2:
		check(absf(HullBar.RAMPS[row][0].get_luminance() - HullBar.BONUS_RAMPS[row][0].get_luminance()) > 0.05, "bonus cells stand apart from the starting hull")
	for coop in [false, true]:
		globals.coop = coop
		var world: Node = load("res://scenes/world/world.tscn").instantiate()
		root.add_child(world)
		world.get_node("waveGenerator").stop_run()
		var bars: Array[HullBar] = [world.get_node("hud/LeftColumn/energy_player1/HullBar"), world.get_node("hud/RightColumn/energy_player2/HullBar")]
		check(bars[0].visible and bars[0].energy == HullBar.STATS.starting_energy, "the first pilot starts with their hull shown")
		check(bars[1].visible == coop, "the second bar only shows in co-op")
		for index in (2 if coop else 1):
			var bar := bars[index]
			var frame := bar.get_node("Frame").texture as AtlasTexture
			check(bar.row == index and frame.region.position.y == frame.region.size.y * index, "each bar wears its own ship color")
			for energy in [HullBar.STATS.energy_max, 1, 0]:
				events.energy_changed.emit("player%d" % (index + 1), energy)
				check(bar.energy == energy and bar.get_node("Plate/Label").text == "HULL %d/%d" % [energy, HullBar.STATS.energy_max], "the bar and its plate follow the hull")
		# Let the side columns finish sliding in.
		await create_timer(0.6).timeout
		var rails := [Rect2(0, 0, 103, 400), Rect2(537, 0, 103, 400)]
		for index in (2 if coop else 1):
			check(rails[index].encloses(bars[index].get_global_rect()), "the bar stays inside its side rail")
			var beam_bar := world.get_node(["hud/LeftColumn/LeftSpacer/BeamBar", "hud/RightColumn/RightSpacer/BeamBar"][index]) as BeamBar
			check(beam_bar.visible and rails[index].encloses(beam_bar.get_global_rect()) and beam_bar.get_global_rect().end.y <= bars[index].get_global_rect().position.y, "the beam bar sits above the hull bar without touching it")
		var holders := [world.get_node("hud/LeftColumn/energy_player1"), world.get_node("hud/RightColumn/energy_player2")]
		var ui: Node = load("res://scenes/ui/upgrade_selection.tscn").instantiate()
		root.add_child(ui)
		var offer: Dictionary = load("res://data/upgrades/foundation/energy.tres").offer_snapshot(0)
		var views := {}
		for player in world.progression.players:
			views[StringName(player.id_Player)] = {"build": player.loadout.foundation_snapshot(), "energy": 2, "offers": [offer]}
		var progress := {"level": 2, "xp": 0, "next_threshold": 21}
		events.upgrade_selection_requested.emit(1, views, progress)
		ui.open(1, views, progress)
		check(not holders[0].visible and not holders[1].visible, "the HUD bars step aside for the upgrade panels")
		for player_id in views:
			var menu_bar: HullBar = ui._panels[player_id].get_node("HullBar")
			check(menu_bar.visible and menu_bar.energy == 2, "each upgrade panel shows its pilot's hull")
			events.energy_changed.emit(String(player_id), 5)
			check(menu_bar.energy == 5, "a repair shows at once in the panel")
		events.upgrade_selection_finished.emit(1)
		check(holders[0].visible and holders[1].visible, "the HUD bars come back after the choice")
		ui.free()
		world.free()
	globals.coop = false
	print("Hull bar: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
