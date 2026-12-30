extends SceneTree

var failures := 0
var stage: Node2D


func _initialize() -> void:
	stage = Node2D.new()
	root.add_child(stage)
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func telegraph_of(enemy: Node) -> ShotTelegraph:
	for child in enemy.get_children():
		if child is ShotTelegraph:
			return child
	return null


func run() -> void:
	for kind in ["tie", "interceptor"]:
		var enemy = load("res://scenes/enemies/" + kind + ".tscn").instantiate()
		stage.add_child(enemy)
		enemy.set_physics_process(false)
		var timer: Timer = enemy._shoot_timers[0]
		var telegraph := telegraph_of(enemy)
		check(telegraph != null, kind + ": volley enemies announce their shots")
		timer.start(1.0)
		check(telegraph.progress() < 0.0, kind + ": nothing shows before the lead window")
		timer.start(ShotTelegraph.NORMAL_LEAD * 0.5)
		var left := timer.time_left
		var amount := telegraph.progress()
		telegraph._process(0.1)
		check(amount >= 0.4 and amount <= 0.6, kind + ": the cue follows the last lead seconds of the volley timer")
		check(is_equal_approx(timer.time_left, left) and not timer.is_stopped(), kind + ": the telegraph never changes the firing timer")
		check(ShotTelegraph.NORMAL_LEAD >= 0.35, "normal attacks are announced at least 0.35 s ahead")
		enemy._hit_something(enemy.life, false)
		check(telegraph.progress() < 0.0, kind + ": a destroyed ship stops announcing")
		enemy.queue_free()
	check(is_equal_approx(ShotTelegraph.lead_time(0.35, 0.56), ShotTelegraph.NORMAL_LEAD), "fast fire rates never cut a normal cue under 0.35 s")
	check(is_equal_approx(ShotTelegraph.lead_time(0.7, 0.56, ShotTelegraph.HEAVY_LEAD), ShotTelegraph.HEAVY_LEAD), "fast fire rates never cut a heavy cue under 0.6 s")
	check(is_equal_approx(ShotTelegraph.lead_time(0.6, 0.8), 0.48), "delays above the floor keep their scaled value")
	var fast := EnemySpawnContext.new()
	fast.fire_delay_multiplier = 0.56
	var fighter = load("res://scenes/enemies/tie.tscn").instantiate()
	fighter.configure_spawn(fast)
	stage.add_child(fighter)
	fighter.set_physics_process(false)
	var first_shot: Timer = fighter._shoot_timers[0]
	check(first_shot.wait_time >= ShotTelegraph.NORMAL_LEAD and first_shot.time_left >= ShotTelegraph.NORMAL_LEAD - 0.001, "a fast elite fighter's first shot still waits for the full cue")
	fighter.queue_free()
	var slow := EnemySpawnContext.new()
	slow.fire_delay_multiplier = 0.8
	var interceptor = load("res://scenes/enemies/interceptor.tscn").instantiate()
	interceptor.configure_spawn(slow)
	stage.add_child(interceptor)
	interceptor.set_physics_process(false)
	check(is_equal_approx(interceptor._shoot_timers[0].wait_time, 0.8), "timers already above the floor are not stretched")
	interceptor.queue_free()
	var elite_turret = load("res://scenes/enemies/turret.tscn").instantiate()
	elite_turret.configure_spawn(fast)
	stage.add_child(elite_turret)
	elite_turret.set_physics_process(false)
	elite_turret._patterns_started = true
	elite_turret._begin_ring_telegraph()
	check(elite_turret._attack_timer.time_left >= ShotTelegraph.HEAVY_LEAD - 0.001, "a fast elite ring volley still gets its 0.6 s heavy cue")
	elite_turret._begin_aim_telegraph()
	check(elite_turret._attack_timer.time_left >= ShotTelegraph.NORMAL_LEAD - 0.001, "a fast elite aim still gets its 0.35 s cue")
	elite_turret.stop_patterns()
	elite_turret.queue_free()
	var turret = load("res://scenes/enemies/turret.tscn").instantiate()
	stage.add_child(turret)
	turret.set_physics_process(false)
	var cue := telegraph_of(turret)
	turret._patterns_started = true
	turret._begin_aim_telegraph()
	check(cue.progress() >= 0.0 and cue._duration >= ShotTelegraph.HEAVY_LEAD, "the siege turret aim charge is announced for its whole 0.6 s window")
	turret._begin_aim_burst()
	check(cue.progress() < 0.0, "firing ends the aim cue")
	turret._begin_ring_telegraph()
	check(cue.progress() >= 0.0 and cue._radius_scale > 1.0, "the ring volley uses a wider cue")
	turret.stop_patterns()
	check(cue.progress() < 0.0, "stopping the patterns clears the cue")
	turret.queue_free()
	var carrier = load("res://scenes/enemies/mother_ship.tscn").instantiate()
	stage.add_child(carrier)
	var heavy := telegraph_of(carrier)
	check(heavy != null and heavy.lead >= ShotTelegraph.HEAVY_LEAD and heavy._muzzles.size() == 2, "the carrier fan is a heavy attack announced on both front cannons")
	var bomber = load("res://scenes/enemies/bomber.tscn").instantiate()
	stage.add_child(bomber)
	bomber.set_physics_process(false)
	bomber._begin_attack()
	var missiles := stage.get_children().filter(func(node: Node) -> bool: return node is BomberMissile)
	check(missiles.size() == 2 * BomberMissile.SALVO.size(), "the bomber drops a full salvo on each marked zone")
	check(missiles.all(func(missile: Node) -> bool: return missile.find_children("*", "CollisionObject2D").is_empty()), "bomber missiles carry no hitbox of their own")
	check(bomber.bomb_progress() >= 0.0 and is_equal_approx(bomber._left, bomber.BOMB_WIND_UP), "launching missiles keeps the strike wind-up")
	check(BomberMissile.LEAD_IMPACT.debris == 0 and BomberMissile.IMPACT.debris == 0, "missile blasts throw no hull debris")
	bomber._execute()
	await process_frame
	await process_frame
	check(stage.get_children().filter(func(node: Node) -> bool: return node is BomberMissile).is_empty(), "missiles land on the strike frame")
	bomber.queue_free()
	await process_frame
	await check_charge_sound()
	print("Shot telegraph: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func charging(family := &"shot_charge") -> Array:
	return root.get_node("Sfx")._voices[family].filter(func(voice: Node) -> bool: return voice.playing)


func check_charge_sound() -> void:
	var sfx := root.get_node("Sfx")
	for duration in [0.35, 0.48, 0.6, 0.7, 0.85, 1.15, 1.2]:
		sfx._last_played.clear()
		var ticket: int = sfx.play_charge(duration, Vector2(300, 100))
		check(ticket > 0 and charging().size() == 1, "a charge plays for a %.2f s wind-up" % duration)
		var voice: AudioStreamPlayer2D = charging()[0]
		check(is_equal_approx(voice.stream.get_length() / voice.pitch_scale, duration), "the charge ends with its %.2f s wind-up" % duration)
		check(voice.pitch_scale > 0.75 and voice.pitch_scale < 1.3, "the %.2f s charge stays close to its own pitch" % duration)
		sfx.stop_held(ticket)
		check(charging().is_empty(), "a cancelled charge stops")
	sfx._last_played.clear()
	check(sfx.play_charge(0.6, Vector2(300, -40)) == 0 and charging().is_empty(), "enemies above the screen charge in silence")
	var old_ticket: int = sfx.play_charge(0.6, Vector2(300, 100))
	charging()[0].stop()
	sfx._last_played.clear()
	sfx.play_charge(0.6, Vector2(300, 100))
	sfx.stop_held(old_ticket)
	check(charging().size() == 1, "a late stop never cuts a voice taken over by another enemy")
	charging()[0].stop()
	sfx._last_played.clear()
	var tie = load("res://scenes/enemies/tie.tscn").instantiate()
	stage.add_child(tie)
	tie.set_physics_process(false)
	tie.global_position = Vector2(300, 100)
	var timer: Timer = tie._shoot_timers[0]
	var cue := telegraph_of(tie)
	cue.set_process(false)
	timer.start(1.0)
	cue._process(0.01)
	check(charging().is_empty(), "nothing plays before the lead window")
	timer.start(ShotTelegraph.NORMAL_LEAD)
	cue._process(0.01)
	var first := cue._charge_sound
	cue._process(0.01)
	check(first > 0 and cue._charge_sound == first and charging().size() == 1, "each volley charges once")
	await create_timer(0.1).timeout
	cue._process(0.01)
	timer.start(ShotTelegraph.NORMAL_LEAD)
	cue._process(0.01)
	check(cue._charge_sound > first, "a volley timer that never leaves the lead window still charges every volley")
	tie._hit_something(tie.life, false)
	cue._process(0.01)
	check(charging().is_empty(), "a destroyed ship stops its charge")
	tie.queue_free()
	sfx._last_played.clear()
	var sniper = load("res://scenes/enemies/sniper.tscn").instantiate()
	sniper.position = Vector2(300, 100)
	stage.add_child(sniper)
	sniper.set_physics_process(false)
	sniper._begin_attack()
	check(charging().size() == 1, "heavy ships charge their own wind-ups")
	sniper._destroy()
	check(charging().is_empty(), "a destroyed heavy ship stops its charge")
	sniper.queue_free()
	var diver = load("res://scenes/enemies/dive_hunter.tscn").instantiate()
	diver.position = Vector2(300, 100)
	stage.add_child(diver)
	diver.set_physics_process(false)
	diver._begin_attack()
	check(charging(&"dive_rush").size() == 1 and charging().is_empty(), "a diver revs its engine instead of charging a shot")
	check(is_equal_approx(charging(&"dive_rush")[0].pitch_scale, 1.0), "the engine keeps its pitch, so the rush lands on the dive")
	diver._execute()
	check(charging(&"dive_rush").size() == 1, "the engine carries on through the dive")
	diver._destroy()
	check(charging(&"dive_rush").is_empty(), "a destroyed diver cuts its engine")
	diver.queue_free()
	await process_frame
