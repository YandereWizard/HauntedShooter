extends RefCounted
class_name WeaponFoundryCatalog

## Weapon and mod data for the Between-Wave Weapon Foundry.
## Base gun numbers follow the live catalog so a later match hook can reuse them.

const PISTOL := "starter_pistol"
const RIFLE := "rifle"
const SMG := "smg"
const SHOTGUN := "shotgun"
const REVOLVER := "revolver"
const TESLA := "tesla"
const CROSSBOW := "crossbow"
const CENSER := "censer"

const WEAPON_IDS: Array[String] = [
	PISTOL, RIFLE, SMG, SHOTGUN, REVOLVER, TESLA, CROSSBOW, CENSER,
]

const SLOT_BAYONET := "silver_bayonet"
const SLOT_SALT := "holy_salt_shells"
const SLOT_SCOPE := "ghost_sight_scope"
const SLOT_DRUM := "extended_drum"

const SLOT_IDS: Array[String] = [SLOT_BAYONET, SLOT_SALT, SLOT_SCOPE, SLOT_DRUM]

const MIN_RANK := 0
const MAX_RANK := 3
const STARTING_SOULS := 36
const STARTING_WEAPON := PISTOL

const STAT_KEYS: Array[String] = [
	"damage",
	"salt_damage",
	"magazine",
	"reload",
	"pierce",
	"crit_chance",
	"melee",
	"close_bonus",
	"sizzle_chance",
	"cleave",
]

const WEAPONS := {
	PISTOL: {
		"id": PISTOL,
		"name": "Pistol",
		"short": "Pistol",
		"hold": "pistol",
		"blurb": "A steady sidearm. The foundry loves a pistol because every mod reads on the silhouette.",
		"damage": 24.0,
		"magazine": 8,
		"reload": 2.3,
		"pierce": 0,
		"crit_chance": 0.05,
		"native_length": 92.0,
		"accent": Color("F5C542"),
		"paper": Color("FFF1C4"),
	},
	RIFLE: {
		"id": RIFLE,
		"name": "Rifle",
		"short": "Rifle",
		"hold": "rifle",
		"blurb": "Slow shots that punch through a body. A scope and a bayonet make the long gun look even longer.",
		"damage": 42.0,
		"magazine": 5,
		"reload": 2.35,
		"pierce": 1,
		"crit_chance": 0.08,
		"native_length": 148.0,
		"accent": Color("2EC4E6"),
		"paper": Color("D8F4FF"),
	},
	SMG: {
		"id": SMG,
		"name": "SMG",
		"short": "SMG",
		"hold": "smg",
		"blurb": "Close-range spray. An extended drum keeps the chatter going between waves.",
		"damage": 10.0,
		"magazine": 28,
		"reload": 1.8,
		"pierce": 0,
		"crit_chance": 0.04,
		"native_length": 118.0,
		"accent": Color("F08A24"),
		"paper": Color("FFE1C8"),
	},
	SHOTGUN: {
		"id": SHOTGUN,
		"name": "Coffin Shotgun",
		"short": "Shotgun",
		"hold": "shotgun",
		"blurb": "A sawn-off that used to guard the family crypt. Salt shells make the blast sizzle.",
		"damage": 20.0,
		"magazine": 2,
		"reload": 2.6,
		"pierce": 0,
		"crit_chance": 0.06,
		"native_length": 124.0,
		"accent": Color("E23D3D"),
		"paper": Color("FFD6D0"),
	},
	REVOLVER: {
		"id": REVOLVER,
		"name": "Revolver",
		"short": "Revolver",
		"hold": "revolver",
		"blurb": "Six chambers and a heavy kick. Ghost-sight glass turns the cylinder into a crit engine.",
		"damage": 32.0,
		"magazine": 6,
		"reload": 2.5,
		"pierce": 0,
		"crit_chance": 0.10,
		"native_length": 108.0,
		"accent": Color("C89B54"),
		"paper": Color("F3E0B8"),
	},
	TESLA: {
		"id": TESLA,
		"name": "Tesla Coil",
		"short": "Tesla",
		"hold": "tesla",
		"blurb": "A crackling coil. Silver fittings and salt wraps keep the arc honest.",
		"damage": 52.0,
		"magazine": 5,
		"reload": 3.5,
		"pierce": 0,
		"crit_chance": 0.07,
		"native_length": 130.0,
		"accent": Color("7B4DFF"),
		"paper": Color("E6DCFF"),
	},
	CROSSBOW: {
		"id": CROSSBOW,
		"name": "Crossbow",
		"short": "Crossbow",
		"hold": "crossbow",
		"blurb": "A chapel bow. Bayonet under the prod, salt on the bolts, drum of spare quarrels.",
		"damage": 38.0,
		"magazine": 4,
		"reload": 2.4,
		"pierce": 1,
		"crit_chance": 0.09,
		"native_length": 136.0,
		"accent": Color("3FAE5A"),
		"paper": Color("DDF6D8"),
	},
	CENSER: {
		"id": CENSER,
		"name": "Censer",
		"short": "Censer",
		"hold": "censer",
		"blurb": "A swinging holy pot. Salt shells feed the coals and the bayonet is a last-ditch swing.",
		"damage": 16.0,
		"magazine": 10,
		"reload": 2.1,
		"pierce": 0,
		"crit_chance": 0.05,
		"native_length": 110.0,
		"accent": Color("F5C542"),
		"paper": Color("FFF4D6"),
	},
}

