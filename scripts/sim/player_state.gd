extends RefCounted
class_name PlayerState

## Plain defender state. The simulation owns one of these per participant.
## Nothing here assumes which one is sitting at this machine.

var id: int = 0
var x: float = 0.0
## Where the defender is walking. The view reads this so the walk cycle matches.
var goal_x: float = 0.0
## True while a threat is already close enough to shoot, so the feet stay put.
## Snapshotted: a restore must not take one extra step.
var planted: bool = false
var weapon_id: String = ""
var cooldown: float = 0.0
var priority_enemy_id: int = -1
var priority_time: float = 0.0
## Rounds left in the magazine. Reserve ammo is not tracked.
var ammo: int = 0
## Seconds left on the current reload. 0 means the defender is not reloading.
var reload_left: float = 0.0
## Full length of the reload that is in progress, for the progress bar.
var reload_duration: float = 0.0
## How long the defender has gone without a target. Drives the idle reload.
var no_target_time: float = 0.0
## Extra cone degrees from sustained fire. The sim owns this; the reticle only reads it.
var bloom: float = 0.0
## False when their client has dropped. They stay on the roof but do not shoot.
var active: bool = true
var display_name: String = ""
## Index into the coat palette. 0 keeps the painted orange coat.
var coat: int = 0
## Catalog skin. -1 keeps the join-order P1-P4 default for this coat.
var skin: int = -1
## Seconds of Requiem Toll crit bonus left after a Belfry kill.
var requiem_crit_left: float = 0.0
## Character upgrades. Stacks are per defender, not shared.
var stacks: Dictionary = {}
var offer_ids: Array[String] = []
var reroll_available: bool = false
## True while this defender still owes a card for the current level-up.
var choosing: bool = false
## True once they have picked (or had no card left) for the current level-up.
var resolved: bool = false
## Coins from kills this defender landed. Not shared.
var coins: int = 0
## Gun ids this defender has bought. The starter is always here.
var owned_weapons: Array[String] = []
## The one gun in hand. Kept as an array so older snapshots still round-trip.
var loadout: Array[String] = []
## Always 0. A defender carries a single active weapon.
var active_slot: int = 0
## Kept for snapshot compatibility. Weapon swapping is disabled, so this stays 0.
var swap_left: float = 0.0
## Shop upgrade id -> stacks. Separate from character [member stacks].
var gun_ranks: Dictionary = {}
## Saved magazine for guns that are not currently in hand.
var ammo_by_gun: Dictionary = {}
## True after they press Ready in the shop.
var shop_ready: bool = false
## Gun ids offered to this defender for the current shop visit.
## Rolled once when the shop opens. Empty until then.
var gun_offers: Array[String] = []
## Equipped active ability. Empty until the pre-wave picker (or a switch).
var ability_id: String = ""
## Kill-points toward the next cast. Heavies add two. Capped at the cost.
var ability_charge: int = 0
## Seconds left on Spectral Rounds. Other abilities keep this at 0.
## Holy Prayer's ward lives on the house, not on this timer.
var ability_left: float = 0.0
## Extra Spectral seconds already granted by kills this cast. Caps at 2.0.
var spectral_extra: float = 0.0
## Ability upgrade id -> stacks. Kept per ability when the player switches.
var ability_ranks: Dictionary = {}
## True after they confirm the pre-wave ability card.
var pick_ready: bool = false
## Permanent meta bonuses applied at run start. Isolated tests leave these at 0.
var meta_damage: float = 0.0
var meta_reload: float = 0.0
var meta_coin: float = 0.0
var meta_start_coins: int = 0
## Guns this defender may buy. Empty means every gun is available.
var meta_unlocked: Array[String] = []
## Match stats. The host counts them; snapshots copy them so every client agrees.
var stat_kills: int = 0
var stat_kills_regular: int = 0
var stat_kills_heavy: int = 0
var stat_kills_skeleton: int = 0
var stat_kills_banshee: int = 0
var stat_kills_coffin: int = 0
var stat_kills_troll: int = 0
var stat_kills_crawler: int = 0
var stat_kills_ghoul: int = 0
var stat_kills_brute: int = 0
var stat_kills_colossus: int = 0
var stat_kills_rindwalker: int = 0
var stat_kills_wisp: int = 0
var stat_kills_gargoyle: int = 0
## Headshots and critical hits that connected. One connecting shot counts once.
var stat_crits: int = 0
## Rindwalker bursts that chained off another pumpkin.
var stat_rind_chains: int = 0
## Seconds of banshee scream left, and the fraction of fire rate it removes.
var fire_slow_left: float = 0.0
var fire_slow_amount: float = 0.0
var stat_shots: int = 0
## Shots that connected. A pierce that hits several bodies still counts once.
var stat_hits: int = 0
var stat_damage: float = 0.0
var stat_coins_earned: int = 0
var stat_coins_spent: int = 0
var stat_abilities: int = 0
## Weapon id -> kills with that gun. Ability kills are not in here.
var stat_weapon_kills: Dictionary = {}
## Weapon id -> damage dealt with that gun.
var stat_weapon_damage: Dictionary = {}
## Kills in a row. Breaks when someone else scores or the wave ends.
var stat_streak: int = 0
var stat_best_streak: int = 0
## Hundredths of a coin. [member coins] is the whole-coin view of this wallet.
var coin_cents: int = 0
## Gun whose next path rank appears on the level-up screen.
var focus_gun: String = ""
var calling: String = ""
var second_calling: String = ""
var calling_deepened: bool = false
var pending_picks: int = 0
var masterworks_forged: int = 0
var forged_this_shop: bool = false
var layaway_gun: String = ""
var field_path_choice: String = ""
var root_ready_left: float = 0.0
var chain_gang_left: float = 0.0
var coin_shot_left: float = 0.0
var assist_halves: int = 0
## Potting Shed slot. One trap type, a charge count, and a short place cooldown.
var trap_id: String = ""
var trap_charges: int = 0
## 0 on the first pack. Buying the same trap again raises this to 2.
var trap_rank: int = 0
var trap_place_cd: float = 0.0
var trap_offers: Array[String] = []
## Volunteer Gourd the defender is shooting. Separate from enemy priority.
var priority_gourd_id: int = -1
var gourd_aim_left: float = 0.0

