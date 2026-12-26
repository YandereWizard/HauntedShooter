extends RefCounted
class_name ShopAI

## What an unattended defender buys. One purchase per call, then Ready.
## One gun is carried. The pistol starts in hand. A new gun is bought only
## when it is one of this visit's offers, and it replaces the gun in hand.
## The first shop takes the rifle. The SMG is bought only while the rifle is
## still missing. From the shop after wave 10 an odd seed can replace the
## rifle with its featured specialty. From the shop after wave 15 an even
## seed can replace the rifle with the coil or a horde gun. Mid-wave swapping
## is off. Coins stay on that defender.
## A window survivor is one extra base pistol for the whole team. Guns and
## boards come first, then at most one new window per shop.

static func settle(sim: GameSimulation, player_id: int) -> bool:
	var player := sim.player_by_id(player_id)
	if player == null:
		return false
	_prefer_gun(sim, player, true)
	_focus_held(sim, player)
	var guard := 0
	while guard < 14:
		guard += 1
		if not _buy_one(sim, player):
			break
		player = sim.player_by_id(player_id)
		_prefer_gun(sim, player, true)
	_prefer_gun(sim, player, true)
	_focus_held(sim, player)
	return sim.command_shop_ready(player_id, true)


## Mid-wave swapping is disabled. The shop leaves the chosen gun in hand.
static func pick_gun(_sim: GameSimulation, _player: PlayerState) -> void:
	return


static func _focus_held(sim: GameSimulation, player: PlayerState) -> void:
	if player.weapon_id != "":
		sim.command_focus(player.id, player.weapon_id)
	elif player.owned_weapons.has("rifle"):
		sim.command_focus(player.id, "rifle")


## The gun this seed means to carry after the shop closes.
static func _held_plan(sim: GameSimulation, player: PlayerState) -> String:
	var featured := sim._featured_special()
	if featured != "" and player.owned_weapons.has(featured):
		return featured
	for id in ["censer", "pumpkin", "organ", "tesla"]:
		if player.owned_weapons.has(id):
			return id
	if player.owned_weapons.has("rifle"):
		return "rifle"
	if player.owned_weapons.has("smg"):
		return "smg"
	return player.weapon_id


static func _prefer_gun(sim: GameSimulation, player: PlayerState, prefer_smg: bool) -> void:
	if sim.phase == GameSimulation.Phase.SHOP:
		var plan := _held_plan(sim, player)
		if plan != "" and plan != player.weapon_id and player.owned_weapons.has(plan):
			sim.command_equip(player.id, plan)
		return
	if not prefer_smg:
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
			if enemy.type_id == "coffin_bearer" or enemy.type_id == "troll" or enemy.type_id == "grave_brute":
				# One of these is the threat a pair of heavies used to be.
				heavies += 2
			elif enemy.type_id == "grave_colossus":
				heavies += 3
			elif BatchGuns.is_heavy(sim, enemy):
				heavies += 1
			if enemy.type_id == "banshee":
				banshees += 1
			if BatchGuns.is_spirit(sim, enemy):
				spirits += 1
			var center := sim._body_center(enemy)
			var dist := muzzle.distance_to(center)
			# Full pellet damage reaches the porch, the wall, and the rank on the steps.
			if shotgun_slot >= 0 and dist <= BatchGuns.PELLET_FULL:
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
		elif smg_slot >= 0 and heavies == 0 and alive <= 2 and rifle_slot < 0:
			want = "smg"
		elif smg_slot >= 0:
			if _is_special(player.weapon_id):
				want = "smg"
			elif rifle_slot >= 0:
				want = "rifle"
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
	# The first real gun has to land before boards spend the wave-5 strongbox.
	if player.owned_weapons.size() <= 1:
		if _offered(player, "rifle") and _pay_weapon(sim, player, "rifle", 0):
			return sim.command_buy_weapon(player.id, "rifle", _drop_slot(player))
		if _offered(player, "smg") and _pay_weapon(sim, player, "smg", 0):
			return sim.command_buy_weapon(player.id, "smg", _drop_slot(player))
		for offer_id in player.gun_offers:
			if _pay_weapon(sim, player, str(offer_id), 0):
				return sim.command_buy_weapon(player.id, str(offer_id), _drop_slot(player))
	if ratio < 0.62 and not sim.defense_owned("boards") and _pay(sim, player, "boards"):
		return sim.command_buy_defense(player.id, "boards")
	if ratio < 0.48 and sim.defense_owned("boards") and not sim.defense_owned("gate") and _pay(sim, player, "gate"):
		return sim.command_buy_defense(player.id, "gate")
	if _repair(sim, player, ratio < 0.55):
		return true
	if _buy_masterwork(sim, player):
		return true
	if not sim.defense_owned("boards") and _pay_keep(sim, player, "boards", 6):
		return sim.command_buy_defense(player.id, "boards")
	if sim.defense_owned("boards") and not sim.defense_owned("gate") and _pay_keep(sim, player, "gate", 4):
		return sim.command_buy_defense(player.id, "gate")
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
		var smg_ready := _offered(player, "smg") and not player.owned_weapons.has("smg") and not player.owned_weapons.has("rifle") and _pay_weapon(sim, player, "smg", reserve)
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
	if _buy_masonry(sim, player):
		return true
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
	# A window is a shared pistol. Buy one when the house is already scratched,
	# and leave the coins alone only while the house is still comfortable.
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio > 0.55:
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
		if line.begins_with("buy survivor") or line.begins_with("house survivors"):
			count += 1
	return count