const MODS := {
	SLOT_BAYONET: {
		"id": SLOT_BAYONET,
		"name": "Silver Bayonet",
		"short": "Bayonet",
		"slot": SLOT_BAYONET,
		"burst": "SHING!",
		"blurb": "A church-silver blade under the muzzle. Close bodies take a cleave and a close-range bonus.",
		"accent": Color("D9E4EE"),
		"paper": Color("EEF3F8"),
		"ranks": [
			{"rank": 1, "cost": 8, "melee": 8.0, "close_bonus": 0.12, "cleave": 1, "label": "Porch Spike"},
			{"rank": 2, "cost": 14, "melee": 14.0, "close_bonus": 0.20, "cleave": 2, "label": "Gate Cleave"},
			{"rank": 3, "cost": 22, "melee": 22.0, "close_bonus": 0.30, "cleave": 3, "label": "Choir Pike"},
		],
	},
	SLOT_SALT: {
		"id": SLOT_SALT,
		"name": "Holy Salt Shells",
		"short": "Salt Shells",
		"slot": SLOT_SALT,
		"burst": "SIZZLE!",
		"blurb": "Consecrated salt packed into every shell. Hits add supernatural damage and can pop a comic SIZZLE!",
		"accent": Color("F5C542"),
		"paper": Color("FFF4C8"),
		"ranks": [
			{"rank": 1, "cost": 9, "salt_damage": 6.0, "sizzle_chance": 0.18, "sizzle_bonus": 8.0, "label": "Pinch Pack"},
			{"rank": 2, "cost": 16, "salt_damage": 12.0, "sizzle_chance": 0.28, "sizzle_bonus": 12.0, "label": "Brine Belt"},
			{"rank": 3, "cost": 24, "salt_damage": 20.0, "sizzle_chance": 0.40, "sizzle_bonus": 18.0, "label": "Cathedral Salt"},
		],
	},
	SLOT_SCOPE: {
		"id": SLOT_SCOPE,
		"name": "Ghost-Sight Scope",
		"short": "Ghost Scope",
		"slot": SLOT_SCOPE,
		"burst": "PEEK!",
		"blurb": "A cyan lens that sees through sheets. Crit chance climbs and shots pick up extra pierce.",
		"accent": Color("2EC4E6"),
		"paper": Color("D4F6FF"),
		"ranks": [
			{"rank": 1, "cost": 10, "crit_chance": 0.08, "pierce": 1, "label": "Porch Glass"},
			{"rank": 2, "cost": 18, "crit_chance": 0.14, "pierce": 1, "label": "Widow Pane"},
			{"rank": 3, "cost": 26, "crit_chance": 0.22, "pierce": 2, "label": "Banshee Lens"},
		],
	},
	SLOT_DRUM: {
		"id": SLOT_DRUM,
		"name": "Extended Drum",
		"short": "Drum Mag",
		"slot": SLOT_DRUM,
		"burst": "CLACK!",
		"blurb": "A fat drum under the receiver. Magazine size grows and the reload snaps shut faster.",
		"accent": Color("E23D3D"),
		"paper": Color("FFD8D0"),
		"ranks": [
			{"rank": 1, "cost": 8, "magazine": 4, "reload_cut": 0.08, "label": "Pan Mag"},
			{"rank": 2, "cost": 15, "magazine": 8, "reload_cut": 0.14, "label": "Chapel Drum"},
			{"rank": 3, "cost": 23, "magazine": 14, "reload_cut": 0.22, "label": "Organ Cylinder"},
		],
	},
}


