class_name PlayerVitals
extends RefCounted

const HIT_STOP := 0.06
const HIT_STOP_DEATH := 0.12

var player: Player

func _init(p_player: Player) -> void:
	player = p_player

func repair_hull(amount: int) -> bool:
	if amount <= 0 or player.get_tree().paused or player.state >= Player.State.DYING or player.energy <= 0 or player.energy >= player.STATS.energy_max:
		return false
	player.energy = mini(player.STATS.energy_max, player.energy + amount)
	player.update_energy()
	return true

# Names a damage source after its scene file (tie_shot, asteroid, bomber) so telemetry can tell what hurts players.
static func source_of(node: Node) -> StringName:
	return StringName(node.scene_file_path.get_file().get_basename() if not node.scene_file_path.is_empty() else String(node.name))

func hit(_dmg := 1, continuous_damage := false, body_contact := false, source: StringName = &"") -> bool:
	if _dmg <= 0 or player.get_tree().paused or player.state >= Player.State.DYING or (player.touched and not continuous_damage):
		return false
	if player.defenses.absorb_hull_hit(body_contact):
		return false
	_spawn_hull_breach(player.energy <= 1)
	if not continuous_damage:
		HitStop.trigger(player.get_tree(), HIT_STOP_DEATH if player.energy <= 1 else HIT_STOP)
	if player.energy > 1:
		Sfx.play_from(player.hit_audio, &"player_hit")
		player.energy -= 1
		player.update_energy()
		player.touched_reset_timer.start()
		player.play_hit_flash()
		player.malusSpeed = player.STATS.malus_speed
		player.touched = true
		player.set_state(Player.State.HIT)
		player.defenses.hull_damaged()
		Events.screen_shake_requested.emit(18.0, 0.28)
		Events.screen_flash_requested.emit(Color(0.88, 0.12, 0.16, 0.2), 0.14)
	else:
		player.energy = 0
		player.reset_weapon_input()
		Sfx.play_from(player.explosion_audio, &"player_death")
		player.update_energy()
		player.play_death_effect()
		player.animation_player.play(Player.EXPLODE_ANIMATION)
		Events.screen_shake_requested.emit(player.death_explosion().shake, player.death_explosion().shake_time)
		Events.screen_flash_requested.emit(Color(1.0, 0.35, 0.3, 0.28), 0.25)
		player.set_state(Player.State.DYING)
		player.cool_beam()
		player.set_process(false)
		player.set_physics_process(false)
		player.effects.stop()
		player.collision_shape.set_deferred("disabled", true)
		player.set_deferred("monitoring", false)
		player.set_deferred("monitorable", false)
	Events.player_damaged.emit(StringName(player.id_Player), source, player.energy, body_contact)
	return true

# A short pop of steel hull chips that reads during the hit-stop, unlike the orange enemy explosions.
func _spawn_hull_breach(fatal: bool) -> void:
	PixelBurst.spawn(player.get_parent(), player.global_position, PackedColorArray([PixelBurst.IVORY, Color("b8b6ae"), Color("74777d")]), 14 if fatal else 10, 70.0, 0.2)
