extends RefCounted
class_name ComicPerkCatalog

## Eighteen between-wave comic-issue perks across four synergy sets.
## Rarity weights drive the 3-card draft. Stat mods are additive fractions
## unless a key is a flat count (ricochet, trap_charges, soul_gain, pickup_radius).

const COMMON := "common"
const RARE := "rare"
const MYTHIC := "mythic"

const TAG_PYRO := "pyro_salt"
const TAG_SOUL := "vampiric_soul"
const TAG_CRIT := "ricochet_crit"
const TAG_TRAP := "trap_turret"

const RARITY_WEIGHTS := {
	COMMON: 70,
	RARE: 25,
	MYTHIC: 5,
}

const RARITY_LABELS := {
	COMMON: "Common Issue",
	RARE: "Rare Foil",
	MYTHIC: "Mythic Variant",
}

const TAG_LABELS := {
	TAG_PYRO: "Pyro / Salt",
	TAG_SOUL: "Vampiric / Soul",
	TAG_CRIT: "Ricochet / Crit",
	TAG_TRAP: "Trap / Turret",
}

const IDS: Array[String] = [
	"salt_kissed_rounds",
	"consecrated_salt",
	"salt_ring_scatter",
	"brimstone_buck",
	"cinder_reload",
	"soul_siphon",
	"ghostbuster_magnet",
	"ectoplasm_overcharge",
	"grave_tithe",
	"haunting_hunger",
	"deadeye_stamp",
	"double_tap_reload",
	"ricochet_rounds",
	"chain_lightning_buckshot",
	"explosive_headshots",
	"silver_lined_boots",
	"tripwire_tinker",
	"scarecrow_overclock",
]

const STAT_KEYS: Array[String] = [
	"damage",
	"fire_rate",
	"reload_speed",
	"crit_chance",
	"crit_damage",
	"move_speed",
	"pickup_radius",
	"lifesteal",
	"burn_damage",
	"salt_slow",
	"spirit_damage",
	"ricochet",
	"chain_lightning",
	"explosive_splash",
	"trap_damage",
	"trap_charges",
	"turret_rate",
	"soul_gain",
	"ability_charge",
	"reload_burst",
]

