class_name ScreenAdjust
extends CanvasLayer
## Applies the player's brightness and contrast to the whole picture, menus and fades included.

const GROUP := &"screen_adjust"

@onready var _filter: ColorRect = $Filter

func _ready() -> void:
	add_to_group(GROUP)
	apply_display_config()

func apply_display_config() -> void:
	var config: Dictionary = global.saveData.config
	var filter_material := _filter.material as ShaderMaterial
	filter_material.set_shader_parameter("brightness", clampi(config.brightness, 50, 150) / 100.0)
	filter_material.set_shader_parameter("contrast", clampi(config.contrast, 50, 150) / 100.0)
	# The screen copy costs nothing for players who keep the default picture.
	visible = config.brightness != 100 or config.contrast != 100
