extends SceneTree

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


# Serves one canned HTTP answer to the real request path, or closes the connection when the answer is empty.
func answer(start: Node, response: String) -> void:
	var server := TCPServer.new()
	server.listen(0, "127.0.0.1")
	UpdateCheck.endpoint = "http://127.0.0.1:%d/" % server.get_local_port()
	UpdateCheck._asked = false
	UpdateCheck.available = ""
	var updater: UpdateCheck = start.get_children().filter(func(child): return child is UpdateCheck)[0]
	var done := [false]
	updater.request_completed.connect(func(_r, _s, _h, _b): done[0] = true, CONNECT_ONE_SHOT)
	updater.check()
	var deadline := Time.get_ticks_msec() + 5000
	var peer: StreamPeerTCP
	while not done[0] and Time.get_ticks_msec() < deadline:
		if peer == null and server.is_connection_available():
			peer = server.take_connection()
			if response.is_empty():
				peer.disconnect_from_host()
		if peer and peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and peer.get_available_bytes() > 0:
			peer.get_data(peer.get_available_bytes())
			peer.put_data(response.to_utf8_buffer())
		await process_frame
	check(done[0], "the version request must complete")


func http(status: String, body: String) -> String:
	return "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [status, body.length(), body]


func run() -> void:
	for pair in [["0.12.1", "0.12.0"], ["0.13", "0.12.9"], ["0.12.10", "0.12.9"], ["1.0.0", "0.99.0"]]:
		check(UpdateCheck.is_newer(pair[0], pair[1]), "%s must be newer than %s" % pair)
	for pair in [["0.12.0", "0.12.0"], ["0.12", "0.12.0"], ["0.11.1", "0.12.0"], ["", "0.12.0"], ["alpha-13", "0.12.0"], ["0.13.0", ""]]:
		check(not UpdateCheck.is_newer(pair[0], pair[1]), "%s must not be newer than %s" % pair)

	var start: Control = load("res://scenes/menu/start.tscn").instantiate()
	root.add_child(start)
	await process_frame
	await process_frame
	var version: Label = start.get_node("TitleArea/Title/Version")
	var button: Button = start.get_node("menu/Center/Panel/Margin/Content/buttonGroup/update")
	var label := version.text
	var current := str(ProjectSettings.get_setting("application/config/version"))

	for response in ["", http("500 Error", '{"latest":"99.0.0"}'), http("200 OK", "<html>"), http("200 OK", '{"errors":["invalid game"]}'), http("200 OK", '{"latest":"%s"}' % current)]:
		await answer(start, response)
		check(version.text == label and not button.visible, "no notice may show without a newer version")

	var focused := root.gui_get_focus_owner()
	await answer(start, http("200 OK", '{"latest":"99.0.0"}'))
	check(version.text.contains("99.0.0"), "a newer version must be named on the title screen")
	check(button.visible and not button.disabled, "a newer version must offer the update button")
	check(root.gui_get_focus_owner() == focused, "the late notice must not move the focus")
	start.free()

	start = load("res://scenes/menu/start.tscn").instantiate()
	root.add_child(start)
	await process_frame
	await process_frame
	check(start.get_node("TitleArea/Title/Version").text.contains("99.0.0"), "the notice must return with the title screen")
	var menu: Control = start.get_node("menu")
	check(menu.get_node("Center/Panel/Margin/Content/buttonGroup/update").visible, "the button must return with the title screen")
	menu.set_mode(menu.MENU_PAUSE)
	check(not menu.get_node("Center/Panel/Margin/Content/buttonGroup/update").visible, "the pause menu must not offer the update")
	start.free()
	print("Update check: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
