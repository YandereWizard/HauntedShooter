extends RefCounted
class_name WardrobeCatalog

## Cosmetics catalog for Barnaby Wick, Agnes, and Goth.
## Three slots per defender: hat, cloak palette, and weapon charm.

const SLOT_HAT := "hat"
const SLOT_CLOAK := "cloak"
const SLOT_CHARM := "charm"
const SLOTS: Array[String] = [SLOT_HAT, SLOT_CLOAK, SLOT_CHARM]

const UNLOCK_DEFAULT := "default"
const UNLOCK_WAVES := "waves_cleared"
const UNLOCK_BOSSES := "bosses_defeated"
const UNLOCK_ENDLESS := "endless_wave"
const UNLOCK_KINDS: Array[String] = [UNLOCK_DEFAULT, UNLOCK_WAVES, UNLOCK_BOSSES, UNLOCK_ENDLESS]

const DEFENDER_BARNABY := "barnaby"
const DEFENDER_AGNES := "agnes"
const DEFENDER_GOTH := "goth"
const DEFENDER_IDS: Array[String] = [DEFENDER_BARNABY, DEFENDER_AGNES, DEFENDER_GOTH]

const DEFENDERS := {
	DEFENDER_BARNABY: {
		"id": DEFENDER_BARNABY,
		"name": "Barnaby Wick",
		"short": "Barnaby",
		"role": "Orchard lamp-keeper",
		"blurb": "Lamp-keeper of the orchard roof, brass buttons and all.",
		"skin": Color("F0C39A"),
		"hair": Color("5A3A22"),
		"boot": Color("3A2418"),
	},
	DEFENDER_AGNES: {
		"id": DEFENDER_AGNES,
		"name": "Agnes",
		"short": "Agnes",
		"role": "Chapel sister",
		"blurb": "A steady shot in a cream habit, with a comic halo of brass pins.",
		"skin": Color("F3D0B0"),
		"hair": Color("C9B48A"),
		"boot": Color("4A3428"),
	},
	DEFENDER_GOTH: {
		"id": DEFENDER_GOTH,
		"name": "Goth",
		"short": "Goth",
		"role": "Rooftop regular",
		"blurb": "Black bangs, pale grin, and boots that stomp in time with the horde.",
		"skin": Color("F6E4D4"),
		"hair": Color("1A120C"),
		"boot": Color("1A120C"),
	},
}

const HATS := {
	"classic_brim": {
		"id": "classic_brim",
		"slot": SLOT_HAT,
		"name": "Classic Brim",
		"blurb": "A wide comic brim that keeps moonlight out of the sights.",
		"unlock": UNLOCK_DEFAULT,
		"threshold": 0,
	},
	"tinfoil_witch_cone": {
		"id": "tinfoil_witch_cone",
		"slot": SLOT_HAT,
		"name": "Tin-Foil Witch Cone",
		"blurb": "Crimped kitchen foil, bent into a witch cone with a proud tilt.",
		"unlock": UNLOCK_WAVES,
		"threshold": 5,
	},
	"pumpkin_crown": {
		"id": "pumpkin_crown",
		"slot": SLOT_HAT,
		"name": "Pumpkin Crown",
		"blurb": "A grinning jack-o'-lantern perched like royal orchard fruit.",
		"unlock": UNLOCK_BOSSES,
		"threshold": 1,
	},
	"brass_goggles": {
		"id": "brass_goggles",
		"slot": SLOT_HAT,
		"name": "Brass Goggles",
		"blurb": "Workshop goggles with thick rims and a leather comic strap.",
		"unlock": UNLOCK_ENDLESS,
		"threshold": 8,
	},
}

