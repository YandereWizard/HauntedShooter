extends RefCounted
class_name MetaProgression

## Persistent account progress. The match simulation never reads the save file;
## a run receives a loadout dictionary at setup. Tests point [member store_path]
## at a scratch file so a suite cannot clobber a real profile.

const PATH := "user://meta_profile.json"
const SANDBOX_PATH := "user://sandbox.cfg"
const SCHEMA_VERSION := 1
const MAX_LEVEL := 20
const MAX_RANK := 5

## Tests point this at a scratch file so a suite cannot clobber a real save.
static var store_path := PATH
## Sandbox lives beside the profile. Toggling it never writes meta_profile.json.
static var sandbox_path := SANDBOX_PATH

## Cumulative account XP required to stand at that level. Index 0 is unused.
const XP_TO_REACH: Array[int] = [
	0, 0, 80, 180, 300, 450, 630, 840, 1080, 1350, 1650,
	1970, 2330, 2730, 3170, 3650, 4170, 4730, 5330, 5970, 6650,
]

## Account level that unlocks each gun. Starters are open on a new profile.
const WEAPON_LEVELS := {
	"starter_pistol": 1,
	"rifle": 1,
	"smg": 2,
	"shotgun": 3,
	"revolver": 4,
	"blunderbuss": 5,
	"crossbow": 6,
	"censer": 7,
	"pumpkin": 8,
	"tesla": 9,
	"organ": 10,
	"chandelier": 11,
	"phonograph": 12,
	"toaster": 13,
	"cuckoo": 14,
	"vacuum": 15,
}

const WEAPON_ORDER: Array[String] = [
	"starter_pistol", "rifle", "smg", "shotgun", "revolver", "blunderbuss",
	"crossbow", "censer", "pumpkin", "tesla", "organ",
	"chandelier", "phonograph", "toaster",
	"cuckoo", "vacuum",
]

const UPGRADE_ORDER: Array[String] = [
	"foundations", "powder", "loader", "tithe", "lantern", "coffers",
]

const UPGRADES := {
	"foundations": {
		"name": "Reinforced Foundations",
		"blurb": "The house starts each night with more timber in the bones.",
		"unit": "Max House HP",
		"per_rank": 24.0,
		"percent": false,
		"costs": [35, 60, 95, 140, 195],
	},
	"powder": {
		"name": "Powder Reserves",
		"blurb": "Every defender's shots leave the barrel a little hotter.",
		"unit": "Weapon Damage",
		"per_rank": 0.04,
		"percent": true,
		"costs": [40, 70, 110, 160, 220],
	},
	"loader": {
		"name": "Quick Loader",
		"blurb": "Magazines seat faster when the hill goes quiet.",
		"unit": "Reload Speed",
		"per_rank": 0.05,
		"percent": true,
		"costs": [35, 60, 95, 140, 195],
	},
	"tithe": {
		"name": "Estate Tithe",
		"blurb": "Coin flights and the gold tallied at dusk both grow.",
		"unit": "Coin & Gold Gain",
		"per_rank": 0.06,
		"percent": true,
		"costs": [45, 75, 115, 165, 225],
	},
	"lantern": {
		"name": "Scholar's Lantern",
		"blurb": "Kills fill the shared XP bar a little faster.",
		"unit": "In-Run XP Gain",
		"per_rank": 0.06,
		"percent": true,
		"costs": [40, 70, 110, 160, 220],
	},
	"coffers": {
		"name": "Starting Coffers",
		"blurb": "A purse of coins is waiting when wave 1 begins.",
		"unit": "Starting Coins",
		"per_rank": 10.0,
		"percent": false,
		"costs": [30, 55, 85, 125, 175],
	},
}


static func default_profile() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"account_xp": 0,
		"account_level": 1,
		"gold": 0,
		"upgrades": _empty_ranks(),
		"unlocked_weapons": unlocked_weapons_for_level(1),
	}


static func _empty_ranks() -> Dictionary:
	var ranks := {}
	for id in UPGRADE_ORDER:
		ranks[id] = 0
	return ranks


static func xp_to_reach(level: int) -> int:
	var lv := clampi(level, 1, MAX_LEVEL)
	if lv < XP_TO_REACH.size():
		return int(XP_TO_REACH[lv])
	return int(XP_TO_REACH[XP_TO_REACH.size() - 1])


static func level_for_xp(xp: int) -> int:
	var have := maxi(xp, 0)
	var level := 1
	while level < MAX_LEVEL and have >= xp_to_reach(level + 1):
		level += 1
	return level


static func xp_into_level(xp: int) -> Dictionary:
	var level := level_for_xp(xp)
	var floor_xp := xp_to_reach(level)
	var next_xp := xp_to_reach(mini(level + 1, MAX_LEVEL))
	var span := maxi(next_xp - floor_xp, 1)
	var into := maxi(xp - floor_xp, 0)
	if level >= MAX_LEVEL:
		into = span
	return {
		"level": level,
		"into": into,
		"span": span,
		"next": next_xp,
		"ratio": clampf(float(into) / float(span), 0.0, 1.0),
	}


