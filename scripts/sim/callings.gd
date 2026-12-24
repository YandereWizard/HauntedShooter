extends RefCounted
class_name Callings

## Four team roles. Passives are personal. Auras apply once per Calling.

const IDS: Array[String] = ["gravekeeper", "exorcist", "warden", "scavenger"]

const TITLES := {
	"gravekeeper": "Gravekeeper",
	"exorcist": "Exorcist",
	"warden": "Warden",
	"scavenger": "Scavenger",
}

const BLURBS := {
	"gravekeeper": "Crowd control. Your slows last longer, and the team hits slowed enemies harder.",
	"exorcist": "Boss damage. Elites take more from you, and your hits strip their armor.",
	"warden": "Support. Structures take less, and you hit anything chewing the house harder.",
	"scavenger": "Economy. Your kills pay more, and the team earns a little extra.",
}

const DEEPEN := {
	"gravekeeper": "Every 12 s, your next hit roots a non-boss for 1 s.",
	"exorcist": "An elite's death gives every defender 2 charge kills.",
	"warden": "Once per wave, a house below 35% gains a ward worth 8% of max HP for 4 s.",
	"scavenger": "One House Work per shop costs the team 25% less.",
}


static func title(id: String) -> String:
	return str(TITLES.get(id, id))


static func has_calling(player: PlayerState, id: String) -> bool:
	if player == null or id == "":
		return false
	return player.calling == id or player.second_calling == id


static func team_has(sim: GameSimulation, id: String) -> bool:
	if sim == null:
		return false
	for player in sim.players:
		if player.calling == id:
			return true
		# Solo second Calling also grants the aura.
		if sim.players.size() <= 1 and player.second_calling == id:
			return true
	return false


static func damage_bonus(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> float:
	if player == null or enemy == null:
		return 0.0
	var bonus := 0.0
	if has_calling(player, "exorcist") and RunRules.is_elite(enemy.type_id):
		bonus += 0.10
	if has_calling(player, "warden") and _pressing_structure(sim, enemy):
		bonus += 0.10
	if team_has(sim, "gravekeeper") and (enemy.slow_left > 0.0 or enemy.stun_left > 0.0):
		bonus += 0.05
	if has_calling(player, "exorcist"):
		var stacks := int(player.stacks.get("study_bones", 0))
		if stacks > 0 and RunRules.is_elite(enemy.type_id):
			var row: Dictionary = StatusRules.row(sim, enemy)
			var streak := int(row.get("elite_hits_%d" % player.id, 0))
			bonus += minf(float(streak) * 0.03 * float(stacks), 0.15 * float(stacks))
		if int(player.stacks.get("final_rites", 0)) > 0 and RunRules.is_elite(enemy.type_id):
			var cap := sim._enemy_health_cap(enemy)
			if cap > 0.0 and enemy.hp / cap <= 0.20:
				bonus += 0.25
	return bonus


static func slow_scale(player: PlayerState) -> float:
	if has_calling(player, "gravekeeper"):
		return 1.25
	return 1.0


static func structure_taken_scale(sim: GameSimulation) -> float:
	if team_has(sim, "warden"):
		return 0.92
	return 1.0


static func coin_bonus(sim: GameSimulation) -> float:
	if team_has(sim, "scavenger"):
		return 0.05
	return 0.0


static func armor_strip(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> void:
	if player == null or enemy == null or not has_calling(player, "exorcist"):
		return
	if not RunRules.is_elite(enemy.type_id):
		return
	var row := StatusRules.row(sim, enemy)
	var stripped := mini(int(row.get("armor_strip", 0)) + 2, 10)
	row["armor_strip"] = stripped
	row["armor_strip_left"] = 3.0
	StatusRules.write(sim, enemy, row)


static func on_elite_kill(sim: GameSimulation, enemy: EnemyState) -> void:
	if enemy == null or not RunRules.is_elite(enemy.type_id):
		return
	for player in sim.players:
		if player.calling_deepened and player.calling == "exorcist":
			AbilityRules.add_charge(sim, player, 2)


static func tick(sim: GameSimulation, delta: float) -> void:
	if sim == null:
		return
	for player in sim.players:
		if player.calling_deepened and player.calling == "gravekeeper":
			player.root_ready_left = maxf(player.root_ready_left - delta, 0.0)
		if player.coin_shot_left > 0.0:
			player.coin_shot_left = maxf(player.coin_shot_left - delta, 0.0)
	_tick_warden_ward(sim, delta)


static func after_wave(sim: GameSimulation) -> void:
	if sim == null:
		return
	for player in sim.players:
		var stacks := int(player.stacks.get("handyman", 0))
		if stacks <= 0:
			continue
		for id in ["boards", "gate"]:
			if not sim.defense_owned(id):
				continue
			var row: Dictionary = sim.defense_state[id]
			var cap := sim.defense_max(id)
			row["hp"] = minf(float(row["hp"]) + cap * 0.06 * float(stacks), cap)
	sim.warden_ward_used = false


static func on_ability(sim: GameSimulation, caster: PlayerState) -> void:
	if caster == null or int(caster.stacks.get("shared_prayers", 0)) <= 0:
		return
	if sim.players.size() <= 1:
		AbilityRules.add_charge(sim, caster, 2)
		return
	for player in sim.players:
		if player.id == caster.id:
			continue
		AbilityRules.add_charge(sim, player, 2)


static func on_coins(sim: GameSimulation, player: PlayerState, cents_before: int) -> void:
	if player == null or int(player.stacks.get("coin_shot", 0)) <= 0:
		return
	var before := cents_before / 1500
	var after := player.coin_cents / 1500
	if after > before:
		player.coin_shot_left = 3.0


static func house_work_discount(sim: GameSimulation) -> float:
	if sim == null:
		return 0.0
	for player in sim.players:
		if player.calling_deepened and player.calling == "scavenger" and not sim.scavenger_discount_used:
			return 0.25
	return 0.0


static func _pressing_structure(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null:
		return false
	if enemy.attacking:
		return true
	if sim._gate_up():
		return enemy.y <= DefenseLayout.gate_feet_y(sim.config) + 8.0
	return enemy.y <= sim.config.house_contact_y(enemy.slot_x) + 8.0


static func _tick_warden_ward(sim: GameSimulation, delta: float) -> void:
	if sim.warden_ward_left > 0.0:
		sim.warden_ward_left = maxf(sim.warden_ward_left - delta, 0.0)
		if sim.warden_ward_left <= 0.0:
			sim.warden_ward = 0.0
	if sim.warden_ward_used:
		return
	var any := false
	for player in sim.players:
		if player.calling_deepened and player.calling == "warden":
			any = true
			break
	if not any:
		return
	if sim.house_hp <= 0.0 or sim.house_hp >= sim.house_max() * 0.35:
		return
	sim.warden_ward = sim.house_max() * 0.08
	sim.warden_ward_left = 4.0
	sim.warden_ward_used = true
	sim.events.append({"kind": "warden_ward", "amount": sim.warden_ward})