const PERKS := {
	"salt_kissed_rounds": {
		"id": "salt_kissed_rounds",
		"name": "Salt-Kissed Rounds",
		"callout": "Hits salt-slow ghouls for 2s.",
		"rarity": COMMON,
		"tag": TAG_PYRO,
		"icon": "salt_rounds",
		"issue": 1,
		"mods": {"salt_slow": 0.18, "damage": 0.04},
	},
	"consecrated_salt": {
		"id": "consecrated_salt",
		"name": "Consecrated Salt",
		"callout": "+18% damage vs spirits.",
		"rarity": COMMON,
		"tag": TAG_PYRO,
		"icon": "salt_circle",
		"issue": 2,
		"mods": {"spirit_damage": 0.18},
	},
	"salt_ring_scatter": {
		"id": "salt_ring_scatter",
		"name": "Salt-Ring Scatter",
		"callout": "Pellets leave a burning salt ring.",
		"rarity": RARE,
		"tag": TAG_PYRO,
		"icon": "salt_ring",
		"issue": 3,
		"mods": {"burn_damage": 0.16, "salt_slow": 0.10},
	},
	"brimstone_buck": {
		"id": "brimstone_buck",
		"name": "Brimstone Buck",
		"callout": "+22% fire damage and burn.",
		"rarity": RARE,
		"tag": TAG_PYRO,
		"icon": "brimstone",
		"issue": 4,
		"mods": {"damage": 0.10, "burn_damage": 0.22},
	},
	"cinder_reload": {
		"id": "cinder_reload",
		"name": "Cinder Reload",
		"callout": "Reload bursts cinders around you.",
		"rarity": RARE,
		"tag": TAG_PYRO,
		"icon": "cinder",
		"issue": 5,
		"mods": {"reload_burst": 18.0, "reload_speed": 0.08},
	},
	"soul_siphon": {
		"id": "soul_siphon",
		"name": "Soul Siphon",
		"callout": "Kills restore 4% max HP.",
		"rarity": COMMON,
		"tag": TAG_SOUL,
		"icon": "siphon",
		"issue": 6,
		"mods": {"lifesteal": 0.04},
	},
	"ghostbuster_magnet": {
		"id": "ghostbuster_magnet",
		"name": "Ghostbuster Magnet",
		"callout": "Soul orbs fly in from farther.",
		"rarity": COMMON,
		"tag": TAG_SOUL,
		"icon": "magnet",
		"issue": 7,
		"mods": {"pickup_radius": 48.0, "soul_gain": 1},
	},
	"ectoplasm_overcharge": {
		"id": "ectoplasm_overcharge",
		"name": "Ectoplasm Overcharge",
		"callout": "+20% ability meter fill.",
		"rarity": RARE,
		"tag": TAG_SOUL,
		"icon": "ecto",
		"issue": 8,
		"mods": {"ability_charge": 0.20},
	},
	"grave_tithe": {
		"id": "grave_tithe",
		"name": "Grave Tithe",
		"callout": "+2 souls on every kill.",
		"rarity": RARE,
		"tag": TAG_SOUL,
		"icon": "tithe",
		"issue": 9,
		"mods": {"soul_gain": 2},
	},
	"haunting_hunger": {
		"id": "haunting_hunger",
		"name": "Haunting Hunger",
		"callout": "+16% damage under half HP.",
		"rarity": MYTHIC,
		"tag": TAG_SOUL,
		"icon": "hunger",
		"issue": 10,
		"mods": {"damage": 0.16, "lifesteal": 0.06},
	},
	"deadeye_stamp": {
		"id": "deadeye_stamp",
		"name": "Deadeye Stamp",
		"callout": "+8% crit chance.",
		"rarity": COMMON,
		"tag": TAG_CRIT,
		"icon": "deadeye",
		"issue": 11,
		"mods": {"crit_chance": 0.08},
	},
	"double_tap_reload": {
		"id": "double_tap_reload",
		"name": "Double-Tap Reload",
		"callout": "Crits speed the next reload 25%.",
		"rarity": COMMON,
		"tag": TAG_CRIT,
		"icon": "double_tap",
		"issue": 12,
		"mods": {"reload_speed": 0.25, "crit_chance": 0.03},
	},
	"ricochet_rounds": {
		"id": "ricochet_rounds",
		"name": "Ricochet Rounds",
		"callout": "Shots bounce to 1 extra body.",
		"rarity": RARE,
		"tag": TAG_CRIT,
		"icon": "ricochet",
		"issue": 13,
		"mods": {"ricochet": 1, "damage": 0.06},
	},
	"chain_lightning_buckshot": {
		"id": "chain_lightning_buckshot",
		"name": "Chain-Lightning Buckshot",
		"callout": "Pellets arc lightning to a 2nd ghoul.",
		"rarity": MYTHIC,
		"tag": TAG_CRIT,
		"icon": "lightning",
		"issue": 14,
		"mods": {"chain_lightning": 1, "damage": 0.12},
	},
	"explosive_headshots": {
		"id": "explosive_headshots",
		"name": "Explosive Headshots",
		"callout": "Crits explode for 40 splash.",
		"rarity": MYTHIC,
		"tag": TAG_CRIT,
		"icon": "headshot",
		"issue": 15,
		"mods": {"explosive_splash": 40.0, "crit_damage": 0.20},
	},
	"silver_lined_boots": {
		"id": "silver_lined_boots",
		"name": "Silver-Lined Boots",
		"callout": "+12% move speed on the hill.",
		"rarity": COMMON,
		"tag": TAG_TRAP,
		"icon": "boots",
		"issue": 16,
		"mods": {"move_speed": 0.12},
	},
	"tripwire_tinker": {
		"id": "tripwire_tinker",
		"name": "Tripwire Tinker",
		"callout": "+1 trap charge each shop.",
		"rarity": COMMON,
		"tag": TAG_TRAP,
		"icon": "tripwire",
		"issue": 17,
		"mods": {"trap_charges": 1, "trap_damage": 0.08},
	},
	"scarecrow_overclock": {
		"id": "scarecrow_overclock",
		"name": "Scarecrow Overclock",
		"callout": "Turrets fire 18% faster.",
		"rarity": RARE,
		"tag": TAG_TRAP,
		"icon": "turret",
		"issue": 18,
		"mods": {"turret_rate": 0.18, "trap_damage": 0.10},
	},
}

