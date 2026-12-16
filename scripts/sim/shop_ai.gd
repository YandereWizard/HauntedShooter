extends RefCounted
class_name ShopAI

## What an unattended defender buys. One purchase per call, then Ready.
## Two guns are carried. The pistol starts in slot 1. A new gun is bought only
## when it is one of this visit's offers: the SMG first, then the rifle, and
## the coil once both of those are owned. From the shop after wave 10 a seed
## can replace the SMG with the censer, the pumpkin launcher, or the organ.
## The rifle stays. In a fight the censer covers the porch, the pumpkin comes
## out for a clump its splash can cover, and the organ comes out for a crowd.
## The rifle and the coil handle a thin hill. Coins stay on that defender.
## A window survivor is one extra base pistol for the whole team. Guns and
## boards come first, then at most one new window per shop.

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
	if not prefer_smg and player.swap_left > 0.0:
		return
	# Finish a pumpkin reload in hand. Swapping away would throw the shells out.
	if not prefer_smg and player.weapon_id == "pumpkin" and player.reload_left > 0.0:
		return
	var smg_slot := _carried_slot(player, "smg")
	var rifle_slot := _carried_slot(player, "rifle")
	var tesla_slot := _carried_slot(player, "tesla")
	var censer_slot := _carried_slot(player, "censer")
	var pumpkin_slot := _carried_slot(player, "pumpkin")
	var organ_slot := _carried_slot(player, "organ")
	var want := ""
	if not prefer_smg and (rifle_slot >= 0 or tesla_slot >= 0 or smg_slot >= 0 or censer_slot >= 0 or pumpkin_slot >= 0 or organ_slot >= 0):
		var alive := 0
		var heavies := 0
		var banshees := 0
		for enemy in sim.enemies:
			if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
				continue
			alive += 1
			if enemy.type_id == "heavy_zombie":
				heavies += 1
			elif enemy.type_id == "coffin_bearer":
				# One coffin is the threat a pair of heavies used to be.
				heavies += 2
			elif enemy.type_id == "banshee":
				banshees += 1
		var porch := HordeGuns.porch_count(sim, player) if censer_slot >= 0 else 0
		var clump := _pumpkin_clump(sim, player) if pumpkin_slot >= 0 else 0
		# The censer covers the porch. The pumpkin is for a clump the splash
		# can cover. The organ shoves a crowd and a banshee. A thin hill
		# stays on the rifle or the coil.
		if censer_slot >= 0 and porch >= 2:
			want = "censer"
		elif pumpkin_slot >= 0 and (clump >= 2 or alive >= 5):
			want = "pumpkin"
		elif organ_slot >= 0 and (alive >= 4 or banshees >= 1):
			want = "organ"
		elif tesla_slot >= 0 and (heavies >= 2 or alive >= 5 or banshees >= 2):
			want = "tesla"
		elif rifle_slot >= 0 and (heavies >= 2 or alive >= 4 or banshees >= 2):
			want = "rifle"
		elif smg_slot >= 0 and heavies == 0 and alive <= 2:
			want = "smg"
		elif smg_slot >= 0:
			return
		elif rifle_slot >= 0:
			want = "rifle"
	if want == "" and smg_slot >= 0:
		want = "smg"
	elif want == "" and prefer_smg and (player.weapon_id == "censer" or player.weapon_id == "pumpkin" or player.weapon_id == "organ"):
		# The gun that just replaced the SMG stays in hand, so a coil bought
		# later in this visit takes the other slot.
		return
	elif want == "" and rifle_slot >= 0:
		want = "rifle"
	if want == "" or want == player.weapon_id:
		return
	var slot := _carried_slot(player, want)
	if slot >= 0:
		sim.command_weapon_slot(player.id, slot + 1)


