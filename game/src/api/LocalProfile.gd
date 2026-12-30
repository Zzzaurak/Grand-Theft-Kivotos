extends RefCounted

var token := ""
var pending := {}
var parked_guest := ""
var parked_slot := 1
var last_slot := 1
var damaged := false
var path := "user://arcade-player.json"

func _init() -> void:
	var profile := OS.get_environment("KIVOTOS_PROFILE").validate_filename()
	if profile and OS.has_environment("KIVOTOS_PROFILE"):
		path = "user://player-%s.json" % profile
	var test_data := OS.get_environment("KIVOTOS_TEST_DATA")
	if profile.begins_with("test_") and test_data.is_absolute_path() and DirAccess.dir_exists_absolute(test_data):
		path = test_data.path_join(path.get_file())
	if FileAccess.file_exists(path):
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path))==OK and _readable(parser.data):
			var raw: Dictionary = parser.data
			token = raw.get("token", "")
			last_slot = clampi(int(raw.get("last_slot",1)), 1, 3)
			pending = raw.get("pending", {})
			parked_guest = raw.get("parked_guest","")
			parked_slot = clampi(int(raw.get("parked_slot",1)),1,3)
		else:
			damaged = true

# Check the envelope before replay. A truncated pending order must never be treated as a new save.
func _readable(raw) -> bool:
	if not raw is Dictionary or not raw.get("token") is String or raw.token.is_empty():
		return false
	if raw.token != raw.token.strip_escapes() or typeof(raw.get("last_slot",1)) not in [TYPE_INT,TYPE_FLOAT]:
		return false
	if not raw.get("parked_guest","") is String or typeof(raw.get("parked_slot",1)) not in [TYPE_INT,TYPE_FLOAT]:
		return false
	if raw.has("parked_guest") and raw.parked_guest!=raw.parked_guest.strip_escapes():
		return false
	var order = raw.get("pending",{})
	if not order is Dictionary:
		return false
	if order.is_empty():
		return true
	if not order.get("path") is String or not order.path.begins_with("/api/") or not order.get("body") is Dictionary:
		return false
	var stamp = order.body.get("stamp")
	if not stamp is Dictionary:
		return false
	for field in ["saveId","baseRevision","commandId"]:
		if not stamp.get(field) is Dictionary or stamp[field].get("value")==null:
			return false
	return true

func archive_invalid() -> bool:
	var current := ProjectSettings.globalize_path(path)
	var archive := current+".backup-"+preload("res://src/api/Wire.gd").command_id()
	if FileAccess.file_exists(current) and DirAccess.rename_absolute(current,archive)!=OK:
		return false
	token = parked_guest
	last_slot = parked_slot
	pending = {}
	parked_guest = ""
	parked_slot = 1
	damaged = false
	return token.is_empty() or store()

func store() -> bool:
	var tmp := path + ".tmp"
	var stream := FileAccess.open(tmp, FileAccess.WRITE)
	if not stream:
		return false
	stream.store_string(JSON.stringify({"token":token, "pending":pending, "last_slot":last_slot,
		"parked_guest":parked_guest, "parked_slot":parked_slot}))
	stream.flush()
	var written := stream.get_error() == OK
	stream.close()
	return written and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK
