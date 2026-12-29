extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	var start = load("res://scenes/menu/start.tscn").instantiate()
	root.add_child(start)
	await process_frame
	var logo: TextureRect = start.get_node("TitleArea/Title/Logo")
	check(logo.texture == load("res://assets/sprites/ui/game_logo.png"), "title screen must show the game logo")
	check(logo.size.y == logo.texture.get_height() and logo.size.x >= logo.texture.get_width(), "the logo must keep its native size")
	var aura: TextureRect = logo.get_node("Aura")
	check(aura.texture.get_size() == logo.texture.get_size() + Vector2(32, 32), "the aura map must frame the logo by 16 pixels")
	check(aura.get_global_rect().get_center().is_equal_approx(logo.get_global_rect().get_center()), "the aura must stay aligned with the logo")
	check(start.get_node("TitleArea/Title/Tagline").text == "ARCADE STARFIGHTER // HOLD THE VOID", "title screen must expose the new subtitle")
	check(start.get_node("ControlsHint").visible, "title screen must show navigation guidance")
	var menu_center: CenterContainer = start.get_node("menu/Center")
	check(is_equal_approx(menu_center.offset_top, 148.0), "start menu must sit below the title")
	check(start.get_node("TitleArea").get_global_rect().end.y <= 148.0, "the logo must stay clear of the menu")
	var background: ParallaxBackground = start.get_node("background")
	check(is_zero_approx(background.speed_X), "title background must not scroll horizontally")
	check(background.lock_scroll_speed and is_zero_approx(background.speed_Y), "title background must remain stationary")
	var title_offset: Vector2 = background.scroll_base_offset
	background._process(1.0)
	check(background.scroll_base_offset == title_offset, "title background must not move between frames")
	check(background.scale == Vector2.ONE, "title background must retain its native scale")
	root.remove_child(start)
	start.free()
	print("Start screen: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
