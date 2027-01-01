class_name PyreWyrm
extends Enemy

## The act 2 boss: an articulated Dominion foundry warship that swims across the whole screen. This node is
## its head; the links follow the exact path the head took. Attacks are queues of small steps (move, wait,
## call), always played to the end, so the body never jumps while it is on screen.
##
## One rule to learn: what glows can be hurt, what is dark stops shots.
## Prototype: the shapes are placeholder drawings, to be replaced by Aseprite sprites.

signal defeated()
@warning_ignore("unused_signal")
signal reinforcements_requested()
signal phase_transition_started()

enum Attack { ENTERING, CROSSING, TIDE, RING, OVERHEAT }

const SEGMENT := preload("res://scenes/bosses/pyre_wyrm_segment.tscn")
const EMBER := preload("res://scenes/bosses/pyre_wyrm_ember.tscn")
const DEATH_EFFECT := preload("res://scenes/bosses/pyre_wyrm_death_effect.gd")
const HIT_SOUND := preload("res://assets/audio/sfx/enemies/dread_ark_hit.wav")
const SHOT_SOUND := preload("res://assets/audio/sfx/enemies/dread_ark_spiral_shot.wav")
const PHASE_SOUND := preload("res://assets/audio/sfx/enemies/dread_ark_phase.wav")
const RUSH_SOUND := preload("res://assets/audio/sfx/enemies/dive_rush.wav")
const OVERHEAT_SOUND := preload("res://assets/audio/sfx/player/beam_overheat.wav")
const ATTACKS := [[Attack.CROSSING], [Attack.TIDE, Attack.CROSSING], [Attack.RING, Attack.TIDE]]
const TRAIL_STEP := 3.0
## Off screen, the head stops this far past the edge.
const MARGIN := 40.0
## The muzzles of the next ring volley light up this long before it: the shots start close to the players.
const RING_CUE := 0.4
const TOP_ROW := 72.0
const SECOND_ROW := 126.0
const PLATE := Color("222735")
const PLATE_LIGHT := Color("464a52")
const BONE := Color("b8b6ae")
const OUTLINE := Color("06070c")
# Outline of the open vents, then their core: the forge runs hotter with every phase.
const HEAT := [[Color("9c2020"), Color("ff6842")], [Color("e15a43"), Color("ffe6a0")], [Color("ffe6a0"), Color("fff8e8")]]

var boss_data: PyreWyrmDefinition
var run_coop := false
var can_launch_reinforcements: Callable
var phase := 0
var attack := Attack.ENTERING
var combat_active := true
var armored := true
var segments: Array[PyreWyrmSegment] = []

var _steps: Array[Dictionary] = []
var _step: Dictionary = {}
var _trail := PackedVector2Array()
var _attack_cycle := 0
var _signature_done := false
var _open_offset := 0
var _ember_left := 0.0
var _embers_on := false
var _ring_center := Vector2.ZERO
var _ring_volley_left := 0.0
var _ring_on := false
var _ring_gap := 0.0
var _ring_turn := 1.0
var _side := 1.0
var _random := RandomNumberGenerator.new()
var _death_effect: DEATH_EFFECT
var _head_flash := 0.0

@onready var fire: PyreWyrmFire = $Fire

func _ready() -> void:
	if boss_data == null or not boss_data.is_valid():
		push_error("Pyre Wyrm requires a valid PyreWyrmDefinition before entering the tree.")
		queue_free()
		return
	add_to_group("boss")
	super._ready()
	fire.damage_interval = boss_data.tide_damage_interval
	for index in boss_data.segment_count:
		var segment: PyreWyrmSegment = SEGMENT.instantiate()
		segment.name = "Segment%02d" % index
		segment.wyrm = self
		segment.index = index
		segments.append(segment)
	for index in range(segments.size() - 1, -1, -1):
		add_child(segments[index])
	_begin_entry()
	Events.boss_health_changed.emit(life, max_life, phase + 1)

func _apply_definition() -> void:
	super._apply_definition()
	life = boss_data.health * (boss_data.coop_health_multiplier if run_coop else 1.0)

func _initialize_movement() -> void:
	_random.seed = _spawn_context.movement_seed

func _play_spawn_animation() -> void:
	pass

func get_attack_pattern_name() -> String:
	return "%d steps left" % _steps.size()

