extends RefCounted
class_name LoreCatalog

## Collectible comic-book field guide copy. Unlock gates are kill counts so
## the Codex never edits enemy, defender, or stage resources.

const TABS: Array[String] = ["monsters", "hunters", "maps"]
const TAB_LABELS := {
	"monsters": "Monsters",
	"hunters": "Hunters",
	"maps": "Haunted Maps",
}
const ISSUE_TITLE := "ISSUE #1 — FIELD GUIDE TO THE UNDEAD"

const MONSTER_ORDER: Array[String] = [
	"regular_zombie",
	"fast_skeleton",
	"heavy_zombie",
	"crawler",
	"ghoul",
	"rindwalker",
	"banshee",
	"troll",
	"coffin_bearer",
	"grave_brute",
	"grave_colossus",
	"choirless_bishop",
]
const HUNTER_ORDER: Array[String] = [
	"p1",
	"p2",
	"p3",
	"p4",
	"p5_agnes",
	"p6_barnaby",
]
const MAP_ORDER: Array[String] = [
	"northgate",
	"cemetery",
	"orchard",
]

const MONSTERS := {
	"regular_zombie": {
		"name": "Regular Zombie",
		"unlock_kills": 0,
		"kicker": "SHAMBLER",
		"blurb": "The hill's bread-and-butter walker. Slow enough to line up, stubborn enough to keep climbing toward the porch.",
		"weakness": "Three pistol shots, or two from the rifle. Cheap ability fuel.",
		"tip": "Let the automatic nearest-target pick handle the pack, then click-focus anything that reaches the gate.",
		"fill": Color("6FBF4A"),
		"accent": Color("3E7A28"),
	},
	"fast_skeleton": {
		"name": "Fast Skeleton",
		"unlock_kills": 5,
		"kicker": "SPEEDSTER",
		"blurb": "A rattling runner with more ankles than manners. Tall, skinny, and allergic to standing still.",
		"weakness": "Low health, high speed. Click-focus before they outrun the nearest-target pick.",
		"tip": "Coffin spills can add a fragile skeleton at the gate. Finish the bearer downrange.",
		"fill": Color("E8D7A8"),
		"accent": Color("8A7040"),
	},
	"heavy_zombie": {
		"name": "Heavy Zombie",
		"unlock_kills": 8,
		"kicker": "ARMORED",
		"blurb": "The overstuffed cousin in a Sunday suit of lead. Wider, meaner, and wearing a 12% coat.",
		"weakness": "Armor-piercing ranks punch through. A kill credits two ability charges.",
		"tip": "Do not ignore a heavy just because the shamblers look louder.",
		"fill": Color("7A8A62"),
		"accent": Color("3E4A30"),
	},
	"crawler": {
		"name": "Crawler",
		"unlock_kills": 12,
		"kicker": "LOW PROFILE",
		"blurb": "Low to the lawn and rude about it. Proud shots sometimes whistle over a seventy-pixel body.",
		"weakness": "Short silhouette plus bloom is a miss tax. They lunge on the last stretch.",
		"tip": "Aim the click low and finish them before the sprint.",
		"fill": Color("C47A3A"),
		"accent": Color("6A3A18"),
	},
	"ghoul": {
		"name": "Ghoul",
		"unlock_kills": 15,
		"kicker": "FRENZY",
		"blurb": "A lean clawed runner that treats a non-lethal hit like espresso.",
		"weakness": "Any hit that does not kill starts a short frenzy. Focus fire.",
		"tip": "One committed burst beats three polite taps.",
		"fill": Color("8A5A9A"),
		"accent": Color("4A2858"),
	},
	"rindwalker": {
		"name": "Rindwalker",
		"unlock_kills": 10,
		"kicker": "PUMPKIN PALADIN",
		"blurb": "A pumpkin escort towing a thick rind and a very serious headbutt. Crack the shell and the hill lights up.",
		"weakness": "Break the rind, then kill during the six-second Lit window.",
		"tip": "A Lit burst can chain to the next pumpkin. Salt Jar amplifies the pop.",
		"fill": Color("F08A24"),
		"accent": Color("8A3E10"),
	},
	"banshee": {
		"name": "Banshee",
		"unlock_kills": 12,
		"kicker": "SPIRIT",
		"blurb": "A floating gossip with a tiny bite and a huge personality. She phases, screams, and hurries the rest of the hill.",
		"weakness": "Shots miss while she is phased. The Silver Revolver hits spirits harder.",
		"tip": "Salt Line snags her on the climb. Snipe the backline shriek.",
		"fill": Color("9AD7E8"),
		"accent": Color("3A6A88"),
	},
	"troll": {
		"name": "Troll",
		"unlock_kills": 8,
		"kicker": "REGEN",
		"blurb": "A walking wall with a regeneration hobby. Slow as chilled molasses, slam like a cart of gravestones.",
		"weakness": "Keep damage ticking or he heals after a quiet pause.",
		"tip": "Grave Snare only roots an elite for a heartbeat. Stay on him.",
		"fill": Color("5A8A4A"),
		"accent": Color("2A4A22"),
	},
	"coffin_bearer": {
		"name": "Coffin Bearer",
		"unlock_kills": 8,
		"kicker": "PLUS-ONE",
		"blurb": "Carries a plus-one to every party, and the party is at your gate.",
		"weakness": "A downrange kill spills nobody. At the fence, a crawler and a skeleton climb out.",
		"tip": "Click-focus the coffin before it reaches the wrought iron.",
		"fill": Color("6A4A32"),
		"accent": Color("2E1C12"),
	},
	"grave_brute": {
		"name": "Grave Brute",
		"unlock_kills": 6,
		"kicker": "SHOVEL",
		"blurb": "Shovel-toting muscle with opinions about your boards. Taller than a heavy, meaner about property damage.",
		"weakness": "The shovel hits the gate and boards harder than the house. Armor-piercing helps the 20% coat.",
		"tip": "Repair the fence before a brute wave, or the porch becomes the front line.",
		"fill": Color("8A6A3A"),
		"accent": Color("3E2A14"),
	},
	"grave_colossus": {
		"name": "Grave Colossus",
		"unlock_kills": 1,
		"kicker": "BOSS",
		"blurb": "The mansion-and-orchard heavyweight. When he falls, he plays dead in the most theatrical way possible.",
		"weakness": "Twenty-two percent armor and a slam that loves defenses. Grave Snare only slows him.",
		"tip": "Clear wave 30 to win. Save a full ability meter for the slam.",
		"fill": Color("5A4A6A"),
		"accent": Color("2A2038"),
	},
	"choirless_bishop": {
		"name": "The Choirless Bishop",
		"unlock_kills": 1,
		"kicker": "CHAPEL BOSS",
		"blurb": "The Chapel's hovering prelate: vestments, brass notes, and a choir that never showed up. He brought the organ anyway.",
		"weakness": "Holy Water strips the Choir Aura. Shoot the brass notes. Phase 2 opens a glowing core.",
		"tip": "Chapel waves 20 and 30 swap the Colossus for this hovering sermon.",
		"fill": Color("C9B48A"),
		"accent": Color("5A2A8C"),
	},
}

