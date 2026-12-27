extends RefCounted
class_name BloodMoon

## Optional Blood Moon mutators. An empty list is the shipped night: every
## helper returns the identity value so default runs stay unchanged.

const CRIMSON_TIDE := "crimson_tide"
const CURSED_PORCELAIN := "cursed_porcelain"
const RESTLESS_DEAD := "restless_dead"
const ENDLESS_FOG := "endless_fog"
const IRON_HARVEST := "iron_harvest"

const TIDE_SPAWN := 0.74
const TIDE_COINS := 1.15
const PORCELAIN_GATE := 0.75
const PORCELAIN_CRIT := 1.25
const RESTLESS_CHARGE := 1.35
const FOG_COINS := 1.12
const FOG_RANGE := 0.88
const IRON_ELITE_HP := 1.18
const IRON_ELITE_COINS := 1.30
const MIX_SEED_SALT := 44021

const SPECIALS: Array[String] = [
	"crawler", "ghoul", "banshee", "coffin_bearer", "troll", "grave_brute", "rindwalker",
	"lantern_wisp", "gargoyle_brute",
]


static func catalog() -> Array:
	return [
		{
			"id": CRIMSON_TIDE,
			"name": "Crimson Tide",
			"short": "Tide",
			"risk": "Faster waves",
			"reward": "+15% coins",
			"coin": TIDE_COINS,
		},
		{
			"id": CURSED_PORCELAIN,
			"name": "Cursed Porcelain",
			"short": "Porcelain",
			"risk": "Lower gate HP",
			"reward": "+25% headshot/crit damage",
			"coin": 1.0,
		},
		{
			"id": RESTLESS_DEAD,
			"name": "Restless Dead",
			"short": "Restless",
			"risk": "Heavier special & Rindwalker mix",
			"reward": "Faster ability charge",
			"coin": 1.0,
		},
		{
			"id": ENDLESS_FOG,
			"name": "Endless Fog",
			"short": "Fog",
			"risk": "Heavier fog, dimmer porch light",
			"reward": "+12% bounty",
			"coin": FOG_COINS,
		},
		{
			"id": IRON_HARVEST,
			"name": "Iron Harvest",
			"short": "Harvest",
			"risk": "Tougher elites",
			"reward": "+30% elite coins",
			"coin": 1.0,
		},
	]


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in catalog():
		out.append(str(row["id"]))
	return out


static func known(id: String) -> bool:
	return ids().has(id)


static func sanitize(raw) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	var list: Array = []
	if raw is PackedStringArray:
		for item in raw:
			list.append(str(item))
	elif raw is Array:
		list = raw
	elif typeof(raw) == TYPE_STRING and str(raw) != "":
		list = str(raw).split(",", false)
	for item in list:
		var id := str(item).strip_edges()
		if id == "" or seen.has(id) or not known(id):
			continue
		seen[id] = true
		out.append(id)
	return out


static func has(active, id: String) -> bool:
	return sanitize(active).has(id)


static func entry(id: String) -> Dictionary:
	for row in catalog():
		if str(row["id"]) == id:
			return row
	return {}


static func display_name(id: String) -> String:
	var row := entry(id)
	return str(row.get("name", id))


static func short_name(id: String) -> String:
	var row := entry(id)
	return str(row.get("short", id))


static func coin_multiplier(active) -> float:
	var mult := 1.0
	if has(active, CRIMSON_TIDE):
		mult *= TIDE_COINS
	if has(active, ENDLESS_FOG):
		mult *= FOG_COINS
	return mult


static func score_multiplier(active) -> float:
	## Displayed risk/reward. Coin mutators raise the payout; the others add a
	## smaller score bump so the badge still moves when they are the only pick.
	var mult := coin_multiplier(active)
	if has(active, CURSED_PORCELAIN):
		mult *= 1.10
	if has(active, RESTLESS_DEAD):
		mult *= 1.10
	if has(active, IRON_HARVEST):
		mult *= 1.15
	return mult


static func spawn_interval_scale(active) -> float:
	return TIDE_SPAWN if has(active, CRIMSON_TIDE) else 1.0