# --- Steps -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if destroyed or not combat_active:
		return
	hitByPlayerShot = false
	_advance_step(delta)
	_place_body()
	_fire_embers(delta)
	_fire_ring(delta)
	if _head_flash > 0.0:
		_head_flash = maxf(_head_flash - delta * 8.0, 0.0)
	queue_redraw()

func _advance_step(delta: float) -> void:
	while delta > 0.0:
		if _step.is_empty():
			if _steps.is_empty():
				_next_attack()
			_step = _steps.pop_front()
			if _step.has("call"):
				var action: Callable = _step.call
				_step = {}
				action.call()
				continue
			_step.time = 0.0
			if _step.has("points"):
				_step.curve = _curve_through(_step.points)
				_step.length = _step.curve.get_baked_length()
				_step.travelled = 0.0
		if _step.has("curve"):
			delta = _advance_move(delta)
		else:
			_step.time += delta
			if _step.time < _step.wait and not (attack == Attack.OVERHEAT and _phase_ready()):
				return
			delta = maxf(_step.time - _step.wait, 0.0)
			_step = {}

func _advance_move(delta: float) -> float:
	var speed: float = _step.speed
	_step.travelled += speed * delta
	# The warning of the next pass starts while the tail is still leaving the screen.
	if _step.has("lane") and (_step.length - _step.travelled) / speed <= boss_data.crossing_warning:
		_warn_lane(_step.lane, boss_data.crossing_warning)
		_step.erase("lane")
	var over: float = maxf(_step.travelled - _step.length, 0.0)
	var curve: Curve2D = _step.curve
	var goal := curve.sample_baked(minf(_step.travelled, _step.length))
	if goal.distance_squared_to(global_position) > 0.01:
		rotation = Vector2.DOWN.angle_to(goal - global_position)
	global_position = goal
	if _trail[-1].distance_to(goal) >= TRAIL_STEP:
		_trail.append(goal)
	if over <= 0.0:
		return 0.0
	_step = {}
	return over / speed

# Smooth path through the points, so the long body bends instead of folding.
func _curve_through(points: PackedVector2Array) -> Curve2D:
	var curve := Curve2D.new()
	for index in points.size():
		var tangent := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]) / 6.0
		curve.add_point(points[index], -tangent, tangent)
	return curve

func _place_body() -> void:
	var next := 0
	var wanted := boss_data.segment_spacing
	var travelled := 0.0
	var from := global_position
	var index := _trail.size() - 1
	while index >= 0 and next < segments.size():
		var to := _trail[index]
		var length := from.distance_to(to)
		while next < segments.size() and length > 0.0 and travelled + length >= wanted:
			var at := from.lerp(to, (wanted - travelled) / length)
			segments[next].global_position = at
			segments[next].global_rotation = Vector2.UP.angle_to(to - from)
			next += 1
			wanted += boss_data.segment_spacing
		travelled += length
		from = to
		index -= 1
	if index > 200:
		_trail = _trail.slice(index - 1)

func _move(points: Array[Vector2], speed: float, lane := Rect2()) -> void:
	var step := {"points": PackedVector2Array(points), "speed": speed}
	if lane.has_area():
		step.lane = lane
	_steps.append(step)

func _wait(seconds: float) -> void:
	_steps.append({"wait": seconds})

func _call(action: Callable) -> void:
	_steps.append({"call": action})

## Only while the whole body is off screen: lines the links up behind the head.
func _teleport(at: Vector2, direction: Vector2) -> void:
	global_position = at
	rotation = Vector2.DOWN.angle_to(direction)
	_trail = PackedVector2Array([at - direction * (boss_data.body_length() + boss_data.segment_spacing * 2.0), at])

# --- Attacks ---------------------------------------------------------------------------------------

func _begin_entry() -> void:
	# It comes from behind, on the side the players are not on.
	var center := _center_x()
	_side = -1.0 if _players_center().x > center else 1.0
	var x := center + 165.0 * _side
	_teleport(Vector2(x, _view().y + MARGIN), Vector2.UP)
	var lane := Rect2(x - 22.0, 0.0, 44.0, _view().y)
	_call(_warn_lane.bind(lane, 1.6))
	_wait(1.6)
	_call(_rush)
	var points: Array[Vector2] = [Vector2(x, _view().y + MARGIN), Vector2(x, 280.0), Vector2(x, 130.0), Vector2(x - 40.0 * _side, TOP_ROW)]
	points.append_array(_coil_points(-_side))
	_move(points, boss_data.swim_speeds[0])
	_queue_overheat()

