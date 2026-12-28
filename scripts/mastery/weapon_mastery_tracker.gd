extends RefCounted
class_name WeaponMasteryTracker

## Per-weapon comic mastery ledger. Auto-discovers the HauntedShooter gun
## roster, tracks kill milestones, unlocks stamp badges and skin palettes,
## and persists to user://weapon_mastery.json.

signal kill_recorded(weapon_id: String, kills: int)
signal tier_unlocked(weapon_id: String, tier_name: String)
signal skin_equipped(weapon_id: String, tier_index: int)

const PATH := "user://weapon_mastery.json"
const WEAPON_DIR := "res://assets/data/weapons"
const PaletteScript := preload("res://scripts/mastery/comic_mastery_palette.gd")

const TIER_NONE := 0
const TIERS := [
	{"index": 1, "name": "Bronze Ink", "kills": 15, "stamp": "BRONZE"},
	{"index": 2, "name": "Silver Halftone", "kills": 50, "stamp": "HALFTONE"},
	{"index": 3, "name": "Golden Pulp", "kills": 125, "stamp": "PULP"},
	{"index": 4, "name": "Cursed Comic Chrome", "kills": 250, "stamp": "CHROME"},
]

## Tests override this so a suite cannot clobber a real save.
static var store_path := PATH

var weapons: Dictionary = {}
var roster: Array[Dictionary] = []
var auto_save := true


func _init() -> void:
	roster = discover_roster()
	load_persistent()


static func discover_roster() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var seen := {}
	_collect_dir(WEAPON_DIR, rows, seen)
	_collect_content_db(rows, seen)
	rows.sort_custom(_roster_before)
	return rows


static func discovered_ids() -> Array[String]:
	var ids: Array[String] = []
	for row in discover_roster():
		ids.append(str(row.get("id", "")))
	return ids


static func empty_record() -> Dictionary:
	return {
		"kills": 0,
		"crits": 0,
		"boss_kills": 0,
		"waves_cleared": 0,
		"equipped_skin": TIER_NONE,
		"unlocked_tier": TIER_NONE,
	}


static func tier_count() -> int:
	return TIERS.size()


static func tier_row(tier_index: int) -> Dictionary:
	for row in TIERS:
		if int(row["index"]) == tier_index:
			return row
	return {}


static func tier_name(tier_index: int) -> String:
	var row := tier_row(tier_index)
	if row.is_empty():
		return "Unstamped"
	return str(row["name"])


static func tier_kills(tier_index: int) -> int:
	var row := tier_row(tier_index)
	if row.is_empty():
		return 0
	return int(row["kills"])


static func tier_for_kills(kills: int) -> int:
	var unlocked := TIER_NONE
	for row in TIERS:
		if kills >= int(row["kills"]):
			unlocked = int(row["index"])
	return unlocked


func display_name(weapon_id: String) -> String:
	for row in roster:
		if str(row.get("id", "")) == weapon_id:
			var named := str(row.get("display_name", ""))
			if named != "":
				return named
	return weapon_id


func has_weapon(weapon_id: String) -> bool:
	return weapons.has(weapon_id)


func record_for(weapon_id: String) -> Dictionary:
	_ensure(weapon_id)
	return (weapons[weapon_id] as Dictionary).duplicate(true)


func kills_of(weapon_id: String) -> int:
	return int(record_for(weapon_id).get("kills", 0))


func crits_of(weapon_id: String) -> int:
	return int(record_for(weapon_id).get("crits", 0))


func boss_kills_of(weapon_id: String) -> int:
	return int(record_for(weapon_id).get("boss_kills", 0))


func waves_cleared_of(weapon_id: String) -> int:
	return int(record_for(weapon_id).get("waves_cleared", 0))


func unlocked_tier(weapon_id: String) -> int:
	return int(record_for(weapon_id).get("unlocked_tier", TIER_NONE))


func equipped_skin(weapon_id: String) -> int:
	return int(record_for(weapon_id).get("equipped_skin", TIER_NONE))


func is_tier_unlocked(weapon_id: String, tier_index: int) -> bool:
	if tier_index <= TIER_NONE:
		return true
	return unlocked_tier(weapon_id) >= tier_index


func next_tier_index(weapon_id: String) -> int:
	var current := unlocked_tier(weapon_id)
	if current >= TIERS.size():
		return TIER_NONE
	return current + 1


func next_tier_kills(weapon_id: String) -> int:
	var nxt := next_tier_index(weapon_id)
	if nxt == TIER_NONE:
		return tier_kills(TIERS.size())
	return tier_kills(nxt)


func progress_ratio(weapon_id: String) -> float:
	var kills := kills_of(weapon_id)
	var current := unlocked_tier(weapon_id)
	if current >= TIERS.size():
		return 1.0
	var floor_kills := 0 if current <= TIER_NONE else tier_kills(current)
	var ceil_kills := next_tier_kills(weapon_id)
	var span := maxi(ceil_kills - floor_kills, 1)
	return clampf(float(kills - floor_kills) / float(span), 0.0, 1.0)


