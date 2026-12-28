extends RefCounted
class_name XpOrbs

## Splits a kill's team XP into visible orbs. The simulation still credits the
## full amount on death; these rows only describe what the hill should show.
## Orb values always sum to the granted XP, including co-op scaled fractions.

const TIER_SMALL := "small"
const TIER_MEDIUM := "medium"
const TIER_LARGE := "large"

const RANK_SMALL := "small"
const RANK_MEDIUM := "medium"
const RANK_ELITE := "elite"
const RANK_BOSS := "boss"

const SMALL_IDS: Array[String] = ["regular_zombie", "fast_skeleton", "crawler"]
const MEDIUM_IDS: Array[String] = ["ghoul", "heavy_zombie", "banshee", "rindwalker", "lantern_wisp"]
const ELITE_IDS: Array[String] = ["coffin_bearer", "grave_brute", "troll", "gargoyle_brute"]
const BOSS_IDS: Array[String] = ["grave_colossus", "choirless_bishop"]


static func rank_for(type_id: String) -> String:
	if type_id in BOSS_IDS:
		return RANK_BOSS
	if type_id in ELITE_IDS:
		return RANK_ELITE
	if type_id in MEDIUM_IDS:
		return RANK_MEDIUM
	return RANK_SMALL


static func drops(type_id: String, amount: float) -> Array:
	if amount <= 0.0:
		return []
	var parts := _pattern(type_id)
	var weight_sum := 0.0
	for part in parts:
		weight_sum += float(part["weight"])
	if weight_sum <= 0.0:
		return [{"tier": TIER_SMALL, "xp": amount}]
	var remaining := amount
	var out: Array = []
	for i in parts.size():
		var xp := remaining
		if i < parts.size() - 1:
			xp = amount * float(parts[i]["weight"]) / weight_sum
			remaining -= xp
		out.append({
			"tier": str(parts[i]["tier"]),
			"xp": xp,
		})
	return out


static func total(orbs: Array) -> float:
	var sum := 0.0
	for orb in orbs:
		sum += float(orb.get("xp", 0.0))
	return sum


static func tiers_of(orbs: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for orb in orbs:
		out.append(str(orb.get("tier", TIER_SMALL)))
	return out


static func has_tier(orbs: Array, tier: String) -> bool:
	for orb in orbs:
		if str(orb.get("tier", "")) == tier:
			return true
	return false


static func _pattern(type_id: String) -> Array:
	match rank_for(type_id):
		RANK_BOSS:
			if type_id == "choirless_bishop":
				# Wide fountain: 2 Large + 4 Medium + 8 Small.
				return [
					{"tier": TIER_LARGE, "weight": 2.6},
					{"tier": TIER_LARGE, "weight": 2.6},
					{"tier": TIER_MEDIUM, "weight": 1.35},
					{"tier": TIER_MEDIUM, "weight": 1.35},
					{"tier": TIER_MEDIUM, "weight": 1.35},
					{"tier": TIER_MEDIUM, "weight": 1.35},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
					{"tier": TIER_SMALL, "weight": 0.7},
				]
			# Fountain: two radiant souls plus a ring of medium and small sparks.
			return [
				{"tier": TIER_LARGE, "weight": 2.6},
				{"tier": TIER_LARGE, "weight": 2.6},
				{"tier": TIER_MEDIUM, "weight": 1.35},
				{"tier": TIER_MEDIUM, "weight": 1.35},
				{"tier": TIER_MEDIUM, "weight": 1.35},
				{"tier": TIER_MEDIUM, "weight": 1.35},
				{"tier": TIER_SMALL, "weight": 0.7},
				{"tier": TIER_SMALL, "weight": 0.7},
			]
		RANK_ELITE:
			return [
				{"tier": TIER_LARGE, "weight": 2.3},
				{"tier": TIER_MEDIUM, "weight": 1.2},
				{"tier": TIER_MEDIUM, "weight": 1.2},
				{"tier": TIER_MEDIUM, "weight": 1.2},
				{"tier": TIER_SMALL, "weight": 0.65},
			]
		RANK_MEDIUM:
			if type_id == "heavy_zombie" or type_id == "rindwalker":
				return [
					{"tier": TIER_MEDIUM, "weight": 1.7},
					{"tier": TIER_SMALL, "weight": 0.85},
					{"tier": TIER_SMALL, "weight": 0.85},
				]
			return [
				{"tier": TIER_MEDIUM, "weight": 1.55},
				{"tier": TIER_SMALL, "weight": 0.8},
			]
		_:
			return [{"tier": TIER_SMALL, "weight": 1.0}]
