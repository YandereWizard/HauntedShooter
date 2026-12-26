extends RefCounted
class_name StatusRules

## Shared statuses, global caps, assists, and the four combos.
## The host owns this table. Snapshots copy it.

const COMBO_GAP := 4.0
const ASSIST_WINDOW := 3.0


static func reset(sim: GameSimulation) -> void:
	sim.status_state = {"enemies": {}, "recent": {}}


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"enemies": (src["enemies"] as Dictionary).duplicate(true),
		"recent": (src["recent"] as Dictionary).duplicate(true),
	}


static func apply_snapshot(sim: GameSimulation, data: Dictionary) -> void:
	if data.is_empty():
		reset(sim)
		return
	sim.status_state = {
		"enemies": (data.get("enemies", {}) as Dictionary).duplicate(true),
		"recent": (data.get("recent", {}) as Dictionary).duplicate(true),
	}


static func row(sim: GameSimulation, enemy: EnemyState) -> Dictionary:
	var table: Dictionary = _state(sim)["enemies"]
	var key := str(enemy.id)
	if not table.has(key):
		table[key] = {
			"salted": 0.0,
			"lit": 0.0,
			"charged": 0.0,
			"pinned": 0.0,
			"burn": 0.0,
			"marked": 0.0,
			"control_immune": 0.0,
			"colossus_control": 0.0,
			"armor_strip": 0,
			"armor_strip_left": 0.0,
			"consecrated": 0.0,
			"consecrated_taken": 0.0,
			"combo": {},
			"touch": {},
		}
	return table[key]


static func write(sim: GameSimulation, enemy: EnemyState, data: Dictionary) -> void:
	_state(sim)["enemies"][str(enemy.id)] = data


static func tick(sim: GameSimulation, delta: float) -> void:
	var table: Dictionary = _state(sim)["enemies"]
	var drop: Array[String] = []
	for key in table.keys():
		var data: Dictionary = table[key]
		for field in ["salted", "lit", "charged", "pinned", "burn", "marked", "control_immune", "colossus_control", "armor_strip_left", "consecrated"]:
			data[field] = maxf(float(data.get(field, 0.0)) - delta, 0.0)
		if float(data.get("armor_strip_left", 0.0)) <= 0.0:
			data["armor_strip"] = 0
		if float(data.get("consecrated", 0.0)) <= 0.0:
			data["consecrated_taken"] = 0.0
		var combo: Dictionary = data.get("combo", {})
		for combo_id in combo.keys():
			combo[combo_id] = maxf(float(combo[combo_id]) - delta, 0.0)
		data["combo"] = combo
		var enemy := sim.enemy_by_id(int(key))
		if enemy == null or enemy.hp <= 0.0:
			drop.append(str(key))
			continue
		table[key] = data
	for key in drop:
		table.erase(key)
	var recent: Dictionary = _state(sim)["recent"]
	var stale: Array[String] = []
	for key in recent.keys():
		var left := float(recent[key]) - delta
		if left <= 0.0:
			stale.append(str(key))
		else:
			recent[key] = left
	for key in stale:
		recent.erase(key)


static func note_touch(sim: GameSimulation, enemy: EnemyState, player_id: int, kind: String) -> void:
	if enemy == null or player_id == 0:
		return
	var data := row(sim, enemy)
	var touch: Dictionary = data.get("touch", {})
	touch[str(player_id)] = ASSIST_WINDOW
	data["touch"] = touch
	write(sim, enemy, data)
	_state(sim)["recent"]["%d:%d" % [enemy.id, player_id]] = ASSIST_WINDOW
	if kind != "":
		pass


static func assists_for(sim: GameSimulation, enemy: EnemyState, killer_id: int) -> Array[int]:
	var out: Array[int] = []
	if enemy == null:
		return out
	var data := row(sim, enemy)
	var touch: Dictionary = data.get("touch", {})
	for key in touch.keys():
		var pid := int(key)
		if pid == killer_id or float(touch[key]) <= 0.0:
			continue
		out.append(pid)
	return out


static func apply_slow(sim: GameSimulation, enemy: EnemyState, amount: float, time: float, owner: PlayerState, from_cold: bool = false) -> void:
	if enemy == null or enemy.hp <= 0.0:
		return
	var scaled := amount * Callings.slow_scale(owner)
	var cap := RunRules.COLOSSUS_SLOW_CAP if enemy.type_id == "grave_colossus" or enemy.type_id == "choirless_bishop" else RunRules.SLOW_CAP
	enemy.slow_amount = minf(maxf(enemy.slow_amount, scaled), cap)
	enemy.slow_left = maxf(enemy.slow_left, time * Callings.slow_scale(owner))
	note_touch(sim, enemy, owner.id if owner != null else 0, "slow")
	if not from_cold:
		_cold_ground(sim, enemy, owner)