func record_kill(weapon_id: String, crit: bool = false, boss: bool = false, count: int = 1) -> Dictionary:
	if weapon_id.strip_edges() == "" or count <= 0:
		return record_for(weapon_id) if weapon_id.strip_edges() != "" else empty_record()
	_ensure(weapon_id)
	var row: Dictionary = weapons[weapon_id]
	var before := int(row.get("unlocked_tier", TIER_NONE))
	row["kills"] = int(row.get("kills", 0)) + count
	if crit:
		row["crits"] = int(row.get("crits", 0)) + count
	if boss:
		row["boss_kills"] = int(row.get("boss_kills", 0)) + count
	var after := tier_for_kills(int(row["kills"]))
	row["unlocked_tier"] = after
	weapons[weapon_id] = row
	kill_recorded.emit(weapon_id, int(row["kills"]))
	if after > before:
		for tier_index in range(before + 1, after + 1):
			tier_unlocked.emit(weapon_id, tier_name(tier_index))
	_maybe_save()
	return record_for(weapon_id)


func record_crit(weapon_id: String, count: int = 1) -> Dictionary:
	if weapon_id.strip_edges() == "" or count <= 0:
		return empty_record()
	_ensure(weapon_id)
	var row: Dictionary = weapons[weapon_id]
	row["crits"] = int(row.get("crits", 0)) + count
	weapons[weapon_id] = row
	_maybe_save()
	return record_for(weapon_id)


func record_boss_kill(weapon_id: String, count: int = 1) -> Dictionary:
	return record_kill(weapon_id, false, true, count)


func record_wave_cleared(weapon_id: String, count: int = 1) -> Dictionary:
	if weapon_id.strip_edges() == "" or count <= 0:
		return empty_record()
	_ensure(weapon_id)
	var row: Dictionary = weapons[weapon_id]
	row["waves_cleared"] = int(row.get("waves_cleared", 0)) + count
	weapons[weapon_id] = row
	_maybe_save()
	return record_for(weapon_id)


func add_kills(weapon_id: String, count: int) -> Dictionary:
	return record_kill(weapon_id, false, false, count)


func equip_skin(weapon_id: String, tier_index: int) -> bool:
	if weapon_id.strip_edges() == "":
		return false
	_ensure(weapon_id)
	if tier_index < TIER_NONE or tier_index > TIERS.size():
		return false
	if tier_index > TIER_NONE and not is_tier_unlocked(weapon_id, tier_index):
		return false
	var row: Dictionary = weapons[weapon_id]
	row["equipped_skin"] = tier_index
	weapons[weapon_id] = row
	skin_equipped.emit(weapon_id, tier_index)
	_maybe_save()
	return true


func unequip_skin(weapon_id: String) -> bool:
	return equip_skin(weapon_id, TIER_NONE)


func skin_palette(weapon_id: String) -> Dictionary:
	return PaletteScript.palette_for(equipped_skin(weapon_id))


func to_dict() -> Dictionary:
	var packed := {}
	for weapon_id in weapons.keys():
		packed[str(weapon_id)] = record_for(str(weapon_id))
	return {
		"version": 1,
		"weapons": packed,
	}


func from_dict(blob: Dictionary) -> void:
	weapons.clear()
	roster = discover_roster()
	var packed: Dictionary = blob.get("weapons", {})
	if typeof(packed) != TYPE_DICTIONARY:
		packed = {}
	for weapon_id in packed.keys():
		var id := str(weapon_id)
		_ensure(id)
		var src: Dictionary = packed[weapon_id] if typeof(packed[weapon_id]) == TYPE_DICTIONARY else {}
		var row := empty_record()
		row["kills"] = maxi(int(src.get("kills", 0)), 0)
		row["crits"] = maxi(int(src.get("crits", 0)), 0)
		row["boss_kills"] = maxi(int(src.get("boss_kills", 0)), 0)
		row["waves_cleared"] = maxi(int(src.get("waves_cleared", 0)), 0)
		row["unlocked_tier"] = tier_for_kills(int(row["kills"]))
		var skin := int(src.get("equipped_skin", TIER_NONE))
		if skin < TIER_NONE or skin > int(row["unlocked_tier"]):
			skin = TIER_NONE
		row["equipped_skin"] = skin
		weapons[id] = row
	_ensure_roster()


func save_persistent() -> bool:
	var path := store_path
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("WeaponMasteryTracker could not write %s" % path)
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	return true


func load_persistent() -> bool:
	_ensure_roster()
	if not FileAccess.file_exists(store_path):
		return false
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	from_dict(parsed)
	return true


func clear_persistent() -> void:
	weapons.clear()
	_ensure_roster()
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))


