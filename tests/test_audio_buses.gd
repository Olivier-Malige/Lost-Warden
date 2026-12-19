extends SceneTree

# Every in-game sound must sit on the Sounds or Music bus, or the options' mute toggles miss it.

var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)

func _scene_paths(folder: String) -> Array[String]:
	var paths: Array[String] = []
	for sub in DirAccess.get_directories_at(folder):
		paths.append_array(_scene_paths(folder.path_join(sub)))
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			paths.append(folder.path_join(file))
	return paths

func _run() -> void:
	for path in _scene_paths("res://scenes"):
		var instance: Node = load(path).instantiate()
		var players: Array[Node] = [instance]
		players.append_array(instance.find_children("*", "", true, false))
		for node in players:
			if node is AudioStreamPlayer or node is AudioStreamPlayer2D:
				_check(node.bus != &"Master", "%s:%s plays on the Master bus" % [path, instance.get_path_to(node)])
		instance.free()
	print("Audio buses: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
