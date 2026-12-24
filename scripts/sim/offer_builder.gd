extends RefCounted
class_name OfferBuilder

## Host-only. Slot 1 = gun, slot 2 = tactic/calling, slot 3 = fundamental.
## A gun with no path yet shows both rank 1 cards in slots 1 and 2.


static func build(sim: GameSimulation, player: PlayerState, avoid: Array) -> Array[String]:
	var offer: Array[String] = []
	if sim == null or player == null:
		return offer
	var wave := sim.reached_wave()
	var focus := player.focus_gun if player.focus_gun != "" else player.weapon_id
	if focus == "" or not player.owned_weapons.has(focus):
		focus = player.weapon_id
	var gun_ranks := _legal_gun_ranks(sim, player, focus, wave)
	for id in gun_ranks:
		if offer.size() >= 2:
			break
		offer.append(id)
	if offer.size() < 2:
		_fill(sim, player, offer, avoid, wave, ["tactic", "calling"], 2)
	_fill(sim, player, offer, avoid, wave, ["fundamental"], 3)
	_fill(sim, player, offer, avoid, wave, ["tactic", "calling", "fundamental"], 3)
	if offer.is_empty():
		offer.append("fallback_coins")
	return offer


static func reroll(sim: GameSimulation, player: PlayerState, previous: Array) -> Array[String]:
	var kept: Array[String] = []
	for id in previous:
		var gun: WeaponUpgradeData = sim.weapon_upgrades.get(str(id))
		if gun != null and not gun.is_masterwork:
			kept.append(str(id))
	var rebuilt := build(sim, player, previous)
	var offer: Array[String] = []
	for id in kept:
		offer.append(id)
	for id in rebuilt:
		if offer.size() >= 3:
			break
		if offer.has(id):
			continue
		var gun: WeaponUpgradeData = sim.weapon_upgrades.get(id)
		if gun != null:
			continue
		offer.append(id)
	if offer.size() < 3:
		_fill(sim, player, offer, previous, sim.reached_wave(), ["tactic", "calling", "fundamental"], 3)
	if offer.is_empty():
		offer.append("fallback_coins")
	return offer


static func calling_offer(deepen: bool, player: PlayerState) -> Array[String]:
	if deepen:
		var ids: Array[String] = ["deepen_%s" % player.calling]
		for id in Callings.IDS:
			if id != player.calling:
				ids.append("calling_%s" % id)
		return ids
	var first: Array[String] = []
	for id in Callings.IDS:
		first.append("calling_%s" % id)
	return first


static func _legal_gun_ranks(sim: GameSimulation, player: PlayerState, weapon_id: String, wave: int) -> Array[String]:
	var out: Array[String] = []
	if weapon_id == "":
		return out
	var locked := WeaponPaths.locked_path(player, weapon_id, sim.weapon_upgrades)
	var ids: Array = sim.weapon_upgrades.keys()
	ids.sort()
	for id in ids:
		var data: WeaponUpgradeData = sim.weapon_upgrades[id]
		if data == null or data.weapon_id != weapon_id or data.is_masterwork:
			continue
		if locked != "" and data.path_id != locked:
			continue
		if int(player.gun_ranks.get(data.id, 0)) >= data.max_stacks:
			continue
		if WeaponPaths.block_reason(player, data, sim.weapon_upgrades) != "":
			continue
		if wave < data.wave_gate:
			continue
		out.append(data.id)
	# Unlocked gun: both rank 1s. Locked gun: the next rank only.
	if locked == "":
		var rank1: Array[String] = []
		for id in out:
			var data: WeaponUpgradeData = sim.weapon_upgrades[id]
			if data.path_rank == 1:
				rank1.append(id)
		return rank1
	if out.is_empty():
		return out
	return [out[0]]


static func _fill(sim: GameSimulation, player: PlayerState, offer: Array[String], avoid: Array, wave: int, kinds: Array, target: int) -> void:
	var legal: Array[String] = []
	var ids: Array = sim.upgrades.keys()
	ids.sort()
	for id in ids:
		var data: UpgradeData = sim.upgrades[id]
		if data == null:
			continue
		if not kinds.has(data.kind):
			continue
		if offer.has(str(id)):
			continue
		if not _card_legal(sim, player, data, wave):
			continue
		legal.append(str(id))
	var fresh: Array[String] = []
	var held: Array[String] = []
	for id in legal:
		if avoid.has(id):
			held.append(id)
		else:
			fresh.append(id)
	_shuffle(sim, fresh)
	_shuffle(sim, held)
	for id in fresh:
		if offer.size() >= target:
			return
		offer.append(id)
	for id in held:
		if offer.size() >= target:
			return
		offer.append(id)


static func _card_legal(sim: GameSimulation, player: PlayerState, data: UpgradeData, wave: int) -> bool:
	var have := int(player.stacks.get(data.id, 0))
	if have >= data.max_stacks:
		return false
	if data.kind == "fundamental":
		if wave < RunRules.fundamental_unlock_wave(data.id, have):
			return false
		if data.id == "crit_damage" and int(player.stacks.get("crit_chance", 0)) <= 0:
			return false
		return true
	if data.kind == "tactic":
		return true
	if data.kind == "calling":
		if player.calling == "":
			return false
		if data.calling_id == player.calling:
			return true
		if player.second_calling != "" and data.calling_id == player.second_calling:
			return true
		return false
	return false


static func _shuffle(sim: GameSimulation, items: Array[String]) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := sim.rng.randi_range(0, i)
		var tmp := items[i]
		items[i] = items[j]
		items[j] = tmp
