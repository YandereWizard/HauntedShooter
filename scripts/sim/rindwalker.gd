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
const LIT_URGENT := 1.5
const STAGGER := 0.6
const BURST_DAMAGE := 60.0
const BURST_RADIUS := 110.0
const DUET_SCALE := 1.5
const HITSTOP := 0.05
const LIVE_CAP_EARLY := 2
const LIVE_CAP_LATE := 3
const LATE_WAVE := 21

## Nested burst depth while a rind_burst kill detonates the next pumpkin.
static var _burst_chain := 0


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
	if shelter_source(sim, enemy) != null:
		return SHELTER_TAKEN
	return 1.0


static func shelter_source(sim: GameSimulation, enemy: EnemyState) -> EnemyState:
	if enemy == null or enemy.hp <= 0.0:
		return null
	if RunRules.is_elite(enemy.type_id):
		return null
	var here := Vector2(enemy.x, enemy.y)
	for other in sim.enemies:
		if other.id == enemy.id or other.hp <= 0.0 or not is_shut(other):
			continue
		if here.distance_to(Vector2(other.x, other.y)) <= SHELTER_RADIUS:
			return other
	return null


static func sheltered_drops(sim: GameSimulation, source: EnemyState) -> Array:
	var drops: Array = []
	if source == null:
		return drops
	var at := Vector2(source.x, source.y)
	for other in sim.enemies:
		if other.id == source.id or other.hp <= 0.0:
			continue
		if RunRules.is_elite(other.type_id):
			continue
		if Vector2(other.x, other.y).distance_to(at) <= SHELTER_RADIUS:
			drops.append({
				"id": other.id,
				"pos": Vector2(other.x, other.y),
			})
	return drops


static func lit_span(enemy: EnemyState) -> float:
	if enemy != null and enemy.relit:
		return RELIGHT_TIME
	return LIT_TIME


static func lit_heat(enemy: EnemyState) -> float:
	if not is_cracked(enemy):
		return 0.0
	return 1.0 - clampf(enemy.lit_left / maxf(lit_span(enemy), 0.001), 0.0, 1.0)


static func lit_urgent(enemy: EnemyState) -> bool:
	return is_cracked(enemy) and enemy.lit_left <= LIT_URGENT


static func flicker_rate(enemy: EnemyState) -> float:
	if not is_cracked(enemy):
		return 0.0
	var heat := lit_heat(enemy)
	var rate := lerpf(7.0, 14.0, heat)
	if lit_urgent(enemy):
		var urgent := 1.0 - clampf(enemy.lit_left / LIT_URGENT, 0.0, 1.0)
		rate = lerpf(16.0, 28.0, urgent)
	return rate


static func fuse_pitch(enemy: EnemyState) -> float:
	if not is_cracked(enemy):
		return 1.0
	var heat := lit_heat(enemy)
	var pitch := lerpf(0.82, 1.18, heat)
	if lit_urgent(enemy):
		var urgent := 1.0 - clampf(enemy.lit_left / LIT_URGENT, 0.0, 1.0)
		pitch = lerpf(1.22, 1.68, urgent)
	return pitch


static func blast_preview_radius(enemy: EnemyState) -> float:
	if not is_cracked(enemy):
		return 0.0
	if enemy.lit_left > LIT_URGENT:
		return BURST_RADIUS * 0.70
	var urgent := 1.0 - clampf(enemy.lit_left / LIT_URGENT, 0.0, 1.0)
	return lerpf(BURST_RADIUS * 0.82, BURST_RADIUS * 1.18, urgent)


static func burst_callout(duet: bool, chain: int) -> String:
	if duet and chain > 0:
		return "COMBO x%d!" % (chain + 1)
	if duet:
		return "COMBO!"
	if chain > 1:
		return "CHAIN x%d!" % (chain + 1)
	if chain > 0:
		return "CHAIN!"
	return ""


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
	var drops := sheltered_drops(sim, enemy)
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
		"shield_drop": true,
		"drops": drops,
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


static func on_death(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String, style: String = "") -> void:
	if not is_cracked(enemy) or enemy.bursted:
		return
	var chain := _burst_chain if style == "rind_burst" else 0
	detonate(sim, enemy, owner_id, weapon_id, chain)


static func detonate(sim: GameSimulation, source: EnemyState, owner_id: int, weapon_id: String, chain: int = 0) -> void:
	if source == null or source.bursted:
		return
	source.bursted = true
	source.rind_phase = BURNED_OUT
	source.lit_left = 0.0
	var duet := _duet(sim, source, owner_id, weapon_id)
	var salted := AbilityRules.on_salt_line(sim, source)
	var dealt := burst_damage(sim) * (DUET_SCALE if duet else 1.0)
	var radius := BURST_RADIUS
	if salted:
		dealt *= AbilityRules.SALT_BURST_DAMAGE
		radius *= AbilityRules.SALT_BURST_RADIUS
	var at := Vector2(source.x, source.y)
	sim.events.append({
		"kind": "rind_burst",
		"enemy_id": source.id,
		"pos": at,
		"radius": radius,
		"damage": dealt,
		"duet": duet,
		"chain": chain,
		"combo": duet,
		"salted": salted,
		"callout": burst_callout(duet, chain),
	})
	if salted:
		sim.events.append({
			"kind": "salt_flash",
			"enemy_id": source.id,
			"pos": at,
			"radius": radius,
		})
	if chain > 0:
		var owner := sim.player_by_id(owner_id)
		if owner != null:
			owner.stat_rind_chains += 1
	var previous := _burst_chain
	_burst_chain = chain + 1
	for other in sim.enemies:
		if other.id == source.id or other.hp <= 0.0 or sim.is_untargetable(other):
			continue
		if Vector2(other.x, other.y).distance_to(at) > radius:
			continue
		sim.hurt_enemy(other, dealt, owner_id, Vector2(other.x, other.y), weapon_id, "rind_burst")
	Traps.on_rind_burst(sim, at, owner_id)
	AbilityRules.on_rind_burst(sim, at, owner_id)
	_burst_chain = previous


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
