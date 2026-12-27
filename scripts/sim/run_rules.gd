extends RefCounted
class_name RunRules

## Pure functions for XP, coins, house scaling, and enemy toughness.
## Host code and tests share this file so a number is written once.

const XP_STEPS: PackedInt32Array = [
	60, 110, 150, 190, 200, 210, 220, 240, 280, 310, 340, 370,
	400, 420, 440, 470, 540, 600, 680, 780, 880, 960, 1020, 1080,
]

const HEALTH_SCALE: PackedFloat32Array = [
	1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00,
	1.00, 1.01, 1.03, 1.05, 1.08, 1.08, 1.10, 1.13, 1.16, 1.20,
	1.20, 1.23, 1.28, 1.33, 1.32, 1.32, 1.42, 1.48, 1.54, 1.54,
]

const ELITES: Array[String] = [
	"heavy_zombie", "coffin_bearer", "grave_brute", "troll", "grave_colossus", "choirless_bishop",
]

const CORE_GUNS: Array[String] = ["starter_pistol", "rifle", "smg", "shotgun", "crossbow"]
const SPECIALTY_GUNS: Array[String] = ["revolver", "blunderbuss", "censer", "pumpkin", "tesla", "organ"]
const WACKY_GUNS: Array[String] = ["chandelier", "phonograph", "toaster", "cuckoo", "vacuum"]

const CALLING_LEVEL := 5
const SECOND_CALLING_LEVEL := 14
const MASTERWORK_SHOP_WAVE := 15
const KEYSTONE_DAMAGE := 0.15
const RESPEC_COST := 25
const LEVEL_UP_TIMEOUT := 30.0
const STRONGBOX_FLOOR := 50
const CRIT_CHANCE_CAP := 0.80
const SLOW_CAP := 0.50
const COLOSSUS_SLOW_CAP := 0.20
const BONUS_DAMAGE_CAP := 0.30
const COIN_BONUS_CAP := 0.20
const HARD_CONTROL_IMMUNE_REGULAR := 3.0
const HARD_CONTROL_IMMUNE_ELITE := 5.0
const COLOSSUS_CONTROL_GAP := 8.0
const FALLBACK_COINS := 10

## Extra elite health and late bonus armor. Base HP and the wave health table
## no longer blend. 0.30 is the shipped dial; 0.60 is the stall check.
const DEFAULT_ENEMY_BLEND := 0.30


static func count_tenths(players: int) -> int:
	return 10 + 7 * (clampi(players, 1, 4) - 1)


static func step_cost(step_index: int, players: int) -> int:
	if step_index < 0 or step_index >= XP_STEPS.size():
		return 1 << 30
	return XP_STEPS[step_index] * count_tenths(players)


static func xp_to_reach_level(target_level: int, players: int = 1) -> int:
	if target_level <= 1:
		return 0
	var total := 0
	var steps := mini(target_level - 1, XP_STEPS.size())
	for i in steps:
		total += step_cost(i, players)
	return total


static func shared_scale(players: int) -> float:
	return 1.0 + 0.5 * float(clampi(players, 1, 4) - 1)


static func shared_price(base: int, players: int) -> int:
	return int(round(float(base) * shared_scale(players)))


static func house_max_hp(players: int) -> int:
	return int(round(580.0 * (1.0 + 0.25 * float(clampi(players, 1, 4) - 1))))


## Wallets are held in hundredths of a coin. 30% goes to the killer and 70% is
## split evenly. Rounding leftovers go to the killer, so no value is lost.
## killer = -1 (window survivor): everyone shares, leftovers go to player 0.
static func split_coins(coins: int, killer: int, players: int) -> PackedInt32Array:
	return split_coin_cents(maxi(coins, 0) * 100, killer, players)


static func split_coin_cents(total: int, killer: int, players: int) -> PackedInt32Array:
	var n := maxi(players, 1)
	total = maxi(total, 0)
	@warning_ignore("integer_division")
	var each: int = (total if killer < 0 else total * 7 / 10) / n
	var out := PackedInt32Array()
	out.resize(n)
	out.fill(each)
	var sink := 0 if killer < 0 else clampi(killer, 0, n - 1)
	out[sink] += total - each * n
	return out