static func _buy_ability(sim: GameSimulation, player: PlayerState) -> bool:
	if player.ability_id == "":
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


static func _buy_masonry(sim: GameSimulation, player: PlayerState) -> bool:
	# The last shop is the one that can patch the house without changing
	# the wave-15 and wave-20 gun choices. A house under 15% still keeps the SMG.
	if sim.wave_index < 24:
		return false
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio >= 0.42:
		return false
	var cost := HouseWorks.masonry_price(sim)
	if player.coins < cost + 4:
		return false
	return HouseWorks.buy_masonry(sim, player)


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


static func _buy_masterwork(sim: GameSimulation, player: PlayerState) -> bool:
	if sim.reached_wave() < RunRules.MASTERWORK_SHOP_WAVE or player.forged_this_shop:
		return false
	for weapon_id in player.owned_weapons:
		var id := str(weapon_id)
		if id == "":
			continue
		var mw := WeaponPaths.masterwork_of(player, id, sim.weapon_upgrades)
		if mw == null or int(player.gun_ranks.get(mw.id, 0)) > 0:
			continue
		if not WeaponPaths.path_complete(player, id, sim.weapon_upgrades):
			continue
		var price := RunRules.masterwork_price(id, player.masterworks_forged)
		if player.coins < price:
			continue
		return sim.command_buy_upgrade(player.id, mw.id)
	return false


static func _best_upgrade(_sim: GameSimulation, _player: PlayerState) -> String:
	# Weapon ranks are level-up rewards. The shop does not sell them.
	return ""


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
	# The coil still waits for a real gun.
	if cores == 0 and not _owns_special(player):
		return false
	# Even seeds can trade the rifle for the coil from the wave-15 shop.
	# Odd seeds keep the specialty they already chose.
	if _owns_special(player):
		return false
	if player.owned_weapons.has("rifle") and sim._featured_special() != "":
		return false
	var data: WeaponData = sim.weapons.get("tesla")
	if data == null or not sim.weapon_unlocked(data):
		return false
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if not player.owned_weapons.has("tesla"):
		# The coil replaces whichever gun is in the other hand. A crypt specialty stays.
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
	# The coil itself is still a shop gun. Its path ranks come from level-ups.
	return false


## The shop after a gun unlocks can replace the gun in hand. Even seeds may
## trade the rifle for a horde gun. Odd seeds keep their specialty. Rank 1
## locks a path.
static func _buy_horde(sim: GameSimulation, player: PlayerState) -> bool:
	if _owns_special(player):
		return false
	if player.owned_weapons.has("rifle") and sim._featured_special() != "":
		return false
	if not player.owned_weapons.has("smg") and not player.owned_weapons.has("rifle"):
		return false
	var want := _horde_pick(sim, player)
	if want == "":
		return false
	if player.owned_weapons.has(want):
		return _buy_horde_rank(sim, player, want)
	if player.weapon_id != "smg" and player.weapon_id != "rifle":
		return false
	var data: WeaponData = sim.weapons.get(want)
	if data == null or not sim.weapon_unlocked(data) or not _offered(player, want):
		return false
	var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	if ratio < 0.15:
		return false
	if player.coins < data.shop_price + 8:
		return false
	return sim.command_buy_weapon(player.id, want, _drop_slot(player))


static func _buy_horde_rank(_sim: GameSimulation, _player: PlayerState, _weapon_id: String) -> bool:
	return false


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


## A specialty can replace the pistol, the SMG, or the rifle on an odd seed.
static func _can_take_gun(sim: GameSimulation, player: PlayerState) -> bool:
	if _owns_special(player):
		return false
	if sim._featured_special() != "" and sim.wave_index >= 9 and (player.owned_weapons.has("rifle") or player.weapon_id == "rifle"):
		return true
	if player.owned_weapons.has("rifle") or player.weapon_id == "rifle":
		return false
	return player.weapon_id == "" or player.weapon_id == "starter_pistol" or player.weapon_id == "smg"


## One core gun stays. The other slot takes a specialty when the missing core gun is not on offer.
static func _buy_special(sim: GameSimulation, player: PlayerState) -> bool:
	if not _can_take_gun(sim, player) or _owns_special(player):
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


## Path ranks are chosen on the level-up screen, not bought here.
static func _buy_special_rank(_sim: GameSimulation, _player: PlayerState) -> bool:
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


## Buying always replaces the single gun in hand.
static func _drop_slot(_player: PlayerState) -> int:
	return 0
