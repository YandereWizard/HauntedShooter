extends RefCounted
class_name ComicPerkStats

## Turns owned perk ids into a combat stat sheet, including 2- and 3-piece
## synergy bonuses. The draft owns the ids; this file only does the math.

const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")


static func tag_counts(owned: Array) -> Dictionary:
	var counts := {
		Catalog.TAG_PYRO: 0,
		Catalog.TAG_SOUL: 0,
		Catalog.TAG_CRIT: 0,
		Catalog.TAG_TRAP: 0,
	}
	var seen := {}
	for raw in owned:
		var perk_id := str(raw)
		if seen.has(perk_id) or not Catalog.has_perk(perk_id):
			continue
		seen[perk_id] = true
		var tag := Catalog.tag_of(perk_id)
		if counts.has(tag):
			counts[tag] = int(counts[tag]) + 1
	return counts


static func active_synergies(owned: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var counts := tag_counts(owned)
	for tag in [Catalog.TAG_PYRO, Catalog.TAG_SOUL, Catalog.TAG_CRIT, Catalog.TAG_TRAP]:
		var count := int(counts.get(tag, 0))
		var tier := Catalog.synergy_tier(count)
		if tier <= 0:
			continue
		var two := Catalog.synergy_bonus(tag, 1)
		out.append({
			"tag": tag,
			"name": Catalog.tag_label(tag),
			"count": count,
			"tier": 1,
			"id": str(two.get("id", "")),
			"badge": str(two.get("badge", "")),
			"callout": str(two.get("callout", "")),
			"mods": (two.get("mods", {}) as Dictionary).duplicate(true),
		})
		if tier >= 2:
			var three := Catalog.synergy_bonus(tag, 2)
			out.append({
				"tag": tag,
				"name": Catalog.tag_label(tag),
				"count": count,
				"tier": 2,
				"id": str(three.get("id", "")),
				"badge": str(three.get("badge", "")),
				"callout": str(three.get("callout", "")),
				"mods": (three.get("mods", {}) as Dictionary).duplicate(true),
			})
	return out


static func sheet_for(owned: Array) -> Dictionary:
	var stats := Catalog.empty_stats()
	var seen := {}
	for raw in owned:
		var perk_id := str(raw)
		if seen.has(perk_id) or not Catalog.has_perk(perk_id):
			continue
		seen[perk_id] = true
		Catalog.add_mods(stats, Catalog.perk_row(perk_id).get("mods", {}))
	for bonus in active_synergies(owned):
		Catalog.add_mods(stats, bonus.get("mods", {}))
	return stats


static func badge_lines(owned: Array) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for bonus in active_synergies(owned):
		lines.append("%s  %s" % [str(bonus.get("badge", "")), str(bonus.get("name", ""))])
	return lines
