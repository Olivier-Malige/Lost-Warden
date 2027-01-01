extends SceneTree

const TICK := 1.0 / 60.0

var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)

func _wyrm(seed_value := 1) -> Variant:
	var data = load("res://data/bosses/pyre_wyrm.tres")
	var boss = data.scene.instantiate()
	boss.boss_data = data
	var context := EnemySpawnContext.new()
	context.movement_seed = seed_value
	context.combat_id = &"wyrm"
	boss.configure_spawn(context)
	root.add_child(boss)
	boss.set_physics_process(false)
	boss.fire.set_physics_process(false)
	return boss

func _advance(boss: Variant) -> void:
	boss._physics_process(TICK)
	boss.fire._physics_process(TICK)

func _advance_until(boss: Variant, attack: int, limit := 60.0) -> bool:
	for tick in int(limit / TICK):
		if boss.attack == attack:
			return true
		_advance(boss)
	return false

func _test_selection() -> void:
	var bosses: Array[BossDefinition] = load("res://data/waves/wave_spawner_config.tres").bosses
	for seed_value in 8:
		var director := EncounterDirector.new(RunRandom.new(seed_value))
		var order: Array[StringName] = []
		for victory in 3:
			director.elapsed += 320.0
			director.state = EncounterDirector.State.REGULAR
			order.append(director.choose_boss(bosses, true).id)
			director.boss_defeated()
		_check(order == [&"dread_ark", &"pyre_wyrm", &"dread_ark"], "the wyrm is always the second boss of a run, got %s" % [order])

func _test_body_and_openings() -> void:
	var boss = _wyrm()
	_check(not boss.can_be_hurt(), "the entry is invulnerable")
	_check(_advance_until(boss, boss.Attack.OVERHEAT), "the entry ends on an overheat")
	_check(not boss.armored and boss.segments.all(func(segment): return not segment.armored), "an overheat opens the whole body")
	var bounds := Rect2(Vector2.ZERO, boss.get_viewport_rect().size)
	_check(boss.segments.all(func(segment): return bounds.has_point(segment.global_position)), "the whole body is on screen during an overheat")
	_check(boss.segments[3].receive_player_hit(5.0, &"player1") and boss.life == boss.max_life - 5.0, "an open link passes its damage to the wyrm")
	_check(_advance_until(boss, boss.Attack.CROSSING), "the first attack is a crossing")
	var open: Array = boss.segments.filter(func(segment): return not segment.armored)
	_check(boss.armored and open.size() == 8, "one link in three stays open while it attacks, the head is armored")
	var closed = boss.segments.filter(func(segment): return segment.armored)[0]
	var before: float = boss.life
	_check(not closed.receive_player_hit(5.0) and boss.life == before, "closed links stop damage")
	var torn := 0
	for tick in 1200:
		_advance(boss)
		var previous: Vector2 = boss.global_position
		for segment in boss.segments:
			var gap: float = previous.distance_to(segment.global_position)
			if gap > boss.boss_data.segment_spacing + 1.0:
				torn += 1
			previous = segment.global_position
	_check(torn == 0, "links never come apart, %d torn samples" % torn)
	boss.free()

func _test_phases() -> void:
	var boss = _wyrm()
	_advance_until(boss, boss.Attack.OVERHEAT)
	boss.segments[0].receive_player_hit(9999.0)
	_check(is_equal_approx(boss.life, boss.max_life * 0.7) and boss.phase == 0, "a burst cannot skip the first phase before its attack was seen")
	_check(_advance_until(boss, boss.Attack.TIDE) and boss.phase == 1, "the fire tide opens the second phase")
	var halves := {}
	while boss.attack == boss.Attack.TIDE:
		_advance(boss)
		if boss.fire.tide == 2:
			halves[boss.fire.tide_half] = true
			var burning: Rect2 = boss.fire.burning_rect()
			for segment in boss.segments:
				if absf(segment.global_position.x - 320.0) < 200.0 and burning.has_point(segment.global_position):
					_check(false, "the wyrm swims through the half the players are in")
	_check(halves.size() == 2, "the tide burns both halves in turn")
	boss.segments[0].receive_player_hit(9999.0)
	_check(_advance_until(boss, boss.Attack.RING) and boss.phase == 2, "the ring opens the last phase")
	var closed := false
	while boss.attack == boss.Attack.RING:
		_advance(boss)
		if boss._ring_on and not closed:
			closed = true
			_check(boss.segments.all(func(segment): return absf(segment.global_position.distance_to(boss._ring_center) - boss.boss_data.ring_radius) < 3.0), "the whole body sits on the ring when it starts firing")
	_check(closed and not boss.fire._ring_burning, "the ring closes, then its fire stops")
	boss.segments[0].receive_player_hit(9999.0, &"player1")
	_check(boss.destroyed and get_nodes_in_group("boss_death_effect").size() == 1, "the last overheat can kill it")
	boss.free()

func _run() -> void:
	var data = load("res://data/bosses/pyre_wyrm.tres")
	_check(data.is_valid(), "the wyrm data is valid")
	var invalid = data.duplicate()
	invalid.segment_count = 40
	_check(not invalid.is_valid(), "a body longer than the ring is refused")
	_test_selection()
	_test_body_and_openings()
	_test_phases()
	for effect in get_nodes_in_group("boss_death_effect"):
		effect.free()
	await process_frame
	print("Pyre Wyrm: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
