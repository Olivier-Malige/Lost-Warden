extends SceneTree

const THEME_PATH := "res://data/ui/forged_theme.tres"
const LOCAL_STYLES := ["theme_override_fonts/", "theme_override_font_sizes/", "type=\"Theme\""]
const CODE_STYLES := ["add_theme_font_override", "add_theme_font_size_override"]

var _failures := 0

# Every screen must inherit its text style from the project theme, so new ones match without any setting.
func _initialize() -> void:
	_check(ProjectSettings.get_setting("gui/theme/custom") == THEME_PATH, "the forged theme must be the project theme")
	var theme: Theme = load(THEME_PATH)
	_check(theme.default_font.resource_path.ends_with("slkscr.ttf"), "the theme carries the interface font")
	for type in theme.get_font_size_type_list():
		for name in theme.get_font_size_list(type):
			_check(theme.get_font_size(name, type) % 8 == 0, "%s text must stay on the 8 pixel grid" % type)
	_scan("res://scenes")
	quit(mini(_failures, 1))

func _scan(folder: String) -> void:
	if folder == "res://scenes/debug":
		return
	for sub in DirAccess.get_directories_at(folder):
		_scan(folder.path_join(sub))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() not in ["tscn", "gd"]:
			continue
		var source := FileAccess.get_file_as_string(folder.path_join(file))
		for marker in LOCAL_STYLES if file.ends_with(".tscn") else CODE_STYLES:
			_check(not source.contains(marker), "%s must use the project theme, not %s" % [file, marker])

func _check(passed: bool, message: String) -> void:
	if not passed:
		_failures += 1
		push_error(message)
