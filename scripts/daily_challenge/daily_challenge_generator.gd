extends RefCounted
class_name DailyChallengeGenerator

## Deterministic UTC-date seeded daily challenge. The same YYYY-MM-DD string
## always yields the same 32-bit seed, map, defender, mutators, bonus, and
## medal thresholds on every platform.

const SALT := "haunted-shooter-daily:"
const FNV_OFFSET := 2166136261
const FNV_PRIME := 16777619
const LCG_MUL := 1664525
const LCG_ADD := 1013904223
const MASK32 := 0xFFFFFFFF

const MAPS: Array[Dictionary] = [
	{
		"id": "northgate",
		"name": "Northgate Mansion",
		"subtitle": "Hold the rooftop.",
		"kicker": "Level 1",
	},
	{
		"id": "cemetery",
		"name": "Moonlit Cemetery Chapel",
		"subtitle": "Hold the chapel gallery.",
		"kicker": "Level 2",
	},
	{
		"id": "orchard",
		"name": "The Weeping Orchard",
		"subtitle": "Hold the mill loft.",
		"kicker": "Level 3",
	},
]

const DEFENDERS: Array[Dictionary] = [
	{"id": "p1", "name": "Pistol Guard"},
	{"id": "p2", "name": "Rust Gunner"},
	{"id": "p3", "name": "Blue Guard"},
	{"id": "p4", "name": "Violet Gunner"},
	{"id": "p5_agnes", "name": "Sister Agnes"},
	{"id": "p6_barnaby", "name": "Barnaby Wick"},
]

const MUTATORS: Array[Dictionary] = [
	{
		"id": "foggy_reloads",
		"name": "Foggy Reloads",
		"blurb": "Every reload takes a beat longer while the hill mist rolls in.",
	},
	{
		"id": "big_head_zombies",
		"name": "Big Head Zombies",
		"blurb": "The dead wear comedy-sized noggins. Headshots pay extra.",
	},
	{
		"id": "double_candy_drops",
		"name": "Double Candy Drops",
		"blurb": "Every kill spills twice the candy coins.",
	},
	{
		"id": "blood_moon_rush",
		"name": "Blood Moon Rush",
		"blurb": "Waves arrive faster under a fat red moon.",
	},
	{
		"id": "glass_cannon",
		"name": "Glass Cannon",
		"blurb": "Guns hit harder. The house starts the night thinner.",
	},
	{
		"id": "turbo_skeletons",
		"name": "Turbo Skeletons",
		"blurb": "Fast skeletons sprint the lawn like bottle rockets.",
	},
]

const WEAPONS: Array[Dictionary] = [
	{"id": "starter_pistol", "name": "Pistol", "short": "PISTOL"},
	{"id": "rifle", "name": "Rifle", "short": "RIFLE"},
	{"id": "smg", "name": "SMG", "short": "SMG"},
	{"id": "shotgun", "name": "Shotgun", "short": "SHOTGUN"},
	{"id": "crossbow", "name": "Crossbow", "short": "BOW"},
	{"id": "revolver", "name": "Revolver", "short": "REVOLVER"},
]

const MUTATOR_SHORT := {
	"foggy_reloads": "FOG RELOADS",
	"big_head_zombies": "BIG HEADS",
	"double_candy_drops": "x2 CANDY",
	"blood_moon_rush": "BLOOD RUSH",
	"glass_cannon": "GLASS CANNON",
	"turbo_skeletons": "TURBO BONES",
}

const MUTATOR_CALLOUT := {
	"foggy_reloads": "RELOAD x1.4",
	"big_head_zombies": "HEADS x2",
	"double_candy_drops": "CANDY x2",
	"blood_moon_rush": "WAVES FAST",
	"glass_cannon": "DMG x1.5",
	"turbo_skeletons": "SPEED x2",
}

const OBJECTIVE_SHORT := {
	"shotgun_wave_6": "SHOTGUN W6",
	"zero_barricade_breaks": "NO BREAKS",
	"house_hp_80": "HP 80%",
	"pistol_wave_10": "PISTOL W10",
	"crits_25": "25 CRITS",
	"coins_before_8": "200 COINS",
}

const OBJECTIVES: Array[Dictionary] = [
	{
		"id": "shotgun_wave_6",
		"name": "Clear Wave 6 with Shotgun only",
		"blurb": "Holster every other gun until wave 6 is in the bag.",
	},
	{
		"id": "zero_barricade_breaks",
		"name": "Zero Barricade Breaks",
		"blurb": "Keep every board on the windows for the whole night.",
	},
	{
		"id": "house_hp_80",
		"name": "Finish with 80% building HP",
		"blurb": "Win the night with the house, chapel, or mill still stout.",
	},
	{
		"id": "pistol_wave_10",
		"name": "Clear Wave 10 with the starter pistol",
		"blurb": "No Armory swaps until wave 10 is cleared.",
	},
	{
		"id": "crits_25",
		"name": "Land 25 critical hits",
		"blurb": "Stamp twenty-five crits before the night ends.",
	},
	{
		"id": "coins_before_8",
		"name": "Bank 200 coins before Wave 8",
		"blurb": "Fill the candy jar early, then hold the hill.",
	},
]


