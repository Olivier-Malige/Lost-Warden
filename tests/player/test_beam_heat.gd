extends SceneTree

const STATS: PlayerStats = preload("res://data/player/player_stats.tres")
const POWER: UpgradeDefinition = preload("res://data/upgrades/foundation/beam_power.tres")
const STEP := 1.0 / 60.0
var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)

func _run() -> void:
	_climb_and_overheat()
	_early_release()
	await _live_player()
	print("Beam heat: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)

func _run_heat(heat: BeamHeat, seconds: float, firing: bool) -> void:
	for step in roundi(seconds / STEP): heat.tick(STEP, firing)

func _climb_and_overheat() -> void:
	var heat := BeamHeat.new(STATS)
	_check(is_equal_approx(heat.damage_scale(), STATS.beam_damage_scale.x) and is_equal_approx(heat.speed_multiplier(), STATS.beam_speed_multiplier.x), "a cold beam is thin, weak and light")
	_run_heat(heat, STATS.beam_full_power_time * 0.5, true)
	_check(is_equal_approx(heat.power(), 0.5) and heat.damage_scale() > STATS.beam_damage_scale.x and heat.speed_multiplier() < STATS.beam_speed_multiplier.x, "power, damage and weight climb with the heat")
	_run_heat(heat, STATS.beam_full_power_time * 0.5 + 0.1, true)
	_check(heat.in_red_zone() and not heat.overheated and is_equal_approx(heat.damage_scale(), STATS.beam_damage_scale.y), "the beam peaks before it overheats")
	_run_heat(heat, STATS.beam_overheat_time - STATS.beam_full_power_time, true)
	_check(heat.overheated, "holding the beam to the limit overheats it")
	_run_heat(heat, STATS.beam_overheat_lock * 0.5, true)
	_check(heat.overheated and heat.heat < 0.7, "the lock drains even if the button stays held")
	_run_heat(heat, STATS.beam_overheat_lock * 0.5, false)
	_check(not heat.overheated and heat.heat == 0.0, "the beam is ready again once cold")
	heat.extra_time = POWER.interval_value(3)
	_run_heat(heat, STATS.beam_full_power_time + 0.05, true)
	_check(heat.in_red_zone(), "beam power never slows the climb to full power")
	_run_heat(heat, STATS.beam_overheat_time - STATS.beam_full_power_time, true)
	_check(not heat.overheated, "beam power lengthens the red zone")

func _early_release() -> void:
	var heat := BeamHeat.new(STATS)
	_run_heat(heat, 4.0, true)
	var before := heat.heat
	_run_heat(heat, 0.5, false)
	_check(heat.heat < before and heat.heat > before * 0.5 and not heat.overheated, "an early release cools the beam little by little")

func _beam_one_shots() -> Array:
	return root.get_node("Sfx")._voices[&"beam"].filter(func(voice): return voice.playing).map(func(voice): return voice.stream.resource_path.get_file())

func _end_sounds(player: Node, prefix: String) -> void:
	var sfx := root.get_node("Sfx")
	for overheat in [false, true]:
		player._start_beam()
		for voice in sfx._voices[&"beam"]: voice.stop()
		if overheat: player._overheat_beam()
		else: player._stop_beam()
		_check(_beam_one_shots() == [prefix + ("beam_overheat.wav" if overheat else "beam_stop.wav")], "a beam ends on its own stop or overheat sound, never both")
		_check(not player.continuous_beam.beam_audio.playing and not player.continuous_beam.hot_audio.playing, "both beam loops end with the beam")

func _live_player() -> void:
	root.get_node("global").coop = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	root.add_child(world)
	world.get_node("waveGenerator").stop_run()
	var player: Variant = world.progression.players[0]
	var partner: Variant = world.progression.players[1]
	for pilot in [player, partner]:
		pilot.set_physics_process(false)
		for audio in pilot.find_children("*", "AudioStreamPlayer2D", true, false): audio.stream = null
	for step in roundi(STATS.beam_overheat_time / STEP) - 2:
		player._update_beam(true)
		player._update_beam_heat(STEP)
	_check(player.beam_active and player.continuous_beam.overdrive and player.continuous_beam.beam_width == 14.0, "the red zone widens the beam and shows its hot look")
	_check(is_equal_approx(player._current_move_speed(), player.loadout.move_speed() * STATS.beam_speed_multiplier.y), "a full beam weighs the most")
	var bars: Array[BeamBar] = [world.get_node("hud/LeftColumn/LeftSpacer/BeamBar"), world.get_node("hud/RightColumn/RightSpacer/BeamBar")]
	_check(bars[0].visible and bars[1].visible and bars[0].heat == player.beam_heat.heat and bars[1].heat == 0.0, "each pilot has their own heat, shown on their own bar")
	for step in 4:
		player._update_beam(true)
		player._update_beam_heat(STEP)
	_check(player.beam_heat.overheated and not player.beam_active, "the overheat cuts the beam and a held button cannot relight it")
	_check(bars[0].overheated and bars[0].get_node("Plate/Label").text.replace("\n", "") == "OVERHEAT", "the bar announces the overheat")
	_check(is_equal_approx(player._current_move_speed(), player.loadout.move_speed()), "the overheat gives the ship its speed back")
	for step in roundi(STATS.beam_overheat_lock / STEP) + 1:
		player._update_beam(true)
		player._update_beam_heat(STEP)
	_check(player.beam_active and player.continuous_beam.beam_width == 4.0, "a held button relights a cold beam after the lock")
	player._stop_beam()
	player.apply_upgrade(POWER)
	player._update_beam_heat(STEP)
	_check(bars[0].full_power < bars[1].full_power, "beam power widens the red zone on its own bar")
	_end_sounds(player, "")
	_end_sounds(partner, "player2_")
	player.cool_beam()
	_check(bars[0].heat == 0.0, "a lost ship leaves a cold bar")
	world.free()
	await process_frame
