extends RefCounted
class_name BossIntroCatalog

## Distinct comic splash cards for yard bosses and featured threats.
## Unknown ids fall through to the generic haunted-boss template.

const BISHOP := "choirless_bishop"
const RINDWALKER := "rindwalker"
const COLOSSUS := "grave_colossus"
const GENERIC := "generic"


static func ids() -> Array[String]:
	return [BISHOP, RINDWALKER, COLOSSUS, GENERIC]


static func card_for(boss_id: String, overrides: Dictionary = {}) -> Dictionary:
	var key := boss_id.strip_edges().to_lower()
	var card: Dictionary
	match key:
		BISHOP, "the_choirless_bishop", "bishop":
			card = _bishop()
		RINDWALKER, "the_rindwalker", "rind":
			card = _rindwalker()
		COLOSSUS, "colossus":
			card = _colossus()
		_:
			card = _generic(key)
	for field in overrides.keys():
		card[field] = overrides[field]
	card["id"] = str(card.get("id", key if key != "" else GENERIC))
	return card


static func portrait_path(boss_id: String) -> String:
	match boss_id.strip_edges().to_lower():
		BISHOP, "the_choirless_bishop", "bishop":
			return "res://assets/art/characters/choirless_bishop_idle.png"
		RINDWALKER, "the_rindwalker", "rind":
			return "res://assets/art/characters/rindwalker_walk_a.png"
		COLOSSUS, "colossus":
			return "res://assets/art/characters/grave_colossus_walk_a.png"
		_:
			return ""


static func _bishop() -> Dictionary:
	return {
		"id": BISHOP,
		"title": "THE CHOIRLESS BISHOP",
		"short_title": "CHOIRLESS BISHOP",
		"tagline": "The bells went silent. He did not.",
		"threat": "BOSS",
		"badge": "CHOIR AURA",
		"kicker": "CHAPEL NIGHTMARE",
		"fill": Color("4A2080"),
		"fill_deep": Color("2A124C"),
		"accent": Color("5CE1E6"),
		"accent_hot": Color("F0C975"),
		"paper": Color("F4E7FF"),
		"slash": Color("E23B7A"),
		"portrait": portrait_path(BISHOP),
	}


static func _rindwalker() -> Dictionary:
	return {
		"id": RINDWALKER,
		"title": "THE RINDWALKER",
		"short_title": "RINDWALKER",
		"tagline": "Crack the rind. Then run.",
		"threat": "SPECIAL",
		"badge": "LIT BURST",
		"kicker": "PUMPKIN ESCORT",
		"fill": Color("E06A1A"),
		"fill_deep": Color("8A320C"),
		"accent": Color("F5D24A"),
		"accent_hot": Color("8BE04A"),
		"paper": Color("FFF1C8"),
		"slash": Color("FF5A3C"),
		"portrait": portrait_path(RINDWALKER),
	}


static func _colossus() -> Dictionary:
	var card := _generic(COLOSSUS)
	card["id"] = COLOSSUS
	card["title"] = "GRAVE COLOSSUS"
	card["short_title"] = "GRAVE COLOSSUS"
	card["tagline"] = "The hill itself stood up."
	card["badge"] = "HOUSE BREAKER"
	card["kicker"] = "NORTHGATE BOSS"
	card["portrait"] = portrait_path(COLOSSUS)
	return card


static func _generic(boss_id: String) -> Dictionary:
	var pretty := boss_id.replace("_", " ").strip_edges().to_upper()
	if pretty == "" or pretty == "GENERIC":
		pretty = "HAUNTED BOSS"
	return {
		"id": GENERIC if boss_id == "" or boss_id == GENERIC else boss_id,
		"title": pretty,
		"short_title": pretty,
		"tagline": "Something old just climbed the hill.",
		"threat": "BOSS",
		"badge": "YARD THREAT",
		"kicker": "HAUNTED BOSS",
		"fill": Color("245E78"),
		"fill_deep": Color("123244"),
		"accent": Color("F0C975"),
		"accent_hot": Color("FF5A3C"),
		"paper": Color("F8EBC8"),
		"slash": Color("E23B7A"),
		"portrait": portrait_path(boss_id),
	}
