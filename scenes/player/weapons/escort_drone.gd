extends Node2D

const UPGRADE: UpgradeDefinition = preload("res://data/upgrades/escort_drone.tres")
# Made from each player's own shot, so an escort sounds like a softer echo of it.
const SHOT_SOUNDS := [preload("res://assets/audio/sfx/player/drone_shot.wav"), preload("res://assets/audio/sfx/player/player2_drone_shot.wav")]
const MAX_LAG := 8.0
const HOVER_AMPLITUDE := Vector2(0.65, 1.5)
const DEPLOY_TIME := 0.3
const BANK_LAG := 1.0
const TEAM_COLORS := [Color("ff5a4d"), Color("7ad9ff")]
const Pop := preload("res://scenes/player/weapons/micro_missile_impact.gd")

var slot := 0 # set before add_child, counted from the ship
var age := 0.0
var flash := 0.0
var team := 0
var bank := 0
var deploy := 0.0
var _last_anchor := Vector2.ZERO
var _lag := Vector2.ZERO
var _glide := Vector2.ZERO
var _hover_phase := 0.0
var _follow_response := 9.0
var _reactors: Array[Node2D] = []
var _reactor_mounts: Array[Node2D] = []
@onready var hull: Sprite2D = $Hull
@onready var muzzle: Marker2D = $Muzzle

func _ready() -> void:
	add_to_group(&"escort_drone")
	var player := get_parent() as Player
	team = TeamTint.row(player.id_Player)
	_last_anchor = global_position
	_hover_phase = team * 1.4 + slot * 2.1
	_follow_response = 9.0 + slot * 2.0
	hull.frame = team * 18
	for side in [-1, 1]:
		var mount := Node2D.new()
		mount.position = Vector2(side * 3.5, 5)
		mount.scale = Vector2(0.45, 0.45)
		mount.show_behind_parent = true
		add_child(mount)
		var reactor := player.effects.create_reactor_copy()
		if reactor:
			reactor.position = Vector2.ZERO
			mount.add_child(reactor)
			_reactors.append(reactor)
			_reactor_mounts.append(mount)
	_sync_hull()

# Shares the ship's trigger, so the bolt always leaves straight up, wherever the drone was left.
func fire() -> void:
	var player := get_parent() as Player
	var service := PlayerHitEffects.find_service(player)
	if service == null:
		return
	var rank := player.loadout.rank_for(UpgradeDefinition.Effect.ESCORT_DRONE)
	if service.queue_drone_bolt(StringName(player.id_Player), UPGRADE, rank, muzzle.global_position, Vector2.UP,
		player.loadout.direct_damage_multiplier, player.loadout.acquired_ranks, player.loadout.critical_chance):
		flash = 0.1
		get_node("/root/Sfx").play(SHOT_SOUNDS[team], &"drone_shot", muzzle.global_position)

func _process(delta: float) -> void:
	age += delta
	if deploy < DEPLOY_TIME:
		deploy = minf(deploy + delta, DEPLOY_TIME)
		if deploy >= DEPLOY_TIME:
			PixelBurst.spawn(get_parent().get_parent(), hull.global_position, PackedColorArray([PixelBurst.IVORY, TEAM_COLORS[team]]), 6, 50.0, 0.22)
	if delta > 0.0:
		_lag = (_lag + _last_anchor - global_position).limit_length(MAX_LAG)
		_last_anchor = global_position
		_lag *= exp(-_follow_response * delta)
		var phase := age * (2.1 + slot * 0.3) + _hover_phase
		_glide = _lag + Vector2(sin(phase * 0.7), sin(phase)) * HOVER_AMPLITUDE
	_sync_hull()
	flash = maxf(0.0, flash - delta)
	var player := get_parent() as Player
	# The hull lags opposite to its own course, which can differ from where the ship is heading.
	bank = 1 if _lag.x > BANK_LAG else (2 if _lag.x < -BANK_LAG else 0)
	hull.frame = (team * 3 + bank) * 6 + (4 + mini(int((0.1 - flash) / 0.05), 1) if flash > 0.0 else int(age / 0.08) % 4)
	for reactor in _reactors:
		player.effects.sync_reactor_copy(reactor)

func _sync_hull() -> void:
	# A new drone launches from the ship and grows into its place on the trail.
	var launch := ease(deploy / DEPLOY_TIME, 0.4)
	hull.position = (-position).lerp(_glide, launch).round()
	hull.scale = Vector2.ONE * lerpf(0.5, 1.0, launch)
	muzzle.position = hull.position + Vector2(0, -7)
	for mount in _reactor_mounts:
		mount.position = hull.position + Vector2(-3.5 if mount == _reactor_mounts[0] else 3.5, 5)

# Leaves a small team blast where the hull was, so a drone never just blinks out.
func burst_out() -> void:
	if is_visible_in_tree() and get_parent() and get_parent().get_parent():
		Pop.spawn(get_parent().get_parent(), hull.global_position, StringName(get_parent().id_Player))
