extends RefCounted
class_name LanternWisp

## Mid-game spirit. Darts across the hill and lantern-buffs nearby climbers.
## Killing it first drops the haste, so it is a priority target.

const ID := "lantern_wisp"
const BUFF_RADIUS := 150.0
const BUFF_HASTE := 0.22
const BUFF_TIME := 2.8
const GAP := 4.4
const TELEGRAPH := 0.72
const DART := 38.0
const LIFT := 16.0


static func is_wisp(enemy: EnemyState) -> bool:
	return enemy != null and enemy.type_id == ID


static func arm(enemy: EnemyState) -> void:
	if not is_wisp(enemy):
		return
	enemy.wisp_gap = 1.6 + float(posmod(enemy.id, 4)) * 0.35
	enemy.wisp_windup = 0.0
	enemy.wisp_phase = float(enemy.id) * 1.3


static func tick(sim: GameSimulation, delta: float) -> void:
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or not is_wisp(enemy):
			continue
		if enemy.stun_left > 0.0:
			enemy.wisp_windup = 0.0
			continue
		enemy.wisp_phase += delta * 3.4
		if enemy.wisp_windup > 0.0:
			enemy.wisp_windup = maxf(enemy.wisp_windup - delta, 0.0)
			if enemy.wisp_windup <= 0.0:
				_release(sim, enemy)
			continue
		if enemy.wisp_gap > 0.0:
			enemy.wisp_gap = maxf(enemy.wisp_gap - delta, 0.0)
			if enemy.wisp_gap > 0.0:
				continue
		enemy.wisp_windup = TELEGRAPH
		sim.events.append({
			"kind": "wisp_telegraph",
			"enemy_id": enemy.id,
			"pos": Vector2(enemy.x, enemy.y - sim.body_height_of(enemy) * 0.4),
			"radius": BUFF_RADIUS,
			"duration": TELEGRAPH,
		})


static func dart(sim: GameSimulation, enemy: EnemyState, delta: float) -> void:
	if not is_wisp(enemy) or enemy.stun_left > 0.0 or enemy.attacking:
		return
	var sway := sin(enemy.wisp_phase) * DART * delta * 3.2
	enemy.x = clampf(enemy.x + sway, sim.config.spawn_x_min, sim.config.spawn_x_max)


static func _release(sim: GameSimulation, wisp: EnemyState) -> void:
	wisp.wisp_gap = GAP
	wisp.wisp_windup = 0.0
	var origin := Vector2(wisp.x, wisp.y)
	var radius_sq := BUFF_RADIUS * BUFF_RADIUS
	for other in sim.enemies:
		if other.hp <= 0.0 or other.id == wisp.id:
			continue
		var data: EnemyData = sim.enemy_defs.get(other.type_id)
		if data != null and data.is_boss:
			continue
		if origin.distance_squared_to(Vector2(other.x, other.y)) > radius_sq:
			continue
		other.haste_amount = maxf(other.haste_amount, BUFF_HASTE)
		other.haste_left = maxf(other.haste_left, BUFF_TIME)
	sim.events.append({
		"kind": "wisp_buff",
		"enemy_id": wisp.id,
		"pos": origin,
		"radius": BUFF_RADIUS,
		"haste": BUFF_HASTE,
	})
