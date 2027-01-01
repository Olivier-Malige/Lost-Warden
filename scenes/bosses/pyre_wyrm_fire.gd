class_name PyreWyrmFire
extends Node2D

## Everything of the Pyre Wyrm fight that is not its body: the darkened sky, the attack warnings and the
## fire tide that floods half of the playfield. Warnings are dashed outlines, fire is always solid.

enum Half { TOP, BOTTOM }
enum Tide { OFF, WARNING, BURNING, LEAVING }

const DIM := Color("06070c")
const DIM_ALPHA := 0.6
const DASH := 8.0
const GAP := 6.0
const MARCH := 40.0
const RISE_TIME := 0.35
const LEAVE_TIME := 0.45
## The flames lap this far past the flat edge that burns, so a near miss is never a hit.
const CREST := 6.0
# A bright lip where the danger starts, then darker and darker so a flooded half does not glare.
const LAYERS: Array[Color] = [Color("ff9d32"), Color("e15a43"), Color("9c2020"), Color("621521")]
const DEPTHS: Array[float] = [0.0, 7.0, 24.0, 56.0]
## The ring of links is half this thick: the fire around it starts behind the plates.
const RING_LIP := 20.0

var damage_interval := 0.8
var tide := Tide.OFF
## Where the next ring volley leaves from, while it is announced.
var muzzles := PackedVector2Array()
var tide_half := Half.BOTTOM
var _dim := 0.0
var _dim_target := 1.0
var _time := 0.0
var _warning: Dictionary = {}
var _tide_time := 0.0
var _tide_warning := 1.5
var _tide_burn := 4.0
var _cooldowns: Dictionary[int, float] = {}
var _ring_center := Vector2.ZERO
var _ring_radius := 0.0
var _ring_burning := false

func _ready() -> void:
	top_level = true
	z_index = -1

func warn_lane(lane: Rect2, duration: float) -> void:
	_start_warning({"lane": lane}, duration)

func warn_ring(center: Vector2, radius: float, entry: Rect2, duration: float) -> void:
	_start_warning({"center": center, "radius": radius, "lane": entry}, duration)

func _start_warning(shape: Dictionary, duration: float) -> void:
	_warning = shape
	_warning.time = 0.0
	_warning.duration = maxf(duration, 0.01)

func start_tide(half: Half, warning: float, burn: float) -> void:
	tide = Tide.WARNING
	tide_half = half
	_tide_time = 0.0
	_tide_warning = warning
	_tide_burn = burn
	_cooldowns.clear()

## Once the ring is closed, everything outside of it burns: staying out is never the answer.
func burn_around(center: Vector2, radius: float) -> void:
	_ring_center = center
	_ring_radius = radius + RING_LIP
	_ring_burning = true
	_cooldowns.clear()

func stop_ring() -> void:
	_ring_burning = false
	muzzles = PackedVector2Array()

func clear() -> void:
	tide = Tide.OFF
	_ring_burning = false
	muzzles = PackedVector2Array()
	_warning = {}

func fade_sky(dark: bool) -> void:
	_dim_target = 1.0 if dark else 0.0

func tide_rect() -> Rect2:
	var view := get_viewport_rect()
	var middle := view.get_center().y
	return Rect2(0.0, 0.0, view.size.x, middle) if tide_half == Half.TOP else Rect2(0.0, middle, view.size.x, view.end.y - middle)

## The part of the half that burns right now; it grows from the screen edge.
func burning_rect() -> Rect2:
	if tide not in [Tide.BURNING, Tide.LEAVING]:
		return Rect2()
	var full := tide_rect()
	var level := clampf(_tide_time / RISE_TIME, 0.0, 1.0) if tide == Tide.BURNING else clampf(1.0 - _tide_time / LEAVE_TIME, 0.0, 1.0)
	var height := full.size.y * level
	return Rect2(0.0, 0.0 if tide_half == Half.TOP else full.end.y - height, full.size.x, height)

func _physics_process(delta: float) -> void:
	_time += delta
	_dim = move_toward(_dim, _dim_target, delta)
	if not _warning.is_empty():
		_warning.time += delta
		if _warning.time >= _warning.duration:
			_warning = {}
	_advance_tide(delta)
	_burn_players(delta)
	queue_redraw()

func _advance_tide(delta: float) -> void:
	if tide == Tide.OFF:
		return
	_tide_time += delta
	match tide:
		Tide.WARNING:
			if _tide_time >= _tide_warning:
				tide = Tide.BURNING
				_tide_time = 0.0
				Events.screen_shake_requested.emit(10.0, 0.3)
		Tide.BURNING:
			if _tide_time >= _tide_burn:
				tide = Tide.LEAVING
				_tide_time = 0.0
		Tide.LEAVING:
			if _tide_time >= LEAVE_TIME:
				tide = Tide.OFF

