extends RefCounted
class_name BestiaryCatalog

## Field-guide copy and filters. Live numbers come from ContentDB; tips stay
## in this table so the module never edits enemy resources.

const PAGE_SIZE := 6
const FILTERS: Array[String] = ["discovered", "all", "bosses", "spirits", "elites"]
const ELITE_IDS: Array[String] = [
	"heavy_zombie",
	"banshee",
	"coffin_bearer",
	"troll",
	"grave_brute",
	"grave_colossus",
	"choirless_bishop",
	"rindwalker",
	"ghoul",
	"gargoyle_brute",
]
const ORDER: Array[String] = [
	"regular_zombie",
	"fast_skeleton",
	"heavy_zombie",
	"crawler",
	"ghoul",
	"lantern_wisp",
	"rindwalker",
	"banshee",
	"gargoyle_brute",
	"troll",
	"coffin_bearer",
	"grave_brute",
	"grave_colossus",
	"choirless_bishop",
]
const NOTES := {
	"regular_zombie": {
		"blurb": "The hill's bread-and-butter shambler. Slow enough to line up, stubborn enough to keep climbing toward the porch.",
		"tip": "Fifty-four health: the rifle drops one in two shots, the starter pistol needs three. Cheap ability fuel and a single coin.",
		"debut": "Leads wave 1, then mixes into every night.",
	},
	"fast_skeleton": {
		"blurb": "A rattling speedster with more ankles than manners. Tall, skinny, and allergic to standing still.",
		"tip": "Click-focus helps because they outrun the automatic nearest-target pick. Coffin spills can add a fragile skeleton at the gate.",
		"debut": "Leads wave 2 on Northgate and the Chapel.",
	},
	"heavy_zombie": {
		"blurb": "The overstuffed cousin in a Sunday suit of lead. Wider, meaner, and wearing 12% armor.",
		"tip": "Armor-piercing ranks punch through the coat. A kill credits two ability charges and a fatter coin drop.",
		"debut": "Leads wave 3, then stays in the rotation.",
	},
	"crawler": {
		"blurb": "Low profile, high rudeness. Only seventy pixels tall, so proud shots sometimes whistle over the lawn.",
		"tip": "Short body plus bloom is a miss tax. Inside the last stretch they lunge — finish them before the sprint.",
		"debut": "Northgate wave 6. The Orchard sends crawlers on the opening night.",
	},
	"ghoul": {
		"blurb": "A lean clawed runner that treats a non-lethal hit like espresso. Fast, hungry, and camera-shy.",
		"tip": "Any hit that does not kill starts a short frenzy. Focus fire or accept the sprint.",
		"debut": "Leads Northgate wave 10. The Orchard debuts ghouls on wave 6.",
	},
	"lantern_wisp": {
		"blurb": "A floating lantern ghost that darts across the hill and hurries every climber in its glow.",
		"tip": "Kill the wisp first. Its lantern haste buff makes the rest of the pack arrive early.",
		"debut": "Leads wave 11, then keeps lighting later nights.",
	},
	"rindwalker": {
		"blurb": "A pumpkin paladin towing a thick rind and a very serious headbutt. Crack the shell and the hill lights up.",
		"tip": "Break the rind, then kill during the six-second Lit window for a comic burst that can chain to the next pumpkin.",
		"debut": "Leads wave 8, then escorts later packs.",
	},
	"banshee": {
		"blurb": "A floating gossip with a tiny bite and a huge personality. She phases, screams, and hurries the rest of the hill.",
		"tip": "Shots miss while she is phased. The Silver Revolver hits spirits harder. Salt Line snags her on the climb.",
		"debut": "Leads wave 12. Wave 25 is the three-banshee choir.",
	},
	"gargoyle_brute": {
		"blurb": "A stone bruiser with a frontal iron plate and a very committed walk toward the porch.",
		"tip": "Crits and heavy guns punch through the plate. Light chip shots bounce off the facing armor.",
		"debut": "Leads wave 13, then escorts the heavier packs.",
	},
	"troll": {
		"blurb": "A walking wall with a regeneration hobby. Slow as chilled molasses, slam like a cart of gravestones.",
		"tip": "Keep damage ticking or he heals after a quiet pause. Grave Snare only roots an elite for a heartbeat.",
		"debut": "Leads wave 14 and sits the wave-30 finale out.",
	},
	"coffin_bearer": {
		"blurb": "Carries a plus-one to every party, and the party is at your gate. Kill him early and the box is just splinters.",
		"tip": "A downrange kill spills nobody. If he reaches the fence, a crawler and a skeleton climb out.",
		"debut": "Leads wave 16. The Orchard brings him sooner.",
	},
	"grave_brute": {
		"blurb": "Shovel-toting muscle with opinions about your boards. Taller than a heavy, meaner about property damage.",
		"tip": "The shovel hits the gate and boards harder than the house. Armor-piercing helps the 20% coat.",
		"debut": "Leads wave 18. Absent from wave 21 and the finale.",
	},
	"grave_colossus": {
		"blurb": "The mansion-and-orchard heavyweight. When he falls, he plays dead in the most theatrical way possible.",
		"tip": "Twenty-two percent armor and a slam that loves defenses. Grave Snare only slows him. Clear wave 30 to win.",
		"debut": "Leads waves 20 and 30 on Northgate and the Orchard.",
	},
	"choirless_bishop": {
		"blurb": "The Chapel's hovering prelate: vestments, brass notes, and a choir that never showed up. He brought the organ anyway.",
		"tip": "Holy Water strips the Choir Aura. Shoot the brass notes. Phase 2 opens a glowing core.",
		"debut": "Chapel waves 20 and 30, in place of the Grave Colossus.",
	},
}