func _next_attack() -> void:
	if _phase_ready():
		_begin_phase()
	var choices: Array = ATTACKS[phase]
	attack = choices[_attack_cycle % choices.size()]
	_attack_cycle += 1
	_open_offset = (_open_offset + 1) % boss_data.open_every
	_set_body_open(false)
	match attack:
		Attack.CROSSING:
			_queue_crossing()
		Attack.TIDE:
			_queue_tide()
		Attack.RING:
			_queue_ring()
	_call(func(): _signature_done = true)
	_queue_coil()
	_queue_overheat()

func _queue_crossing() -> void:
	# High, low, then wherever the players are left standing.
	var heights: Array[float] = [110.0, 320.0, 215.0]
	if phase > 0 or _random.randi() % 2 == 0:
		heights = [320.0, 110.0, 215.0]
	_side = signf(_random.randf() - 0.5)
	_queue_exit(_lane_at(heights[0]))
	for index in heights.size():
		_queue_pass(heights[index], _lane_at(heights[index + 1]) if index + 1 < heights.size() else Rect2())

func _queue_tide() -> void:
	_queue_exit()
	for half in [PyreWyrmFire.Half.BOTTOM, PyreWyrmFire.Half.TOP]:
		var height := 62.0 if half == PyreWyrmFire.Half.BOTTOM else _view().y - 46.0
		_call(_start_tide.bind(half))
		_wait(boss_data.tide_warning - boss_data.crossing_warning * 0.4)
		_call(_warn_lane.bind(_lane_at(height), boss_data.crossing_warning))
		_wait(boss_data.crossing_warning)
		_queue_pass(height)
		_steps.append({"wait": 0.5})

func _start_tide(half: PyreWyrmFire.Half) -> void:
	fire.start_tide(half, boss_data.tide_warning, boss_data.tide_burn_time)
	Sfx.play_charge(boss_data.tide_warning, fire.tide_rect().get_center())

func _queue_ring() -> void:
	_queue_exit()
	_call(_lock_ring)
	_wait(boss_data.ring_warning)
	_call(_enter_ring)

func _lock_ring() -> void:
	var center := _center_x()
	_ring_center = _players_center().clamp(Vector2(center - 92.0, 132.0), Vector2(center + 92.0, _view().y - 126.0))
	var left := _ring_center.x - boss_data.ring_radius
	fire.warn_ring(_ring_center, boss_data.ring_radius, Rect2(left - 20.0, 0.0, 40.0, _ring_center.y), boss_data.ring_warning)
	Sfx.play_charge(boss_data.ring_warning, _ring_center)

# The steps go in front of the queue: the overheat that ends the attack is already waiting there.
func _enter_ring() -> void:
	var radius := boss_data.ring_radius
	var start := Vector2(_ring_center.x - radius, -MARGIN)
	_teleport(start, Vector2.DOWN)
	_rush()
	var points: Array[Vector2] = [start, Vector2(start.x, _ring_center.y * 0.5)]
	var first_turn: Array[Vector2] = points
	var turn := _circle_points(0.0, TAU)
	first_turn.append_array(turn)
	var loops: Array[Vector2] = []
	loops.append_array(_circle_points(0.0, TAU * (boss_data.ring_turns - 1) + PI))
	var leave: Array[Vector2] = [_ring_center + Vector2(radius, 0.0), Vector2(_ring_center.x + radius, _ring_center.y * 0.5), Vector2(_ring_center.x + radius, -boss_data.body_length() - MARGIN)]
	var rest := _steps
	_steps = []
	_move(first_turn, boss_data.ring_speed * 1.25)
	_call(_set_ring.bind(true))
	_move(loops, boss_data.ring_speed)
	_call(_set_ring.bind(false))
	_move(leave, boss_data.swim_speeds[phase])
	_steps.append_array(rest)

