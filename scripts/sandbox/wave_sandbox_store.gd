extends RefCounted
class_name WaveSandboxStore

## Playlist persistence for custom waves. Defaults to user://custom_waves.json
## and always keeps the three built-in presets on the shelf.

const ConfigScript := preload("res://scripts/sandbox/wave_sandbox_config.gd")

var store_path: String = ConfigScript.STORE_DEFAULT
var playlist: Array = []
var selected_id: String = "pumpkin_panic"


func _init(path: String = ConfigScript.STORE_DEFAULT) -> void:
	store_path = path
	reset_to_presets()


func reset_to_presets() -> void:
	playlist.clear()
	for preset_id in ConfigScript.PRESET_IDS:
		playlist.append(ConfigScript.preset(preset_id).to_dict())
	selected_id = "pumpkin_panic"


func preset_waves() -> Array:
	return ConfigScript.presets()


func find_index(wave_id: String) -> int:
	for i in playlist.size():
		var row: Variant = playlist[i]
		if row is Dictionary and str(row.get("id", "")) == wave_id:
			return i
	return -1


func get_wave(wave_id: String) -> Dictionary:
	var index := find_index(wave_id)
	if index < 0:
		return {}
	return playlist[index]


func selected_wave() -> Dictionary:
	var row := get_wave(selected_id)
	if row.is_empty() and not playlist.is_empty():
		return playlist[0]
	return row


func select(wave_id: String) -> bool:
	if find_index(wave_id) < 0:
		return false
	selected_id = wave_id
	return true


func upsert(wave: WaveSandboxConfig) -> Dictionary:
	if wave == null:
		return {}
	var data := wave.to_dict()
	if str(data.get("id", "")).strip_edges() == "":
		data["id"] = _fresh_id()
		wave.wave_id = str(data["id"])
	var index := find_index(str(data["id"]))
	if index >= 0:
		playlist[index] = data
	else:
		playlist.append(data)
	selected_id = str(data["id"])
	return data


func save_current(wave: WaveSandboxConfig, wave_name: String = "") -> Dictionary:
	if wave == null:
		return {}
	if wave_name.strip_edges() != "":
		wave.wave_name = wave_name.strip_edges()
	if wave.wave_id in ConfigScript.PRESET_IDS or wave.wave_id == "custom" or wave.wave_id == "imported" or wave.wave_id == "":
		wave.wave_id = _fresh_id()
	return upsert(wave)


func remove_wave(wave_id: String) -> bool:
	if wave_id in ConfigScript.PRESET_IDS:
		return false
	var index := find_index(wave_id)
	if index < 0:
		return false
	playlist.remove_at(index)
	if selected_id == wave_id:
		selected_id = "pumpkin_panic" if find_index("pumpkin_panic") >= 0 else (str(playlist[0].get("id", "")) if not playlist.is_empty() else "")
	return true


func to_dict() -> Dictionary:
	return {
		"version": ConfigScript.VERSION,
		"selected": selected_id,
		"playlist": playlist.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	reset_to_presets()
	var incoming: Variant = data.get("playlist", [])
	if incoming is Array:
		for row in incoming:
			if not (row is Dictionary):
				continue
			var wave := ConfigScript.new()
			wave.from_dict(row)
			var wave_id := str(row.get("id", wave.wave_id))
			wave.wave_id = wave_id
			wave.wave_name = str(row.get("name", wave.wave_name))
			if wave_id in ConfigScript.PRESET_IDS:
				# Keep authored preset identity, but allow the saved copy to refresh counts.
				upsert(wave)
			elif wave_id.strip_edges() != "":
				upsert(wave)
	var wanted := str(data.get("selected", selected_id))
	if find_index(wanted) >= 0:
		selected_id = wanted


func save_to_disk() -> bool:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


func load_from_disk() -> bool:
	if not FileAccess.file_exists(store_path):
		reset_to_presets()
		return false
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		reset_to_presets()
		return false
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		reset_to_presets()
		return false
	from_dict(parsed)
	_ensure_presets()
	return true


func export_share_code(wave_id: String = "") -> String:
	var row := get_wave(wave_id if wave_id != "" else selected_id)
	if row.is_empty():
		return ""
	var wave := ConfigScript.new()
	wave.from_dict(row)
	return wave.export_share_code()


func import_share_code(code: String, wave_name: String = "Imported Wave") -> Dictionary:
	var wave: WaveSandboxConfig = ConfigScript.import_share_code(code)
	if wave == null:
		return {}
	wave.wave_id = _fresh_id()
	wave.wave_name = wave_name if wave_name.strip_edges() != "" else "Imported Wave"
	return upsert(wave)


func names() -> PackedStringArray:
	var out := PackedStringArray()
	for row in playlist:
		if row is Dictionary:
			out.append(str(row.get("name", "Wave")))
	return out


func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in playlist:
		if row is Dictionary:
			out.append(str(row.get("id", "")))
	return out


func _ensure_presets() -> void:
	for preset_id in ConfigScript.PRESET_IDS:
		if find_index(preset_id) < 0:
			playlist.insert(ConfigScript.PRESET_IDS.find(preset_id), ConfigScript.preset(preset_id).to_dict())
	if find_index(selected_id) < 0:
		selected_id = "pumpkin_panic"


func _fresh_id() -> String:
	var n := playlist.size() + 1
	var candidate := "wave_%d" % n
	while find_index(candidate) >= 0:
		n += 1
		candidate = "wave_%d" % n
	return candidate