static func apply_hard_control(sim: GameSimulation, enemy: EnemyState, duration: float, owner: PlayerState) -> void:
	if enemy == null or enemy.hp <= 0.0 or duration <= 0.0:
		return
	var data := row(sim, enemy)
	if enemy.type_id == "grave_colossus" or enemy.type_id == "choirless_bishop":
		if float(data.get("colossus_control", 0.0)) > 0.0:
			return
		apply_slow(sim, enemy, RunRules.COLOSSUS_SLOW_CAP, duration, owner)
		data["colossus_control"] = RunRules.COLOSSUS_CONTROL_GAP
		write(sim, enemy, data)
		return
	if float(data.get("control_immune", 0.0)) > 0.0:
		return
	enemy.stun_left = maxf(enemy.stun_left, duration * Callings.slow_scale(owner))
	if enemy.attacking:
		enemy.attacking = false
		enemy.attack_timer = 0.3
	var immune := RunRules.HARD_CONTROL_IMMUNE_ELITE if RunRules.is_elite(enemy.type_id) else RunRules.HARD_CONTROL_IMMUNE_REGULAR
	data["control_immune"] = duration + immune
	write(sim, enemy, data)
	note_touch(sim, enemy, owner.id if owner != null else 0, "stagger")
	_chain_gang(sim, enemy, owner)


static func mark_status(sim: GameSimulation, enemy: EnemyState, field: String, time: float, owner: PlayerState) -> void:
	if enemy == null:
		return
	var data := row(sim, enemy)
	data[field] = maxf(float(data.get(field, 0.0)), time)
	write(sim, enemy, data)
	note_touch(sim, enemy, owner.id if owner != null else 0, field)


static func apply_consecrated(sim: GameSimulation, enemy: EnemyState, taken: float, time: float, owner: PlayerState) -> void:
	if enemy == null or enemy.hp <= 0.0 or taken <= 0.0 or time <= 0.0:
		return
	var data := row(sim, enemy)
	data["consecrated"] = maxf(float(data.get("consecrated", 0.0)), time)
	data["consecrated_taken"] = maxf(float(data.get("consecrated_taken", 0.0)), taken)
	write(sim, enemy, data)
	note_touch(sim, enemy, owner.id if owner != null else 0, "consecrated")


static func consecrated_left(sim: GameSimulation, enemy: EnemyState) -> float:
	if enemy == null or sim.status_state.is_empty():
		return 0.0
	var table: Dictionary = sim.status_state.get("enemies", {})
	var data: Dictionary = table.get(str(enemy.id), {})
	return float(data.get("consecrated", 0.0))


static func consecrated_bonus(sim: GameSimulation, enemy: EnemyState) -> float:
	if enemy == null:
		return 0.0
	var data := row(sim, enemy)
	if float(data.get("consecrated", 0.0)) <= 0.0:
		return 0.0
	return maxf(float(data.get("consecrated_taken", 0.0)), 0.0)


static func taken_bonus(sim: GameSimulation, enemy: EnemyState, attacker: PlayerState) -> float:
	if enemy == null:
		return 0.0
	var data := row(sim, enemy)
	var bonus := 0.0
	if float(data.get("lit", 0.0)) > 0.0:
		bonus += 0.06
	if float(data.get("charged", 0.0)) > 0.0:
		bonus += 0.08
	if float(data.get("pinned", 0.0)) > 0.0:
		bonus += 0.10
	if attacker != null:
		bonus += Callings.damage_bonus(sim, attacker, enemy)
		bonus += _tactic_bonus(sim, attacker, enemy)
	return minf(bonus, RunRules.BONUS_DAMAGE_CAP + (0.25 if attacker != null and Callings.has_calling(attacker, "exorcist") else 0.0))


static func armor_points(sim: GameSimulation, enemy: EnemyState) -> float:
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	var armor := 0.0
	if data != null:
		armor = RunRules.enemy_armor(data.armor, enemy.type_id, sim.reached_wave(), sim.enemy_blend())
	var row_data := row(sim, enemy)
	armor -= float(int(row_data.get("armor_strip", 0))) / 100.0
	return maxf(armor, 0.0)


static func try_combos(sim: GameSimulation, enemy: EnemyState, owner: PlayerState, splash: bool, crit: bool) -> void:
	if enemy == null or enemy.hp <= 0.0:
		return
	var data := row(sim, enemy)
	if float(data.get("salted", 0.0)) > 0.0 and float(data.get("burn", 0.0)) > 0.0:
		_combo(sim, enemy, owner, "purge", 40.0, 90.0)
	if splash and enemy.stun_left > 0.0:
		_combo_flag(sim, enemy, "heavy")
	if crit and float(data.get("lit", 0.0)) > 0.0:
		_combo_flag(sim, enemy, "silver")


