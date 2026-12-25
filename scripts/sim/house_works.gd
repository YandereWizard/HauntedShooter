extends RefCounted
class_name HouseWorks

## Shared team projects. Any player can pledge coins. Unfinished pledges
## refund when the shop closes.

const PROJECTS := {
	"boards": {"title": "Boards", "tiers": [36, 45, 70], "hp": [140.0, 200.0, 280.0]},
	"gate": {"title": "Gate", "tiers": [48, 60, 85], "hp": [160.0, 230.0, 320.0]},
	"foundations": {"title": "Foundations", "tiers": [50, 80, 115], "hp": [40.0, 40.0, 40.0]},
	"survivors": {"title": "Window survivors", "tiers": [55, 70, 85], "hp": [0.0, 0.0, 0.0]},
	"drill": {"title": "Drill Sergeant", "tiers": [90, 130], "hp": [0.0, 0.0]},
	"lantern": {"title": "Bell Lantern", "tiers": [50, 110], "hp": [0.0, 0.0]},
}


static func reset(sim: GameSimulation) -> void:
	sim.house_works = {}
	sim.pledges = {}
	sim.masonry_bought = 0
	sim.masonry_shop = 0
	sim.tithe_healed = 0.0
	sim.scavenger_discount_used = false
	sim.lantern_tier = 0
	sim.drill_tier = 0


static func tier(sim: GameSimulation, id: String) -> int:
	return int(sim.house_works.get(id, 0))


static func next_price(sim: GameSimulation, id: String) -> int:
	if not PROJECTS.has(id):
		return 0
	var have := tier(sim, id)
	var tiers: Array = PROJECTS[id]["tiers"]
	if have >= tiers.size():
		return 0
	var price := RunRules.shared_price(int(tiers[have]), sim.players.size())
	var discount := Callings.house_work_discount(sim)
	if discount > 0.0:
		price = int(round(float(price) * (1.0 - discount)))
	return price


static func pledged(sim: GameSimulation, id: String) -> int:
	var row: Dictionary = sim.pledges.get(id, {})
	var total := 0
	for key in row.keys():
		total += int(row[key])
	return total


static func pledge(sim: GameSimulation, player: PlayerState, id: String, coins: int) -> bool:
	if sim.phase != GameSimulation.Phase.SHOP or player == null:
		return false
	var need := next_price(sim, id)
	if need <= 0:
		return false
	var already := pledged(sim, id)
	var room := need - already
	if room <= 0:
		return false
	var pay := mini(mini(coins, room), player.coins)
	if pay <= 0:
		return false
	sim._spend(player, pay)
	var row: Dictionary = sim.pledges.get(id, {})
	row[str(player.id)] = int(row.get(str(player.id), 0)) + pay
	sim.pledges[id] = row
	if pledged(sim, id) >= need:
		_complete(sim, id, player.id)
	sim.events.append({"kind": "pledge", "player_id": player.id, "id": id, "coins": pay})
	return true


static func refund_open(sim: GameSimulation) -> void:
	for id in sim.pledges.keys():
		var row: Dictionary = sim.pledges[id]
		for key in row.keys():
			var player := sim.player_by_id(int(key))
			var amount := int(row[key])
			if player != null and amount > 0:
				player.coins += amount
				player.coin_cents += amount * 100
				player.stat_coins_spent = maxi(player.stat_coins_spent - amount, 0)
	sim.pledges = {}


static func masonry_price(sim: GameSimulation) -> int:
	return 25 + 10 * sim.masonry_bought


static func buy_masonry(sim: GameSimulation, player: PlayerState) -> bool:
	if sim.phase != GameSimulation.Phase.SHOP or player == null:
		return false
	if sim.masonry_shop >= 2:
		return false
	if sim.house_hp >= sim.house_max() - 0.5:
		return false
	var cost := masonry_price(sim)
	if player.coins < cost:
		return false
	sim._spend(player, cost)
	sim.house_hp = minf(sim.house_hp + 60.0, sim.house_max())
	sim.masonry_bought += 1
	sim.masonry_shop += 1
	sim.purchase_log.append("masonry %d" % cost)
	return true


static func apply_tithe(sim: GameSimulation, cents: int) -> void:
	if sim.reached_wave() < 26 or cents <= 0:
		return
	var per := RunRules.tithe_coins_per_hp(sim.players.size())
	var cap := float(RunRules.tithe_cap(sim.players.size()))
	if sim.tithe_healed >= cap:
		return
	sim.tithe_bank += cents
	var hp := float(sim.tithe_bank / 100) / float(per)
	var room := cap - sim.tithe_healed
	var heal := minf(hp, room)
	if heal <= 0.0:
		return
	var spent_coins := int(ceil(heal * float(per)))
	sim.tithe_bank = maxi(sim.tithe_bank - spent_coins * 100, 0)
	sim.house_hp = minf(sim.house_hp + heal, sim.house_max())
	sim.tithe_healed += heal


static func defense_hp_for(sim: GameSimulation, id: String) -> float:
	var have := tier(sim, id)
	if have <= 0:
		var data: DefenseData = sim.defense_defs.get(id)
		var base_hp := data.max_hp if data != null else 0.0
		if id == "gate":
			base_hp *= BloodMoon.gate_hp_scale(sim.mutators)
		return base_hp
	var row: Dictionary = PROJECTS.get(id, {})
	var tiers: Array = row.get("hp", [])
	var base := float(tiers[mini(have, tiers.size()) - 1]) if not tiers.is_empty() else 0.0
	var scaled := base * RunRules.shared_scale(sim.players.size())
	if id == "gate":
		scaled *= BloodMoon.gate_hp_scale(sim.mutators)
	return scaled


static func _complete(sim: GameSimulation, id: String, buyer_id: int = 1) -> void:
	var have := tier(sim, id)
	sim.house_works[id] = have + 1
	sim.pledges.erase(id)
	if Callings.house_work_discount(sim) > 0.0:
		sim.scavenger_discount_used = true
	match id:
		"boards", "gate":
			var hp := defense_hp_for(sim, id)
			sim.defense_state[id] = {"owned": true, "hp": hp}
			sim.defenses_bought += 1
		"foundations":
			sim.house_hp = minf(sim.house_hp + 40.0 * RunRules.shared_scale(sim.players.size()), sim.house_max())
		"survivors":
			_grant_survivor(sim, buyer_id)
		"drill":
			sim.drill_tier = have + 1
		"lantern":
			sim.lantern_tier = have + 1
			if sim.lantern_tier >= 1:
				sim.config.priority_seconds = 2.5
	sim.purchase_log.append("house %s %d" % [id, have + 1])
	sim.events.append({"kind": "house_work", "id": id, "tier": have + 1})


static func _grant_survivor(sim: GameSimulation, buyer_id: int) -> void:
	for survivor in sim.survivors:
		if survivor.owned:
			continue
		var weapon := sim._survivor_weapon()
		survivor.owned = true
		survivor.buyer_id = buyer_id
		survivor.ammo = weapon.magazine_size if weapon != null else 8
		return
