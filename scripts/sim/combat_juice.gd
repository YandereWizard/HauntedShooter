extends RefCounted
class_name CombatJuice

## Hit impulse, frontal plate, and heavy-hit reads. Presentation juice such as
## hit-stop and gibs stays in the view; this file owns the simulation numbers.

const DOT_STYLES := [
	"burn", "bleed", "briar", "tether", "tether_share", "spirit", "monster",
	"salt_ring", "giant", "carpet",
]
## Wacky guns already shove or stick on their own. Extra juice knock pulls a
## toast-slug off its 36px stick radius and drops Burnt Offering crust.
const WACKY_STYLES := [
	"toast", "ding", "wax", "vinyl", "vinyl_shard", "crust",
	"gear", "chime", "vacuum",
]
const HEAVY_GUNS := [
	"rifle", "shotgun", "blunderbuss", "revolver", "crossbow", "tesla",
	"pumpkin", "toaster", "organ",
]
const KNOCK_CAP := 46.0
const BOSS_KNOCK := 0.22
const KNOCK_MIN_HIT := 8.0


static func is_dot(style: String) -> bool:
	return style in DOT_STYLES or style in WACKY_STYLES


static func is_heavy(weapon_id: String, amount: float, crit: bool) -> bool:
	if crit:
		return true
	if weapon_id in HEAVY_GUNS:
		return true
	return amount >= 30.0


static func weapon_weight(sim: GameSimulation, weapon_id: String) -> float:
	if weapon_id == "":
		return 1.0
	var data: WeaponData = sim.weapons.get(weapon_id)
	if data == null:
		return 1.0
	var weight := 0.72 + data.damage / 48.0
	if weapon_id in HEAVY_GUNS:
		weight += 0.28
	if data.magazine_size > 0 and data.magazine_size <= 5:
		weight += 0.12
	return clampf(weight, 0.7, 2.1)


static func enemy_mass(sim: GameSimulation, enemy: EnemyState) -> float:
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	if data == null:
		return 1.0
	var mass := 0.55 + data.max_health / 90.0 + data.body_height / 220.0
	if data.is_boss:
		mass *= 2.4
	if data.floats:
		mass *= 0.72
	return maxf(mass, 0.45)


static func apply_knock(sim: GameSimulation, enemy: EnemyState, at: Vector2, weapon_id: String, style: String, crit: bool, amount: float) -> void:
	if enemy == null or enemy.hp <= 0.0:
		return
	if weapon_id == "" or is_dot(style):
		return
	# Tesla balls, censer ticks, and other chip damage arrive every frame or
	# every fifth of a second. Knocking on those ticks stalls the whole hill.
	if amount < KNOCK_MIN_HIT and not crit:
		return
	var from := at
	if from.distance_squared_to(Vector2(enemy.x, enemy.y)) < 4.0:
		from = Vector2(enemy.x, enemy.y - 80.0)
	var dir := Vector2(enemy.x, enemy.y) - from
	if dir.length_squared() < 0.01:
		dir = Vector2(0.0, 1.0)
	else:
		dir = dir.normalized()
	# Shots climb the hill, so a connected round shoves the body back down it.
	if dir.y < 0.25:
		dir.y = 0.25
		dir = dir.normalized()
	var impulse := 16.0 * weapon_weight(sim, weapon_id) / enemy_mass(sim, enemy)
	if crit:
		impulse *= 1.32
	if is_heavy(weapon_id, amount, crit):
		impulse *= 1.16
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	if data != null and data.is_boss:
		impulse *= BOSS_KNOCK
	impulse *= ChoirlessBishop.knock_scale(enemy)
	impulse = minf(impulse, KNOCK_CAP)
	enemy.knock_x += dir.x * impulse * 7.0
	enemy.knock_y += dir.y * impulse * 7.0
	enemy.knock_x = clampf(enemy.knock_x, -220.0, 220.0)
	enemy.knock_y = clampf(enemy.knock_y, -40.0, 260.0)


static func tick_knock(sim: GameSimulation, enemy: EnemyState, delta: float) -> void:
	if enemy == null:
		return
	if absf(enemy.knock_x) < 1.0 and absf(enemy.knock_y) < 1.0:
		enemy.knock_x = 0.0
		enemy.knock_y = 0.0
		return
	enemy.x = clampf(enemy.x + enemy.knock_x * delta, sim.config.spawn_x_min, sim.config.spawn_x_max)
	enemy.y = clampf(enemy.y + enemy.knock_y * delta, sim.config.attack_line_y - 8.0, sim.config.spawn_y - 4.0)
	var damp := exp(-9.5 * delta)
	enemy.knock_x *= damp
	enemy.knock_y *= damp


static func front_armor_scale(sim: GameSimulation, enemy: EnemyState, weapon_id: String, crit: bool, at: Vector2) -> float:
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id) if enemy != null else null
	if data == null or data.front_armor <= 0.0:
		return 1.0
	if crit or is_heavy(weapon_id, 0.0, false):
		return 1.0
	# Guns fire from the house, so a shot that lands on the porch-facing half
	# is a frontal hit. A round that sneaks behind the plate ignores the extra shell.
	if at.y > enemy.y + 10.0:
		return 1.0
	return 1.0 - clampf(data.front_armor, 0.0, 0.7)
