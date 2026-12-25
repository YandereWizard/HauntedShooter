extends RefCounted
class_name Rindwalker

## Slow pumpkin escort. The host owns rind HP, the Lit timer, and the burst.
## Clients only draw the snapshotted state.

const ID := "rindwalker"
const SHUT := 0
const CRACKED := 1
const BURNED_OUT := 2
const RIND_HP := 80.0
const BODY_HP := 70.0
const SHELTER_RADIUS := 150.0
const SHELTER_TAKEN := 0.85
const LIT_TIME := 6.0
const RELIGHT_TIME := 3.0
const STAGGER := 0.6
const BURST_DAMAGE := 60.0
const BURST_RADIUS := 110.0
const DUET_SCALE := 1.5
const LIVE_CAP_EARLY := 2
const LIVE_CAP_LATE := 3
const LATE_WAVE := 21


static func is_rindwalker(enemy: EnemyState) -> bool:
	return enemy != null and enemy.type_id == ID


static func is_shut(enemy: EnemyState) -> bool:
	return is_rindwalker(enemy) and enemy.rind_phase == SHUT and enemy.rind_hp > 0.0


static func is_cracked(enemy: EnemyState) -> bool:
	return is_rindwalker(enemy) and enemy.rind_phase == CRACKED and enemy.lit_left > 0.0


static func live_cap(wave: int) -> int:
	return LIVE_CAP_LATE if wave >= LATE_WAVE else LIVE_CAP_EARLY


static func live_count(sim: GameSimulation) -> int:
	var alive := 0
	for enemy in sim.enemies:
		if enemy.hp > 0.0 and is_rindwalker(enemy):
			alive += 1
	return alive


static func arm(sim: GameSimulation, enemy: EnemyState) -> void:
	if not is_rindwalker(enemy):
		return
	var data: EnemyData = sim.enemy_defs.get(ID)
	var rind_base := RIND_HP
	if data != null and data.rind_health > 0.0:
		rind_base = data.rind_health
	enemy.rind_max = RunRules.enemy_hp(rind_base, ID, sim.reached_wave(), sim.players.size(), 1.0, sim.enemy_blend())
	enemy.rind_hp = enemy.rind_max
	enemy.rind_phase = SHUT
	enemy.lit_left = 0.0
	enemy.crack_owner = 0
	enemy.crack_weapon = ""
	enemy.relit = false
	enemy.bursted = false
	if data != null:
		enemy.hp = sim._spawn_hp(data, ID)


static func shelter_factor(sim: GameSimulation, enemy: EnemyState) -> float:
	if enemy == null or enemy.hp <= 0.0:
		return 1.0
	if RunRules.is_elite(enemy.type_id):
		return 1.0
	var here := Vector2(enemy.x, enemy.y)
	for other in sim.enemies:
		if other.id == enemy.id or other.hp <= 0.0 or not is_shut(other):
			continue
		if here.distance_to(Vector2(other.x, other.y)) <= SHELTER_RADIUS:
			return SHELTER_TAKEN
	return 1.0


static func absorb_rind(sim: GameSimulation, enemy: EnemyState, amount: float, owner_id: int, weapon_id: String) -> float:
	if not is_shut(enemy) or amount <= 0.0:
		return 0.0
	var applied := minf(amount, enemy.rind_hp)
	enemy.rind_hp -= applied
	enemy.quiet_time = 0.0
	if enemy.rind_hp <= 0.0:
		crack(sim, enemy, owner_id, weapon_id)
	return applied


static func crack(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String) -> void:
	if not is_rindwalker(enemy) or enemy.hp <= 0.0:
		return
	enemy.rind_hp = 0.0
	enemy.rind_phase = CRACKED
	enemy.lit_left = LIT_TIME
	enemy.crack_owner = owner_id
	enemy.crack_weapon = weapon_id
	enemy.stun_left = maxf(enemy.stun_left, STAGGER)
	if enemy.attacking:
		enemy.attacking = false
		enemy.attack_timer = 0.3
	_light_ring(sim, enemy)
	sim.events.append({
		"kind": "rind_crack",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, enemy.y),
		"radius": SHELTER_RADIUS,
	})