static func weapon_unlock_level(weapon_id: String) -> int:
	if WEAPON_LEVELS.has(weapon_id):
		return int(WEAPON_LEVELS[weapon_id])
	return 1


static func unlocked_weapons_for_level(level: int) -> Array[String]:
	var out: Array[String] = []
	for id in WEAPON_ORDER:
		if int(WEAPON_LEVELS[id]) <= level:
			out.append(id)
	return out


static func weapon_unlocked_at(weapon_id: String, level: int) -> bool:
	return level >= weapon_unlock_level(weapon_id)


static func sandbox_on() -> bool:
	if not FileAccess.file_exists(sandbox_path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(sandbox_path) != OK:
		return false
	return bool(cfg.get_value("sandbox", "unlock_all", false))


static func set_sandbox(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sandbox", "unlock_all", on)
	cfg.save(sandbox_path)


static func begin_test_sandbox(path: String) -> void:
	sandbox_path = path
	set_sandbox(false)


## True when this gun is open on the ledger: real account level, or sandbox.
static func weapon_open(weapon_id: String, level: int) -> bool:
	if sandbox_on():
		return true
	return weapon_unlocked_at(weapon_id, level)


static func upgrade_rank(profile: Dictionary, upgrade_id: String) -> int:
	var ranks: Dictionary = profile.get("upgrades", {})
	return clampi(int(ranks.get(upgrade_id, 0)), 0, MAX_RANK)


static func upgrade_cost(upgrade_id: String, current_rank: int) -> int:
	if not UPGRADES.has(upgrade_id):
		return 0
	if current_rank < 0 or current_rank >= MAX_RANK:
		return 0
	var costs: Array = UPGRADES[upgrade_id]["costs"]
	if current_rank >= costs.size():
		return 0
	return int(costs[current_rank])


static func upgrade_bonus(upgrade_id: String, rank: int) -> float:
	if not UPGRADES.has(upgrade_id):
		return 0.0
	return float(UPGRADES[upgrade_id]["per_rank"]) * float(clampi(rank, 0, MAX_RANK))


static func bonus_text(upgrade_id: String, rank: int) -> String:
	if not UPGRADES.has(upgrade_id):
		return ""
	var row: Dictionary = UPGRADES[upgrade_id]
	var amount := upgrade_bonus(upgrade_id, rank)
	if bool(row["percent"]):
		return "+%d%% %s" % [int(round(amount * 100.0)), str(row["unit"])]
	return "+%d %s" % [int(round(amount)), str(row["unit"])]


static func run_xp(waves_cleared: int, kills: int, bosses: int, won: bool) -> int:
	var xp := maxi(waves_cleared, 0) * 12
	xp += int(maxi(kills, 0) / 4)
	xp += maxi(bosses, 0) * 35
	if won:
		xp += 60
	return maxi(xp, 4)


static func run_gold(waves_cleared: int, coins_earned: int, bosses: int, won: bool, gold_mult: float = 1.0) -> int:
	var gold := 10 + maxi(waves_cleared, 0) * 3
	gold += int(maxi(coins_earned, 0) * 0.12)
	gold += maxi(bosses, 0) * 8
	if won:
		gold += 18
	return maxi(int(round(float(gold) * maxf(gold_mult, 0.0))), 1)


static func run_loadout(profile: Dictionary = {}) -> Dictionary:
	var data := profile if not profile.is_empty() else load_profile()
	var level := int(data.get("account_level", 1))
	var ranks: Dictionary = data.get("upgrades", {})
	var sandbox := sandbox_on()
	var unlocked: Array[String] = unlocked_weapons_for_level(MAX_LEVEL) if sandbox else unlocked_weapons_for_level(level)
	return {
		"account_level": level,
		"unlocked_weapons": unlocked,
		"enforce_unlocks": true,
		"sandbox_unlock_all": sandbox,
		"house_hp": upgrade_bonus("foundations", int(ranks.get("foundations", 0))),
		"damage": upgrade_bonus("powder", int(ranks.get("powder", 0))),
		"reload": upgrade_bonus("loader", int(ranks.get("loader", 0))),
		"coin": upgrade_bonus("tithe", int(ranks.get("tithe", 0))),
		"gold": upgrade_bonus("tithe", int(ranks.get("tithe", 0))),
		"xp": upgrade_bonus("lantern", int(ranks.get("lantern", 0))),
		"start_coins": int(round(upgrade_bonus("coffers", int(ranks.get("coffers", 0))))),
		"ranks": ranks.duplicate(true),
	}


## Isolated sims and older tests keep every gun available and every rank at 0.
static func isolated_loadout() -> Dictionary:
	return {
		"account_level": MAX_LEVEL,
		"unlocked_weapons": unlocked_weapons_for_level(MAX_LEVEL),
		"enforce_unlocks": false,
		"sandbox_unlock_all": false,
		"house_hp": 0.0,
		"damage": 0.0,
		"reload": 0.0,
		"coin": 0.0,
		"gold": 0.0,
		"xp": 0.0,
		"start_coins": 0,
		"ranks": _empty_ranks(),
	}


static func load_profile() -> Dictionary:
	if not FileAccess.file_exists(store_path):
		return default_profile()
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return default_profile()
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return default_profile()
	var parsed = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return default_profile()
	return sanitize(parsed)


static func save_profile(profile: Dictionary) -> bool:
	var clean := sanitize(profile)
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(clean, "\t"))
	file.close()
	return true


static func sanitize(raw: Dictionary) -> Dictionary:
	var xp := maxi(int(raw.get("account_xp", 0)), 0)
	var level := level_for_xp(xp)
	var ranks := _empty_ranks()
	var incoming = raw.get("upgrades", {})
	if typeof(incoming) == TYPE_DICTIONARY:
		for id in UPGRADE_ORDER:
			ranks[id] = clampi(int(incoming.get(id, 0)), 0, MAX_RANK)
	return {
		"schema": SCHEMA_VERSION,
		"account_xp": xp,
		"account_level": level,
		"gold": maxi(int(raw.get("gold", 0)), 0),
		"upgrades": ranks,
		"unlocked_weapons": unlocked_weapons_for_level(level),
	}


static func reset() -> Dictionary:
	var fresh := default_profile()
	save_profile(fresh)
	return fresh


static func begin_test_store(path: String, unlock_all: bool = false) -> Dictionary:
	store_path = path
	var profile := default_profile()
	if unlock_all:
		profile["account_xp"] = xp_to_reach(MAX_LEVEL)
		profile = sanitize(profile)
	save_profile(profile)
	return profile


static func buy_upgrade(upgrade_id: String) -> Dictionary:
	var profile := load_profile()
	var result := {
		"ok": false,
		"reason": "",
		"profile": profile,
		"cost": 0,
		"rank": upgrade_rank(profile, upgrade_id),
	}
	if not UPGRADES.has(upgrade_id):
		result["reason"] = "unknown"
		return result
	var rank := upgrade_rank(profile, upgrade_id)
	if rank >= MAX_RANK:
		result["reason"] = "max"
		return result
	var cost := upgrade_cost(upgrade_id, rank)
	result["cost"] = cost
	if int(profile["gold"]) < cost:
		result["reason"] = "gold"
		return result
	profile["gold"] = int(profile["gold"]) - cost
	var ranks: Dictionary = profile["upgrades"]
	ranks[upgrade_id] = rank + 1
	profile["upgrades"] = ranks
	profile = sanitize(profile)
	save_profile(profile)
	result["ok"] = true
	result["profile"] = profile
	result["rank"] = upgrade_rank(profile, upgrade_id)
	return result


static func award_run(summary: Dictionary) -> Dictionary:
	var profile := load_profile()
	var before_level := int(profile["account_level"])
	var before_unlocks := unlocked_weapons_for_level(before_level)
	var waves := int(summary.get("waves_cleared", summary.get("wave", 0)))
	var kills := int(summary.get("kills", 0))
	var bosses := int(summary.get("bosses", 0))
	var coins := int(summary.get("coins", 0))
	var won := bool(summary.get("won", false))
	var gold_mult := 1.0 + upgrade_bonus("tithe", upgrade_rank(profile, "tithe"))
	var xp_gain := run_xp(waves, kills, bosses, won)
	var gold_gain := run_gold(waves, coins, bosses, won, gold_mult)
	profile["account_xp"] = int(profile["account_xp"]) + xp_gain
	profile["gold"] = int(profile["gold"]) + gold_gain
	profile = sanitize(profile)
	save_profile(profile)
	var after_level := int(profile["account_level"])
	var after_unlocks := unlocked_weapons_for_level(after_level)
	var newly: Array[String] = []
	for id in after_unlocks:
		if not before_unlocks.has(id):
			newly.append(id)
	return {
		"xp_gain": xp_gain,
		"gold_gain": gold_gain,
		"level_before": before_level,
		"level_after": after_level,
		"leveled": after_level > before_level,
		"new_unlocks": newly,
		"profile": profile,
		"xp_bar": xp_into_level(int(profile["account_xp"])),
	}


static func summarize_run(sim: GameSimulation, me: PlayerState) -> Dictionary:
	var kills := 0
	var coins := 0
	var bosses := 0
	if me != null and sim.players.size() <= 1:
		kills = me.stat_kills
		coins = me.stat_coins_earned
		bosses = me.stat_kills_colossus
	else:
		for player in sim.players:
			kills += player.stat_kills
			coins += player.stat_coins_earned
			bosses += player.stat_kills_colossus
		if me != null:
			kills = me.stat_kills
			coins = me.stat_coins_earned
			bosses = me.stat_kills_colossus
	var won := sim.phase == GameSimulation.Phase.WON
	return {
		"waves_cleared": sim.waves_cleared(),
		"wave": (EndlessMode.authored_count(sim) if won and not EndlessMode.is_active(sim) else sim.wave_reached()),
		"kills": kills,
		"coins": coins,
		"bosses": bosses,
		"won": won,
	}
