extends RefCounted
class_name ShopAI

## What an unattended defender buys. One purchase per call, then Ready.
## Two guns are carried. The pistol starts in slot 1. A new gun is bought only
## when it is one of this visit's offers. The first shop takes the rifle. The
## SMG fills the other slot, unless this seed is holding a specialty there.
## From the shop after wave 10 a seed can replace the SMG with the censer, the
## pumpkin launcher, or the organ. The rifle stays. In a fight a crypt gun comes
## out for the bunch or the spirit it was bought for, the censer covers the
## porch, the pumpkin comes out for a clump, and the organ comes out for a
## crowd. The rifle and the coil handle a thin hill. Coins stay on that defender.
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
	var shotgun_slot := _carried_slot(player, "shotgun")
	var revolver_slot := _carried_slot(player, "revolver")
	var blunder_slot := _carried_slot(player, "blunderbuss")
	var crossbow_slot := _carried_slot(player, "crossbow")
	var want := ""
	var carried_any := rifle_slot >= 0 or tesla_slot >= 0 or smg_slot >= 0 or censer_slot >= 0 or pumpkin_slot >= 0 or organ_slot >= 0 or shotgun_slot >= 0 or revolver_slot >= 0 or blunder_slot >= 0 or crossbow_slot >= 0
	if not prefer_smg and carried_any:
		var alive := 0
		var heavies := 0
		var banshees := 0
		var spirits := 0
		var in_shot := 0
		var in_blast := 0
		var heavy_y := INF
		var muzzle := sim.muzzle_position(player)
		var blast := 0.0
		var blunder: WeaponData = sim.weapons.get("blunderbuss")
		if blunder != null and blunder_slot >= 0:
			blast = BatchGuns.blast_reach(sim, player, blunder)
		for enemy in sim.enemies:
			if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
				continue
			alive += 1
			if enemy.type_id == "coffin_bearer":
				# One coffin is the threat a pair of heavies used to be.
				heavies += 2
			elif BatchGuns.is_heavy(sim, enemy):
				heavies += 1
			if enemy.type_id == "banshee":
				banshees += 1
			if BatchGuns.is_spirit(sim, enemy):
				spirits += 1
			var center := sim._body_center(enemy)
			var dist := muzzle.distance_to(center)
			# Full pellet damage reaches the porch, the wall, and the rank on the steps.
			if shotgun_slot >= 0 and dist <= BatchGuns.PELLET_FADE_START:
				in_shot += 1
			if blast > 0.0 and dist <= blast:
				in_blast += 1
			if BatchGuns.is_heavy(sim, enemy) and enemy.y < heavy_y:
				heavy_y = enemy.y
		# Pierce still reaches the heavy when one body is standing in front of it.
		# More trash than that is a rifle problem; the stake's reload is too long
		# to hold a swarm.
		var screening := 0
		if heavy_y < INF:
			for enemy in sim.enemies:
				if enemy.hp <= 0.0 or sim.is_untargetable(enemy) or BatchGuns.is_heavy(sim, enemy):
					continue
				if enemy.y + 16.0 < heavy_y:
					screening += 1
		var stake_line := heavies >= 1 and screening <= 1
		var porch := HordeGuns.porch_count(sim, player) if censer_slot >= 0 else 0
		var clump := _pumpkin_clump(sim, player) if pumpkin_slot >= 0 else 0
		# Cones come out when a bunch is inside the reach they really have.
		# The revolver stays out until the hill is nearly full. Spirits always
		# want the silver rounds. The censer covers the porch, the pumpkin a
		# clump, and the organ a crowd.
		if shotgun_slot >= 0 and in_shot >= 2:
			want = "shotgun"
		elif blunder_slot >= 0 and in_blast >= 2:
			want = "blunderbuss"
		elif crossbow_slot >= 0 and stake_line:
			want = "crossbow"
		elif revolver_slot >= 0 and (spirits >= 1 or alive <= 12):
			want = "revolver"
		elif censer_slot >= 0 and porch >= 2:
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
			if _is_special(player.weapon_id):
				want = "smg"
			else:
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
	# A featured specialty is bought before the second core gun, and that core
	# stays off the counter afterwards so the specialty keeps its slot.
	if _buy_special(sim, player):
		return true
	var parked := _owns_special(player) and not (player.owned_weapons.has("smg") and player.owned_weapons.has("rifle"))
	if not parked:
		# The first shop takes the rifle when it is on the counter. The SMG's
		# far spray does not hold the hill by itself through wave 10.
		if sim.wave_index < 9 and not player.owned_weapons.has("rifle") and _offered(player, "rifle") and _pay_weapon(sim, player, "rifle", 0):
			return sim.command_buy_weapon(player.id, "rifle", _drop_slot(player))
		var smg_ready := _offered(player, "smg") and not player.owned_weapons.has("smg") and _pay_weapon(sim, player, "smg", reserve)
		if smg_ready:
			return sim.command_buy_weapon(player.id, "smg", _drop_slot(player))
		if not player.owned_weapons.has("smg") and not player.owned_weapons.has("rifle"):
			if _offered(player, "rifle") and _pay_weapon(sim, player, "rifle", 0) and not smg_ready:
				return sim.command_buy_weapon(player.id, "rifle", _drop_slot(player))
			# The reserve above would skip a lone SMG when the wallet is a few coins short.
			if _offered(player, "smg") and _pay_weapon(sim, player, "smg", 0) and not smg_ready:
				return sim.command_buy_weapon(player.id, "smg", _drop_slot(player))
		if not _owns_special(player) and _offered(player, "rifle") and not player.owned_weapons.has("rifle") and player.owned_weapons.has("smg") and _pay_weapon(sim, player, "rifle", reserve):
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
	if _buy_special_rank(sim, player):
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
	var cores := 0
	if player.owned_weapons.has("smg"):
		cores += 1
	if player.owned_weapons.has("rifle"):
		cores += 1
	# The coil still waits for a real gun. A specialty can stand in for the second core.
	if cores == 0 or (cores < 2 and not _owns_special(player)):
		return false
	var data: WeaponData = sim.weapons.get("tesla")
	if data == null or not sim.weapon_unlocked(data):
		return false
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if not player.owned_weapons.has("tesla"):
		# The coil replaces whichever gun is in the other hand. A crypt specialty stays.
		if _owns_special(player):
			return false
		if not _offered(player, "tesla"):
			return false
		if ratio < 0.30:
			return false
		if player.coins < data.shop_price + 28:
			return false
		var slot := _special_slot(player)
		if slot < 0:
			slot = _drop_slot(player)
		return sim.command_buy_weapon(player.id, "tesla", slot)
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


