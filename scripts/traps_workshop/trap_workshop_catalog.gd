extends RefCounted
class_name TrapWorkshopCatalog

## Blueprint data for the four cartoon-comic yard traps.
## Tiers are 1-based. Upgrade cost on a tier is the scrap spent to reach it.

const SPRING_COFFIN := "spring_coffin"
const GARLIC_FAN := "garlic_fan"
const PUMPKIN_COIL := "pumpkin_coil"
const MOLASSES_PIT := "molasses_pit"

const IDS: Array[String] = [SPRING_COFFIN, GARLIC_FAN, PUMPKIN_COIL, MOLASSES_PIT]
const MIN_TIER := 1
const MAX_TIER := 3
const STARTING_SCRAP := 40

const REQUIRED_STATS: Array[String] = ["damage", "radius", "cooldown", "upgrade_cost"]

const TRAPS := {
	SPRING_COFFIN: {
		"id": SPRING_COFFIN,
		"name": "Spring-Loaded Coffin",
		"short": "Coffin",
		"kind": "launch",
		"role": "Contact launcher",
		"blurb": "A grinning pine box with a cartoon spring. Step on the lid and zombies go skyward with a BOING!",
		"burst": "BOING!",
		"accent": Color("E23D3D"),
		"paper": Color("FFE1C8"),
		"tiers": [
			{
				"tier": 1,
				"damage": 18.0,
				"radius": 36.0,
				"cooldown": 4.0,
				"upgrade_cost": 0,
				"launch": 220.0,
				"label": "Lid Popper",
			},
			{
				"tier": 2,
				"damage": 28.0,
				"radius": 48.0,
				"cooldown": 3.4,
				"upgrade_cost": 12,
				"launch": 290.0,
				"label": "Sky Coffin",
			},
			{
				"tier": 3,
				"damage": 42.0,
				"radius": 64.0,
				"cooldown": 2.8,
				"upgrade_cost": 20,
				"launch": 370.0,
				"label": "Moon Shot",
			},
		],
	},
	GARLIC_FAN: {
		"id": GARLIC_FAN,
		"name": "Garlic Fan Turret",
		"short": "Garlic Fan",
		"kind": "cone",
		"role": "Cone turret",
		"blurb": "A brass desk fan stuffed with garlic cloves. The stink cone shoves bodies back and wilts vampires and ghosts.",
		"burst": "PTOOEY!",
		"accent": Color("3FAE5A"),
		"paper": Color("DDF6D8"),
		"tiers": [
			{
				"tier": 1,
				"damage": 8.0,
				"radius": 140.0,
				"cooldown": 2.2,
				"upgrade_cost": 0,
				"cone_deg": 50.0,
				"push": 70.0,
				"weaken": 0.15,
				"label": "Desk Draft",
			},
			{
				"tier": 2,
				"damage": 14.0,
				"radius": 180.0,
				"cooldown": 1.8,
				"upgrade_cost": 14,
				"cone_deg": 65.0,
				"push": 100.0,
				"weaken": 0.25,
				"label": "Kitchen Gale",
			},
			{
				"tier": 3,
				"damage": 22.0,
				"radius": 230.0,
				"cooldown": 1.4,
				"upgrade_cost": 22,
				"cone_deg": 80.0,
				"push": 140.0,
				"weaken": 0.40,
				"label": "Cathedral Stink",
			},
		],
	},
	PUMPKIN_COIL: {
		"id": PUMPKIN_COIL,
		"name": "Electrified Pumpkin Coil",
		"short": "Pumpkin Coil",
		"kind": "chain",
		"role": "Chain zapper",
		"blurb": "A jack-o'-lantern wrapped in copper. Nearby mobs get a comic chain-lightning haircut.",
		"burst": "ZAPOW!",
		"accent": Color("F08A24"),
		"paper": Color("FFE6B8"),
		"tiers": [
			{
				"tier": 1,
				"damage": 16.0,
				"radius": 110.0,
				"cooldown": 3.0,
				"upgrade_cost": 0,
				"chains": 2,
				"label": "Porch Spark",
			},
			{
				"tier": 2,
				"damage": 24.0,
				"radius": 140.0,
				"cooldown": 2.5,
				"upgrade_cost": 16,
				"chains": 3,
				"label": "Patch Storm",
			},
			{
				"tier": 3,
				"damage": 36.0,
				"radius": 180.0,
				"cooldown": 2.0,
				"upgrade_cost": 26,
				"chains": 5,
				"label": "Harvest Tesla",
			},
		],
	},
	MOLASSES_PIT: {
		"id": MOLASSES_PIT,
		"name": "Molasses Tar Pit",
		"short": "Tar Pit",
		"kind": "slow",
		"role": "Sticky zone",
		"blurb": "A bubbling candy-tar puddle. Feet stick, and fire or boom hits land twice as hard.",
		"burst": "GLORP!",
		"accent": Color("7B4DFF"),
		"paper": Color("E6D8FF"),
		"tiers": [
			{
				"tier": 1,
				"damage": 4.0,
				"radius": 70.0,
				"cooldown": 6.0,
				"upgrade_cost": 0,
				"slow": 0.35,
				"duration": 5.0,
				"fire_mult": 2.0,
				"label": "Pancake Puddle",
			},
			{
				"tier": 2,
				"damage": 7.0,
				"radius": 95.0,
				"cooldown": 5.2,
				"upgrade_cost": 13,
				"slow": 0.45,
				"duration": 6.5,
				"fire_mult": 2.0,
				"label": "Taffy Sink",
			},
			{
				"tier": 3,
				"damage": 11.0,
				"radius": 125.0,
				"cooldown": 4.4,
				"upgrade_cost": 21,
				"slow": 0.55,
				"duration": 8.0,
				"fire_mult": 2.0,
				"label": "Carnival Bog",
			},
		],
	},
}