static func _buy_one(sim: GameSimulation, player: PlayerState) -> bool:
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio < 0.62 and not sim.defense_owned("boards") and _pay(sim, player, "boards"):
		return sim.command_buy_defense(player.id, "boards")
	if ratio < 0.48 and sim.defense_owned("boards") and not sim.defense_owned("gate") and _pay(sim, player, "gate"):
		return sim.command_buy_defense(player.id, "gate")
	if _repair(sim, player, ratio < 0.55):
		return true
	var reserve := 8 if ratio >= 0.45 else 0
	var smg_ready := _offered(player, "smg") and not player.owned_weapons.has("smg") and _pay_weapon(sim, player, "smg", reserve)
	if smg_ready:
		return sim.command_buy_weapon(player.id, "smg", _drop_slot(player))
	if _offered(player, "rifle") and not player.owned_weapons.has("rifle") and player.owned_weapons.has("smg") and _pay_weapon(sim, player, "rifle", reserve):
		return sim.command_buy_weapon(player.id, "rifle", _drop_slot(player))
	if _offered(player, "rifle") and not player.owned_weapons.has("rifle") and not player.owned_weapons.has("smg") and _pay_weapon(sim, player, "rifle", 0):
		if not smg_ready:
			return sim.command_buy_weapon(player.id, "rifle", _drop_slot(player))
	if not sim.defense_owned("boards") and _pay_keep(sim, player, "boards", 6):
		return sim.command_buy_defense(player.id, "boards")
	if sim.defense_owned("boards") and not sim.defense_owned("gate") and _pay_keep(sim, player, "gate", 4):
		return sim.command_buy_defense(player.id, "gate")
	if _repair(sim, player, true):
		return true
	if _buy_survivor(sim, player):
		return true
	if sim.wave_index >= 9 and _buy_ability(sim, player):
		return true
	if _horde_pick(sim, player) != "" and _buy_horde(sim, player):
		return true
	if _buy_tesla(sim, player):
		return true
	var upgrade := _best_upgrade(sim, player)
	if upgrade != "":
		return sim.command_buy_upgrade(player.id, upgrade)
	return false


static func _buy_survivor(sim: GameSimulation, player: PlayerState) -> bool:
	if sim.survivor_count() >= SurvivorLayout.slot_count():
		return false
	if _survivors_this_shop(sim) >= 1:
		return false
	if not player.owned_weapons.has("smg") and not player.owned_weapons.has("rifle"):
		return false
	if not sim.defense_owned("boards"):
		return false
	# Repairs already ran. Buy a window when the hill is getting through,
	# and leave the coins in the gun track when the house is comfortable.
	# A house already under 12% will not be saved by one more pistol.
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio > 0.20 or ratio < 0.12:
		return false
	# The third window waits for the last shop, so it does not eat the rifle track.
	if sim.survivor_count() >= 2 and sim.wave_index < 14:
		return false
	var keep := 16
	if sim.wave_index < 9:
		keep = 28
	elif sim.wave_index >= 14:
		keep = 4
	var cost := sim.survivor_price()
	if cost <= 0 or player.coins < cost + keep:
		return false
	return sim.command_buy_survivor(player.id)


static func _survivors_this_shop(sim: GameSimulation) -> int:
	var count := 0
	for i in range(sim.purchase_log.size() - 1, -1, -1):
		var line := str(sim.purchase_log[i])
		if line.begins_with("shop after"):
			break
		if line.begins_with("buy survivor"):
			count += 1
	return count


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
	# One tier per shop. The third rank waits for the shop after wave 20,
	# so the wave-10 and wave-15 visits still stop at two.
	if sim.wave_index < 14 and have >= 1:
		return false
	if have >= 2 and sim.wave_index < 19:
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
		if data.path_id != "":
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


## Wave 15 is the first shop after the coil unlocks. Guns and the gate come first.
## Rank 1 locks a path. Later ranks stay a manual buy so the seed sweep does not
## spend the whole wallet on one tree.
static func _buy_tesla(sim: GameSimulation, player: PlayerState) -> bool:
	if sim.wave_index < 14:
		return false
	if not player.owned_weapons.has("smg") or not player.owned_weapons.has("rifle"):
		return false
	var data: WeaponData = sim.weapons.get("tesla")
	if data == null or not sim.weapon_unlocked(data):
		return false
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if not player.owned_weapons.has("tesla"):
		if not _offered(player, "tesla"):
			return false
		if ratio < 0.30:
			return false
		if player.coins < data.shop_price + 28:
			return false
		return sim.command_buy_weapon(player.id, "tesla", _drop_slot(player))
	if WeaponPaths.locked_path(player, "tesla", sim.weapon_upgrades) != "":
		return false
	var rank_id := "tesla_a1_welder" if int(sim.rng.seed) % 2 == 0 else "tesla_b1_hair"
	var rank: WeaponUpgradeData = sim.weapon_upgrades.get(rank_id)
	if rank == null:
		return false
	var cost := Economy.upgrade_price(rank, 0)
	if cost <= 0 or player.coins < cost + 8:
		return false
	return sim.command_buy_upgrade(player.id, rank_id)


