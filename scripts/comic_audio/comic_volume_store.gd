extends RefCounted
class_name ComicVolumeStore

## Master / Music / SFX volumes and mute, saved under user://.

const DEFAULT_PATH := "user://comic_audio_mixer.json"
const DEFAULT_MASTER := 0.86
const DEFAULT_MUSIC := 0.74
const DEFAULT_SFX := 0.82

var store_path := DEFAULT_PATH
var master := DEFAULT_MASTER
var music := DEFAULT_MUSIC
var sfx := DEFAULT_SFX
var muted := false


func set_master(linear: float) -> void:
	master = clampf(linear, 0.0, 1.0)


func set_music(linear: float) -> void:
	music = clampf(linear, 0.0, 1.0)


func set_sfx(linear: float) -> void:
	sfx = clampf(linear, 0.0, 1.0)


func set_muted(value: bool) -> void:
	muted = value


func toggle_mute() -> void:
	muted = not muted


func effective_music() -> float:
	if muted:
		return 0.0
	return master * music


func effective_sfx() -> float:
	if muted:
		return 0.0
	return master * sfx


func to_dict() -> Dictionary:
	return {
		"master": master,
		"music": music,
		"sfx": sfx,
		"muted": muted,
	}


func from_dict(data: Dictionary) -> void:
	master = clampf(float(data.get("master", master)), 0.0, 1.0)
	music = clampf(float(data.get("music", music)), 0.0, 1.0)
	sfx = clampf(float(data.get("sfx", sfx)), 0.0, 1.0)
	muted = bool(data.get("muted", muted))


func save_to_disk() -> bool:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


func load_from_disk() -> bool:
	if not FileAccess.file_exists(store_path):
		return false
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	from_dict(parsed)
	return true


func wipe_disk() -> void:
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))
