## One hull paint a pilot can pick: ship sheet, reactor flame ramps and reactor glow.
class_name ShipColor
extends Resource

# Idle frame without its empty margins, so menus can enlarge the ship by a whole factor.
const PREVIEW_REGION := Rect2(4, 3, 24, 20)

@export var id := ""
@export var hull: Texture2D
@export var core_ramp: Gradient
@export var ember_ramp: Gradient
@export var light := Color.WHITE

func preview() -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = hull
	frame.region = PREVIEW_REGION
	return frame
