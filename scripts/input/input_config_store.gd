extends RefCounted
class_name InputConfigStore

## Shared JSON document for binds, gamepad feel, and accessibility.
## Sections merge so one writer cannot wipe another writer's keys.

const PATH := "user://controls_config.json"
const VERSION := 1

static var path := PATH


static func reset_path() -> void:
	path = PATH


static func read_all() -> Dictionary:
	if not FileAccess.file_exists(path):
		return _empty()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _empty()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return _empty()
	var data: Dictionary = parsed
	if not data.has("version"):
		data["version"] = VERSION
	if typeof(data.get("binds", {})) != TYPE_DICTIONARY:
		data["binds"] = {}
	if typeof(data.get("gamepad", {})) != TYPE_DICTIONARY:
		data["gamepad"] = {}
	if typeof(data.get("accessibility", {})) != TYPE_DICTIONARY:
		data["accessibility"] = {}
	return data


static func write_all(data: Dictionary) -> bool:
	var payload := data.duplicate(true)
	payload["version"] = VERSION
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


static func merge_section(section: String, values: Dictionary) -> bool:
	var data := read_all()
	data[section] = values.duplicate(true)
	return write_all(data)


static func section(name: String) -> Dictionary:
	var data := read_all()
	var value: Variant = data.get(name, {})
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return value


static func erase_file() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func _empty() -> Dictionary:
	return {
		"version": VERSION,
		"binds": {},
		"gamepad": {},
		"accessibility": {},
	}
