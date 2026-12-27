extends RefCounted
class_name WardrobeStore

## Per-defender equipped cosmetics. Tests point [member store_path] at a
## scratch file so a suite cannot clobber a real wardrobe save.

const Catalog := preload("res://scripts/wardrobe/wardrobe_catalog.gd")

const PATH := "user://wardrobe_loadout.json"
const SCHEMA_VERSION := 1

## Tests override this so a suite cannot clobber a real save.
static var store_path := PATH

var preview_unlock_all := false
var progress: Dictionary = Catalog.empty_progress()
var equipped: Dictionary = {}


func _init() -> void:
	reset_defaults()


func reset_defaults() -> void:
	preview_unlock_all = false
	progress = Catalog.empty_progress()
	equipped = {}
	for defender_id in Catalog.defender_ids():
		equipped[defender_id] = Catalog.default_loadout(defender_id)


func set_preview_unlock_all(enabled: bool) -> void:
	preview_unlock_all = enabled
	_revalidate_all()


func set_progress(waves_cleared: int, bosses_defeated: int, endless_wave: int) -> void:
	progress = Catalog.sanitize_progress({
		Catalog.UNLOCK_WAVES: waves_cleared,
		Catalog.UNLOCK_BOSSES: bosses_defeated,
		Catalog.UNLOCK_ENDLESS: endless_wave,
	})
	_revalidate_all()


func bump_progress(kind: String, amount: int = 1) -> void:
	if kind not in [Catalog.UNLOCK_WAVES, Catalog.UNLOCK_BOSSES, Catalog.UNLOCK_ENDLESS]:
		return
	progress[kind] = maxi(0, int(progress.get(kind, 0)) + amount)
	_revalidate_all()


func is_unlocked(slot: String, item_id: String) -> bool:
	return Catalog.is_unlocked(slot, item_id, progress, preview_unlock_all)


func unlocked_ids(slot: String) -> Array[String]:
	var out: Array[String] = []
	for item_id in Catalog.item_ids(slot):
		if is_unlocked(slot, item_id):
			out.append(item_id)
	return out


func equipped_for(defender_id: String) -> Dictionary:
	var key := _safe_defender(defender_id)
	return (equipped.get(key, Catalog.default_loadout(key)) as Dictionary).duplicate(true)


func equipped_item(defender_id: String, slot: String) -> String:
	return str(equipped_for(defender_id).get(slot, Catalog.default_item(slot)))


func can_equip(defender_id: String, slot: String, item_id: String) -> bool:
	if not Catalog.has_defender(defender_id):
		return false
	if slot not in Catalog.SLOTS:
		return false
	return is_unlocked(slot, item_id)


func equip_item(defender_id: String, slot: String, item_id: String) -> bool:
	if not can_equip(defender_id, slot, item_id):
		return false
	var loadout := equipped_for(defender_id)
	loadout[slot] = item_id
	equipped[defender_id] = sanitize_loadout(defender_id, loadout)
	return true


func equip_loadout(defender_id: String, loadout: Dictionary) -> bool:
	if not Catalog.has_defender(defender_id):
		return false
	for slot in Catalog.SLOTS:
		var item_id := str(loadout.get(slot, Catalog.default_item(slot)))
		if not can_equip(defender_id, slot, item_id):
			return false
	equipped[defender_id] = sanitize_loadout(defender_id, loadout)
	return true


func randomize_loadout(defender_id: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var roller := rng
	if roller == null:
		roller = RandomNumberGenerator.new()
		roller.randomize()
	var loadout := {}
	for slot in Catalog.SLOTS:
		var options := unlocked_ids(slot)
		if options.is_empty():
			loadout[slot] = Catalog.default_item(slot)
		else:
			loadout[slot] = options[roller.randi_range(0, options.size() - 1)]
	return loadout


func sanitize_loadout(defender_id: String, raw: Variant) -> Dictionary:
	var key := _safe_defender(defender_id)
	var clean := Catalog.default_loadout(key)
	if typeof(raw) != TYPE_DICTIONARY:
		return clean
	var data: Dictionary = raw
	for slot in Catalog.SLOTS:
		var item_id := str(data.get(slot, clean[slot]))
		if is_unlocked(slot, item_id):
			clean[slot] = item_id
	return clean


func to_dict() -> Dictionary:
	_revalidate_all()
	var packed := {}
	for defender_id in Catalog.defender_ids():
		packed[defender_id] = equipped_for(defender_id)
	return {
		"schema": SCHEMA_VERSION,
		"preview_unlock_all": preview_unlock_all,
		"progress": progress.duplicate(true),
		"equipped": packed,
	}


func from_dict(raw: Variant) -> void:
	reset_defaults()
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var data: Dictionary = raw
	preview_unlock_all = bool(data.get("preview_unlock_all", false))
	progress = Catalog.sanitize_progress(data.get("progress", {}))
	var packed: Variant = data.get("equipped", {})
	if typeof(packed) != TYPE_DICTIONARY:
		packed = {}
	for defender_id in Catalog.defender_ids():
		equipped[defender_id] = sanitize_loadout(defender_id, (packed as Dictionary).get(defender_id, {}))


func save_to_disk() -> bool:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	return true


func load_from_disk() -> bool:
	if not FileAccess.file_exists(store_path):
		reset_defaults()
		return false
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		reset_defaults()
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		reset_defaults()
		return false
	from_dict(json.data)
	return true


func wipe_disk() -> void:
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))
	reset_defaults()


func _revalidate_all() -> void:
	for defender_id in Catalog.defender_ids():
		equipped[defender_id] = sanitize_loadout(defender_id, equipped.get(defender_id, {}))


func _safe_defender(defender_id: String) -> String:
	if Catalog.has_defender(defender_id):
		return defender_id
	return Catalog.DEFENDER_BARNABY
