extends Node2D

const DATA: UpgradeDefinition = preload("res://data/upgrades/guard_blades.tres")
const Feedback := preload("res://scenes/effects/combat_feedback.gd")
const Layers := preload("res://core/collision_layers.gd")
const SWEEP_SOUND := preload("res://assets/audio/sfx/player/guard_blades.wav")
const ANGLE_STEP := 5.0
const MOTION_STEP := 4.0
const GHOST_LAGS := [0.035, 0.07]
const GHOST_ALPHAS := [0.5, 0.22]
const TEAM_TINTS := [Color("ff5a4d"), Color("7ad9ff")]
const IVORY := Color("fff8e8")
const FILL_ALPHA := 0.2
const ARC_POINTS := 12
const SMEAR_SECONDS := 0.06
const RELEASE_SPREAD := 8.0
const SMEAR_ALPHAS := [0.12, 0.07, 0.035]

var rank := 0
var interval := 0.0
var cooldown_left := 0.0
var age := 0.0
var salvo_count := 0
var _salvo_rank := 0
var _playing := false
var _stopped := false
var _previous_origin := Vector2.ZERO
var _hit: PlayerHitSnapshot
var _service: WeakRef
var _sprites: Array[Blade] = []
var _ghosts: Array[Blade] = []
var _warning_visible := false

func _ready() -> void:
	add_to_group(&"guard_blades")
	for index in 2:
		var blade := Blade.new()
		blade.name = "LeftBlade" if index == 0 else "RightBlade"
		blade.z_index = 5
		blade.hide()
		add_child(blade)
		_sprites.append(blade)
		for lag in GHOST_LAGS:
			var ghost := Blade.new()
			ghost.edge_only = true
			ghost.arc_only = true
			ghost.z_index = 4
			ghost.hide()
			add_child(ghost)
			_ghosts.append(ghost)
	_update_warning()

func sync_rank(value: int) -> void:
	if _stopped or value == rank: return
	var fraction := cooldown_left / interval if interval > 0.0 else 0.0
	var acquiring := rank == 0 and value > 0
	var warning_left := cooldown_left
	rank = value
	interval = DATA.interval_value(rank)
	cooldown_left = DATA.sweep_warning_duration if acquiring else warning_left if salvo_count == 0 else fraction * interval
	_update_warning()

func _physics_process(delta: float) -> void:
	if _stopped or get_tree().paused: return
	var player := get_parent() as Player
	if player == null or player.state >= Player.State.DYING or player.is_queued_for_deletion():
		shutdown()
		return
	global_rotation = 0.0
	sync_rank(player.loadout.rank_for(UpgradeDefinition.Effect.GUARD_BLADES))
	var effects := PlayerHitEffects.find_service(player)
	if effects == null or not effects.owner_alive(StringName(player.id_Player)):
		if _playing: shutdown()
		return
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if _playing: _advance(delta)
	if not _stopped and cooldown_left <= 0.0: _begin_salvo(effects)
	_update_warning()

func _begin_salvo(effects: PlayerHitEffects) -> void:
	if rank <= 0 or _stopped: return
	_release()
	var player := get_parent() as Player
	var base := DATA.rank_value(rank)
	_hit = effects.create_hit(StringName(player.id_Player), base, base * player.loadout.direct_damage_multiplier, {}, PlayerHitSnapshot.Kind.SECONDARY)
	if _hit == null: return
	_service = weakref(effects)
	_salvo_rank = rank
	age = 0.0
	_playing = true
	cooldown_left = interval
	salvo_count += 1
	_previous_origin = global_position
	Sfx.play(SWEEP_SOUND, &"guard_blades", global_position)
	_update_visuals()
	_resolve_sweep(0.0, 0.0, global_position, global_position)

