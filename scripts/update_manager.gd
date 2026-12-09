extends Node
## Looks for a newer build of the game.
##
## The manifest is a small JSON file in the project repository:
##   { "version": "1.0.1", "apk_url": "https://...", "notes": "..." }
## The app compares that version with its own. Android does not let an app
## replace itself without the player, so "download" opens the APK link and the
## player taps install. That is the same flow every sideloaded game uses.

signal status_changed(text: String, can_download: bool)

const VERSION := "1.0.1"
const MANIFEST_URL := "https://raw.githubusercontent.com/mohammadmahdi12121382-boop/this-is-how-you-die/main/update.json"

var last_status := ""
var update_available := false
var latest_version := ""
var latest_apk_url := ""
var latest_notes := ""

var _checking := false
var _http: HTTPRequest


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


func check() -> void:
	if _checking:
		return
	_checking = true
	_set_status("Checking for updates...", false)
	var err := _http.request(MANIFEST_URL, ["Cache-Control: no-cache"])
	if err != OK:
		_checking = false
		_set_status("Cannot reach the update server.", false)


func open_download() -> void:
	if latest_apk_url == "":
		return
	OS.shell_open(latest_apk_url)


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_set_status("No internet connection.", false)
		return
	if response_code != 200:
		_set_status("Update server answered with code %d." % response_code, false)
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_set_status("Update file is not valid.", false)
		return

	var data: Dictionary = parsed
	latest_version = str(data.get("version", ""))
	latest_apk_url = str(data.get("apk_url", ""))
	latest_notes = str(data.get("notes", ""))

	if latest_version == "":
		_set_status("Update file has no version.", false)
		return

	if _is_newer(latest_version, VERSION):
		update_available = true
		_set_status("Version %s is ready. Tap DOWNLOAD." % latest_version, true)
	else:
		update_available = false
		_set_status("You have the latest version (%s)." % VERSION, false)


func _set_status(text: String, can_download: bool) -> void:
	last_status = text
	status_changed.emit(text, can_download)


static func _is_newer(candidate: String, current: String) -> bool:
	var a := candidate.split(".")
	var b := current.split(".")
	var count: int = maxi(a.size(), b.size())
	for i in count:
		var x := 0
		var y := 0
		if i < a.size():
			x = int(a[i])
		if i < b.size():
			y = int(b[i])
		if x > y:
			return true
		if x < y:
			return false
	return false