static func has_weapon(weapon_id: String) -> bool:
	return WEAPONS.has(weapon_id)


static func has_mod(mod_id: String) -> bool:
	return MODS.has(mod_id)


static func weapon_row(weapon_id: String) -> Dictionary:
	if not has_weapon(weapon_id):
		return {}
	return (WEAPONS[weapon_id] as Dictionary).duplicate(true)


static func mod_row(mod_id: String) -> Dictionary:
	if not has_mod(mod_id):
		return {}
	return (MODS[mod_id] as Dictionary).duplicate(true)


static func display_name(weapon_id: String) -> String:
	return str(weapon_row(weapon_id).get("name", weapon_id))


static func mod_name(mod_id: String) -> String:
	return str(mod_row(mod_id).get("name", mod_id))


static func clamp_rank(rank: int) -> int:
	return clampi(rank, MIN_RANK, MAX_RANK)


static func rank_row(mod_id: String, rank: int) -> Dictionary:
	if not has_mod(mod_id):
		return {}
	var clamped := clamp_rank(rank)
	if clamped <= 0:
		return {}
	var ranks: Array = MODS[mod_id]["ranks"]
	if clamped > ranks.size():
		return {}
	return (ranks[clamped - 1] as Dictionary).duplicate(true)


static func upgrade_cost(mod_id: String, current_rank: int) -> int:
	var next_rank := clamp_rank(current_rank) + 1
	if next_rank > MAX_RANK:
		return 0
	return int(rank_row(mod_id, next_rank).get("cost", 0))


static func souls_for_wave(cleared_wave: int) -> int:
	return 8 + maxi(cleared_wave, 0) * 2


static func empty_mods() -> Dictionary:
	var packed := {}
	for slot_id in SLOT_IDS:
		packed[slot_id] = MIN_RANK
	return packed


static func completeness_error() -> String:
	if WEAPON_IDS.size() < 4:
		return "foundry should list several weapons"
	if SLOT_IDS.size() != 4:
		return "foundry should expose four mod slots"
	for weapon_id in WEAPON_IDS:
		if not has_weapon(weapon_id):
			return "missing weapon %s" % weapon_id
		var row := weapon_row(weapon_id)
		if float(row.get("damage", 0.0)) <= 0.0:
			return "%s damage should be positive" % weapon_id
		if int(row.get("magazine", 0)) <= 0:
			return "%s magazine should be positive" % weapon_id
		if float(row.get("reload", 0.0)) <= 0.0:
			return "%s reload should be positive" % weapon_id
		if float(row.get("native_length", 0.0)) < 80.0:
			return "%s native length is too small to read" % weapon_id
	for mod_id in SLOT_IDS:
		if not has_mod(mod_id):
			return "missing mod %s" % mod_id
		var ranks: Array = MODS[mod_id]["ranks"]
		if ranks.size() != MAX_RANK:
			return "%s should have %d ranks" % [mod_id, MAX_RANK]
		var last_cost := 0
		for i in ranks.size():
			var rank: Dictionary = ranks[i]
			if int(rank.get("rank", 0)) != i + 1:
				return "%s rank index mismatch" % mod_id
			var cost := int(rank.get("cost", 0))
			if cost <= last_cost:
				return "%s rank costs should climb" % mod_id
			last_cost = cost
	return ""