const HUNTERS := {
	"p1": {
		"name": "Pistol Guard",
		"unlock_kills": 0,
		"kicker": "DUAL PISTOLS",
		"blurb": "The rooftop regular in a sunset coat. Twin pistols, steady feet, and a habit of calling the first wave.",
		"weakness": "Short magazines. Reload windows are when the lawn gets ideas.",
		"tip": "Quick Trigger and Slick Mag keep the dual pistols honest on later nights.",
		"fill": Color("F08A24"),
		"accent": Color("8A3E10"),
	},
	"p2": {
		"name": "Rust Gunner",
		"unlock_kills": 0,
		"kicker": "LONG GUN",
		"blurb": "A rust-coat marksman who likes a rifle's manners and a clean sight picture down the hill.",
		"weakness": "Slow close rate. Do not let crawlers reach the last stretch unclicked.",
		"tip": "Match Sights tightens the cone so the far spawn still pays.",
		"fill": Color("C45A2A"),
		"accent": Color("6A2810"),
	},
	"p3": {
		"name": "Blue Guard",
		"unlock_kills": 0,
		"kicker": "DUAL PISTOLS",
		"blurb": "The blue-coat twin of the Pistol Guard. Same swagger, cooler palette, same porch oath.",
		"weakness": "Spray without a click wastes the close-range cone.",
		"tip": "Mark elites. Let the pistols chew the shamblers.",
		"fill": Color("1A4FA8"),
		"accent": Color("0C2858"),
	},
	"p4": {
		"name": "Violet Gunner",
		"unlock_kills": 0,
		"kicker": "SPECIALIST",
		"blurb": "Violet coat, loud opinions, and a taste for the guns the shop is shy about showing early.",
		"weakness": "Specialty guns tax the wallet. Save coins through the wave-5 shop.",
		"tip": "A Masterwork retints the shot. Watch the path color on the tracer.",
		"fill": Color("6E2E9A"),
		"accent": Color("3A1458"),
	},
	"p5_agnes": {
		"name": "Sister Agnes",
		"unlock_kills": 25,
		"kicker": "CHAPEL RIG",
		"blurb": "A modular IK defender with a lantern-calm aim. Every catalog gun sits in the same planted shoulders.",
		"weakness": "Holy kits shine on spirits and the Bishop. Do not skip the flask.",
		"tip": "Holy Prayer wards the house. Pair it with a Salt Line on choir nights.",
		"fill": Color("F0C975"),
		"accent": Color("8A6A28"),
	},
	"p6_barnaby": {
		"name": "Barnaby Wick",
		"unlock_kills": 40,
		"kicker": "WICK & IRON",
		"blurb": "Barnaby walks the rail with a bounce in the stride and a reload that drops brass like confetti.",
		"weakness": "The showy reload is honest: empty mags still cost time.",
		"tip": "Keep him on a gun whose reload clip you can read. The drop tells you when he is back.",
		"fill": Color("3FAE5A"),
		"accent": Color("1A5A30"),
	},
}

