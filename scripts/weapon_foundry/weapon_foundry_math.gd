extends RefCounted
class_name WeaponFoundryMath

## Stat stacking for foundry mods. Each slot keeps one rank. Different slots
## add together. A higher rank replaces the previous rank of that same slot.

const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")


static func base_stats(weapon_id: String) -> Dictionary:
	var row := Catalog.weapon_row(weapon_id)
	if row.is_empty():
		return {}
	return {
		"weapon_id": weapon_id,
		"damage": float(row.get("damage", 0.0)),
		"salt_damage": 0.0,
		"magazine": int(row.get("magazine", 0)),
		"reload": float(row.get("reload", 0.0)),
		"pierce": int(row.get("pierce", 0)),
		"crit_chance": float(row.get("crit_chance", 0.0)),
		"melee": 0.0,
		"close_bonus": 0.0,
		"sizzle_chance": 0.0,
		"sizzle_bonus": 0.0,
		"cleave": 0,
		"reload_cut": 0.0,
	}


static func fitted_stats(weapon_id: String, mods: Dictionary) -> Dictionary:
	var stats := base_stats(weapon_id)
	if stats.is_empty():
		return {}
	var bayonet := Catalog.rank_row(Catalog.SLOT_BAYONET, int(mods.get(Catalog.SLOT_BAYONET, 0)))
	var salt := Catalog.rank_row(Catalog.SLOT_SALT, int(mods.get(Catalog.SLOT_SALT, 0)))
	var scope := Catalog.rank_row(Catalog.SLOT_SCOPE, int(mods.get(Catalog.SLOT_SCOPE, 0)))
	var drum := Catalog.rank_row(Catalog.SLOT_DRUM, int(mods.get(Catalog.SLOT_DRUM, 0)))

	if not bayonet.is_empty():
		stats["melee"] = float(bayonet.get("melee", 0.0))
		stats["close_bonus"] = float(bayonet.get("close_bonus", 0.0))
		stats["cleave"] = int(bayonet.get("cleave", 0))
	if not salt.is_empty():
		stats["salt_damage"] = float(salt.get("salt_damage", 0.0))
		stats["sizzle_chance"] = float(salt.get("sizzle_chance", 0.0))
		stats["sizzle_bonus"] = float(salt.get("sizzle_bonus", 0.0))
	if not scope.is_empty():
		stats["crit_chance"] = float(stats["crit_chance"]) + float(scope.get("crit_chance", 0.0))
		stats["pierce"] = int(stats["pierce"]) + int(scope.get("pierce", 0))
	if not drum.is_empty():
		stats["magazine"] = int(stats["magazine"]) + int(drum.get("magazine", 0))
		stats["reload_cut"] = float(drum.get("reload_cut", 0.0))
		stats["reload"] = float(stats["reload"]) * (1.0 - float(stats["reload_cut"]))

	stats["shot_damage"] = float(stats["damage"]) + float(stats["salt_damage"])
	stats["close_damage"] = float(stats["shot_damage"]) * (1.0 + float(stats["close_bonus"]))
	stats["crit_chance"] = clampf(float(stats["crit_chance"]), 0.0, 0.95)
	stats["reload"] = maxf(float(stats["reload"]), 0.35)
	return stats


static func preview_stats(weapon_id: String, mods: Dictionary, slot_id: String) -> Dictionary:
	var next_mods := mods.duplicate(true)
	var current := Catalog.clamp_rank(int(next_mods.get(slot_id, 0)))
	if current < Catalog.MAX_RANK:
		next_mods[slot_id] = current + 1
	return fitted_stats(weapon_id, next_mods)


static func compare(before: Dictionary, after: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var specs := [
		{"key": "shot_damage", "label": "Shot Damage", "better": "high", "cap": 90.0, "fmt": "num"},
		{"key": "close_damage", "label": "Close Damage", "better": "high", "cap": 110.0, "fmt": "num"},
		{"key": "melee", "label": "Bayonet Cleave", "better": "high", "cap": 24.0, "fmt": "num"},
		{"key": "salt_damage", "label": "Holy Salt", "better": "high", "cap": 22.0, "fmt": "num"},
		{"key": "crit_chance", "label": "Crit Chance", "better": "high", "cap": 0.40, "fmt": "pct"},
		{"key": "pierce", "label": "Pierce", "better": "high", "cap": 4.0, "fmt": "int"},
		{"key": "magazine", "label": "Magazine", "better": "high", "cap": 48.0, "fmt": "int"},
		{"key": "reload", "label": "Reload", "better": "low", "cap": 3.6, "fmt": "sec"},
		{"key": "sizzle_chance", "label": "SIZZLE!", "better": "high", "cap": 0.45, "fmt": "pct"},
	]
	for spec in specs:
		var key := str(spec["key"])
		var before_value := float(before.get(key, 0.0))
		var after_value := float(after.get(key, before_value))
		rows.append({
			"key": key,
			"label": spec["label"],
			"better": spec["better"],
			"cap": spec["cap"],
			"fmt": spec["fmt"],
			"before": before_value,
			"after": after_value,
			"delta": after_value - before_value,
		})
	return rows


static func format_stat(value: float, fmt: String) -> String:
	match fmt:
		"pct":
			return "%d%%" % int(round(value * 100.0))
		"int":
			return str(int(round(value)))
		"sec":
			return "%.2fs" % value
		_:
			return str(int(round(value)))


static func roll_sizzle(stats: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var chance := float(stats.get("sizzle_chance", 0.0))
	var proc := chance > 0.0 and rng.randf() < chance
	var bonus := float(stats.get("sizzle_bonus", 0.0)) if proc else 0.0
	return {
		"proc": proc,
		"burst": "SIZZLE!" if proc else "",
		"bonus": bonus,
		"damage": float(stats.get("shot_damage", 0.0)) + bonus,
	}


static func close_hit(stats: Dictionary, distance: float, close_range: float = 180.0) -> float:
	var damage := float(stats.get("shot_damage", 0.0))
	if distance <= close_range:
		damage *= 1.0 + float(stats.get("close_bonus", 0.0))
		damage += float(stats.get("melee", 0.0))
	return damage