func to_dict() -> Dictionary:
	var ids: Array = []
	for stack_id in stacks.keys():
		ids.append(str(stack_id))
	ids.sort()
	var counts: Array = []
	for stack_id in ids:
		counts.append(int(stacks.get(stack_id, 0)))
	var offers: Array = []
	for offer_id in offer_ids:
		offers.append(offer_id)
	var owned: Array = []
	for owned_id in owned_weapons:
		owned.append(owned_id)
	if owned.is_empty() and weapon_id != "":
		owned.append(weapon_id)
	var carried: Array = []
	var held := weapon_id
	if held == "" and loadout.size() > 0:
		held = str(loadout[0])
	if held != "":
		carried.append(held)
	var gun_ids: Array = []
	for rank_id in gun_ranks.keys():
		gun_ids.append(str(rank_id))
	gun_ids.sort()
	var gun_stacks: Array = []
	for rank_id in gun_ids:
		gun_stacks.append(int(gun_ranks.get(rank_id, 0)))
	var mag_ids: Array = []
	var mags: Dictionary = ammo_by_gun.duplicate()
	if weapon_id != "":
		mags[weapon_id] = ammo
	for mag_id in mags.keys():
		mag_ids.append(str(mag_id))
	mag_ids.sort()
	var mag_rounds: Array = []
	for mag_id in mag_ids:
		mag_rounds.append(int(mags.get(mag_id, 0)))
	var ability_ids: Array = []
	for rank_id in ability_ranks.keys():
		ability_ids.append(str(rank_id))
	ability_ids.sort()
	var ability_stacks: Array = []
	for rank_id in ability_ids:
		ability_stacks.append(int(ability_ranks.get(rank_id, 0)))
	return {
		"id": id,
		"x": x,
		"goal_x": goal_x,
		"planted": planted,
		"weapon_id": weapon_id,
		"cooldown": cooldown,
		"priority_enemy_id": priority_enemy_id,
		"priority_time": priority_time,
		"ammo": ammo,
		"reload_left": reload_left,
		"reload_duration": reload_duration,
		"no_target_time": no_target_time,
		"bloom": bloom,
		"active": active,
		"display_name": display_name,
		"coat": coat,
		"skin": skin,
		"requiem_crit_left": requiem_crit_left,
		"choosing": choosing,
		"resolved": resolved,
		"reroll_available": reroll_available,
		"offer_ids": offers,
		"upgrade_ids": ids,
		"upgrade_stacks": counts,
		"coins": coins,
		"owned_weapons": owned,
		"loadout": carried,
		"gun_offers": _string_list(gun_offers),
		"active_slot": 0,
		"swap_left": 0.0,
		"shop_ready": shop_ready,
		"gun_ids": gun_ids,
		"gun_stacks": gun_stacks,
		"mag_ids": mag_ids,
		"mag_rounds": mag_rounds,
		"ability_id": ability_id,
		"ability_charge": ability_charge,
		"ability_left": ability_left,
		"spectral_extra": spectral_extra,
		"ability_rank_ids": ability_ids,
		"ability_rank_stacks": ability_stacks,
		"pick_ready": pick_ready,
		"stat_kills": stat_kills,
		"stat_kills_regular": stat_kills_regular,
		"stat_kills_heavy": stat_kills_heavy,
		"stat_kills_skeleton": stat_kills_skeleton,
		"stat_kills_banshee": stat_kills_banshee,
		"stat_kills_coffin": stat_kills_coffin,
		"stat_kills_troll": stat_kills_troll,
		"stat_kills_crawler": stat_kills_crawler,
		"stat_kills_ghoul": stat_kills_ghoul,
		"stat_kills_brute": stat_kills_brute,
		"stat_kills_colossus": stat_kills_colossus,
		"stat_kills_rindwalker": stat_kills_rindwalker,
		"stat_kills_wisp": stat_kills_wisp,
		"stat_kills_gargoyle": stat_kills_gargoyle,
		"stat_crits": stat_crits,
		"stat_rind_chains": stat_rind_chains,
		"fire_slow_left": fire_slow_left,
		"fire_slow_amount": fire_slow_amount,
		"stat_shots": stat_shots,
		"stat_hits": stat_hits,
		"stat_damage": stat_damage,
		"stat_coins_earned": stat_coins_earned,
		"stat_coins_spent": stat_coins_spent,
		"stat_abilities": stat_abilities,
		"stat_streak": stat_streak,
		"stat_best_streak": stat_best_streak,
		"coin_cents": coin_cents,
		"focus_gun": focus_gun,
		"calling": calling,
		"second_calling": second_calling,
		"calling_deepened": calling_deepened,
		"pending_picks": pending_picks,
		"masterworks_forged": masterworks_forged,
		"forged_this_shop": forged_this_shop,
		"layaway_gun": layaway_gun,
		"root_ready_left": root_ready_left,
		"chain_gang_left": chain_gang_left,
		"coin_shot_left": coin_shot_left,
		"assist_halves": assist_halves,
		"trap_id": trap_id,
		"trap_charges": trap_charges,
		"trap_rank": trap_rank,
		"trap_place_cd": trap_place_cd,
		"trap_offers": _string_list(trap_offers),
		"priority_gourd_id": priority_gourd_id,
		"gourd_aim_left": gourd_aim_left,
		"stat_weapon_ids": weapon_kill_ids(),
		"stat_weapon_counts": weapon_kill_counts(),
		"stat_weapon_damage_ids": weapon_damage_ids(),
		"stat_weapon_damage_amounts": weapon_damage_amounts(),
		"meta_damage": meta_damage,
		"meta_reload": meta_reload,
		"meta_coin": meta_coin,
		"meta_start_coins": meta_start_coins,
		"meta_unlocked": _string_list(meta_unlocked),
	}