static func note_for(type_id: String) -> Dictionary:
	if NOTES.has(type_id):
		return NOTES[type_id]
	return {
		"blurb": "A new face on the hill. The Field Guide is still sketching the portrait.",
		"tip": "Watch the first wave it leads, then write your own tip in the margin.",
		"debut": "Debut wave unknown.",
	}


static func entry_for(type_id: String, db: ContentDB, tracker: RunStatsTracker) -> Dictionary:
	var data: EnemyData = null
	if db != null and db.enemies.has(type_id):
		data = db.enemies[type_id]
	var notes := note_for(type_id)
	var discovered := tracker != null and tracker.is_discovered(type_id)
	var run_kills := tracker.kill_count(type_id) if tracker != null else 0
	var life_kills := tracker.display_kills(type_id) if tracker != null else 0
	return {
		"id": type_id,
		"display_name": data.display_name if data != null else type_id.capitalize(),
		"discovered": discovered,
		"is_boss": data.is_boss if data != null else type_id in RunStatsTracker.BOSS_IDS,
		"is_spirit": data.is_spirit if data != null else false,
		"is_elite": type_id in ELITE_IDS,
		"floats": data.floats if data != null else false,
		"max_health": data.max_health if data != null else 0.0,
		"rind_health": data.rind_health if data != null else 0.0,
		"move_speed": data.move_speed if data != null else 0.0,
		"attack_damage": data.attack_damage if data != null else 0.0,
		"armor": data.armor if data != null else 0.0,
		"coin_reward": data.coin_reward if data != null else 0,
		"xp_reward": data.xp_reward if data != null else 0.0,
		"body_height": data.body_height if data != null else 0.0,
		"run_kills": run_kills,
		"lifetime_kills": life_kills,
		"blurb": str(notes.get("blurb", "")),
		"tip": str(notes.get("tip", "")),
		"debut": str(notes.get("debut", "")),
	}


static func roster_ids(db: ContentDB) -> Array[String]:
	var ids: Array[String] = []
	for type_id in ORDER:
		if db == null or db.enemies.has(type_id):
			ids.append(type_id)
	if db != null:
		var extras: Array = db.enemies.keys()
		extras.sort()
		for type_id in extras:
			var id := str(type_id)
			if id not in ids:
				ids.append(id)
	return ids


static func entries(db: ContentDB, tracker: RunStatsTracker, filter: String = "discovered") -> Array:
	var out: Array = []
	var kind := filter if filter in FILTERS else "discovered"
	for type_id in roster_ids(db):
		var row := entry_for(type_id, db, tracker)
		if not _matches(row, kind):
			continue
		out.append(row)
	return out


static func page_of(rows: Array, page_index: int, page_size: int = PAGE_SIZE) -> Dictionary:
	var size := maxi(page_size, 1)
	var total := rows.size()
	var pages := maxi(int(ceil(float(total) / float(size))), 1)
	var page := clampi(page_index, 0, pages - 1)
	var start := page * size
	var cards: Array = []
	for i in range(start, mini(start + size, total)):
		cards.append(rows[i])
	return {
		"cards": cards,
		"page": page,
		"pages": pages,
		"total": total,
		"page_size": size,
	}


static func _matches(row: Dictionary, filter: String) -> bool:
	match filter:
		"all":
			return true
		"bosses":
			return bool(row.get("is_boss", false))
		"spirits":
			return bool(row.get("is_spirit", false))
		"elites":
			return bool(row.get("is_elite", false))
		_:
			return bool(row.get("discovered", false))