func _circle_points(from: float, to: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var count := ceili((to - from) / (TAU / 24.0))
	for index in count + 1:
		points.append(_ring_center + Vector2.from_angle(PI - lerpf(from, to, index / float(count))) * boss_data.ring_radius)
	return points

func _set_ring(on: bool) -> void:
	_ring_on = on
	if not on:
		fire.stop_ring()
		return
	fire.burn_around(_ring_center, boss_data.ring_radius)
	_ring_volley_left = RING_CUE + 0.1
	_ring_turn = 1.0 if _random.randi() % 2 == 0 else -1.0
	# The first safe wedge opens on the players, so the ring never closes on a certain hit.
	var offset := _players_center() - _ring_center
	_ring_gap = offset.angle() if offset.length() > 8.0 else PI * 0.5

func _queue_exit(lane := Rect2()) -> void:
	_call(func():
		var side := 1.0 if global_position.x >= _center_x() else -1.0
		var edge := _view().x if side > 0.0 else 0.0
		var out := Vector2(edge + side * (boss_data.body_length() + MARGIN), TOP_ROW)
		var points: Array[Vector2] = [global_position, Vector2((global_position.x + edge) * 0.5, global_position.y + 30.0), Vector2(edge, 150.0), out]
		_steps.push_front({"points": PackedVector2Array(points), "speed": boss_data.swim_speeds[phase], "lane": lane} if lane.has_area()
			else {"points": PackedVector2Array(points), "speed": boss_data.swim_speeds[phase]}))

# One straight pass over the whole screen, tail included, then the next one starts from the other side.
func _queue_pass(height: float, next_lane := Rect2()) -> void:
	var direction := _side
	_side *= -1.0
	var start := Vector2(-MARGIN if direction > 0.0 else _view().x + MARGIN, height)
	var points: Array[Vector2] = [start]
	var distance := _view().x + MARGIN * 2.0
	var bends := 8
	for index in range(1, bends + 1):
		points.append(start + Vector2(direction * distance * index / bends, (9.0 if index % 2 else -9.0) if index < bends else 0.0))
	points.append(points[-1] + Vector2(direction * boss_data.body_length(), 0.0))
	_call(_start_pass.bind(start, Vector2(direction, 0.0)))
	_move(points, boss_data.swim_speeds[phase], next_lane)
	_call(func(): _embers_on = false)

func _start_pass(start: Vector2, direction: Vector2) -> void:
	_teleport(start, direction)
	_embers_on = true
	_ember_left = boss_data.ember_intervals[phase]
	_rush()

func _rush() -> void:
	Sfx.play(RUSH_SOUND, &"dive_rush", Vector2(_center_x(), global_position.y))
	Events.screen_shake_requested.emit(6.0, 0.25)

# Two rows across the top, head hanging over the players: the whole body is in reach.
func _coil_points(direction: float) -> Array[Vector2]:
	var center := _center_x()
	return [Vector2(center, TOP_ROW), Vector2(center + 150.0 * direction, TOP_ROW), Vector2(center + 186.0 * direction, (TOP_ROW + SECOND_ROW) * 0.5),
		Vector2(center + 150.0 * direction, SECOND_ROW), Vector2(center + 60.0 * direction, SECOND_ROW), Vector2(center, SECOND_ROW + 6.0)]

func _queue_coil() -> void:
	var direction := _side
	var start := Vector2(-MARGIN if direction > 0.0 else _view().x + MARGIN, TOP_ROW)
	_call(_warn_lane.bind(_lane_at(TOP_ROW + 6.0), 0.6))
	_wait(0.6)
	_call(_teleport.bind(start, Vector2(direction, 0.0)))
	var points: Array[Vector2] = [start]
	points.append_array(_coil_points(direction))
	_move(points, boss_data.swim_speeds[phase])

func _queue_overheat() -> void:
	_call(_start_overheat)
	_wait(boss_data.overheat_time)

func _start_overheat() -> void:
	attack = Attack.OVERHEAT
	rotation = 0.0
	_set_body_open(true)
	Sfx.play(OVERHEAT_SOUND, &"boss_phase", global_position)

# --- Phases and damage -----------------------------------------------------------------------------

## Health never falls past the next threshold before the main attack of the phase was seen once.
func _health_floor() -> float:
	if phase < boss_data.phase_thresholds.size():
		return boss_data.phase_thresholds[phase] * max_life
	return 0.0 if _signature_done else 1.0

func _phase_ready() -> bool:
	return phase < boss_data.phase_thresholds.size() and _signature_done and life <= _health_floor() + 0.001

func _begin_phase() -> void:
	phase += 1
	_attack_cycle = 0
	_signature_done = false
	_clear_embers()
	phase_transition_started.emit()
	Sfx.play(PHASE_SOUND, &"boss_phase", global_position)
	Events.screen_shake_requested.emit(24.0, 0.5)
	for segment in segments:
		segment.flash()
		if segment.index % 3 == 0:
			PixelBurst.spawn(get_parent(), segment.global_position, PackedColorArray(HEAT[phase]), 8, 90.0, 0.4)
	Events.boss_health_changed.emit(life, max_life, phase + 1)

func can_be_hurt() -> bool:
	return not destroyed and combat_active and attack != Attack.ENTERING and life > 0.0

func can_receive_player_hit() -> bool:
	return super.can_receive_player_hit() and can_be_hurt() and not armored

func receive_segment_hit(amount: float, owner_id: StringName, feedback: bool) -> bool:
	if not is_finite(amount) or amount <= 0.0 or not can_be_hurt():
		return false
	hitByPlayerShot = true
	last_player_hit_owner = owner_id
	_hit_something(amount, feedback)
	return true

func _hit_something(damage: float = 0.0, impact_feedback := true) -> void:
	if not can_be_hurt() or damage <= 0.0:
		return
	super._hit_something(minf(damage, maxf(life - _health_floor(), 0.0)), false)
	_head_flash = 1.0
	if destroyed:
		return
	if impact_feedback:
		Sfx.play(HIT_SOUND, &"boss_hit", global_position)
	Events.boss_health_changed.emit(life, max_life, phase + 1)

func _set_body_open(all: bool) -> void:
	armored = not all
	for segment in segments:
		segment.set_open(all or segment.index % boss_data.open_every == _open_offset)

# --- Shots -----------------------------------------------------------------------------------------

func _fire_embers(delta: float) -> void:
	if not _embers_on:
		return
	_ember_left -= delta
	if _ember_left > 0.0:
		return
	_ember_left = boss_data.ember_intervals[phase]
	var view := Rect2(Vector2(_center_x() - 200.0, 20.0), Vector2(400.0, _view().y - 40.0))
	var open := segments.filter(func(segment: PyreWyrmSegment): return not segment.armored and view.has_point(segment.global_position))
	if open.is_empty():
		return
	var origin: Vector2 = open[_random.randi() % open.size()].global_position
	_spawn_ember(origin, origin.direction_to(_nearest_player(origin)) * boss_data.ember_speed)
	Sfx.play(SHOT_SOUND, &"boss_spiral_shot", origin)

# The plates fire inward and the shots burn out at the center, so only the turning wedge is safe.
func _fire_ring(delta: float) -> void:
	for shot in get_tree().get_nodes_in_group("enemy_Shot"):
		if shot.get_meta("ring", false) and not shot.get_meta("pooled", false) and not shot.trowbackByShield \
			and shot.global_position.distance_to(_ring_center) < 7.0:
			ProjectilePool.despawn(shot)
	if not _ring_on:
		return
	_ring_volley_left -= delta
	fire.muzzles = _ring_muzzles() if _ring_volley_left <= RING_CUE else PackedVector2Array()
	if _ring_volley_left > 0.0:
		return
	_ring_volley_left += boss_data.ring_volley_interval
	for muzzle in _ring_muzzles():
		_spawn_ember(muzzle, muzzle.direction_to(_ring_center) * boss_data.ring_shot_speed).set_meta("ring", true)
	_ring_gap += deg_to_rad(boss_data.ring_gap_step_degrees) * _ring_turn
	Sfx.play(SHOT_SOUND, &"boss_spiral_shot", _ring_center)

func _ring_muzzles() -> PackedVector2Array:
	var muzzles := PackedVector2Array()
	for index in boss_data.ring_volley_count:
		var angle := TAU * index / boss_data.ring_volley_count
		if absf(angle_difference(angle, _ring_gap)) > deg_to_rad(boss_data.ring_gap_degrees * 0.5):
			muzzles.append(_ring_center + Vector2.from_angle(angle) * (boss_data.ring_radius - 16.0))
	return muzzles

func _spawn_ember(origin: Vector2, velocity: Vector2) -> Node:
	var shot := _spawn_shot_velocity(EMBER, origin, velocity)
	shot.set_meta("boss_owner_id", get_instance_id())
	shot.set_meta("ring", false)
	return shot

func _clear_embers() -> void:
	for shot in get_tree().get_nodes_in_group("enemy_Shot"):
		if not shot.get_meta("pooled", false) and shot.get_meta("boss_owner_id", 0) == get_instance_id():
			ProjectilePool.despawn(shot)

# --- Helpers ---------------------------------------------------------------------------------------

func _view() -> Vector2:
	return get_viewport_rect().size

func _center_x() -> float:
	return _view().x * 0.5

func _lane_at(height: float) -> Rect2:
	return Rect2(0.0, height - boss_data.crossing_half_height, _view().x, boss_data.crossing_half_height * 2.0)

func _warn_lane(lane: Rect2, duration: float) -> void:
	fire.warn_lane(lane, duration)
	Sfx.play_charge(duration, lane.get_center())

func _living_players() -> Array[Node]:
	return get_tree().get_nodes_in_group("player").filter(func(player: Node): return player.get("state") == null or int(player.state) < 2)

func _players_center() -> Vector2:
	var players := _living_players()
	if players.is_empty():
		return Vector2(_center_x(), _view().y * 0.6)
	var total := Vector2.ZERO
	for player in players:
		total += player.global_position
	return total / players.size()

func _nearest_player(origin: Vector2) -> Vector2:
	var nearest := origin + Vector2(0.0, 300.0)
	var best := INF
	for player in _living_players():
		var distance := origin.distance_squared_to(player.global_position)
		if distance < best:
			best = distance
			nearest = player.global_position
	return nearest

# --- End of the fight ------------------------------------------------------------------------------

func stop_combat() -> void:
	combat_active = false
	_clear_embers()
	fire.clear()
	fire.fade_sky(false)
	for segment in segments:
		segment.disable_collision()
	$CollisionShape2D.set_deferred("disabled", true)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)