static func from_dict(data: Dictionary) -> PlayerState:
	var state := PlayerState.new()
	state.id = int(data["id"])
	state.x = float(data["x"])
	state.goal_x = float(data.get("goal_x", state.x))
	state.planted = bool(data.get("planted", false))
	state.weapon_id = str(data["weapon_id"])
	state.cooldown = float(data["cooldown"])
	state.priority_enemy_id = int(data["priority_enemy_id"])
	state.priority_time = float(data["priority_time"])
	state.ammo = int(data.get("ammo", 0))
	state.reload_left = float(data.get("reload_left", 0.0))
	state.reload_duration = float(data.get("reload_duration", 0.0))
	state.no_target_time = float(data.get("no_target_time", 0.0))
	state.bloom = float(data.get("bloom", 0.0))
	state.active = bool(data.get("active", true))
	state.display_name = str(data.get("display_name", ""))
	state.coat = int(data.get("coat", 0))
	state.skin = int(data.get("skin", -1))
	state.requiem_crit_left = float(data.get("requiem_crit_left", 0.0))
	state.choosing = bool(data.get("choosing", false))
	state.resolved = bool(data.get("resolved", false))
	state.reroll_available = bool(data.get("reroll_available", false))
	state.offer_ids = []
	for entry in data.get("offer_ids", []):
		state.offer_ids.append(str(entry))
	state.stacks = {}
	var stack_ids: Array = data.get("upgrade_ids", [])
	var stack_counts: Array = data.get("upgrade_stacks", [])
	for i in stack_ids.size():
		state.stacks[str(stack_ids[i])] = int(stack_counts[i])
	state.coins = int(data.get("coins", 0))
	state.shop_ready = bool(data.get("shop_ready", false))
	state.owned_weapons = []
	for entry in data.get("owned_weapons", []):
		state.owned_weapons.append(str(entry))
	if state.owned_weapons.is_empty() and state.weapon_id != "":
		state.owned_weapons.append(state.weapon_id)
	state.loadout = []
	var incoming: Array[String] = []
	for entry in data.get("loadout", []):
		incoming.append(str(entry))
	var held := state.weapon_id
	var old_slot := clampi(int(data.get("active_slot", 0)), 0, maxi(incoming.size() - 1, 0))
	if incoming.size() > 0:
		var slotted := str(incoming[old_slot]) if old_slot < incoming.size() else ""
		if slotted != "":
			held = slotted
		elif held == "":
			for gun_id in incoming:
				if str(gun_id) != "":
					held = str(gun_id)
					break
	if held == "" and state.owned_weapons.size() > 0:
		held = state.owned_weapons[0]
	state.take_gun(held)
	state.gun_offers = []
	for entry in data.get("gun_offers", []):
		state.gun_offers.append(str(entry))
	state.active_slot = 0
	state.swap_left = 0.0
	state.gun_ranks = {}
	var gun_ids: Array = data.get("gun_ids", [])
	var gun_stacks: Array = data.get("gun_stacks", [])
	for i in gun_ids.size():
		state.gun_ranks[str(gun_ids[i])] = int(gun_stacks[i])
	state.ammo_by_gun = {}
	var mag_ids: Array = data.get("mag_ids", [])
	var mag_rounds: Array = data.get("mag_rounds", [])
	for i in mag_ids.size():
		state.ammo_by_gun[str(mag_ids[i])] = int(mag_rounds[i])
	state.ability_id = str(data.get("ability_id", ""))
	state.ability_charge = int(data.get("ability_charge", 0))
	state.ability_left = float(data.get("ability_left", 0.0))
	state.spectral_extra = float(data.get("spectral_extra", 0.0))
	state.pick_ready = bool(data.get("pick_ready", false))
	state.ability_ranks = {}
	var ability_ids: Array = data.get("ability_rank_ids", [])
	var ability_stacks: Array = data.get("ability_rank_stacks", [])
	for i in ability_ids.size():
		state.ability_ranks[str(ability_ids[i])] = int(ability_stacks[i])
	state.stat_kills = int(data.get("stat_kills", 0))
	state.stat_kills_regular = int(data.get("stat_kills_regular", 0))
	state.stat_kills_heavy = int(data.get("stat_kills_heavy", 0))
	state.stat_kills_skeleton = int(data.get("stat_kills_skeleton", 0))
	state.stat_kills_banshee = int(data.get("stat_kills_banshee", 0))
	state.stat_kills_coffin = int(data.get("stat_kills_coffin", 0))
	state.stat_kills_troll = int(data.get("stat_kills_troll", 0))
	state.stat_kills_crawler = int(data.get("stat_kills_crawler", 0))
	state.stat_kills_ghoul = int(data.get("stat_kills_ghoul", 0))
	state.stat_kills_brute = int(data.get("stat_kills_brute", 0))
	state.stat_kills_colossus = int(data.get("stat_kills_colossus", 0))
	state.stat_kills_rindwalker = int(data.get("stat_kills_rindwalker", 0))
	state.stat_kills_wisp = int(data.get("stat_kills_wisp", 0))
	state.stat_kills_gargoyle = int(data.get("stat_kills_gargoyle", 0))
	state.stat_crits = int(data.get("stat_crits", 0))
	state.stat_rind_chains = int(data.get("stat_rind_chains", 0))
	state.fire_slow_left = float(data.get("fire_slow_left", 0.0))
	state.fire_slow_amount = float(data.get("fire_slow_amount", 0.0))
	state.stat_shots = int(data.get("stat_shots", 0))
	state.stat_hits = int(data.get("stat_hits", 0))
	state.stat_damage = float(data.get("stat_damage", 0.0))
	state.stat_coins_earned = int(data.get("stat_coins_earned", 0))
	state.stat_coins_spent = int(data.get("stat_coins_spent", 0))
	state.stat_abilities = int(data.get("stat_abilities", 0))
	state.stat_streak = int(data.get("stat_streak", 0))
	state.stat_best_streak = int(data.get("stat_best_streak", 0))
	state.meta_damage = float(data.get("meta_damage", 0.0))
	state.meta_reload = float(data.get("meta_reload", 0.0))
	state.meta_coin = float(data.get("meta_coin", 0.0))
	state.meta_start_coins = int(data.get("meta_start_coins", 0))
	state.meta_unlocked = []
	for entry in data.get("meta_unlocked", []):
		state.meta_unlocked.append(str(entry))
	state.coin_cents = int(data.get("coin_cents", int(data.get("coins", 0)) * 100))
	state.coins = state.coin_cents / 100
	state.focus_gun = str(data.get("focus_gun", ""))
	state.calling = str(data.get("calling", ""))
	state.second_calling = str(data.get("second_calling", ""))
	state.calling_deepened = bool(data.get("calling_deepened", false))
	state.pending_picks = int(data.get("pending_picks", 0))
	state.masterworks_forged = int(data.get("masterworks_forged", 0))
	state.forged_this_shop = bool(data.get("forged_this_shop", false))
	state.layaway_gun = str(data.get("layaway_gun", ""))
	state.root_ready_left = float(data.get("root_ready_left", 0.0))
	state.chain_gang_left = float(data.get("chain_gang_left", 0.0))
	state.coin_shot_left = float(data.get("coin_shot_left", 0.0))
	state.assist_halves = int(data.get("assist_halves", 0))
	state.trap_id = str(data.get("trap_id", ""))
	state.trap_charges = maxi(int(data.get("trap_charges", 0)), 0)
	state.trap_rank = clampi(int(data.get("trap_rank", 0)), 0, 2)
	state.trap_place_cd = maxf(float(data.get("trap_place_cd", 0.0)), 0.0)
	state.trap_offers = []
	for entry in data.get("trap_offers", []):
		state.trap_offers.append(str(entry))
	state.priority_gourd_id = int(data.get("priority_gourd_id", -1))
	state.gourd_aim_left = maxf(float(data.get("gourd_aim_left", 0.0)), 0.0)
	state.stat_weapon_kills = {}
	var kill_ids: Array = data.get("stat_weapon_ids", [])
	var kill_counts: Array = data.get("stat_weapon_counts", [])
	for i in kill_ids.size():
		state.stat_weapon_kills[str(kill_ids[i])] = int(kill_counts[i])
	state.stat_weapon_damage = {}
	var damage_ids: Array = data.get("stat_weapon_damage_ids", [])
	var damage_amounts: Array = data.get("stat_weapon_damage_amounts", [])
	for i in damage_ids.size():
		state.stat_weapon_damage[str(damage_ids[i])] = float(damage_amounts[i])
	return state