static func ids() -> Array[String]:
	return IDS.duplicate()


static func has_trap(trap_id: String) -> bool:
	return TRAPS.has(trap_id)


static func trap_row(trap_id: String) -> Dictionary:
	if not TRAPS.has(trap_id):
		return {}
	return (TRAPS[trap_id] as Dictionary).duplicate(true)


static func display_name(trap_id: String) -> String:
	return str(trap_row(trap_id).get("name", trap_id))


static func clamp_tier(tier: int) -> int:
	return clampi(tier, MIN_TIER, MAX_TIER)


static func tier_row(trap_id: String, tier: int) -> Dictionary:
	var trap := trap_row(trap_id)
	if trap.is_empty():
		return {}
	var rows: Array = trap.get("tiers", [])
	var index := clamp_tier(tier) - 1
	if index < 0 or index >= rows.size():
		return {}
	if typeof(rows[index]) != TYPE_DICTIONARY:
		return {}
	return (rows[index] as Dictionary).duplicate(true)


static func upgrade_cost_to(trap_id: String, target_tier: int) -> int:
	if target_tier <= MIN_TIER:
		return 0
	return int(tier_row(trap_id, target_tier).get("upgrade_cost", 0))


static func next_upgrade_cost(trap_id: String, current_tier: int) -> int:
	if current_tier >= MAX_TIER:
		return 0
	return upgrade_cost_to(trap_id, current_tier + 1)


static func refund_value(trap_id: String, current_tier: int) -> int:
	if current_tier <= MIN_TIER:
		return 0
	return upgrade_cost_to(trap_id, current_tier)


static func stat_cap(trap_id: String, key: String) -> float:
	var peak := 0.0
	for tier in range(MIN_TIER, MAX_TIER + 1):
		peak = maxf(peak, float(tier_row(trap_id, tier).get(key, 0.0)))
	return peak


static func completeness_error() -> String:
	if IDS.size() != 4:
		return "catalog should list four yard traps"
	var expected := {
		SPRING_COFFIN: "Spring-Loaded Coffin",
		GARLIC_FAN: "Garlic Fan Turret",
		PUMPKIN_COIL: "Electrified Pumpkin Coil",
		MOLASSES_PIT: "Molasses Tar Pit",
	}
	for trap_id in IDS:
		if not TRAPS.has(trap_id):
			return "missing trap %s" % trap_id
		var trap: Dictionary = TRAPS[trap_id]
		if str(trap.get("name", "")) != str(expected[trap_id]):
			return "%s name mismatch" % trap_id
		if str(trap.get("blurb", "")).strip_edges() == "":
			return "%s needs a blurb" % trap_id
		var rows: Array = trap.get("tiers", [])
		if rows.size() != MAX_TIER:
			return "%s should have %d tiers" % [trap_id, MAX_TIER]
		var prev_damage := -1.0
		var prev_radius := -1.0
		var prev_cooldown := 999.0
		var prev_cost := -1
		for i in rows.size():
			if typeof(rows[i]) != TYPE_DICTIONARY:
				return "%s tier %d is not a dictionary" % [trap_id, i + 1]
			var row: Dictionary = rows[i]
			if int(row.get("tier", 0)) != i + 1:
				return "%s tier index drifted" % trap_id
			for key in REQUIRED_STATS:
				if not row.has(key):
					return "%s tier %d missing %s" % [trap_id, i + 1, key]
			var damage := float(row.get("damage", 0.0))
			var radius := float(row.get("radius", 0.0))
			var cooldown := float(row.get("cooldown", 0.0))
			var cost := int(row.get("upgrade_cost", -1))
			if damage <= prev_damage:
				return "%s damage should escalate" % trap_id
			if radius <= prev_radius:
				return "%s radius should escalate" % trap_id
			if cooldown >= prev_cooldown:
				return "%s cooldown should drop" % trap_id
			if i == 0 and cost != 0:
				return "%s tier 1 should be free" % trap_id
			if i > 0 and cost <= prev_cost:
				return "%s upgrade cost should escalate" % trap_id
			prev_damage = damage
			prev_radius = radius
			prev_cooldown = cooldown
			prev_cost = cost
	return ""
