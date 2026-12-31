class_name UpdateCheck
extends HTTPRequest
## Asks itch.io once per launch for the latest published version and reports it when it is newer than this build.
## Every failure (offline, timeout, unexpected answer) stays silent: the notice is a courtesy, never a blocker.

signal update_found

const PAGE_URL := "https://arknoid.itch.io/lost-warden"
# Butler channels of release.yml. The web build is missing on purpose: itch.io always serves the latest one.
const CHANNELS := {"Windows": "windows", "Linux": "linux"}

static var endpoint := "https://api.itch.io/wharf/latest?target=arknoid/lost-warden&channel_name="
# Newer version found during this launch, or empty. Static so it survives leaving and reopening the title screen.
static var available := ""
static var _asked := false


func _ready() -> void:
	timeout = 10.0
	body_size_limit = 4096
	request_completed.connect(_on_request_completed)
	# Headless runs are tests and exports, which must not depend on the network.
	if DisplayServer.get_name() != "headless":
		check()


func check() -> void:
	if _asked or not CHANNELS.has(OS.get_name()):
		return
	_asked = true
	request(endpoint + CHANNELS[OS.get_name()])


func _on_request_completed(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != RESULT_SUCCESS or status != 200:
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var latest := str(json.data.get("latest", ""))
	if is_newer(latest, str(ProjectSettings.get_setting("application/config/version", ""))):
		available = latest
		update_found.emit()


# Compares number by number, so 0.12.10 is newer than 0.12.9. Anything but dotted numbers is never newer.
static func is_newer(candidate: String, current: String) -> bool:
	var pattern := RegEx.create_from_string("^\\d{1,6}(\\.\\d{1,6}){0,3}$")
	if pattern.search(candidate) == null or pattern.search(current) == null:
		return false
	var theirs := candidate.split(".")
	var ours := current.split(".")
	for i in maxi(theirs.size(), ours.size()):
		var a := int(theirs[i]) if i < theirs.size() else 0
		var b := int(ours[i]) if i < ours.size() else 0
		if a != b:
			return a > b
	return false