static func _is_special(weapon_id: String) -> bool:
	return weapon_id == "shotgun" or weapon_id == "revolver" or weapon_id == "blunderbuss" or weapon_id == "crossbow"


static func _owns_special(player: PlayerState) -> bool:
	for id in ["shotgun", "revolver", "blunderbuss", "crossbow"]:
		if player.owned_weapons.has(id):
			return true
	return false


## A specialty replaces the pistol only. Rifle and SMG stay in hand.
static func _can_take_gun(player: PlayerState) -> bool:
	if player.loadout.size() < 2:
		return true
	if str(player.loadout[0]) == "" or str(player.loadout[1]) == "":
		return true
	return str(player.loadout[0]) == "starter_pistol" or str(player.loadout[1]) == "starter_pistol"


## One core gun stays. The other slot takes a specialty when the missing core gun is not on offer.
static func _buy_special(sim: GameSimulation, player: PlayerState) -> bool:
	if not _can_take_gun(player) or _owns_special(player):
		return false
	var order: Array[String] = ["shotgun", "revolver", "blunderbuss", "crossbow"]
	var prefer: String = order[int(sim.offer_rng.seed) % order.size()]
	var featured := sim._featured_special()
	var holds_core := player.owned_weapons.has("rifle") or player.owned_weapons.has("smg")
	# Seeds 1, 3, 5 and 7 take their specialty at the wave-10 shop even when the
	# other core gun is offered. The coil can replace it from the wave-15 shop.
	var force := featured != "" and holds_core and sim.wave_index >= 9
	if force:
		prefer = featured
	var missing_core := (not player.owned_weapons.has("smg") and _offered(player, "smg")) or (not player.owned_weapons.has("rifle") and _offered(player, "rifle"))
	if missing_core and not force:
		return false
	var choice := ""
	if _offered(player, prefer) and not player.owned_weapons.has(prefer):
		choice = prefer
	else:
		for id in order:
			if _offered(player, id) and not player.owned_weapons.has(id):
				choice = id
				break
	if choice == "":
		return false
	var data: WeaponData = sim.weapons.get(choice)
	if data == null or not sim.weapon_unlocked(data):
		return false
	var keep := 12
	if not sim.defense_owned("boards"):
		keep = 36 if force else 20
	elif force:
		keep = 8
	if player.coins < data.shop_price + keep:
		return false
	return sim.command_buy_weapon(player.id, choice, _drop_slot(player))


## Rank 1 locks a path. Later ranks stay a manual buy.
static func _buy_special_rank(sim: GameSimulation, player: PlayerState) -> bool:
	var ranks := {
		"shotgun": "shotgun_a1_buck",
		"revolver": "revolver_a1_polish",
		"blunderbuss": "blunder_a1_packed",
		"crossbow": "crossbow_a1_sharp",
	}
	for weapon_id in ranks.keys():
		if not player.owned_weapons.has(weapon_id):
			continue
		if WeaponPaths.locked_path(player, weapon_id, sim.weapon_upgrades) != "":
			continue
		var rank_id := str(ranks[weapon_id])
		var rank: WeaponUpgradeData = sim.weapon_upgrades.get(rank_id)
		if rank == null:
			continue
		var cost := Economy.upgrade_price(rank, 0)
		if cost <= 0 or player.coins < cost + 14:
			continue
		return sim.command_buy_upgrade(player.id, rank_id)
	return false


static func _special_slot(player: PlayerState) -> int:
	for i in mini(player.loadout.size(), 2):
		if _is_special(str(player.loadout[i])):
			return i
	return -1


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