func _advance(delta: float) -> void:
	var before := age
	age += delta
	if _hit != null and before < DATA.sweep_duration:
		var end_age := minf(age, DATA.sweep_duration)
		var end_origin := _previous_origin.lerp(global_position, (end_age - before) / delta) if delta > 0.0 else global_position
		_resolve_sweep(before, end_age, _previous_origin, end_origin)
		if _stopped: return
		if age >= DATA.sweep_duration: _release()
	_previous_origin = global_position
	if before < DATA.sweep_motion_duration and age >= DATA.sweep_motion_duration: _clash()
	if before < DATA.sweep_duration and age >= DATA.sweep_duration: _dissolve()
	if age >= DATA.sweep_visual_duration: _playing = false
	_update_visuals()

# Sweep the traveled angles and short translations so physics sampling cannot skip a blade.
func _resolve_sweep(from_age: float, to_age: float, from_origin: Vector2, to_origin: Vector2) -> void:
	var player := get_parent() as Player
	var world := player.get_parent() as Node2D
	var effects: PlayerHitEffects = _service.get_ref() if _service else null
	if effects == null or _hit == null: return
	var visited := effects.visited_groups(_hit)
	var candidates := {}
	var steps := maxi(1, ceili(from_origin.distance_to(to_origin) / MOTION_STEP))
	for step in steps:
		var t0 := float(step) / steps
		var t1 := float(step + 1) / steps
		var origin0 := from_origin.lerp(to_origin, t0)
		var origin1 := from_origin.lerp(to_origin, t1)
		for index in 2:
			var a0 := _angle(index, lerpf(from_age, to_age, t0))
			var a1 := _angle(index, lerpf(from_age, to_age, t1))
			var start := minf(a0, a1) - DATA.sweep_width_degrees * 0.5
			var end := maxf(a0, a1) + DATA.sweep_width_degrees * 0.5
			var slices := ceili((end - start) / ANGLE_STEP)
			for slice in slices:
				var left := deg_to_rad(lerpf(start, end, float(slice) / slices))
				var right := deg_to_rad(lerpf(start, end, float(slice + 1) / slices))
				var points := PackedVector2Array([
					Vector2.from_angle(left) * DATA.sweep_inner_radius, Vector2.from_angle(left) * DATA.range_value(_salvo_rank),
					Vector2.from_angle(right) * DATA.range_value(_salvo_rank), Vector2.from_angle(right) * DATA.sweep_inner_radius,
				])
				for point in points.duplicate(): points.append(point + origin0 - origin1)
				var shape := ConvexPolygonShape2D.new()
				var hull := Geometry2D.convex_hull(points)
				hull.resize(hull.size() - 1)
				shape.points = hull
				var query_transform := Transform2D(0.0, origin1)
				for target in CombatTargeting.query_areas(world, shape, query_transform, Layers.ENEMY | Layers.ASTEROID | Layers.ENEMY_SHOT):
					if target is Shot:
						if target.trowbackByShield or target.get_meta("pooled", false) or not target.is_in_group(&"enemy_Shot"): continue
					elif not CombatTargeting.eligible(world, target) or visited.has(CombatTargeting.group_identity(target)): continue
					var point := _surface_point(target, shape, query_transform, origin1, world)
					if not point.is_finite(): continue
					var id := target.get_instance_id()
					var distance := origin1.distance_squared_to(point)
					if not candidates.has(id) or distance < candidates[id].distance:
						candidates[id] = {"target": target, "point": point, "distance": distance}
	var ordered: Array = candidates.values()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary):
		return a.target.get_instance_id() < b.target.get_instance_id() if a.distance == b.distance else a.distance < b.distance
	)
	for candidate in ordered:
		if _stopped or _hit == null or not effects.owner_alive(StringName(player.id_Player)) or world.is_queued_for_deletion(): return
		if not is_instance_valid(candidate.target): continue
		var target: Area2D = candidate.target
		if target.is_queued_for_deletion(): continue
		if target is Shot:
			if not target.trowbackByShield and not target.get_meta("pooled", false): ProjectilePool.despawn(target)
		elif effects.resolve_hit(_hit, target, false, candidate.point) and not _stopped and is_instance_valid(target) and not world.is_queued_for_deletion():
			Feedback.spawn(world, candidate.point, Color("ff5a4d") if TeamTint.row(player.id_Player) == 0 else Color("7ad9ff"))