## Puts [param gun_id] in the single active slot. Used by tests and shop equips.
func take_gun(gun_id: String) -> void:
	weapon_id = gun_id
	loadout.clear()
	if gun_id != "":
		loadout.append(gun_id)
	active_slot = 0
	swap_left = 0.0


func _string_list(values: Array) -> Array:
	var out: Array = []
	for value in values:
		out.append(str(value))
	return out


func weapon_kill_ids() -> Array:
	var ids: Array = []
	for weapon_id in stat_weapon_kills.keys():
		ids.append(str(weapon_id))
	ids.sort()
	return ids


func weapon_damage_ids() -> Array:
	var ids: Array = []
	for weapon_id in stat_weapon_damage.keys():
		ids.append(str(weapon_id))
	ids.sort()
	return ids


func weapon_damage_amounts() -> Array:
	var amounts: Array = []
	for weapon_id in weapon_damage_ids():
		amounts.append(float(stat_weapon_damage.get(weapon_id, 0.0)))
	return amounts


func weapon_kill_counts() -> Array:
	var counts: Array = []
	for weapon_id in weapon_kill_ids():
		counts.append(int(stat_weapon_kills.get(weapon_id, 0)))
	return counts


## Gun with the most kills. Ties keep the alphabetically earlier id.
func favourite_weapon_id() -> String:
	var best_id := ""
	var best_n := 0
	for weapon_id in weapon_kill_ids():
		var count := int(stat_weapon_kills.get(weapon_id, 0))
		if count > best_n:
			best_n = count
			best_id = str(weapon_id)
	return best_id
