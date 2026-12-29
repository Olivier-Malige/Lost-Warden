## Maps a player id to its red (0) or blue (1) art: hull, flame, weapons, effects and HUD.
## Player 1 picks a side in the menu and player 2 always takes the other one.
class_name TeamTint
extends RefCounted

const SHIP_COLORS: Array[ShipColor] = [preload("res://data/player/ship_colors/red.tres"), preload("res://data/player/ship_colors/blue.tres")]

# Static, because shots and effects only carry their owner's id and may outlive the ship.
static var player_one_blue := false

static func row(player_id: StringName) -> int:
	return int((player_id == &"player1") == player_one_blue)

static func ship_color(player_id: StringName) -> ShipColor:
	return SHIP_COLORS[row(player_id)]
