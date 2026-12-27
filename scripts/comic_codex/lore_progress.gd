extends RefCounted
class_name LoreProgress

## Kill-count ledger for the lore Codex. Tests point [member store_path] at a
## scratch file so a suite cannot clobber a real save.

const Catalog := preload("res://scripts/comic_codex/lore_catalog.gd")

const PATH := "user://comic_lore_codex.json"
const SCHEMA_VERSION := 1

## Tests override this so a suite cannot clobber a real save.
static var store_path := PATH

var kills: Dictionary = {}
var intro_seen := false
var preview_unlock_all := false


func _init() -> void:
	reset()


func reset() -> void:
	kills = {}
	for monster_id in Catalog.monster_ids():
		kills[monster_id] = 0
	intro_seen = false
	preview_unlock_all = false


func record_kill(monster_id: String, amount: int = 1) -> int:
	var key := monster_id.strip_edges()
	if key == "" or amount == 0:
		return kill_count(key)
	if not kills.has(key):
		kills[key] = 0
	kills[key] = maxi(0, int(kills[key]) + amount)
	return int(kills[key])


func record_kills(batch: Dictionary) -> void:
	for monster_id in batch.keys():
		record_kill(str(monster_id), int(batch[monster_id]))


func kill_count(monster_id: String) -> int:
	return maxi(0, int(kills.get(monster_id, 0)))


func total_kills() -> int:
	var total := 0
	for monster_id in kills.keys():
		total += maxi(0, int(kills[monster_id]))
	return total


func progress_for(tab: String, entry_id: String) -> int:
	if tab == "monsters":
		return kill_count(entry_id)
	return total_kills()


func is_unlocked(tab: String, entry_id: String) -> bool:
	if preview_unlock_all:
		return Catalog.has_entry(tab, entry_id)
	if not Catalog.has_entry(tab, entry_id):
		return false
	return progress_for(tab, entry_id) >= Catalog.unlock_kills(tab, entry_id)


func unlocked_ids(tab: String) -> Array[String]:
	var out: Array[String] = []
	for entry_id in Catalog.ids_for(tab):
		if is_unlocked(tab, entry_id):
			out.append(entry_id)
	return out


func filtered_ids(tab: String, unlocked_only: bool = false) -> Array[String]:
	var out: Array[String] = []
	for entry_id in Catalog.ids_for(tab):
		if unlocked_only and not is_unlocked(tab, entry_id):
			continue
		out.append(entry_id)
	return out


func mark_intro_seen() -> void:
	intro_seen = true


func seed_demo() -> void:
	reset()
	record_kills({
		"regular_zombie": 42,
		"fast_skeleton": 11,
		"heavy_zombie": 9,
		"crawler": 6,
		"ghoul": 4,
		"rindwalker": 10,
		"banshee": 3,
		"troll": 2,
		"coffin_bearer": 1,
		"grave_brute": 0,
		"grave_colossus": 1,
		"choirless_bishop": 0,
	})
	intro_seen = true


func to_dict() -> Dictionary:
	var packed := {}
	for monster_id in Catalog.monster_ids():
		packed[monster_id] = kill_count(monster_id)
	for monster_id in kills.keys():
		if not packed.has(monster_id):
			packed[str(monster_id)] = kill_count(str(monster_id))
	return {
		"schema": SCHEMA_VERSION,
		"kills": packed,
		"intro_seen": intro_seen,
	}


func from_dict(raw: Variant) -> void:
	reset()
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var data: Dictionary = raw
	intro_seen = bool(data.get("intro_seen", false))
	var packed: Variant = data.get("kills", {})
	if typeof(packed) != TYPE_DICTIONARY:
		return
	for monster_id in (packed as Dictionary).keys():
		kills[str(monster_id)] = maxi(0, int((packed as Dictionary)[monster_id]))


func save_to_disk() -> bool:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	return true


func load_from_disk() -> bool:
	if not FileAccess.file_exists(store_path):
		reset()
		return false
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		reset()
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		reset()
		return false
	from_dict(json.data)
	return true


func wipe_disk() -> void:
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))
	reset()