# Use contact points from the actual transformed shape, including offset boss/asteroid surfaces.
func _surface_point(target: Area2D, query: Shape2D, query_transform: Transform2D, origin: Vector2, world: Node2D) -> Vector2:
	var nearest := Vector2.INF
	var distance := INF
	for shape_owner in target.get_shape_owners():
		if target.is_shape_owner_disabled(shape_owner): continue
		for index in target.shape_owner_get_shape_count(shape_owner):
			var shape := target.shape_owner_get_shape(shape_owner, index)
			var contacts := shape.collide_and_get_contacts(target.global_transform * target.shape_owner_get_transform(shape_owner), query, query_transform)
			for contact in range(0, contacts.size(), 2):
				var point := contacts[contact]
				var squared := origin.distance_squared_to(point)
				if squared < distance and CombatTargeting.armor_path_clear(world, origin, point):
					nearest = point
					distance = squared
	return nearest

func _angle(index: int, elapsed: float) -> float:
	return lerpf(DATA.sweep_start_angles[index], DATA.sweep_end_angles[index], clampf(elapsed / DATA.sweep_motion_duration, 0.0, 1.0))

func _update_visuals() -> void:
	var team := TeamTint.row(get_parent().id_Player)
	var cooling := DATA.sweep_visual_duration - DATA.sweep_duration
	var fade := 1.0 - clampf((age - DATA.sweep_duration) / cooling, 0.0, 1.0) if cooling > 0.0 else 1.0
	for index in _sprites.size():
		var blade := _sprites[index]
		blade.visible = _playing and not _stopped
		blade.rotation = deg_to_rad(_angle(index, age) + 90.0)
		var motion := _angle(index, age) - _angle(index, age - SMEAR_SECONDS)
		blade.configure(TEAM_TINTS[team], DATA.range_value(maxi(1, _salvo_rank)), age < DATA.sweep_duration, fade, signf(motion) if age < DATA.sweep_motion_duration else 0.0, deg_to_rad(absf(motion)), RELEASE_SPREAD * (1.0 - fade))
		# Afterimages replay the same sweep slightly late, so they only show while the blades still move.
		for lag_index in GHOST_LAGS.size():
			var ghost := _ghosts[index * GHOST_LAGS.size() + lag_index]
			var lag_age: float = age - GHOST_LAGS[lag_index]
			ghost.visible = not EffectsQuality.reduced and blade.visible and lag_age > 0.0 and lag_age < DATA.sweep_motion_duration
			ghost.rotation = deg_to_rad(_angle(index, lag_age) + 90.0)
			ghost.configure(TEAM_TINTS[team], blade.reach, false, GHOST_ALPHAS[lag_index], 0.0, 0.0, 0.0)

# The two blades meet at the top of the sweep: a hot spark where their arcs cross.
func _clash() -> void:
	var world := get_parent().get_parent()
	var tip := global_position + Vector2.UP * DATA.range_value(maxi(1, _salvo_rank))
	var team: Color = TEAM_TINTS[TeamTint.row(get_parent().id_Player)]
	FlashDisc.spawn(world, tip, team, 9.0, 0.14)
	PixelBurst.spawn(world, tip, PackedColorArray([IVORY, team]), 10, 110.0, 0.25)
	PixelLight.flash(world, tip, team, 32.0, 1.2, 0.2)

# The active hold ends: the edge sheds a few sparks along the arc as it lets go.
func _dissolve() -> void:
	var world := get_parent().get_parent()
	var reach := DATA.range_value(maxi(1, _salvo_rank))
	var team: Color = TEAM_TINTS[TeamTint.row(get_parent().id_Player)]
	for angle in [-90.0 - DATA.sweep_width_degrees * 0.4, -90.0, -90.0 + DATA.sweep_width_degrees * 0.4]:
		PixelBurst.spawn(world, global_position + Vector2.from_angle(deg_to_rad(angle)) * reach, PackedColorArray([IVORY, team]), 4, 40.0, 0.3)

func _update_warning() -> void:
	_warning_visible = not _stopped and rank > 0 and cooldown_left > 0.0 and cooldown_left <= DATA.sweep_warning_duration
	queue_redraw()

