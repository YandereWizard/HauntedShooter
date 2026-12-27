extends RefCounted
class_name ComicEmoteCatalog

## Eight punchy hunter taunts and the matching AI squad counter-callouts.

const SLOT_COUNT := 8

const EMOTES: Array[Dictionary] = [
	{
		"id": "eat_silver",
		"shout": "EAT SILVER!",
		"wheel": "EAT\nSILVER!",
		"counters": ["SILVER READY!", "LOCK AND LOAD!", "RIGHT BEHIND YA!"],
	},
	{
		"id": "need_backup",
		"shout": "NEED BACKUP!",
		"wheel": "NEED\nBACKUP!",
		"counters": ["GOT YOUR SIX!", "RIGHT BEHIND YA!", "ON MY WAY!"],
	},
	{
		"id": "boo_yah",
		"shout": "BOO-YAH!",
		"wheel": "BOO-YAH!",
		"counters": ["BOO-YAH TOO!", "HAUNTED HIGH-FIVE!", "RIGHT BEHIND YA!"],
	},
	{
		"id": "watch_roof",
		"shout": "WATCH THE ROOF!",
		"wheel": "WATCH THE\nROOF!",
		"counters": ["EYES ON THE TILES!", "ROOF'S COVERED!", "GOT YOUR SIX!"],
	},
	{
		"id": "reloadin",
		"shout": "RELOADIN'!",
		"wheel": "RELOADIN'!",
		"counters": ["COVERING YOU!", "TAKE YOUR TIME!", "GOT YOUR SIX!"],
	},
	{
		"id": "bring_boss",
		"shout": "BRING THE BOSS!",
		"wheel": "BRING THE\nBOSS!",
		"counters": ["LET'S BAG IT!", "BOSS BAIT SET!", "RIGHT BEHIND YA!"],
	},
	{
		"id": "nice_shot",
		"shout": "NICE SHOT!",
		"wheel": "NICE\nSHOT!",
		"counters": ["RIGHT BEHIND YA!", "CLEAN HIT!", "GOT YOUR SIX!"],
	},
	{
		"id": "salt_em",
		"shout": "SALT 'EM!",
		"wheel": "SALT\n'EM!",
		"counters": ["SALTING NOW!", "POUR IT ON!", "GOT YOUR SIX!"],
	},
]


static func slot_count() -> int:
	return EMOTES.size()


static func is_valid_slot(index: int) -> bool:
	return index >= 0 and index < EMOTES.size()


static func emote_at(index: int) -> Dictionary:
	if not is_valid_slot(index):
		return {}
	return EMOTES[index]


static func shout_at(index: int) -> String:
	return str(emote_at(index).get("shout", ""))


static func wheel_label_at(index: int) -> String:
	return str(emote_at(index).get("wheel", shout_at(index)))


static func id_at(index: int) -> String:
	return str(emote_at(index).get("id", ""))


static func index_of(emote_id: String) -> int:
	for i in EMOTES.size():
		if str(EMOTES[i].get("id", "")) == emote_id:
			return i
	return -1


static func counters_for(index: int) -> Array[String]:
	var out: Array[String] = []
	if not is_valid_slot(index):
		return out
	for line in EMOTES[index].get("counters", []):
		out.append(str(line))
	return out


static func counter_for(index: int, squad_slot: int) -> String:
	var lines := counters_for(index)
	if lines.is_empty():
		return ""
	return lines[posmod(squad_slot, lines.size())]


static func all_shouts() -> Array[String]:
	var out: Array[String] = []
	for row in EMOTES:
		out.append(str(row.get("shout", "")))
	return out


static func all_counters() -> Array[String]:
	var out: Array[String] = []
	for i in EMOTES.size():
		for line in counters_for(i):
			if line not in out:
				out.append(line)
	return out