func _destroy() -> void:
	if destroyed:
		return
	stop_combat()
	_death_effect = DEATH_EFFECT.new()
	_death_effect.links.append(global_transform)
	for segment in segments:
		_death_effect.links.append(segment.global_transform)
		segment.hide()
	get_parent().add_child(_death_effect)
	super._destroy()
	Events.boss_health_changed.emit(0.0, max_life, phase + 1)
	defeated.emit()

func _drop_rewards(xp: int) -> void:
	if _death_effect == null:
		super._drop_rewards(xp)
		return
	_death_effect.reward_xp = xp

# It leaves the screen on purpose between two passes.
func _on_screen_exited() -> void:
	pass

# --- Placeholder drawing ---------------------------------------------------------------------------

func _draw() -> void:
	if not destroyed:
		draw_head(self, not armored, phase, _head_flash)

static func draw_segment(canvas: CanvasItem, open: bool, heat: int, flash: float, size := 1.0, tint := Color.WHITE) -> void:
	var plate := PackedVector2Array([Vector2(-9, -11), Vector2(9, -11), Vector2(15, 2), Vector2(9, 11), Vector2(-9, 11), Vector2(-15, 2)])
	var scaled := PackedVector2Array()
	for point in plate:
		scaled.append(point * Vector2(size, 1.0))
	canvas.draw_colored_polygon(scaled, PLATE.lerp(Color.WHITE, flash * 0.8) * tint)
	scaled.append(scaled[0])
	canvas.draw_polyline(scaled, (HEAT[heat][0] if open else PLATE_LIGHT) * tint, 2.0)
	canvas.draw_line(Vector2(-13 * size, 3), Vector2(-8 * size, 11), BONE * tint, 1.0)
	canvas.draw_line(Vector2(13 * size, 3), Vector2(8 * size, 11), BONE * tint, 1.0)
	if open:
		canvas.draw_rect(Rect2(-6, -6, 12, 12), HEAT[heat][0])
		canvas.draw_rect(Rect2(-4, -4, 8, 8), HEAT[heat][1])
	else:
		canvas.draw_rect(Rect2(-5, -1, 10, 2), OUTLINE)

# An armored wedge with the three forward blades of the Dominion; the head points down at rotation 0.
static func draw_head(canvas: CanvasItem, open: bool, heat: int, flash: float, tint := Color.WHITE) -> void:
	var hull := PackedVector2Array([Vector2(-12, -16), Vector2(12, -16), Vector2(20, -2), Vector2(16, 20), Vector2(8, 8), Vector2(0, 26), Vector2(-8, 8), Vector2(-16, 20), Vector2(-20, -2)])
	canvas.draw_colored_polygon(hull, PLATE.lerp(Color.WHITE, flash * 0.8) * tint)
	hull.append(hull[0])
	canvas.draw_polyline(hull, (HEAT[heat][0] if open else BONE) * tint, 2.0)
	canvas.draw_rect(Rect2(-12, -2, 5, 3), HEAT[heat][0] * tint)
	canvas.draw_rect(Rect2(7, -2, 5, 3), HEAT[heat][0] * tint)
	if open:
		canvas.draw_rect(Rect2(-5, -7, 10, 14), HEAT[heat][0])
		canvas.draw_rect(Rect2(-3, -5, 6, 10), HEAT[heat][1])