const CLOAKS := {
	"parchment_ink": {
		"id": "parchment_ink",
		"slot": SLOT_CLOAK,
		"name": "Parchment Ink",
		"blurb": "Warm paper panels, cherry trim, and bold black ink.",
		"unlock": UNLOCK_DEFAULT,
		"threshold": 0,
		"cloak": Color("F7E4B8"),
		"trim": Color("E23D3D"),
		"accent": Color("1A120C"),
		"lining": Color("FFF4D6"),
	},
	"pumpkin_punch": {
		"id": "pumpkin_punch",
		"slot": SLOT_CLOAK,
		"name": "Pumpkin Punch",
		"blurb": "Harvest orange with gold piping and a cider-bright hem.",
		"unlock": UNLOCK_WAVES,
		"threshold": 8,
		"cloak": Color("F08A24"),
		"trim": Color("F5C542"),
		"accent": Color("8E241C"),
		"lining": Color("FFE0A0"),
	},
	"violet_chapel": {
		"id": "violet_chapel",
		"slot": SLOT_CLOAK,
		"name": "Violet Chapel",
		"blurb": "Chapel violet, cream lining, and a brass clasp at the throat.",
		"unlock": UNLOCK_BOSSES,
		"threshold": 2,
		"cloak": Color("7B4DFF"),
		"trim": Color("F5C542"),
		"accent": Color("3A2154"),
		"lining": Color("F7E4B8"),
	},
	"teal_moon": {
		"id": "teal_moon",
		"slot": SLOT_CLOAK,
		"name": "Teal Moon",
		"blurb": "Moonlit teal with cherry stamps and a pale comic lining.",
		"unlock": UNLOCK_ENDLESS,
		"threshold": 12,
		"cloak": Color("2EC4B6"),
		"trim": Color("E23D3D"),
		"accent": Color("145E58"),
		"lining": Color("D8FFF8"),
	},
}

const CHARMS := {
	"lucky_skull": {
		"id": "lucky_skull",
		"slot": SLOT_CHARM,
		"name": "Lucky Skull",
		"blurb": "A tiny bone grin that rattles on every reload.",
		"unlock": UNLOCK_DEFAULT,
		"threshold": 0,
	},
	"candy_corn": {
		"id": "candy_corn",
		"slot": SLOT_CHARM,
		"name": "Candy Corn",
		"blurb": "Three candy stripes swinging under the barrel.",
		"unlock": UNLOCK_WAVES,
		"threshold": 3,
	},
	"silver_bell": {
		"id": "silver_bell",
		"slot": SLOT_CHARM,
		"name": "Silver Bell",
		"blurb": "A bright chapel bell that rings when the magazine seats.",
		"unlock": UNLOCK_BOSSES,
		"threshold": 3,
	},
	"tiny_ghost": {
		"id": "tiny_ghost",
		"slot": SLOT_CHARM,
		"name": "Tiny Ghost",
		"blurb": "A pocket haunt that bobs beside the muzzle.",
		"unlock": UNLOCK_ENDLESS,
		"threshold": 16,
	},
}

const HAT_ORDER: Array[String] = [
	"classic_brim", "tinfoil_witch_cone", "pumpkin_crown", "brass_goggles",
]
const CLOAK_ORDER: Array[String] = [
	"parchment_ink", "pumpkin_punch", "violet_chapel", "teal_moon",
]
const CHARM_ORDER: Array[String] = [
	"lucky_skull", "candy_corn", "silver_bell", "tiny_ghost",
]


static func defender_ids() -> Array[String]:
	return DEFENDER_IDS.duplicate()


static func has_defender(defender_id: String) -> bool:
	return DEFENDERS.has(defender_id)


static func defender(defender_id: String) -> Dictionary:
	if not DEFENDERS.has(defender_id):
		return {}
	return (DEFENDERS[defender_id] as Dictionary).duplicate(true)


static func defender_name(defender_id: String) -> String:
	var row := defender(defender_id)
	return str(row.get("name", defender_id.capitalize()))


static func slots() -> Array[String]:
	return SLOTS.duplicate()


static func slot_title(slot: String) -> String:
	match slot:
		SLOT_HAT:
			return "Hat / Headgear"
		SLOT_CLOAK:
			return "Cloak / Trim Palette"
		SLOT_CHARM:
			return "Weapon Charm"
		_:
			return slot.capitalize()