static func gate_hp_scale(active) -> float:
	return PORCELAIN_GATE if has(active, CURSED_PORCELAIN) else 1.0


static func crit_damage_scale(active) -> float:
	return PORCELAIN_CRIT if has(active, CURSED_PORCELAIN) else 1.0


static func ability_charge_scale(active) -> float:
	return RESTLESS_CHARGE if has(active, RESTLESS_DEAD) else 1.0


static func elite_hp_scale(active) -> float:
	return IRON_ELITE_HP if has(active, IRON_HARVEST) else 1.0


static func elite_coin_scale(active) -> float:
	return IRON_ELITE_COINS if has(active, IRON_HARVEST) else 1.0


static func fog_on(active) -> bool:
	return has(active, ENDLESS_FOG)


## Crimson sky, rolling mist, and comic lightning. Any mutator turns the night
## into a Blood Moon. Waves 20, 25, and 30 are the climax beats even on a
## classic run. Empty mutators on other waves leave the painted sky alone.
static func atmosphere_on(active, wave_number: int, set_piece: String = "") -> bool:
	if not sanitize(active).is_empty():
		return true
	if set_piece == "choir" or set_piece == "finale":
		return true
	return wave_number == 20 or wave_number == 25 or wave_number == 30


static func range_scale(active) -> float:
	return FOG_RANGE if has(active, ENDLESS_FOG) else 1.0


static func mix_seed(match_seed: int, wave_number: int) -> int:
	return match_seed + wave_number * 9176 + MIX_SEED_SALT


static func debut_wave(waves: Array, type_id: String) -> int:
	if waves.is_empty() or type_id == "":
		return 0
	for i in waves.size():
		var wave: WaveData = waves[i]
		if wave == null:
			continue
		if wave.lead_with == type_id:
			return i + 1
		for id in wave.enemy_ids:
			if str(id) == type_id:
				return i + 1
	return 0


static func run_score(kills: int, wave: int, crits: int, house_hp: float, active) -> int:
	var base := maxi(kills, 0) * 12 + maxi(wave, 0) * 80 + maxi(crits, 0) * 18 + int(round(maxf(house_hp, 0.0))) * 3
	return int(round(float(base) * score_multiplier(active)))


static func packed(active) -> PackedStringArray:
	var out := PackedStringArray()
	for id in sanitize(active):
		out.append(id)
	return out


static func mix_queue(queue: Array[String], wave_number: int, rng: RandomNumberGenerator, enemy_defs: Dictionary, waves: Array = []) -> Array[String]:
	## Swap some cheap bodies for specials already legal on this stage's wave
	## table, and add one extra Rindwalker once pumpkins have debuted.
	if queue.is_empty() or wave_number < 2:
		return queue
	var pool: Array[String] = []
	for type_id in SPECIALS:
		if not enemy_defs.has(type_id):
			continue
		var debut := debut_wave(waves, type_id)
		if debut <= 0:
			debut = _northgate_debut(type_id)
		if debut <= 0 or wave_number < debut:
			continue
		pool.append(type_id)
	if pool.is_empty():
		return queue
	var mixed: Array[String] = queue.duplicate()
	var swaps := maxi(int(floor(float(mixed.size()) * 0.22)), 1)
	var guard := 0
	while swaps > 0 and guard < mixed.size() * 2:
		guard += 1
		var index := rng.randi_range(0, mixed.size() - 1)
		var current := mixed[index]
		if current != "regular_zombie" and current != "fast_skeleton" and current != "heavy_zombie":
			continue
		mixed[index] = pool[rng.randi_range(0, pool.size() - 1)]
		swaps -= 1
	var rind_debut := debut_wave(waves, "rindwalker")
	if rind_debut <= 0:
		rind_debut = 8
	if wave_number >= rind_debut and enemy_defs.has("rindwalker") and wave_number != 20:
		mixed.append("rindwalker")
	return mixed


static func _northgate_debut(type_id: String) -> int:
	match type_id:
		"crawler":
			return 6
		"rindwalker":
			return 8
		"ghoul":
			return 10
		"banshee":
			return 12
		"troll":
			return 14
		"coffin_bearer":
			return 16
		"grave_brute":
			return 18
		_:
			return 0