const MAPS := {
	"northgate": {
		"name": "Northgate Mansion",
		"unlock_kills": 0,
		"kicker": "LEVEL 1",
		"blurb": "The Victorian haunted house on the hill. Thirty waves, one shared roof, and a wrought-iron fence that still believes in manners.",
		"weakness": "House HP is the only clock that matters. Boards and the gate buy the roof time.",
		"tip": "Hold the rooftop. The Grave Colossus leads waves 20 and 30.",
		"fill": Color("3A4742"),
		"accent": Color("1B2430"),
	},
	"cemetery": {
		"name": "Moonlit Cemetery Chapel",
		"unlock_kills": 20,
		"kicker": "LEVEL 2",
		"blurb": "A stone chapel on Old Crypt Hill. Stained glass, iron gates, and the dead coming up the cobbles.",
		"weakness": "The Choirless Bishop replaces the Colossus. Brass notes are shootable.",
		"tip": "Holy Water strips the Choir Aura. Keep a flask ready for wave 20.",
		"fill": Color("4A5A78"),
		"accent": Color("1B2438"),
	},
	"orchard": {
		"name": "The Weeping Orchard",
		"unlock_kills": 50,
		"kicker": "LEVEL 3",
		"blurb": "A cider mill under weeping fruit trees. Harvest lanterns, a turning wheel, and the dead coming up the leaf track.",
		"weakness": "Crawlers, Rindwalkers, Banshees, and Coffin Bearers arrive earlier than Northgate.",
		"tip": "Crack pumpkins on the leaf track. The mill loft is the same oath as the mansion roof.",
		"fill": Color("6A3A28"),
		"accent": Color("2A1810"),
	},
}


static func tab_label(tab: String) -> String:
	return str(TAB_LABELS.get(tab, tab.capitalize()))


static func ids_for(tab: String) -> Array[String]:
	match tab:
		"monsters":
			return MONSTER_ORDER.duplicate()
		"hunters":
			return HUNTER_ORDER.duplicate()
		"maps":
			return MAP_ORDER.duplicate()
		_:
			return []


static func has_entry(tab: String, entry_id: String) -> bool:
	return table_for(tab).has(entry_id)


static func table_for(tab: String) -> Dictionary:
	match tab:
		"monsters":
			return MONSTERS
		"hunters":
			return HUNTERS
		"maps":
			return MAPS
		_:
			return {}


static func entry(tab: String, entry_id: String) -> Dictionary:
	var table := table_for(tab)
	if not table.has(entry_id):
		return {
			"id": entry_id,
			"tab": tab,
			"name": entry_id.capitalize(),
			"unlock_kills": 0,
			"kicker": "UNKNOWN",
			"blurb": "The field guide is still sketching this page.",
			"weakness": "Watch the first night it appears.",
			"tip": "Write your own tip in the margin.",
			"fill": PAPER_FALLBACK,
			"accent": INK_FALLBACK,
		}
	var row: Dictionary = (table[entry_id] as Dictionary).duplicate(true)
	row["id"] = entry_id
	row["tab"] = tab
	return row


const PAPER_FALLBACK := Color("F7E4B8")
const INK_FALLBACK := Color("1A120C")


static func unlock_kills(tab: String, entry_id: String) -> int:
	return int(entry(tab, entry_id).get("unlock_kills", 0))


static func monster_ids() -> Array[String]:
	return MONSTER_ORDER.duplicate()
