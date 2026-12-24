extends RefCounted
class_name WeaponPaths

## Path choice for a gun's shop tracks. Flat tracks leave [member WeaponUpgradeData.path_id]
## empty and ignore this file. Buying rank 1 of a path locks that gun to it.
## A respec, priced on the weapon, clears the lock and refunds half the coins spent.
## Ranks that share a [member WeaponUpgradeData.fork_id] are one choice.

const REFUND_DIVISOR := 2


static func has_paths(catalog: Dictionary, weapon_id: String) -> bool:
	for id in catalog.keys():
		var data: WeaponUpgradeData = catalog[id]
		if data != null and data.weapon_id == weapon_id and data.path_id != "":
			return true
	return false


## Path ids in display order (the earliest upgrade id on the path).
static func path_ids(catalog: Dictionary, weapon_id: String) -> Array[String]:
	var first := {}
	for id in catalog.keys():
		var data: WeaponUpgradeData = catalog[id]
		if data == null or data.weapon_id != weapon_id or data.path_id == "":
			continue
		var key := data.path_id
		if not first.has(key) or str(data.id) < str(first[key]):
			first[key] = data.id
	var ids: Array[String] = []
	for key in first.keys():
		ids.append(str(key))
	ids.sort_custom(func(a: String, b: String) -> bool:
		return str(first[a]) < str(first[b])
	)
	return ids


static func path_name(catalog: Dictionary, weapon_id: String, path_id: String) -> String:
	for id in catalog.keys():
		var data: WeaponUpgradeData = catalog[id]
		if data == null or data.weapon_id != weapon_id or data.path_id != path_id:
			continue
		if data.path_name != "":
			return data.path_name
	return path_id


## Ranks ascending. Each entry is an array of the upgrades at that rank (a fork has several).
static func ranks(catalog: Dictionary, weapon_id: String, path_id: String) -> Array:
	var grouped := {}
	for id in catalog.keys():
		var data: WeaponUpgradeData = catalog[id]
		if data == null or data.weapon_id != weapon_id or data.path_id != path_id:
			continue
		var key := data.path_rank
		if not grouped.has(key):
			grouped[key] = []
		(grouped[key] as Array).append(data)
	var keys: Array = grouped.keys()
	keys.sort()
	var out: Array = []
	for key in keys:
		var row: Array = grouped[key]
		row.sort_custom(func(a: WeaponUpgradeData, b: WeaponUpgradeData) -> bool:
			return a.id < b.id
		)
		out.append(row)
	return out


static func locked_path(player: PlayerState, weapon_id: String, catalog: Dictionary) -> String:
	if player == null:
		return ""
	var found := ""
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data == null or data.weapon_id != weapon_id or data.path_id == "":
			continue
		if found == "" or data.path_id < found:
			found = data.path_id
	return found


static func coins_spent(player: PlayerState, weapon_id: String, catalog: Dictionary) -> int:
	var total := 0
	if player == null:
		return 0
	for id in player.gun_ranks.keys():
		var have := int(player.gun_ranks[id])
		if have <= 0:
			continue
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data == null or data.weapon_id != weapon_id or data.path_id == "":
			continue
		for i in have:
			total += Economy.upgrade_price(data, i)
	return total


## Empty when the rank can be bought, ignoring coins and the stack cap.
static func block_reason(player: PlayerState, data: WeaponUpgradeData, catalog: Dictionary) -> String:
	if data == null or data.path_id == "":
		return ""
	if player == null:
		return "Locked"
	var locked := locked_path(player, data.weapon_id, catalog)
	if locked != "" and locked != data.path_id:
		return "Path locked"
	if _fork_taken(player, data, catalog):
		return "Fork locked"
	if data.path_rank > 1 and not _rank_owned(player, data.weapon_id, data.path_id, data.path_rank - 1, catalog):
		return "Needs rank %d" % (data.path_rank - 1)
	return ""


static func keystone_bonus(player: PlayerState, weapon_id: String, catalog: Dictionary) -> float:
	if player == null:
		return 0.0
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data != null and data.weapon_id == weapon_id and data.keystone:
			return RunRules.KEYSTONE_DAMAGE
	return 0.0


static func path_complete(player: PlayerState, weapon_id: String, catalog: Dictionary) -> bool:
	var locked := locked_path(player, weapon_id, catalog)
	if locked == "":
		return false
	var need := RunRules.path_rank_count(weapon_id)
	for rank in range(1, need + 1):
		if not _rank_owned(player, weapon_id, locked, rank, catalog):
			return false
	return true


static func masterwork_of(player: PlayerState, weapon_id: String, catalog: Dictionary) -> WeaponUpgradeData:
	var locked := locked_path(player, weapon_id, catalog)
	if locked == "":
		return null
	for id in catalog.keys():
		var data: WeaponUpgradeData = catalog[id]
		if data != null and data.weapon_id == weapon_id and data.path_id == locked and data.is_masterwork:
			return data
	return null


static func respec(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> bool:
	if sim == null or player == null or weapon == null:
		return false
	var locked := locked_path(player, weapon.id, sim.weapon_upgrades)
	if locked == "":
		return false
	if player.coins < RunRules.RESPEC_COST:
		return false
	var refund_ranks := 0
	var masterwork_refund := 0
	var drop: Array[String] = []
	for id in player.gun_ranks.keys():
		var data: WeaponUpgradeData = sim.weapon_upgrades.get(str(id))
		if data == null or data.weapon_id != weapon.id or data.path_id == "":
			continue
		drop.append(str(id))
		if data.is_masterwork:
			masterwork_refund = RunRules.masterwork_price(weapon.id, maxi(player.masterworks_forged - 1, 0)) / 2
			player.masterworks_forged = maxi(player.masterworks_forged - 1, 0)
		else:
			refund_ranks += 1
	sim._spend(player, RunRules.RESPEC_COST)
	if masterwork_refund > 0:
		player.coins += masterwork_refund
		player.coin_cents += masterwork_refund * 100
		player.stat_coins_earned += masterwork_refund
	player.pending_picks += refund_ranks
	for id in drop:
		player.gun_ranks.erase(id)
	sim.pending_level_ups += player.pending_picks
	player.pending_picks = 0
	sim.purchase_log.append("respec %s" % weapon.id)
	sim.events.append({
		"kind": "purchase",
		"player_id": player.id,
		"id": weapon.id,
		"what": "respec",
		"refund": masterwork_refund,
	})
	return true


static func _rank_owned(player: PlayerState, weapon_id: String, path_id: String, rank: int, catalog: Dictionary) -> bool:
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data == null:
			continue
		if data.weapon_id == weapon_id and data.path_id == path_id and data.path_rank == rank:
			return true
	return false


static func _fork_taken(player: PlayerState, data: WeaponUpgradeData, catalog: Dictionary) -> bool:
	if data.fork_id == "":
		return false
	for id in player.gun_ranks.keys():
		if str(id) == data.id or int(player.gun_ranks[id]) <= 0:
			continue
		var other: WeaponUpgradeData = catalog.get(str(id))
		if other != null and other.fork_id == data.fork_id and other.weapon_id == data.weapon_id:
			return true
	return false