func seed_demo() -> void:
	## QA wall: mixed tiers so the trophy board shows every stamp at once.
	var seeds := {
		"starter_pistol": {"kills": 250, "crits": 41, "boss_kills": 6, "waves_cleared": 30, "skin": 4},
		"rifle": {"kills": 132, "crits": 28, "boss_kills": 4, "waves_cleared": 22, "skin": 3},
		"smg": {"kills": 64, "crits": 11, "boss_kills": 1, "waves_cleared": 14, "skin": 2},
		"shotgun": {"kills": 18, "crits": 3, "boss_kills": 0, "waves_cleared": 6, "skin": 1},
		"revolver": {"kills": 51, "crits": 19, "boss_kills": 2, "waves_cleared": 11, "skin": 2},
		"blunderbuss": {"kills": 9, "crits": 1, "boss_kills": 0, "waves_cleared": 3, "skin": 0},
		"crossbow": {"kills": 125, "crits": 33, "boss_kills": 3, "waves_cleared": 18, "skin": 3},
		"censer": {"kills": 47, "crits": 6, "boss_kills": 1, "waves_cleared": 9, "skin": 0},
		"pumpkin": {"kills": 22, "crits": 2, "boss_kills": 0, "waves_cleared": 5, "skin": 1},
		"tesla": {"kills": 201, "crits": 24, "boss_kills": 5, "waves_cleared": 26, "skin": 3},
		"organ": {"kills": 15, "crits": 0, "boss_kills": 0, "waves_cleared": 4, "skin": 1},
		"chandelier": {"kills": 88, "crits": 9, "boss_kills": 2, "waves_cleared": 12, "skin": 2},
		"phonograph": {"kills": 36, "crits": 4, "boss_kills": 1, "waves_cleared": 8, "skin": 1},
		"toaster": {"kills": 12, "crits": 1, "boss_kills": 0, "waves_cleared": 2, "skin": 0},
		"cuckoo": {"kills": 70, "crits": 8, "boss_kills": 1, "waves_cleared": 10, "skin": 2},
		"vacuum": {"kills": 255, "crits": 17, "boss_kills": 7, "waves_cleared": 28, "skin": 4},
	}
	var keep_auto := auto_save
	auto_save = false
	for weapon_id in seeds.keys():
		_ensure(str(weapon_id))
		var spec: Dictionary = seeds[weapon_id]
		var row := empty_record()
		row["kills"] = int(spec["kills"])
		row["crits"] = int(spec["crits"])
		row["boss_kills"] = int(spec["boss_kills"])
		row["waves_cleared"] = int(spec["waves_cleared"])
		row["unlocked_tier"] = tier_for_kills(int(row["kills"]))
		var skin := int(spec["skin"])
		if skin > int(row["unlocked_tier"]):
			skin = int(row["unlocked_tier"])
		row["equipped_skin"] = skin
		weapons[str(weapon_id)] = row
	auto_save = keep_auto
	_maybe_save()


func _ensure(weapon_id: String) -> void:
	if weapon_id.strip_edges() == "":
		return
	if not weapons.has(weapon_id):
		weapons[weapon_id] = empty_record()
	_ensure_roster_entry(weapon_id)


func _ensure_roster() -> void:
	if roster.is_empty():
		roster = discover_roster()
	for row in roster:
		_ensure(str(row.get("id", "")))


func _ensure_roster_entry(weapon_id: String) -> void:
	for row in roster:
		if str(row.get("id", "")) == weapon_id:
			return
	roster.append({
		"id": weapon_id,
		"display_name": weapon_id,
		"slot": 99,
		"tagline": "",
	})


func _maybe_save() -> void:
	if auto_save:
		save_persistent()


static func _collect_dir(dir_path: String, rows: Array[Dictionary], seen: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var names := dir.get_files()
	names.sort()
	for file_name in names:
		if not str(file_name).ends_with(".tres"):
			continue
		var res: Resource = load(dir_path.path_join(file_name))
		if res == null:
			continue
		_push_weapon(res, rows, seen)


static func _collect_content_db(rows: Array[Dictionary], seen: Dictionary) -> void:
	if not ClassDB.class_exists("ContentDB") and not ResourceLoader.exists("res://scripts/data/content_db.gd"):
		return
	var db := ContentDB.load_default()
	if db == null:
		return
	for weapon_id in db.weapons.keys():
		_push_weapon(db.weapons[weapon_id], rows, seen)


static func _push_weapon(res: Resource, rows: Array[Dictionary], seen: Dictionary) -> void:
	if res == null:
		return
	var id := str(res.get("id")).strip_edges()
	if id == "" or seen.has(id):
		return
	seen[id] = true
	var named := str(res.get("display_name")).strip_edges()
	rows.append({
		"id": id,
		"display_name": named if named != "" else id,
		"slot": int(res.get("slot")),
		"tagline": str(res.get("tagline")),
	})


static func _roster_before(a: Dictionary, b: Dictionary) -> bool:
	var slot_a := int(a.get("slot", 99))
	var slot_b := int(b.get("slot", 99))
	if slot_a == slot_b:
		return str(a.get("id", "")) < str(b.get("id", ""))
	return slot_a < slot_b