static func is_valid_date(date: String) -> bool:
	var parts := parse_date(date)
	return not parts.is_empty()


static func parse_date(date: String) -> Dictionary:
	var text := date.strip_edges()
	if text.length() != 10:
		return {}
	if text[4] != "-" or text[7] != "-":
		return {}
	for i in [0, 1, 2, 3, 5, 6, 8, 9]:
		if text[i] < "0" or text[i] > "9":
			return {}
	var year := int(text.substr(0, 4))
	var month := int(text.substr(5, 2))
	var day := int(text.substr(8, 2))
	if year < 1970 or year > 9999:
		return {}
	if month < 1 or month > 12:
		return {}
	if day < 1 or day > days_in_month(year, month):
		return {}
	return {"year": year, "month": month, "day": day, "text": text}


static func days_in_month(year: int, month: int) -> int:
	match month:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			return 29 if is_leap_year(year) else 28
		_:
			return 0


static func is_leap_year(year: int) -> bool:
	if year % 400 == 0:
		return true
	if year % 100 == 0:
		return false
	return year % 4 == 0


static func utc_today() -> String:
	var stamp := Time.get_datetime_dict_from_system(true)
	return "%04d-%02d-%02d" % [int(stamp.year), int(stamp.month), int(stamp.day)]


static func shift_date(date: String, days: int) -> String:
	var parts := parse_date(date)
	if parts.is_empty():
		return ""
	var serial := date_to_serial(int(parts.year), int(parts.month), int(parts.day)) + days
	return serial_to_date(serial)


static func date_to_serial(year: int, month: int, day: int) -> int:
	## Civil-from-days inverse. Day 0 is 1970-01-01.
	var y := year
	var m := month
	if m <= 2:
		y -= 1
		m += 12
	var era := int(floor(float(y) / 400.0)) if y >= 0 else int(floor(float(y - 399) / 400.0))
	var yoe := y - era * 400
	var doy := int((153 * (m - 3) + 2) / 5) + day - 1
	var doe := yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
	return era * 146097 + doe - 719468


static func serial_to_date(serial: int) -> String:
	var z := serial + 719468
	var era := int(floor(float(z) / 146097.0)) if z >= 0 else int(floor(float(z - 146096) / 146097.0))
	var doe := z - era * 146097
	var yoe := int((doe - int(doe / 1460) + int(doe / 36524) - int(doe / 146096)) / 365)
	var y := yoe + era * 400
	var doy := doe - (365 * yoe + int(yoe / 4) - int(yoe / 100))
	var mp := int((5 * doy + 2) / 153)
	var d := doy - int((153 * mp + 2) / 5) + 1
	var m := mp + 3 if mp < 10 else mp - 9
	if m <= 2:
		y += 1
	return "%04d-%02d-%02d" % [y, m, d]


static func hash_date(date: String) -> int:
	var parts := parse_date(date)
	if parts.is_empty():
		return 0
	return fnv1a32(SALT + str(parts.text))


static func fnv1a32(text: String) -> int:
	var hash_value := FNV_OFFSET
	var bytes := text.to_utf8_buffer()
	for i in bytes.size():
		hash_value = (hash_value ^ int(bytes[i])) & MASK32
		hash_value = (hash_value * FNV_PRIME) & MASK32
	return hash_value


static func seed_code_for(date: String, seed: int) -> String:
	var parts := parse_date(date)
	if parts.is_empty():
		return ""
	var compact := "%04d%02d%02d" % [int(parts.year), int(parts.month), int(parts.day)]
	var tag := (seed & 0xFFFF)
	return "HS-%s-%04X" % [compact, tag]


static func parse_seed_code(code: String) -> String:
	var text := code.strip_edges().to_upper()
	if is_valid_date(text):
		return text
	if text.length() != 16:
		return ""
	if not text.begins_with("HS-") or text[11] != "-":
		return ""
	var compact := text.substr(3, 8)
	for i in compact.length():
		if compact[i] < "0" or compact[i] > "9":
			return ""
	var date := "%s-%s-%s" % [compact.substr(0, 4), compact.substr(4, 2), compact.substr(6, 2)]
	if not is_valid_date(date):
		return ""
	var expected := seed_code_for(date, hash_date(date))
	if expected != text:
		return ""
	return date


