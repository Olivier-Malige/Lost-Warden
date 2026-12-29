extends SceneTree

const CATALOG := preload("res://data/upgrades/foundation_catalog.tres")
const MINI := preload("res://assets/sprites/ui/upgrade_miniatures.png")
var checks := 0
var failures := 0
var main: Node
var world: Node

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func definition(id: StringName) -> UpgradeDefinition:
	for entry in CATALOG.upgrades:
		if entry.id == id: return entry
	return null

func start_world() -> void:
	main._show_world_screen()
	world = main.get_node("world")
	world.get_node("waveGenerator").stop_run()
	for player in world.progression.players:
		player.set_physics_process(false)

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_webp(ProjectSettings.globalize_path("res://phase3_beam_upgrades_%s.webp" % label), true) == OK, "beam upgrade capture must save")

func run() -> void:
	var globals := root.get_node("global")
	var events := root.get_node("Events")
	globals.coop = true
	globals.Debug = false
	globals.saveData.config.fullscreen = false
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	main.get_node("loader/Timer").stop()
	main.get_node("loader").free()
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(640, 400)
	start_world()
	var p1: Variant = world.progression.players[0]
	var p2: Variant = world.progression.players[1]
	check(p1.apply_upgrade(definition(&"beam_power")).applied, "live player must accept the beam power upgrade")
	check(is_equal_approx(p1.loadout.beam_damage_multiplier, 1.25), "beam power raises the beam damage")
	check(world.get_node("hud/LeftColumn").find_child("plasma*", false, false) == null, "the HUD has no plasma gauge")
	check(is_equal_approx(p2.loadout.beam_damage_multiplier, 1.0), "personal beam power must not alter the partner")
	p1._update_beam(true)
	check(p1.beam_active and not p1.continuous_beam.overdrive, "the beam starts cold, outside its red zone")
	check(is_equal_approx(p1._current_move_speed(), maxf(p1.loadout.move_speed() * p1.STATS.beam_speed_multiplier.x - p1.malusSpeed, 0.0)), "the beam slows the ship")
	p1._update_beam(true)
	check(p1.beam_active, "a held beam keeps firing")
	p1._stop_beam()
	for rank in [2, 3]:
		check(p1.apply_upgrade(definition(&"beam_power")).rank == rank, "live beam power ranks must progress to their cap")
	check(p1.apply_upgrade(definition(&"beam_power")).capped, "live capped beam power must not change its total")
	check(p1.apply_upgrade(definition(&"damage")).applied and p1.apply_upgrade(definition(&"fire_rate")).applied and not p1.apply_upgrade(definition(&"speed")).applied, "beam power must participate in the three-utility capacity rule")
	check(p1.apply_upgrade(definition(&"side_shot")).applied and p2.apply_upgrade(definition(&"beam_power")).applied, "offensive and partner upgrades must retain independent slots")
	p1._update_beam(true)
	check(is_equal_approx(p1.continuous_beam.damage, (p1.STATS.beam_damage + p1.loadout.damage_bonus) * 1.75 * p1.STATS.beam_damage_scale.x), "beam power multiplies the beam damage, damage bonus included")
	p1._stop_beam()
	for frame in 2: await process_frame
	var hud := world.get_node("hud")
	for id in [&"player1", &"player2"]:
		var row: HBoxContainer = hud._build_controls[id].get_child(3)
		var icon: TextureRect = row.get_child(0).get_child(0)
		check(icon.texture.atlas == MINI and icon.texture.region.size == Vector2(16, 16) and icon.texture.region.position.y == (16 if id == &"player2" else 0), "HUD miniatures must match the Nomad effect atlas and their owner's team row")
	await capture("hud")
	var snapshot: Dictionary = p1.get_debug_snapshot()
	check(is_equal_approx(snapshot.beam_damage, (p1.STATS.beam_damage + p1.loadout.damage_bonus) * 1.75), "inspector snapshots must report the reference beam damage")
	world.queue_free()
	for frame in 3: await process_frame
	start_world()
	p1 = world.progression.players[0]
	p2 = world.progression.players[1]
	check(is_equal_approx(p1.loadout.beam_damage_multiplier, 1) and p1.loadout.acquired_ranks.is_empty(), "new runs must reset beam power and all acquired ranks")
	var participants := {}
	var random := RunRandom.new(882)
	var preview := UpgradeTable.new()
	for id in [&"beam_power", &"beam_piercing", &"side_shot", &"score"]: preview.upgrades.append(definition(id))
	for player in [p1, p2]:
		player.apply_upgrade(definition(&"beam_power"))
		player.apply_upgrade(definition(&"beam_piercing"))
		var build: Dictionary = player.loadout.foundation_snapshot()
		var hand := preview.generate_offers(build, {"energy": 12, "shield": 3}, random.upgrades, world.progression.CONFIG, true)
		participants[StringName(player.id_Player)] = {"build": build, "offers": hand.offers}
	events.upgrade_selection_requested.emit(990001, participants, {"level": 2, "xp": 0, "next_threshold": 13})
	await create_timer(0.34).timeout
	var ui: Variant = main._selection
	for id in [&"player1", &"player2"]:
		var cards: Array = ui._panels[id].get_meta("cards")
		check(cards.size() == 3, "new beam families must be offered together with eligible weapons")
		for card in cards:
			check(card.get_node("Icon").texture.region.size == Vector2(64, 64), "beam offers must use complete native effect illustrations")
		var miniature: TextureRect = ui._panels[id].get_node("BuildSlot4/Icon")
		check(miniature.texture.atlas == MINI, "menu utility miniatures must use the same dedicated atlas as the HUD")
	await capture("choices")
	main._cancel_selection()
	await create_timer(0.2).timeout
	main.queue_free()
	await create_timer(0.1).timeout
	print("Beam upgrades: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