const SYNERGIES := {
	TAG_PYRO: {
		"tag": TAG_PYRO,
		"name": "Pyro / Salt",
		"two": {
			"id": "saltfire",
			"badge": "SALTFIRE!",
			"callout": "+12% burn damage.",
			"mods": {"burn_damage": 0.12},
		},
		"three": {
			"id": "consecrated_inferno",
			"badge": "INFERNO!",
			"callout": "Burns spread and salt bites harder.",
			"mods": {"burn_damage": 0.10, "salt_slow": 0.12, "spirit_damage": 0.10},
		},
	},
	TAG_SOUL: {
		"tag": TAG_SOUL,
		"name": "Vampiric / Soul",
		"two": {
			"id": "soul_feast",
			"badge": "SOUL FEAST!",
			"callout": "+6% lifesteal.",
			"mods": {"lifesteal": 0.06},
		},
		"three": {
			"id": "ghost_parade",
			"badge": "GHOST PARADE!",
			"callout": "Souls magnetize from farther out.",
			"mods": {"pickup_radius": 40.0, "soul_gain": 1},
		},
	},
	TAG_CRIT: {
		"tag": TAG_CRIT,
		"name": "Ricochet / Crit",
		"two": {
			"id": "lucky_bounce",
			"badge": "LUCKY BOUNCE!",
			"callout": "+6% crit chance.",
			"mods": {"crit_chance": 0.06},
		},
		"three": {
			"id": "chain_reaction",
			"badge": "CHAIN REACTION!",
			"callout": "+1 ricochet on every shot.",
			"mods": {"ricochet": 1, "crit_damage": 0.12},
		},
	},
	TAG_TRAP: {
		"tag": TAG_TRAP,
		"name": "Trap / Turret",
		"two": {
			"id": "yard_watch",
			"badge": "YARD WATCH!",
			"callout": "+15% trap damage.",
			"mods": {"trap_damage": 0.15},
		},
		"three": {
			"id": "fortified_hill",
			"badge": "FORTIFIED HILL!",
			"callout": "Turrets overclock and traps gain a charge.",
			"mods": {"turret_rate": 0.12, "trap_charges": 1},
		},
	},
}


static func has_perk(perk_id: String) -> bool:
	return PERKS.has(perk_id)


static func perk_row(perk_id: String) -> Dictionary:
	if not PERKS.has(perk_id):
		return {}
	return (PERKS[perk_id] as Dictionary).duplicate(true)


static func display_name(perk_id: String) -> String:
	return str(perk_row(perk_id).get("name", perk_id))


static func callout_of(perk_id: String) -> String:
	return str(perk_row(perk_id).get("callout", ""))


static func rarity_of(perk_id: String) -> String:
	return str(perk_row(perk_id).get("rarity", COMMON))


static func tag_of(perk_id: String) -> String:
	return str(perk_row(perk_id).get("tag", ""))


static func rarity_weight(rarity: String) -> int:
	return int(RARITY_WEIGHTS.get(rarity, 0))


static func perk_weight(perk_id: String) -> int:
	return rarity_weight(rarity_of(perk_id))


static func rarity_label(rarity: String) -> String:
	return str(RARITY_LABELS.get(rarity, rarity))


static func tag_label(tag: String) -> String:
	return str(TAG_LABELS.get(tag, tag))


static func ids_for_rarity(rarity: String) -> Array[String]:
	var out: Array[String] = []
	for perk_id in IDS:
		if rarity_of(perk_id) == rarity:
			out.append(perk_id)
	return out


static func ids_for_tag(tag: String) -> Array[String]:
	var out: Array[String] = []
	for perk_id in IDS:
		if tag_of(perk_id) == tag:
			out.append(perk_id)
	return out


static func empty_stats() -> Dictionary:
	var stats := {}
	for key in STAT_KEYS:
		if key in ["ricochet", "chain_lightning", "trap_charges", "soul_gain"]:
			stats[key] = 0
		else:
			stats[key] = 0.0
	return stats