static func issue_number(date: String) -> int:
	var parts := parse_date(date)
	if parts.is_empty():
		return 0
	return date_to_serial(int(parts.year), int(parts.month), int(parts.day))


static func generate(date: String) -> Dictionary:
	var parts := parse_date(date)
	if parts.is_empty():
		return {}
	var seed := hash_date(str(parts.text))
	var rng := {"state": seed if seed != 0 else 0xA341316C}
	var map_row: Dictionary = MAPS[_next_index(rng, MAPS.size())]
	var defender_row: Dictionary = DEFENDERS[_next_index(rng, DEFENDERS.size())]
	var mutator_a := _next_index(rng, MUTATORS.size())
	var mutator_b := _next_index(rng, MUTATORS.size() - 1)
	if mutator_b >= mutator_a:
		mutator_b += 1
	var first: Dictionary = MUTATORS[mutator_a]
	var second: Dictionary = MUTATORS[mutator_b]
	if str(first.id) > str(second.id):
		var swap: Dictionary = first
		first = second
		second = swap
	var objective: Dictionary = OBJECTIVES[_next_index(rng, OBJECTIVES.size())]
	var bronze := 3200 + _next_index(rng, 9) * 100
	var silver := bronze + 2800 + _next_index(rng, 7) * 100
	var gold := silver + 3200 + _next_index(rng, 7) * 100
	var weapon_row: Dictionary = WEAPONS[_next_index(rng, WEAPONS.size())]
	var par_minutes := 4 + _next_index(rng, 3)
	var par_seconds := _next_index(rng, 6) * 10
	var cursed := gold + 1800 + _next_index(rng, 5) * 100
	return {
		"date": str(parts.text),
		"seed": seed,
		"seed_code": seed_code_for(str(parts.text), seed),
		"issue": issue_number(str(parts.text)),
		"map_id": str(map_row.id),
		"map_name": str(map_row.name),
		"map_subtitle": str(map_row.subtitle),
		"map_kicker": str(map_row.kicker),
		"defender_id": str(defender_row.id),
		"defender_name": str(defender_row.name),
		"weapon_id": str(weapon_row.id),
		"weapon_name": str(weapon_row.name),
		"weapon_short": str(weapon_row.short),
		"waves": 30,
		"par_time": "%02d:%02d" % [par_minutes, par_seconds],
		"mutators": [
			_mutator_payload(first),
			_mutator_payload(second),
		],
		"bonus_objective": {
			"id": str(objective.id),
			"name": str(objective.name),
			"short": str(OBJECTIVE_SHORT.get(str(objective.id), "BONUS")),
			"blurb": str(objective.blurb),
		},
		"thresholds": {
			"bronze": bronze,
			"silver": silver,
			"gold": gold,
			"cursed": cursed,
		},
	}


static func _mutator_payload(row: Dictionary) -> Dictionary:
	var id := str(row.id)
	return {
		"id": id,
		"name": str(row.name),
		"short": str(MUTATOR_SHORT.get(id, str(row.name).to_upper())),
		"callout": str(MUTATOR_CALLOUT.get(id, "MOD")),
		"blurb": str(row.blurb),
	}


static func fingerprint(config: Dictionary) -> String:
	if config.is_empty():
		return ""
	var mutators: Array = config.get("mutators", [])
	var names: PackedStringArray = PackedStringArray()
	for row in mutators:
		names.append(str(row.get("id", "")))
	var objective: Dictionary = config.get("bonus_objective", {})
	var thresholds: Dictionary = config.get("thresholds", {})
	return "%s|%d|%s|%s|%s|%s|%s|%d|%d|%d" % [
		str(config.get("date", "")),
		int(config.get("seed", 0)),
		str(config.get("map_id", "")),
		str(config.get("defender_id", "")),
		",".join(names),
		str(objective.get("id", "")),
		str(config.get("seed_code", "")),
		int(thresholds.get("gold", 0)),
		int(thresholds.get("silver", 0)),
		int(thresholds.get("bronze", 0)),
	]


static func medal_for_score(score: int, thresholds: Dictionary) -> String:
	var gold := int(thresholds.get("gold", 0))
	var silver := int(thresholds.get("silver", 0))
	var bronze := int(thresholds.get("bronze", 0))
	if gold > 0 and score >= gold:
		return "GOLD"
	if silver > 0 and score >= silver:
		return "SILVER"
	if bronze > 0 and score >= bronze:
		return "BRONZE"
	return "NONE"


static func _next_u32(rng: Dictionary) -> int:
	var state := int(rng.get("state", 1)) & MASK32
	state = (state * LCG_MUL + LCG_ADD) & MASK32
	rng["state"] = state
	return state


static func _next_index(rng: Dictionary, count: int) -> int:
	if count <= 1:
		return 0
	return int(_next_u32(rng) % count)