## The shop after a gun unlocks can replace the SMG with it. The rifle stays
## when it is still in hand. Rank 1 locks a path.
static func _buy_horde(sim: GameSimulation, player: PlayerState) -> bool:
	if not player.owned_weapons.has("smg") or not player.owned_weapons.has("rifle"):
		return false
	var want := _horde_pick(sim, player)
	if want == "":
		return false
	if player.owned_weapons.has(want):
		return _buy_horde_rank(sim, player, want)
	var smg_slot := _carried_slot(player, "smg")
	if smg_slot < 0:
		return false
	var data: WeaponData = sim.weapons.get(want)
	if data == null or not sim.weapon_unlocked(data) or not _offered(player, want):
		return false
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio < 0.15:
		return false
	if player.coins < data.shop_price + 8:
		return false
	return sim.command_buy_weapon(player.id, want, smg_slot)


static func _buy_horde_rank(sim: GameSimulation, player: PlayerState, weapon_id: String) -> bool:
	if WeaponPaths.locked_path(player, weapon_id, sim.weapon_upgrades) != "":
		return false
	if sim.house_hp / maxf(sim.house_max(), 1.0) < 0.20:
		return false
	var offense := {
		"censer": "censer_a1_coals",
		"pumpkin": "pumpkin_a1_gourds",
		"organ": "organ_a1_pipes",
	}
	var haunt := {
		"censer": "censer_b1_haze",
		"pumpkin": "pumpkin_b1_grin",
		"organ": "organ_b1_offkey",
	}
	var rank_id := str(offense.get(weapon_id, "")) if int(sim.rng.seed) % 2 == 0 else str(haunt.get(weapon_id, ""))
	var rank: WeaponUpgradeData = sim.weapon_upgrades.get(rank_id)
	if rank == null:
		return false
	var cost := Economy.upgrade_price(rank, 0)
	if cost <= 0 or player.coins < cost + 20:
		return false
	return sim.command_buy_upgrade(player.id, rank_id)


static func _horde_pick(sim: GameSimulation, player: PlayerState) -> String:
	# Wave 10's shop is the first visit after the censer and the pumpkin
	# unlock. The organ joins the offers at the shop after wave 15. The
	# unlock check on the buy drops a gun that is still locked.
	if sim.wave_index < 9:
		return ""
	var bucket := int(sim.rng.seed) % 3
	var prefer: Array[String] = ["pumpkin", "organ", "censer"]
	if bucket == 1:
		prefer = ["censer", "pumpkin", "organ"]
	elif bucket == 2:
		prefer = ["organ", "censer", "pumpkin"]
	for id in prefer:
		if _offered(player, id):
			return id
	return ""


static func _pumpkin_clump(sim: GameSimulation, player: PlayerState) -> int:
	var muzzle := sim.muzzle_position(player)
	var anchor: EnemyState = null
	var best := INF
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var dist := muzzle.distance_to(sim._body_center(enemy))
		if dist < best:
			best = dist
			anchor = enemy
	if anchor == null:
		return 0
	var spot := sim._body_center(anchor)
	var reach := HordeGuns.SPLASH_RADIUS + 24.0
	var count := 0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if spot.distance_to(sim._body_center(enemy)) <= reach:
			count += 1
	return count


static func _offered(player: PlayerState, weapon_id: String) -> bool:
	return player.gun_offers.has(weapon_id)


static func _pay_weapon(sim: GameSimulation, player: PlayerState, id: String, keep: int) -> bool:
	var data: WeaponData = sim.weapons.get(id)
	return data != null and data.shop_price > 0 and player.coins >= data.shop_price + keep


static func _carried_slot(player: PlayerState, weapon_id: String) -> int:
	for i in mini(player.loadout.size(), 2):
		if str(player.loadout[i]) == weapon_id:
			return i
	return -1


## Slot to overwrite once both are full. An empty slot is left for the sim.
## The pistol is the one that leaves the hands, so the rifle and the SMG stay.
static func _drop_slot(player: PlayerState) -> int:
	if player.loadout.size() < 2:
		return -1
	for i in 2:
		if str(player.loadout[i]) == "":
			return -1
	for i in 2:
		if str(player.loadout[i]) == "starter_pistol":
			return i
	return 1 - clampi(player.active_slot, 0, 1)
