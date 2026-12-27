extends RefCounted
class_name TrapWorkshopStore

## Scrap wallet, trap tiers, refunds, and JSON persistence for the workshop.

const Catalog := preload("res://scripts/traps_workshop/trap_workshop_catalog.gd")

const DEFAULT_PATH := "user://trap_workshop.json"

var store_path := DEFAULT_PATH
var scrap := Catalog.STARTING_SCRAP
var tiers: Dictionary = {}
var last_error := ""


func _init(path: String = DEFAULT_PATH) -> void:
	store_path = path
	reset_defaults()


func reset_defaults() -> void:
	scrap = Catalog.STARTING_SCRAP
	tiers.clear()
	for trap_id in Catalog.IDS:
		tiers[trap_id] = Catalog.MIN_TIER
	last_error = ""


func tier_of(trap_id: String) -> int:
	if not Catalog.has_trap(trap_id):
		return 0
	return Catalog.clamp_tier(int(tiers.get(trap_id, Catalog.MIN_TIER)))


func stats_of(trap_id: String) -> Dictionary:
	return Catalog.tier_row(trap_id, tier_of(trap_id))


func next_stats(trap_id: String) -> Dictionary:
	var tier := tier_of(trap_id)
	if tier >= Catalog.MAX_TIER:
		return {}
	return Catalog.tier_row(trap_id, tier + 1)


func upgrade_cost(trap_id: String) -> int:
	return Catalog.next_upgrade_cost(trap_id, tier_of(trap_id))


func refund_amount(trap_id: String) -> int:
	return Catalog.refund_value(trap_id, tier_of(trap_id))


func can_upgrade(trap_id: String) -> bool:
	if not Catalog.has_trap(trap_id):
		return false
	if tier_of(trap_id) >= Catalog.MAX_TIER:
		return false
	return scrap >= upgrade_cost(trap_id)


func can_refund(trap_id: String) -> bool:
	return Catalog.has_trap(trap_id) and tier_of(trap_id) > Catalog.MIN_TIER


func upgrade(trap_id: String) -> bool:
	last_error = ""
	if not Catalog.has_trap(trap_id):
		last_error = "unknown trap"
		return false
	var tier := tier_of(trap_id)
	if tier >= Catalog.MAX_TIER:
		last_error = "already max tier"
		return false
	var cost := Catalog.next_upgrade_cost(trap_id, tier)
	if cost <= 0:
		last_error = "invalid upgrade cost"
		return false
	if scrap < cost:
		last_error = "insufficient scrap"
		return false
	scrap -= cost
	tiers[trap_id] = tier + 1
	return true


func refund(trap_id: String) -> bool:
	last_error = ""
	if not Catalog.has_trap(trap_id):
		last_error = "unknown trap"
		return false
	var tier := tier_of(trap_id)
	if tier <= Catalog.MIN_TIER:
		last_error = "nothing to refund"
		return false
	var payout := Catalog.refund_value(trap_id, tier)
	tiers[trap_id] = tier - 1
	scrap += payout
	return true


func grant_scrap(amount: int) -> void:
	if amount > 0:
		scrap += amount


func to_dict() -> Dictionary:
	var packed := {}
	for trap_id in Catalog.IDS:
		packed[trap_id] = tier_of(trap_id)
	return {
		"scrap": scrap,
		"tiers": packed,
		"version": 1,
	}


func from_dict(data: Dictionary) -> void:
	reset_defaults()
	if data.is_empty():
		return
	scrap = maxi(int(data.get("scrap", Catalog.STARTING_SCRAP)), 0)
	var packed: Variant = data.get("tiers", {})
	if typeof(packed) != TYPE_DICTIONARY:
		return
	var rows: Dictionary = packed
	for trap_id in Catalog.IDS:
		if rows.has(trap_id):
			tiers[trap_id] = Catalog.clamp_tier(int(rows[trap_id]))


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
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "workshop save is not JSON object"
		reset_defaults()
		return false
	from_dict(parsed)
	return true


func wipe_file() -> void:
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))
