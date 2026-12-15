extends RefCounted
class_name ShopAI

## What an unattended defender buys. One purchase per call, then Ready.
## In a fight it also swaps to the rifle when the hill is crowded and back
## to the SMG when it is not. Coins stay on that defender.

static func settle(sim: GameSimulation, player_id: int) -> bool:
	var player := sim.player_by_id(player_id)
	if player == null:
		return false
	_prefer_gun(sim, player, true)
	var guard := 0
	while guard < 14:
		guard += 1
		if not _buy_one(sim, player):
			break
		player = sim.player_by_id(player_id)
		_prefer_gun(sim, player, true)
	return sim.command_shop_ready(player_id, true)


## Call during combat. Crowds and heavies bring the rifle out; otherwise the SMG.
static func pick_gun(sim: GameSimulation, player: PlayerState) -> void:
	if player == null or not player.active:
		return
	if sim.phase != GameSimulation.Phase.COMBAT and sim.phase != GameSimulation.Phase.PREP:
		return
	_prefer_gun(sim, player, false)


static func _prefer_gun(sim: GameSimulation, player: PlayerState, prefer_smg: bool) -> void:
	var want := ""
	if not prefer_smg and player.owned_weapons.has("rifle"):
		var alive := 0
		var heavies := 0
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			alive += 1
			if enemy.type_id == "heavy_zombie":
				heavies += 1
		if heavies >= 2 or alive >= 4:
			want = "rifle"
	if want == "" and player.owned_weapons.has("smg"):
		want = "smg"
	elif want == "" and player.owned_weapons.has("rifle"):
		want = "rifle"
	if want != "" and want != player.weapon_id:
		sim.command_equip(player.id, want)


static func _buy_one(sim: GameSimulation, player: PlayerState) -> bool:
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio < 0.62 and not sim.defense_owned("boards") and _pay(sim, player, "boards"):
		return sim.command_buy_defense(player.id, "boards")
	if ratio < 0.48 and sim.defense_owned("boards") and not sim.defense_owned("gate") and _pay(sim, player, "gate"):
		return sim.command_buy_defense(player.id, "gate")
	if _repair(sim, player, ratio < 0.55):
		return true
	var reserve := 8 if ratio >= 0.45 else 0
	if not player.owned_weapons.has("smg") and _pay_weapon(sim, player, "smg", reserve):
		return sim.command_buy_weapon(player.id, "smg")
	if not player.owned_weapons.has("rifle") and player.owned_weapons.has("smg") and _pay_weapon(sim, player, "rifle", reserve):
		return sim.command_buy_weapon(player.id, "rifle")
	if not player.owned_weapons.has("rifle") and not player.owned_weapons.has("smg") and _pay_weapon(sim, player, "rifle", 0):
		if not _pay_weapon(sim, player, "smg", reserve):
			return sim.command_buy_weapon(player.id, "rifle")
	if not sim.defense_owned("boards") and _pay_keep(sim, player, "boards", 6):
		return sim.command_buy_defense(player.id, "boards")
	if sim.defense_owned("boards") and not sim.defense_owned("gate") and _pay_keep(sim, player, "gate", 4):
		return sim.command_buy_defense(player.id, "gate")
	if _repair(sim, player, true):
		return true
	if sim.wave_index >= 9 and _buy_ability(sim, player):
		return true
	var upgrade := _best_upgrade(sim, player)
	if upgrade != "":
		return sim.command_buy_upgrade(player.id, upgrade)
	return false


static func _buy_ability(sim: GameSimulation, player: PlayerState) -> bool:
	if player.ability_id == "":
		return false
	if sim.house_hp / maxf(sim.house_max(), 1.0) < 0.5:
		return false
	var data := AbilityRules.upgrade_for(sim, player.ability_id)
	if data == null:
		return false
	var have := int(player.ability_ranks.get(data.id, 0))
	if have >= data.max_stacks:
		return false
	# One tier per shop, and not the last tier, so the track stays a slow spend.
	if sim.wave_index < 14 and have >= 1:
		return false
	if have >= 2:
		return false
	var cost := AbilityRules.price(data, have)
	if cost <= 0 or player.coins < cost + 18:
		return false
	return sim.command_buy_ability(player.id, data.id)


static func _repair(sim: GameSimulation, player: PlayerState, allow: bool) -> bool:
	if not allow:
		return false
	for id in ["gate", "boards"]:
		if not sim.defense_owned(id):
			continue
		var missing := sim.defense_missing(id)
		var max_hp := sim.defense_max(id)
		if missing < max_hp * 0.22:
			continue
		var full := sim.repair_price(id, true)
		if full > 0 and player.coins >= full:
			return sim.command_repair(player.id, id, true)
		var half := sim.repair_price(id, false)
		if half > 0 and player.coins >= half:
			return sim.command_repair(player.id, id, false)
	return false


static func _best_upgrade(sim: GameSimulation, player: PlayerState) -> String:
	var best := ""
	var best_rank := 99
	var best_cost := 0
	for id in sim.weapon_upgrades.keys():
		var data: WeaponUpgradeData = sim.weapon_upgrades[id]
		if data == null or not player.owned_weapons.has(data.weapon_id):
			continue
		var have := int(player.gun_ranks.get(data.id, 0))
		if have >= data.max_stacks:
			continue
		var cost := Economy.upgrade_price(data, have)
		if cost <= 0 or player.coins < cost + 2:
			continue
		var rank := _upgrade_rank(data)
		if data.weapon_id != player.weapon_id:
			rank += 3
		if rank < best_rank or (rank == best_rank and cost < best_cost):
			best = data.id
			best_rank = rank
			best_cost = cost
	return best


static func _upgrade_rank(data: WeaponUpgradeData) -> int:
	match data.effect:
		WeaponUpgradeData.Effect.PIERCE, WeaponUpgradeData.Effect.SPREAD, WeaponUpgradeData.Effect.ACCURACY:
			return 0
		WeaponUpgradeData.Effect.DAMAGE:
			return 1
		WeaponUpgradeData.Effect.MAGAZINE:
			return 2
		WeaponUpgradeData.Effect.FIRE_RATE:
			return 3
		_:
			return 4


static func _pay(sim: GameSimulation, player: PlayerState, id: String) -> bool:
	var data: DefenseData = sim.defense_defs.get(id)
	return data != null and player.coins >= data.price


static func _pay_keep(sim: GameSimulation, player: PlayerState, id: String, keep: int) -> bool:
	var data: DefenseData = sim.defense_defs.get(id)
	return data != null and player.coins >= data.price + keep


static func _pay_weapon(sim: GameSimulation, player: PlayerState, id: String, keep: int) -> bool:
	var data: WeaponData = sim.weapons.get(id)
	return data != null and data.shop_price > 0 and player.coins >= data.shop_price + keep
