extends RefCounted
class_name WeaponPreview

## Estate Ledger weapon card copy. Path lines come from the same upgrade
## resources the Weapons page reads, so a later rank rename stays in one place.

const WACKY := ["chandelier", "phonograph", "toaster", "cuckoo", "vacuum"]
const FALLBACK := {
	"starter_pistol": "A steady sidearm for the first nights on the roof.",
	"rifle": "Slow shots that punch through a body and keep going.",
	"smg": "A close-range spray that fans out down the hill.",
}


static func blurb(data: WeaponData) -> String:
	if data == null:
		return ""
	if data.tagline != "":
		return data.tagline
	if FALLBACK.has(data.id):
		return str(FALLBACK[data.id])
	return data.display_name


static func unlock_label(weapon_id: String, level: int) -> String:
	if MetaProgression.weapon_open(weapon_id, level):
		return "Unlocked"
	return "Level %d" % MetaProgression.weapon_unlock_level(weapon_id)


static func path_lines(db: ContentDB, weapon_id: String) -> PackedStringArray:
	var lines := PackedStringArray()
	if db == null:
		return lines
	var catalog: Dictionary = db.weapon_upgrades
	if not WeaponPaths.has_paths(catalog, weapon_id):
		lines.append("This gun has no level-up paths.")
		return lines
	var wacky := WACKY.has(weapon_id)
	for path_id in WeaponPaths.path_ids(catalog, weapon_id):
		var title := WeaponPaths.path_name(catalog, weapon_id, path_id)
		var ranks: Array = WeaponPaths.ranks(catalog, weapon_id, path_id)
		if wacky:
			lines.append("%s · 5-rank slow ramp" % title)
			for row in ranks:
				for data in row:
					var rank := int(data.path_rank)
					var mark := ""
					if rank == 3:
						mark = " · Rank 3 Keystone"
					elif rank == 5:
						mark = " · Rank 5 payoff"
					lines.append("R%d  %s%s" % [rank, data.display_name, mark])
		else:
			var bits: PackedStringArray = PackedStringArray()
			for row in ranks:
				var names: PackedStringArray = PackedStringArray()
				for data in row:
					names.append(str(data.display_name))
				bits.append("R%d %s" % [int(row[0].path_rank) if row.size() > 0 else 0, " / ".join(names)])
			lines.append("%s: %s" % [title, " · ".join(bits)])
	return lines


static func _short(text: String) -> String:
	var line := text.strip_edges()
	var cut := line.find(". ")
	if cut > 12:
		line = line.substr(cut + 2)
	if line.length() > 92:
		line = line.substr(0, 89) + "…"
	return line