static func combo_ready(sim: GameSimulation, enemy: EnemyState, id: String) -> bool:
	var data := row(sim, enemy)
	var combo: Dictionary = data.get("combo", {})
	return float(combo.get(id, 0.0)) <= 0.0


static func consume_combo(sim: GameSimulation, enemy: EnemyState, id: String) -> void:
	var data := row(sim, enemy)
	var combo: Dictionary = data.get("combo", {})
	combo[id] = COMBO_GAP
	data["combo"] = combo
	write(sim, enemy, data)


static func _combo(sim: GameSimulation, enemy: EnemyState, owner: PlayerState, id: String, damage: float, radius: float) -> void:
	if not combo_ready(sim, enemy, id):
		return
	consume_combo(sim, enemy, id)
	var at := Vector2(enemy.x, enemy.y)
	var duet := _duet(sim, enemy, owner)
	var dealt := damage * (1.5 if duet else 1.0)
	sim.events.append({"kind": "combo", "id": id, "duet": duet, "pos": at, "radius": radius})
	for other in sim.enemies:
		if other.hp <= 0.0 or sim.is_untargetable(other):
			continue
		if Vector2(other.x, other.y).distance_to(at) > radius:
			continue
		sim.hurt_enemy(other, dealt, owner.id if owner != null else -1, Vector2(other.x, other.y), "", id)


static func _combo_flag(sim: GameSimulation, enemy: EnemyState, id: String) -> void:
	if not combo_ready(sim, enemy, id):
		return
	consume_combo(sim, enemy, id)
	sim.events.append({"kind": "combo", "id": id, "pos": Vector2(enemy.x, enemy.y)})


static func _duet(sim: GameSimulation, enemy: EnemyState, owner: PlayerState) -> bool:
	if owner == null:
		return false
	var data := row(sim, enemy)
	var touch: Dictionary = data.get("touch", {})
	for key in touch.keys():
		if int(key) != owner.id and float(touch[key]) > 0.0:
			return true
	return sim.players.size() <= 1


static func _tactic_bonus(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> float:
	var bonus := 0.0
	var marks := int(player.stacks.get("follow_finger", 0))
	if marks > 0 and _marked(sim, enemy):
		bonus += 0.10 * float(marks)
	var first := int(player.stacks.get("first_impressions", 0))
	if first > 0:
		var cap := sim._enemy_health_cap(enemy)
		if cap > 0.0 and enemy.hp >= cap - 0.05:
			bonus += 0.25 * float(first)
	var hold := int(player.stacks.get("hold_the_line", 0))
	if hold > 0 and Callings._pressing_structure(sim, enemy):
		bonus += 0.12 * float(hold)
	var cross := int(player.stacks.get("crossfire", 0))
	if cross > 0 and _recent_other_hit(sim, enemy, player.id):
		bonus += 0.06 * float(cross)
	if player.coin_shot_left > 0.0:
		bonus += 0.15
	return bonus


static func _marked(sim: GameSimulation, enemy: EnemyState) -> bool:
	for player in sim.players:
		if player.priority_enemy_id == enemy.id and player.priority_time > 0.0:
			return true
	return false


static func _recent_other_hit(sim: GameSimulation, enemy: EnemyState, player_id: int) -> bool:
	var data := row(sim, enemy)
	var touch: Dictionary = data.get("touch", {})
	for key in touch.keys():
		if int(key) != player_id and float(touch[key]) > 0.0:
			return true
	for survivor in sim.survivors:
		if survivor.owned and float((_state(sim)["recent"] as Dictionary).get("%d:%d" % [enemy.id, SurvivorState.owner_id_for(survivor.slot)], 0.0)) > 0.0:
			return true
	return false


static func _cold_ground(sim: GameSimulation, enemy: EnemyState, owner: PlayerState) -> void:
	if owner == null:
		return
	var stacks := int(owner.stacks.get("cold_ground", 0))
	if stacks <= 0:
		return
	apply_slow(sim, enemy, 0.08 * float(stacks), 1.0, owner, true)


static func _chain_gang(sim: GameSimulation, enemy: EnemyState, owner: PlayerState) -> void:
	if owner == null or int(owner.stacks.get("chain_gang", 0)) <= 0:
		return
	if owner.chain_gang_left > 0.0:
		return
	var best: EnemyState = null
	var best_d := 80.0
	for other in sim.enemies:
		if other.id == enemy.id or other.hp <= 0.0:
			continue
		var dist := Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y))
		if dist < best_d:
			best_d = dist
			best = other
	if best == null:
		return
	owner.chain_gang_left = 4.0
	apply_hard_control(sim, best, 0.4, owner)


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.status_state.is_empty():
		reset(sim)
	return sim.status_state