func _draw() -> void:
	if not _warning_visible: return
	var progress := 1.0 - cooldown_left / DATA.sweep_warning_duration
	var tint := Color("ff5a4d") if TeamTint.row(get_parent().id_Player) == 0 else Color("7ad9ff")
	draw_rect(Rect2(-11, -24, 22, 4), Color("101522"))
	draw_rect(Rect2(-10, -23, 20, 2), Color("621521") if TeamTint.row(get_parent().id_Player) == 0 else Color("113a75"))
	draw_rect(Rect2(-10, -23, roundf(20 * progress), 2), tint)

func snapshot() -> Dictionary:
	return {"rank": rank, "cooldown_left": cooldown_left, "interval": interval, "age": age, "active": _hit != null, "salvos": salvo_count, "warning": _warning_visible}

func _release() -> void:
	var effects: PlayerHitEffects = _service.get_ref() if _service else null
	if is_instance_valid(effects): effects.release_root(_hit)
	_hit = null

func shutdown() -> void:
	if _stopped: return
	_stopped = true
	_release()
	hide()
	set_physics_process(false)
	call_deferred("queue_free")

func _exit_tree() -> void:
	_release()


# One blade drawn as a pixel sector pointing up its local axis: a see-through team fill, with a
# bright edge child that glows through the bloom. Afterimages keep only the outer arc.
class Blade extends Node2D:
	var edge_only := false
	var arc_only := false
	var color := Color.WHITE
	var reach := 60.0
	var hot := false
	var fade := 1.0
	var lead := 0.0
	var trail := 0.0
	var spread := 0.0
	var _edge: Blade

	func _ready() -> void:
		if edge_only: return
		_edge = Blade.new()
		_edge.name = "Edge"
		_edge.edge_only = true
		add_child(_edge)
		BloomLayer.mark(_edge)

	func configure(p_color: Color, p_reach: float, p_hot: bool, p_fade: float, p_lead: float, p_trail: float, p_spread: float) -> void:
		color = p_color
		reach = p_reach
		hot = p_hot
		fade = p_fade
		lead = p_lead
		trail = p_trail
		spread = p_spread
		if _edge: _edge.configure(p_color, p_reach, p_hot, p_fade, p_lead, p_trail, p_spread)
		queue_redraw()

	func _draw() -> void:
		var half := deg_to_rad(DATA.sweep_width_degrees * 0.5)
		var inner := DATA.sweep_inner_radius
		if not edge_only:
			# A motion smear: fainter copies of the fill trail behind the leading side.
			for step in SMEAR_ALPHAS.size():
				var back := -lead * trail * (step + 1) / SMEAR_ALPHAS.size()
				if trail > 0.0: draw_colored_polygon(_band(inner, reach - 2.0, half, back), Color(color, SMEAR_ALPHAS[step] * fade))
			draw_colored_polygon(_band(inner, reach - 2.0, half), Color(color, FILL_ALPHA * fade))
			return
		var outer := reach + spread
		draw_colored_polygon(_band(outer - 3.0, outer, half), Color(color, 0.9 * fade))
		if hot: draw_colored_polygon(_band(outer - 2.0, outer - 1.0, half * 0.85), Color(IVORY, fade))
		if arc_only: return
		for side in [-half, half]:
			var direction := Vector2.from_angle(-PI * 0.5 + side)
			var leading := lead != 0.0 and signf(side) == lead
			draw_line((direction * inner).round(), (direction * (reach - 3.0)).round(), Color(IVORY, fade) if leading else Color(color, 0.55 * fade), 1.0)

	static func _band(from: float, to: float, half: float, center := 0.0) -> PackedVector2Array:
		var start := -PI * 0.5 + center - half
		var points := PackedVector2Array()
		for step in ARC_POINTS + 1:
			points.append((Vector2.from_angle(start + 2.0 * half * step / ARC_POINTS) * to).round())
		for step in range(ARC_POINTS, -1, -1):
			points.append((Vector2.from_angle(start + 2.0 * half * step / ARC_POINTS) * from).round())
		return points