static func item_ids(slot: String) -> Array[String]:
	match slot:
		SLOT_HAT:
			return HAT_ORDER.duplicate()
		SLOT_CLOAK:
			return CLOAK_ORDER.duplicate()
		SLOT_CHARM:
			return CHARM_ORDER.duplicate()
		_:
			return []


static func table_for(slot: String) -> Dictionary:
	match slot:
		SLOT_HAT:
			return HATS
		SLOT_CLOAK:
			return CLOAKS
		SLOT_CHARM:
			return CHARMS
		_:
			return {}


static func has_item(slot: String, item_id: String) -> bool:
	return table_for(slot).has(item_id)


static func item(slot: String, item_id: String) -> Dictionary:
	var table := table_for(slot)
	if not table.has(item_id):
		return {}
	return (table[item_id] as Dictionary).duplicate(true)


static func item_name(slot: String, item_id: String) -> String:
	var row := item(slot, item_id)
	return str(row.get("name", item_id))


static func default_item(slot: String) -> String:
	var ids := item_ids(slot)
	if ids.is_empty():
		return ""
	return ids[0]


static func default_loadout(_defender_id: String = DEFENDER_BARNABY) -> Dictionary:
	return {
		SLOT_HAT: default_item(SLOT_HAT),
		SLOT_CLOAK: default_item(SLOT_CLOAK),
		SLOT_CHARM: default_item(SLOT_CHARM),
	}


static func empty_progress() -> Dictionary:
	return {
		UNLOCK_WAVES: 0,
		UNLOCK_BOSSES: 0,
		UNLOCK_ENDLESS: 0,
	}


static func sanitize_progress(raw: Variant) -> Dictionary:
	var out := empty_progress()
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var data: Dictionary = raw
	for key in [UNLOCK_WAVES, UNLOCK_BOSSES, UNLOCK_ENDLESS]:
		out[key] = maxi(0, int(data.get(key, 0)))
	return out


static func unlock_kind(slot: String, item_id: String) -> String:
	return str(item(slot, item_id).get("unlock", UNLOCK_DEFAULT))


static func unlock_threshold(slot: String, item_id: String) -> int:
	return int(item(slot, item_id).get("threshold", 0))


static func is_unlocked(slot: String, item_id: String, progress: Dictionary, preview_unlock_all: bool = false) -> bool:
	if not has_item(slot, item_id):
		return false
	if preview_unlock_all:
		return true
	var kind := unlock_kind(slot, item_id)
	if kind == UNLOCK_DEFAULT:
		return true
	var need := unlock_threshold(slot, item_id)
	var clean := sanitize_progress(progress)
	return int(clean.get(kind, 0)) >= need


static func unlock_label(slot: String, item_id: String) -> String:
	if not has_item(slot, item_id):
		return "Unknown cosmetic"
	var kind := unlock_kind(slot, item_id)
	var need := unlock_threshold(slot, item_id)
	match kind:
		UNLOCK_DEFAULT:
			return "Starter kit"
		UNLOCK_WAVES:
			return "Clear %d waves" % need
		UNLOCK_BOSSES:
			return "Defeat %d boss%s" % [need, "" if need == 1 else "es"]
		UNLOCK_ENDLESS:
			return "Reach endless wave %d" % need
		_:
			return "Locked"


static func cloak_colors(item_id: String) -> Dictionary:
	var row := item(SLOT_CLOAK, item_id)
	if row.is_empty():
		row = item(SLOT_CLOAK, default_item(SLOT_CLOAK))
	return {
		"cloak": row.get("cloak", Color("F7E4B8")),
		"trim": row.get("trim", Color("E23D3D")),
		"accent": row.get("accent", Color("1A120C")),
		"lining": row.get("lining", Color("FFF4D6")),
	}


static func catalog_counts() -> Dictionary:
	return {
		"defenders": DEFENDER_IDS.size(),
		"slots": SLOTS.size(),
		"hats": HAT_ORDER.size(),
		"cloaks": CLOAK_ORDER.size(),
		"charms": CHARM_ORDER.size(),
	}