static func add_mods(stats: Dictionary, mods: Dictionary) -> Dictionary:
	for key in mods.keys():
		var current = stats.get(key, 0)
		var added = mods[key]
		if typeof(current) == TYPE_INT and typeof(added) == TYPE_INT:
			stats[key] = int(current) + int(added)
		else:
			stats[key] = float(current) + float(added)
	return stats


static func synergy_tier(count: int) -> int:
	if count >= 3:
		return 2
	if count >= 2:
		return 1
	return 0


static func synergy_bonus(tag: String, tier: int) -> Dictionary:
	if not SYNERGIES.has(tag) or tier <= 0:
		return {}
	var row: Dictionary = SYNERGIES[tag]
	if tier >= 2:
		return (row.get("three", {}) as Dictionary).duplicate(true)
	return (row.get("two", {}) as Dictionary).duplicate(true)


static func completeness_error() -> String:
	if IDS.size() != 18:
		return "catalog should list 18 perks, got %d" % IDS.size()
	if PERKS.size() != 18:
		return "perk table should hold 18 rows"
	var seen_names := {}
	var rarity_counts := {COMMON: 0, RARE: 0, MYTHIC: 0}
	var tag_counts := {TAG_PYRO: 0, TAG_SOUL: 0, TAG_CRIT: 0, TAG_TRAP: 0}
	for perk_id in IDS:
		if not PERKS.has(perk_id):
			return "missing perk %s" % perk_id
		var row: Dictionary = PERKS[perk_id]
		if str(row.get("id", "")) != perk_id:
			return "%s id mismatch" % perk_id
		var perk_name := str(row.get("name", "")).strip_edges()
		if perk_name == "":
			return "%s needs a name" % perk_id
		if seen_names.has(perk_name):
			return "duplicate perk name %s" % perk_name
		seen_names[perk_name] = true
		var callout := str(row.get("callout", "")).strip_edges()
		if callout == "":
			return "%s needs a 1-line callout" % perk_id
		if callout.find("\n") >= 0:
			return "%s callout should stay on one line" % perk_id
		var rarity := str(row.get("rarity", ""))
		if not RARITY_WEIGHTS.has(rarity):
			return "%s has unknown rarity %s" % [perk_id, rarity]
		rarity_counts[rarity] = int(rarity_counts[rarity]) + 1
		var tag := str(row.get("tag", ""))
		if not SYNERGIES.has(tag):
			return "%s has unknown synergy tag %s" % [perk_id, tag]
		tag_counts[tag] = int(tag_counts[tag]) + 1
		var mods: Dictionary = row.get("mods", {})
		if mods.is_empty():
			return "%s needs stat mods" % perk_id
		for key in mods.keys():
			if str(key) not in STAT_KEYS:
				return "%s uses unknown stat %s" % [perk_id, str(key)]
	if int(rarity_counts[COMMON]) < 1 or int(rarity_counts[RARE]) < 1 or int(rarity_counts[MYTHIC]) < 1:
		return "each rarity needs at least one perk"
	if rarity_weight(COMMON) <= rarity_weight(RARE) or rarity_weight(RARE) <= rarity_weight(MYTHIC):
		return "rarity weights should rank Common > Rare > Mythic"
	for tag in [TAG_PYRO, TAG_SOUL, TAG_CRIT, TAG_TRAP]:
		if int(tag_counts[tag]) < 3:
			return "%s needs at least 3 perks for a full synergy" % tag
		var syn: Dictionary = SYNERGIES[tag]
		if str((syn.get("two", {}) as Dictionary).get("badge", "")).strip_edges() == "":
			return "%s missing 2-piece badge" % tag
		if str((syn.get("three", {}) as Dictionary).get("badge", "")).strip_edges() == "":
			return "%s missing 3-piece badge" % tag
	var required_names := [
		"Chain-Lightning Buckshot",
		"Double-Tap Reload",
		"Ghostbuster Magnet",
		"Silver-Lined Boots",
		"Explosive Headshots",
	]
	for required in required_names:
		if not seen_names.has(required):
			return "catalog missing named perk %s" % required
	return ""
