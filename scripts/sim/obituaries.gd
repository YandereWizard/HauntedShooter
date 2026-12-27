extends RefCounted
class_name Obituaries

## Free next-wave newspaper. The shop strip reads the active stage's 30-wave
## tables, so Northgate Mansion, the Moonlit Cemetery Chapel, and The Weeping
## Orchard each preview the enemies that night actually debuts. Restless Dead
## mixes those same tables before the chips print.

const LOOKAHEAD := 5
const FODDER := "regular_zombie"
const DANGEROUS := [
	"heavy_zombie",
	"banshee",
	"coffin_bearer",
	"troll",
	"grave_brute",
	"grave_colossus",
	"choirless_bishop",
	"rindwalker",
	"ghoul",
	"lantern_wisp",
	"gargoyle_brute",
]
const SHORT_NAMES := {
	"heavy_zombie": "Heavy",
	"fast_skeleton": "Skeleton",
	"crawler": "Crawler",
	"ghoul": "Ghoul",
	"banshee": "Banshee",
	"coffin_bearer": "Coffin",
	"rindwalker": "Rindwalker",
	"grave_brute": "Brute",
	"troll": "Troll",
	"grave_colossus": "Colossus",
	"choirless_bishop": "Bishop",
	"regular_zombie": "Zombie",
	"lantern_wisp": "Wisp",
	"gargoyle_brute": "Gargoyle",
}


static func showing(sim: GameSimulation) -> bool:
	return sim != null and sim.phase == GameSimulation.Phase.SHOP


static func next_waves(sim: GameSimulation) -> Array:
	var out: Array = []
	if sim == null or sim.waves.is_empty():
		return out
	var start := sim.reached_wave()
	for offset in LOOKAHEAD:
		var wave_number := start + 1 + offset
		if wave_number < 1 or wave_number > sim.waves.size():
			break
		out.append(wave_card(sim, wave_number))
	return out


static func wave_card(sim: GameSimulation, wave_number: int) -> Dictionary:
	var wave: WaveData = sim.waves[wave_number - 1]
	var enemies: Array = []
	var seen := {}
	if wave != null:
		var counts := _preview_counts(sim, wave, wave_number)
		var ids: Array = counts.keys()
		ids.sort()
		for type_id in ids:
			_push(sim, enemies, seen, str(type_id), int(counts[type_id]), wave_number)
		if wave.lead_with != "":
			_push(sim, enemies, seen, wave.lead_with, 1, wave_number)
	enemies.sort_custom(_chip_before)
	return {
		"wave": wave_number,
		"enemies": enemies,
		"set_piece": wave.set_piece if wave != null else "",
	}


static func headline(sim: GameSimulation) -> String:
	var cards := next_waves(sim)
	if cards.is_empty():
		return "The hill stays quiet."
	var names: PackedStringArray = PackedStringArray()
	for card in cards:
		for row in card.get("enemies", []):
			if bool(row.get("is_new", false)) or bool(row.get("dangerous", false)):
				var label := str(row.get("full_name", row.get("name", "")))
				if label != "" and not names.has(label):
					names.append(label)
	if names.is_empty():
		return "Nothing new on the next five hills."
	if names.size() == 1:
		return "%s on the next five hills." % names[0]
	if names.size() == 2:
		return "%s and %s on the next five hills." % [names[0], names[1]]
	return "%s, and more, on the next five hills." % names[0]


static func fingerprint(sim: GameSimulation) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for card in next_waves(sim):
		parts.append(str(int(card.get("wave", 0))))
		for row in card.get("enemies", []):
			parts.append("%s:%d:%s:%s" % [
				str(row.get("id", "")),
				int(row.get("count", 0)),
				"n" if bool(row.get("is_new", false)) else "-",
				"d" if bool(row.get("dangerous", false)) else "-",
			])
	return ",".join(parts)


static func first_wave_of(sim: GameSimulation, type_id: String) -> int:
	if sim == null:
		return 0
	return BloodMoon.debut_wave(sim.waves, type_id)


static func short_name(type_id: String, fallback: String = "") -> String:
	if SHORT_NAMES.has(type_id):
		return str(SHORT_NAMES[type_id])
	if fallback != "":
		return fallback
	return type_id.replace("_", " ").capitalize()


static func _preview_counts(sim: GameSimulation, wave: WaveData, wave_number: int) -> Dictionary:
	var counts := {}
	if wave == null:
		return counts
	var queue: Array[String] = []
	for i in wave.enemy_ids.size():
		var type_id := str(wave.enemy_ids[i])
		var count := int(wave.enemy_counts[i]) if i < wave.enemy_counts.size() else 0
		if type_id == "" or count <= 0:
			continue
		counts[type_id] = int(counts.get(type_id, 0)) + count
		for _n in count:
			queue.append(type_id)
	if BloodMoon.has(sim.mutators, BloodMoon.RESTLESS_DEAD):
		var preview := RandomNumberGenerator.new()
		preview.seed = BloodMoon.mix_seed(int(sim.rng.seed), wave_number)
		queue = BloodMoon.mix_queue(queue, wave_number, preview, sim.enemy_defs, sim.waves)
		counts.clear()
		for type_id in queue:
			counts[type_id] = int(counts.get(type_id, 0)) + 1
	return counts


static func _chip_before(a, b) -> bool:
	var left: Dictionary = a
	var right: Dictionary = b
	var left_rank := _chip_rank(left)
	var right_rank := _chip_rank(right)
	if left_rank != right_rank:
		return left_rank < right_rank
	return str(left.get("id", "")) < str(right.get("id", ""))


static func _chip_rank(row: Dictionary) -> int:
	if bool(row.get("is_new", false)):
		return 0
	if bool(row.get("dangerous", false)):
		return 1
	return 2


static func _push(sim: GameSimulation, out: Array, seen: Dictionary, type_id: String, count: int, wave_number: int) -> void:
	if type_id == "" or type_id == FODDER or count <= 0 or seen.has(type_id):
		return
	seen[type_id] = true
	var data: EnemyData = sim.enemy_defs.get(type_id)
	var title := type_id.replace("_", " ").capitalize()
	var boss := false
	if data != null:
		if data.display_name != "":
			title = data.display_name
		boss = data.is_boss
	var first := first_wave_of(sim, type_id)
	out.append({
		"id": type_id,
		"name": short_name(type_id, title),
		"full_name": title,
		"count": count,
		"boss": boss,
		"is_new": first == wave_number,
		"dangerous": DANGEROUS.has(type_id) or boss,
	})
