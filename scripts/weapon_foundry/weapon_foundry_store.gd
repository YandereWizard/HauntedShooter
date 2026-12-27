extends RefCounted
class_name WeaponFoundryStore

## Ectoplasm / Souls wallet, per-weapon mod ranks, equipped gun, and JSON save.

const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")
const Math := preload("res://scripts/weapon_foundry/weapon_foundry_math.gd")

const DEFAULT_PATH := "user://weapon_foundry.json"

var store_path := DEFAULT_PATH
var souls := Catalog.STARTING_SOULS
var equipped := Catalog.STARTING_WEAPON
var owned: Array[String] = []
var mods: Dictionary = {}
var wave := 1
var between_wave := false
var last_error := ""
var last_purchase: Dictionary = {}


func _init(path: String = DEFAULT_PATH) -> void:
	store_path = path
	reset_defaults()


func reset_defaults() -> void:
	souls = Catalog.STARTING_SOULS
	equipped = Catalog.STARTING_WEAPON
	owned = [Catalog.STARTING_WEAPON]
	mods.clear()
	for weapon_id in Catalog.WEAPON_IDS:
		mods[weapon_id] = Catalog.empty_mods()
	wave = 1
	between_wave = false
	last_error = ""
	last_purchase = {}


func ectoplasm() -> int:
	return souls


func rank_of(weapon_id: String, slot_id: String) -> int:
	if not Catalog.has_weapon(weapon_id) or not Catalog.has_mod(slot_id):
		return 0
	var row: Dictionary = mods.get(weapon_id, Catalog.empty_mods())
	return Catalog.clamp_rank(int(row.get(slot_id, 0)))


func mods_of(weapon_id: String) -> Dictionary:
	if not Catalog.has_weapon(weapon_id):
		return Catalog.empty_mods()
	var packed := Catalog.empty_mods()
	var row: Dictionary = mods.get(weapon_id, packed)
	for slot_id in Catalog.SLOT_IDS:
		packed[slot_id] = Catalog.clamp_rank(int(row.get(slot_id, 0)))
	return packed


func stats_of(weapon_id: String) -> Dictionary:
	return Math.fitted_stats(weapon_id, mods_of(weapon_id))


func preview_of(weapon_id: String, slot_id: String) -> Dictionary:
	return Math.preview_stats(weapon_id, mods_of(weapon_id), slot_id)


func upgrade_cost(weapon_id: String, slot_id: String) -> int:
	return Catalog.upgrade_cost(slot_id, rank_of(weapon_id, slot_id))


func can_upgrade(weapon_id: String, slot_id: String) -> bool:
	if not Catalog.has_weapon(weapon_id) or not Catalog.has_mod(slot_id):
		return false
	if rank_of(weapon_id, slot_id) >= Catalog.MAX_RANK:
		return false
	return souls >= upgrade_cost(weapon_id, slot_id)


func grant_souls(amount: int) -> void:
	if amount > 0:
		souls += amount


func own_weapon(weapon_id: String) -> bool:
	if not Catalog.has_weapon(weapon_id):
		return false
	if not owned.has(weapon_id):
		owned.append(weapon_id)
	return true


func equip_weapon(weapon_id: String) -> bool:
	last_error = ""
	if not Catalog.has_weapon(weapon_id):
		last_error = "unknown weapon"
		return false
	if not owned.has(weapon_id):
		last_error = "weapon not owned"
		return false
	equipped = weapon_id
	return true


func buy_mod(weapon_id: String, slot_id: String) -> bool:
	last_error = ""
	last_purchase = {}
	if not Catalog.has_weapon(weapon_id):
		last_error = "unknown weapon"
		return false
	if not Catalog.has_mod(slot_id):
		last_error = "unknown mod"
		return false
	if not owned.has(weapon_id):
		last_error = "weapon not owned"
		return false
	var rank := rank_of(weapon_id, slot_id)
	if rank >= Catalog.MAX_RANK:
		last_error = "already max rank"
		return false
	var cost := Catalog.upgrade_cost(slot_id, rank)
	if cost <= 0:
		last_error = "invalid upgrade cost"
		return false
	if souls < cost:
		last_error = "insufficient souls"
		return false
	var before := stats_of(weapon_id)
	souls -= cost
	var row: Dictionary = mods.get(weapon_id, Catalog.empty_mods())
	row[slot_id] = rank + 1
	mods[weapon_id] = row
	last_purchase = {
		"weapon_id": weapon_id,
		"slot_id": slot_id,
		"rank": rank + 1,
		"cost": cost,
		"souls": souls,
		"before": before,
		"after": stats_of(weapon_id),
		"burst": str(Catalog.mod_row(slot_id).get("burst", "FITTED!")),
	}
	return true


func buy_equipped(slot_id: String) -> bool:
	return buy_mod(equipped, slot_id)


func to_dict() -> Dictionary:
	var packed_mods := {}
	for weapon_id in Catalog.WEAPON_IDS:
		packed_mods[weapon_id] = mods_of(weapon_id)
	return {
		"version": 1,
		"souls": souls,
		"ectoplasm": souls,
		"equipped": equipped,
		"owned": owned.duplicate(),
		"mods": packed_mods,
		"wave": wave,
		"between_wave": between_wave,
	}


func from_dict(data: Dictionary) -> void:
	reset_defaults()
	if data.is_empty():
		return
	souls = maxi(int(data.get("souls", data.get("ectoplasm", Catalog.STARTING_SOULS))), 0)
	var next_equipped := str(data.get("equipped", Catalog.STARTING_WEAPON))
	owned.clear()
	var owned_raw: Variant = data.get("owned", [Catalog.STARTING_WEAPON])
	if typeof(owned_raw) == TYPE_ARRAY:
		for item in owned_raw:
			var weapon_id := str(item)
			if Catalog.has_weapon(weapon_id) and not owned.has(weapon_id):
				owned.append(weapon_id)
	if owned.is_empty():
		owned.append(Catalog.STARTING_WEAPON)
	if Catalog.has_weapon(next_equipped) and owned.has(next_equipped):
		equipped = next_equipped
	else:
		equipped = owned[0]
	var packed: Variant = data.get("mods", {})
	if typeof(packed) == TYPE_DICTIONARY:
		var rows: Dictionary = packed
		for weapon_id in Catalog.WEAPON_IDS:
			if not rows.has(weapon_id):
				continue
			var slot_raw: Variant = rows[weapon_id]
			if typeof(slot_raw) != TYPE_DICTIONARY:
				continue
			var slot_rows: Dictionary = slot_raw
			var cleaned := Catalog.empty_mods()
			for slot_id in Catalog.SLOT_IDS:
				if slot_rows.has(slot_id):
					cleaned[slot_id] = Catalog.clamp_rank(int(slot_rows[slot_id]))
			mods[weapon_id] = cleaned
	wave = maxi(int(data.get("wave", 1)), 1)
	between_wave = bool(data.get("between_wave", false))


func save() -> bool:
	last_error = ""
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		last_error = "could not write %s" % store_path
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


func load_from_disk() -> bool:
	last_error = ""
	if not FileAccess.file_exists(store_path):
		reset_defaults()
		return true
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		last_error = "could not read %s" % store_path
		return false
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		last_error = "foundry save is not a JSON object"
		reset_defaults()
		return false
	var parsed: Dictionary = json.data
	from_dict(parsed)
	return true



func wipe_file() -> void:
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))
