extends Control

func _ready() -> void:
	$TitleArea/Title/Version.text = String(ProjectSettings.get_setting("application/config/release_label", "dev")).to_upper()

	var m = load("res://scenes/menu/menu.tscn").instantiate()
	add_child(m)
	m.set_mode(m.MENU_START)
	var menu_center: CenterContainer = m.get_node("Center")
	menu_center.offset_top = 148.0
	_animate_title()


func _animate_title() -> void:
	var logo: TextureRect = $TitleArea/Title/Logo
	var tagline: Label = $TitleArea/Title/Tagline
	var version: Label = $TitleArea/Title/Version
	var shine: ShaderMaterial = $TitleArea/Title/Logo/Shine.material
	logo.modulate.a = 0.0
	tagline.modulate.a = 0.0
	version.modulate.a = 0.0
	shine.set_shader_parameter("sweep", 0.0)

	var entrance := create_tween().set_parallel(true)
	entrance.tween_property(logo, "modulate:a", 1.0, 0.3)
	entrance.tween_property(shine, "shader_parameter/sweep", 1.0, 0.7).set_delay(0.35)
	entrance.tween_property(tagline, "modulate:a", 1.0, 0.4).set_delay(0.45)
	entrance.tween_property(version, "modulate:a", 1.0, 0.4).set_delay(0.45)