func _burn_players(delta: float) -> void:
	for id in _cooldowns.keys():
		_cooldowns[id] -= delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)
	var flood := burning_rect().grow_individual(0.0, 0.0 if tide_half == Half.TOP else -CREST, 0.0, -CREST if tide_half == Half.TOP else 0.0)
	if flood.size.y <= 0.0 and not _ring_burning:
		return
	for player in get_tree().get_nodes_in_group("player"):
		if player.get("defenses") == null or not player.defenses.alive() or _cooldowns.has(player.get_instance_id()):
			continue
		var shape: CollisionShape2D = player.collision_shape
		if shape.disabled:
			continue
		var flooded := flood.size.y > 0.0 and flood.intersects(shape.global_transform * shape.shape.get_rect())
		var outside: bool = _ring_burning and player.global_position.distance_to(_ring_center) > _ring_radius + CREST
		if flooded or outside:
			_cooldowns[player.get_instance_id()] = damage_interval
			player.defenses.take_hit(1, false, false, &"pyre_wyrm_tide" if flooded else &"pyre_wyrm_ring_fire")

func _draw() -> void:
	var view := get_viewport_rect()
	if _dim > 0.0:
		draw_rect(view, Color(DIM, DIM_ALPHA * _dim))
	if tide == Tide.WARNING:
		var amount := _tide_time / _tide_warning
		var color := _warning_color(_tide_time, _tide_warning)
		draw_rect(tide_rect(), Color(color, 0.05 + 0.08 * amount))
		for offset in [0.0, 5.0]:
			var y: float = view.get_center().y + (offset if tide_half == Half.BOTTOM else -offset)
			_dashes(Vector2(0.0, y), Vector2(view.end.x, y), color)
		_draw_arrows(view, color)
	var fire := burning_rect()
	if fire.size.y > 0.0:
		_draw_fire(fire)
	if _ring_burning:
		for layer in LAYERS.size():
			_draw_around(_ring_center, _ring_radius + DEPTHS[layer] + sin(_time * (4.0 + layer) + layer) * 2.0, LAYERS[layer])
	for muzzle in muzzles:
		draw_circle(muzzle, 5.0, ShotTelegraph.HAZARD, false, ShotTelegraph.LINE_WIDTH)
	if not _warning.is_empty():
		var color := _warning_color(_warning.time, _warning.duration)
		var lane: Rect2 = _warning.lane
		draw_rect(lane, Color(color, 0.08))
		if lane.size.x > lane.size.y:
			_dashes(lane.position, Vector2(lane.end.x, lane.position.y), color)
			_dashes(Vector2(lane.position.x, lane.end.y), lane.end, color)
		else:
			_dashes(lane.position, Vector2(lane.position.x, lane.end.y), color)
			_dashes(Vector2(lane.end.x, lane.position.y), lane.end, color)
		if _warning.has("center"):
			_draw_around(_warning.center, _warning.radius + RING_LIP, Color(color, 0.12))
			var count := 36
			for index in count:
				var from := TAU * index / count - _time * 0.6
				draw_arc(_warning.center, _warning.radius, from, from + TAU / count * 0.6, 4, color, ShotTelegraph.LINE_WIDTH)

# Everything farther than the radius, as one very thick circle.
func _draw_around(center: Vector2, radius: float, color: Color) -> void:
	var width := 800.0
	draw_arc(center, radius + width * 0.5, 0.0, TAU, 64, color, width)

func _warning_color(time: float, duration: float) -> Color:
	var color := ShotTelegraph.FLASH if duration - time <= 0.15 else ShotTelegraph.HAZARD
	return Color(color, lerpf(0.5, 1.0, minf(time / duration * 1.6, 1.0)))

func _dashes(from: Vector2, to: Vector2, color: Color) -> void:
	var direction := from.direction_to(to)
	var length := from.distance_to(to)
	var at := fmod(_time * MARCH, DASH + GAP)
	while at < length:
		draw_line((from + direction * at).round(), (from + direction * minf(at + DASH, length)).round(), color, ShotTelegraph.LINE_WIDTH)
		at += DASH + GAP

# Chevrons marching the way out of the fire, so the safe half reads at a glance.
func _draw_arrows(view: Rect2, color: Color) -> void:
	var way := -1.0 if tide_half == Half.BOTTOM else 1.0
	var middle := view.get_center().y
	for column in 5:
		var x := view.get_center().x + (column - 2) * 80.0
		for row in 3:
			var y := middle - way * (36.0 + row * 34.0 - fmod(_time * 50.0, 34.0))
			draw_polyline(PackedVector2Array([Vector2(x - 9, y - way * 7), Vector2(x, y), Vector2(x + 9, y - way * 7)]), color, 2.0)

func _draw_fire(fire: Rect2) -> void:
	var up := tide_half == Half.BOTTOM
	for layer in LAYERS.size():
		var depth := DEPTHS[layer]
		if depth >= fire.size.y:
			break
		var edge := fire.position.y + depth if up else fire.end.y - depth
		var back := fire.end.y if up else fire.position.y
		var points := PackedVector2Array()
		var x := 0.0
		while x <= fire.size.x + 8.0:
			var wave := sin(x * 0.045 + _time * (3.0 + layer) + layer * 1.7) * 4.0 + sin(x * 0.11 - _time * 5.0) * 2.0
			points.append(Vector2(x, clampf(roundf(edge + wave), fire.position.y - CREST, fire.end.y + CREST)))
			x += 8.0
		points.append(Vector2(x, back))
		points.append(Vector2(0.0, back))
		if absf(edge - back) > CREST * 2.0:
			draw_colored_polygon(points, LAYERS[layer])