static func tick(sim: GameSimulation, delta: float) -> void:
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or not is_rindwalker(enemy):
			continue
		if enemy.rind_phase == CRACKED:
			enemy.lit_left = maxf(enemy.lit_left - delta, 0.0)
			_light_ring(sim, enemy)
			if enemy.lit_left <= 0.0:
				enemy.rind_phase = BURNED_OUT
				enemy.lit_left = 0.0
				sim.events.append({
					"kind": "rind_burnout",
					"enemy_id": enemy.id,
					"pos": Vector2(enemy.x, enemy.y),
				})
		elif enemy.rind_phase == BURNED_OUT and not enemy.relit:
			if HordeGuns.burn_left(sim, enemy) > 0.0:
				relight(sim, enemy)


static func relight(sim: GameSimulation, enemy: EnemyState) -> void:
	if not is_rindwalker(enemy) or enemy.hp <= 0.0:
		return
	if enemy.rind_phase != BURNED_OUT or enemy.relit:
		return
	enemy.relit = true
	enemy.rind_phase = CRACKED
	enemy.lit_left = RELIGHT_TIME
	_light_ring(sim, enemy)
	sim.events.append({
		"kind": "rind_relight",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, enemy.y),
		"radius": SHELTER_RADIUS,
	})


static func on_death(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String) -> void:
	if not is_cracked(enemy) or enemy.bursted:
		return
	detonate(sim, enemy, owner_id, weapon_id)


static func detonate(sim: GameSimulation, source: EnemyState, owner_id: int, weapon_id: String) -> void:
	if source == null or source.bursted:
		return
	source.bursted = true
	source.rind_phase = BURNED_OUT
	source.lit_left = 0.0
	var duet := _duet(sim, source, owner_id, weapon_id)
	var dealt := burst_damage(sim) * (DUET_SCALE if duet else 1.0)
	var at := Vector2(source.x, source.y)
	sim.events.append({
		"kind": "rind_burst",
		"enemy_id": source.id,
		"pos": at,
		"radius": BURST_RADIUS,
		"damage": dealt,
		"duet": duet,
	})
	for other in sim.enemies:
		if other.id == source.id or other.hp <= 0.0 or sim.is_untargetable(other):
			continue
		if Vector2(other.x, other.y).distance_to(at) > BURST_RADIUS:
			continue
		sim.hurt_enemy(other, dealt, owner_id, Vector2(other.x, other.y), weapon_id, "rind_burst")


static func burst_damage(sim: GameSimulation) -> float:
	var wave := clampi(sim.reached_wave(), 1, RunRules.HEALTH_SCALE.size())
	var scale: float = RunRules.HEALTH_SCALE[wave - 1]
	scale *= 1.0 + 0.12 * float(maxi(sim.players.size(), 1) - 1)
	return BURST_DAMAGE * scale


static func _duet(sim: GameSimulation, enemy: EnemyState, killer_id: int, weapon_id: String) -> bool:
	if sim.players.size() <= 1:
		return enemy.crack_weapon != "" and weapon_id != "" and enemy.crack_weapon != weapon_id
	return enemy.crack_owner != 0 and killer_id != 0 and enemy.crack_owner != killer_id


static func _light_ring(sim: GameSimulation, source: EnemyState) -> void:
	if source.lit_left <= 0.0:
		return
	var at := Vector2(source.x, source.y)
	for other in sim.enemies:
		if other.hp <= 0.0:
			continue
		if Vector2(other.x, other.y).distance_to(at) > SHELTER_RADIUS:
			continue
		StatusRules.mark_status(sim, other, "lit", source.lit_left, sim.player_by_id(source.crack_owner))
