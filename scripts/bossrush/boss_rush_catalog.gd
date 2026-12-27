extends RefCounted
class_name BossRushCatalog

## Static roster, perk pool, and medal bands for the comic Boss Rush gauntlet.

const STAGE_COUNT := 5
const DRAFT_SIZE := 3

const BOSSES: Array[Dictionary] = [
	{
		"id": "rindwalker",
		"name": "The Rindwalker",
		"title": "ORCHARD KINGPIN",
		"hp": 220.0,
		"attack": 11.0,
		"interval": 1.55,
		"par": 16.0,
		"accent": Color("F08A24"),
		"blurb": "A carved rind with a fuse temper.",
	},
	{
		"id": "choirless_bishop",
		"name": "The Choirless Bishop",
		"title": "SILENT MITRE",
		"hp": 280.0,
		"attack": 13.0,
		"interval": 1.45,
		"par": 20.0,
		"accent": Color("2EC4B6"),
		"blurb": "Empty hymns and brass-note volleys.",
	},
	{
		"id": "crypt_warden",
		"name": "Crypt Warden",
		"title": "KEYHOLE GUARD",
		"hp": 340.0,
		"attack": 15.0,
		"interval": 1.62,
		"par": 24.0,
		"accent": Color("7B4DFF"),
		"blurb": "Stone, moss, and a locked-gate slam.",
	},
	{
		"id": "phantom_locomotive",
		"name": "Phantom Locomotive",
		"title": "MIDNIGHT EXPRESS",
		"hp": 400.0,
		"attack": 17.0,
		"interval": 1.38,
		"par": 28.0,
		"accent": Color("E23D3D"),
		"blurb": "A ghost engine that never brakes.",
	},
	{
		"id": "pumpkin_sovereign",
		"name": "The Pumpkin Sovereign",
		"title": "CROWN OF GOURDS",
		"hp": 480.0,
		"attack": 19.0,
		"interval": 1.32,
		"par": 32.0,
		"accent": Color("F5C542"),
		"blurb": "The last lantern on the hill.",
	},
]

const PERKS: Array[Dictionary] = [
	{
		"id": "fire_rate",
		"name": "+35% Fire Rate",
		"shout": "RAT-A-TAT!",
		"chip": "FIRE RATE",
		"accent": Color("E23D3D"),
		"icon": "fire_rate",
	},
	{
		"id": "vampiric",
		"name": "Vampiric Pellets",
		"shout": "SIP!",
		"chip": "LIFESTEAL",
		"accent": Color("7B4DFF"),
		"icon": "vampiric",
	},
	{
		"id": "reload",
		"name": "Double Reload Speed",
		"shout": "SNAP!",
		"chip": "RELOAD",
		"accent": Color("2EC4B6"),
		"icon": "reload",
	},
	{
		"id": "cursed_crit",
		"name": "Cursed Crit Rounds",
		"shout": "INKED!",
		"chip": "CRIT",
		"accent": Color("F5C542"),
		"icon": "cursed_crit",
	},
	{
		"id": "medkit",
		"name": "Full Medkit + Shield",
		"shout": "PATCHED!",
		"chip": "SUSTAIN",
		"accent": Color("3FAE5A"),
		"icon": "medkit",
	},
	{
		"id": "turbo_dash",
		"name": "Turbo Dash",
		"shout": "WHOOSH!",
		"chip": "DASH",
		"accent": Color("F08A24"),
		"icon": "turbo_dash",
	},
]

## Total-time ceilings, fastest first. CURSED INK is the ink-black crown time.
const MEDAL_BANDS: Array[Dictionary] = [
	{"id": "CURSED INK", "max_time": 58.0, "rank": 4, "fill": Color("1A120C")},
	{"id": "GOLD", "max_time": 78.0, "rank": 3, "fill": Color("F5C542")},
	{"id": "SILVER", "max_time": 108.0, "rank": 2, "fill": Color("D9E2EA")},
	{"id": "BRONZE", "max_time": 150.0, "rank": 1, "fill": Color("D08A4A")},
]

const MEDAL_RANK := {
	"": 0,
	"BRONZE": 1,
	"SILVER": 2,
	"GOLD": 3,
	"CURSED INK": 4,
}


static func boss_at(index: int) -> Dictionary:
	if index < 0 or index >= BOSSES.size():
		return {}
	return BOSSES[index].duplicate(true)


static func boss_ids() -> Array[String]:
	var out: Array[String] = []
	for row in BOSSES:
		out.append(str(row.get("id", "")))
	return out


static func perk_by_id(perk_id: String) -> Dictionary:
	for row in PERKS:
		if str(row.get("id", "")) == perk_id:
			return row.duplicate(true)
	return {}


static func perk_ids() -> Array[String]:
	var out: Array[String] = []
	for row in PERKS:
		out.append(str(row.get("id", "")))
	return out


static func medal_for_time(total_time: float) -> String:
	for band in MEDAL_BANDS:
		if total_time <= float(band.get("max_time", 0.0)) + 0.0001:
			return str(band.get("id", ""))
	return ""


static func medal_rank(medal: String) -> int:
	return int(MEDAL_RANK.get(medal, 0))


static func better_medal(a: String, b: String) -> String:
	return a if medal_rank(a) >= medal_rank(b) else b


static func upgrade_medal(medal: String) -> String:
	match medal:
		"":
			return "BRONZE"
		"BRONZE":
			return "SILVER"
		"SILVER":
			return "GOLD"
		"GOLD":
			return "CURSED INK"
		_:
			return medal


static func medal_fill(medal: String) -> Color:
	for band in MEDAL_BANDS:
		if str(band.get("id", "")) == medal:
			return band.get("fill", Color("F5C542"))
	return Color("C9B48A")