static func elite_scale(wave: int) -> float:
	var steps := 0
	for step_wave in [13, 18, 23, 28]:
		steps += int(wave >= step_wave)
	return 1.0 + 0.1 * float(steps)


static func bonus_armor(wave: int) -> float:
	return 0.08 if wave >= 28 else (0.04 if wave >= 23 else 0.0)


static func is_elite(enemy_id: String) -> bool:
	return ELITES.has(enemy_id)


static func is_core_gun(weapon_id: String) -> bool:
	return CORE_GUNS.has(weapon_id)


static func path_rank_count(weapon_id: String) -> int:
	if WACKY_GUNS.has(weapon_id):
		return 5
	return 4 if is_core_gun(weapon_id) else 3


static func rank_unlock_wave(weapon_id: String, rank: int) -> int:
	if is_core_gun(weapon_id):
		match rank:
			1:
				return 1
			2:
				return 3
			3:
				return 6
			4:
				return 10
			_:
				return 99
	if WACKY_GUNS.has(weapon_id):
		match rank:
			1:
				return 1
			2:
				return 6
			3:
				return 10
			4:
				return 14
			5:
				return 18
			_:
				return 99
	match rank:
		1:
			return 1
		2:
			return 8
		3:
			return 12
		_:
			return 99


static func field_training_ranks(shop_wave: int) -> int:
	if shop_wave >= 20:
		return 2
	if shop_wave >= 10:
		return 1
	return 0


static func masterwork_price(weapon_id: String, forged_already: int) -> int:
	var core := is_core_gun(weapon_id)
	if forged_already <= 0:
		return 110 if core else 90
	return 165 if core else 135


## Wave health comes from HEALTH_SCALE. `old_scale` is kept so callers stay
## stable; blend now only adds elite health.
static func table_health_scale(wave: int) -> float:
	if wave > HEALTH_SCALE.size():
		return EndlessMode.health_scale(wave)
	var w := clampi(wave, 1, HEALTH_SCALE.size())
	return HEALTH_SCALE[w - 1]


static func enemy_hp(max_health: float, enemy_id: String, wave: int, players: int, _old_scale: float, blend: float = 1.0) -> float:
	var w := maxi(wave, 1)
	var scale: float = table_health_scale(w)
	if is_elite(enemy_id):
		var steps := 0
		for step_wave in [13, 18, 23, 28]:
			steps += int(w >= step_wave)
		scale *= 1.0 + clampf(blend, 0.0, 1.0) * 0.1 * float(steps)
	return max_health * (1.0 + 0.12 * float(maxi(players, 1) - 1)) * scale


static func enemy_armor(base_armor: float, enemy_id: String, wave: int, blend: float = 1.0) -> float:
	if not is_elite(enemy_id):
		return base_armor
	return base_armor + bonus_armor(wave) * clampf(blend, 0.0, 1.0)


static func tithe_coins_per_hp(players: int) -> int:
	match clampi(players, 1, 4):
		2:
			return 16
		3:
			return 19
		4:
			return 21
		_:
			return 12


static func tithe_cap(players: int) -> int:
	match clampi(players, 1, 4):
		2:
			return 125
		3:
			return 150
		4:
			return 175
		_:
			return 100


static func fundamental_unlock_wave(card_id: String, next_stack: int) -> int:
	var gates := {
		"damage": [1, 6, 12, 18],
		"fire_rate": [1, 6, 12, 18],
		"reload_speed": [1, 8, 16],
		"crit_chance": [4, 9, 14, 20],
		"crit_damage": [9, 15, 21],
		"pierce": [12],
		"projectile_speed": [1, 8],
	}
	if not gates.has(card_id):
		return 1
	var row: Array = gates[card_id]
	if next_stack < 0 or next_stack >= row.size():
		return 99
	return int(row[next_stack])
