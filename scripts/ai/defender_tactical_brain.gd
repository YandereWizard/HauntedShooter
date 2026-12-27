extends RefCounted
class_name DefenderTacticalBrain

## Combat brain for automatic defenders. Click priority still wins; this only
## scores the unpinned field, picks reload windows, and keeps a co-op squad
## from stacking on one plank.

const SPREAD_GAP := 140.0
const RELOAD_RETREAT := 36.0
const RELOAD_STEP_BACK := 0.42
const EARLY_RELOAD_CAP := 2
const HAZARD_NUDGE := 72.0
const BOSS_SCORE := 520.0
const BREACHER_SCORE := 280.0
const FLANKER_SCORE := 170.0
const LIT_PUMPKIN_SCORE := 210.0
const STRAGGLER_PENALTY := 150.0
const DISTANCE_WEIGHT := 0.35


static func pick_target(sim: GameSimulation, player: PlayerState) -> EnemyState:
	if sim == null or player == null:
		return null
	var best: EnemyState = null
	var best_score := -INF
	for enemy in sim.enemies:
		if not _can_engage(sim, enemy):
			continue
		var score := score_enemy(sim, player, enemy)
		if score > best_score:
			best_score = score
			best = enemy
	return best


static func score_enemy(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> float:
	if sim == null or player == null or enemy == null:
		return -INF
	var origin := Vector2(player.x, sim.config.player_feet_y)
	var distance := origin.distance_to(sim._body_center(enemy))
	var score := -distance * DISTANCE_WEIGHT
	if is_boss(sim, enemy):
		score += BOSS_SCORE
	if is_house_breacher(sim, enemy):
		score += BREACHER_SCORE
	if is_flanker(sim, enemy):
		score += FLANKER_SCORE
	if Rindwalker.is_cracked(enemy):
		score += LIT_PUMPKIN_SCORE
	if is_distant_straggler(sim, enemy):
		score -= STRAGGLER_PENALTY
	if enemy.attacking:
		score += 40.0
	# Closer bodies still edge out a twin at the same threat tier.
	score -= absf(enemy.x - player.x) * 0.04
	return score


static func is_boss(sim: GameSimulation, enemy: EnemyState) -> bool:
	if sim == null or enemy == null:
		return false
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	return data != null and data.is_boss


static func is_house_breacher(sim: GameSimulation, enemy: EnemyState) -> bool:
	if sim == null or enemy == null:
		return false
	if enemy.attacking:
		return true
	if enemy.y <= sim.config.house_door_y + 10.0:
		return true
	var on_porch := enemy.x >= sim.config.house_steps_x_min and enemy.x <= sim.config.house_steps_x_max
	return on_porch and enemy.y <= sim.config.attack_line_y + 18.0


static func is_flanker(sim: GameSimulation, enemy: EnemyState) -> bool:
	if sim == null or enemy == null or is_boss(sim, enemy):
		return false
	var slot := enemy.slot_x if enemy.slot_x != 0.0 else enemy.x
	var on_porch := slot >= sim.config.house_steps_x_min and slot <= sim.config.house_steps_x_max
	if on_porch:
		return false
	return enemy.attacking or enemy.y <= sim.config.attack_line_y + 86.0


static func is_distant_straggler(sim: GameSimulation, enemy: EnemyState) -> bool:
	if sim == null or enemy == null:
		return false
	if is_boss(sim, enemy) or enemy.attacking:
		return false
	return enemy.y >= sim.config.spawn_y - 220.0


static func wants_early_reload(sim: GameSimulation, player: PlayerState) -> bool:
	if sim == null or player == null:
		return false
	if player.reload_left > 0.0 or player.ammo <= 0:
		return false
	var weapon: WeaponData = sim.weapons.get(player.weapon_id)
	if weapon == null:
		return false
	var mag := sim._magazine_size(player, weapon)
	if mag <= 0 or player.ammo >= mag:
		return false
	var threshold := 1 if mag <= 4 else (EARLY_RELOAD_CAP if mag <= 8 else maxi(EARLY_RELOAD_CAP, int(mag / 5)))
	if player.ammo > threshold:
		return false
	# Top off only while every live body is still a distant straggler.
	# A climbing pack, a boss, or a porch bite keeps the last rounds chambered.
	for enemy in sim.enemies:
		if not _can_engage(sim, enemy):
			continue
		if not is_distant_straggler(sim, enemy):
			return false
	return true


static func plan_destinations(sim: GameSimulation, targets: Dictionary, allow_fire: bool) -> Dictionary:
	var desired := {}
	var moving: Array[PlayerState] = []
	if sim == null:
		return desired
	for player in sim.players:
		if not player.active:
			desired[player.id] = player.x
			continue
		var dest := _home_x(sim, player)
		if allow_fire:
			var target: EnemyState = targets.get(player.id)
			if player.reload_left > 0.0 and _reload_stepping_back(player):
				dest = _reload_retreat_x(sim, player, target)
			elif target != null:
				dest = clampf(target.x + _formation_offset(sim, player), sim.config.walk_x_min, sim.config.walk_x_max)
				dest = _avoid_hazards(sim, player, dest, target)
				dest = _cover_open_flank(sim, player, dest, targets)
		desired[player.id] = dest
		moving.append(player)
	_enforce_spread(sim, desired, moving)
	return desired


static func hazard_zones(sim: GameSimulation) -> Array:
	var zones: Array = []
	if sim == null:
		return zones
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if Rindwalker.is_cracked(enemy) and enemy.y <= sim.config.attack_line_y + 160.0:
			zones.append({"x": enemy.x, "radius": 96.0, "kind": "rind"})
		elif enemy.shriek_windup > 0.0:
			zones.append({"x": enemy.x, "radius": 120.0, "kind": "shriek"})
		elif is_boss(sim, enemy) and (enemy.attacking or enemy.y <= sim.config.attack_line_y + 40.0):
			zones.append({"x": enemy.x, "radius": 64.0, "kind": "boss"})
	return zones


static func porch_pressure(sim: GameSimulation) -> int:
	var count := 0
	if sim == null:
		return 0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if is_house_breacher(sim, enemy):
			count += 1
	return count


static func live_boss(sim: GameSimulation) -> EnemyState:
	if sim == null:
		return null
	for enemy in sim.enemies:
		if enemy.hp > 0.0 and is_boss(sim, enemy) and _can_engage(sim, enemy):
			return enemy
	return null


static func _can_engage(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null or enemy.hp <= 0.0:
		return false
	if sim.is_untargetable(enemy):
		return false
	return sim._engageable(enemy)


static func _home_x(sim: GameSimulation, player: PlayerState) -> float:
	var count := sim.players.size()
	if count <= 1:
		return sim.config.walk_center()
	var index := _player_index(sim, player)
	var left := sim.config.walk_x_min + 28.0
	var right := sim.config.walk_x_max - 28.0
	return lerpf(left, right, float(index) / float(count - 1))


static func _formation_offset(sim: GameSimulation, player: PlayerState) -> float:
	var count := sim.players.size()
	if count <= 1:
		return 0.0
	var center := (float(count) - 1.0) * 0.5
	return (float(_player_index(sim, player)) - center) * 170.0


static func _player_index(sim: GameSimulation, player: PlayerState) -> int:
	for i in sim.players.size():
		if sim.players[i].id == player.id:
			return i
	return 0


static func _reload_stepping_back(player: PlayerState) -> bool:
	if player == null or player.reload_left <= 0.0:
		return false
	var duration := player.reload_duration
	if duration <= 0.0:
		return true
	return duration - player.reload_left < RELOAD_STEP_BACK


static func _reload_retreat_x(sim: GameSimulation, player: PlayerState, target: EnemyState) -> float:
	var threat_x := player.x
	if target != null:
		threat_x = target.x
	else:
		var nearest := pick_target(sim, player)
		if nearest != null:
			threat_x = nearest.x
	var away := 1.0
	if absf(player.x - threat_x) >= 12.0:
		away = 1.0 if player.x > threat_x else -1.0
	else:
		# Commit from the home plank, not the live x, so one step off-center
		# does not flip the retreat every tick.
		var home := _home_x(sim, player)
		var room_right := sim.config.walk_x_max - home
		var room_left := home - sim.config.walk_x_min
		away = 1.0 if room_right >= room_left else -1.0
		if absf(threat_x - home) >= 12.0:
			away = 1.0 if home >= threat_x else -1.0
	var dest := threat_x + away * RELOAD_RETREAT
	dest = _avoid_hazards(sim, player, dest, target)
	return clampf(dest, sim.config.walk_x_min, sim.config.walk_x_max)


static func _avoid_hazards(sim: GameSimulation, player: PlayerState, dest: float, target: EnemyState) -> float:
	var zones := hazard_zones(sim)
	if zones.is_empty():
		return dest
	var adjusted := dest
	for zone in zones:
		var zx := float(zone.get("x", 0.0))
		var radius := float(zone.get("radius", 0.0))
		if absf(adjusted - zx) >= radius:
			continue
		var side := 1.0 if adjusted >= zx else -1.0
		if absf(adjusted - zx) < 4.0:
			side = 1.0 if player.x >= zx else -1.0
		var candidate := clampf(zx + side * (radius + 8.0), sim.config.walk_x_min, sim.config.walk_x_max)
		# Stay close enough to keep the current target in a useful cone.
		if target != null and absf(candidate - target.x) > 260.0:
			continue
		adjusted = candidate
	return adjusted


static func _cover_open_flank(sim: GameSimulation, player: PlayerState, dest: float, targets: Dictionary) -> float:
	if sim.players.size() <= 1:
		return dest
	var flank: EnemyState = null
	for enemy in sim.enemies:
		if not _can_engage(sim, enemy):
			continue
		if is_flanker(sim, enemy):
			flank = enemy
			break
	if flank == null:
		return dest
	var covered := false
	for other in sim.players:
		if not other.active:
			continue
		var other_target: EnemyState = targets.get(other.id)
		if other_target != null and other_target.id == flank.id:
			covered = true
			break
		if absf(other.x - flank.x) <= 90.0:
			covered = true
			break
	if covered:
		return dest
	# The defender already nearest the open flank peels off to cover it.
	var nearest_id := player.id
	var nearest_d := absf(player.x - flank.x)
	for other in sim.players:
		if not other.active:
			continue
		var dist := absf(other.x - flank.x)
		if dist < nearest_d:
			nearest_d = dist
			nearest_id = other.id
	if nearest_id != player.id:
		return dest
	return clampf(flank.x + _formation_offset(sim, player) * 0.35, sim.config.walk_x_min, sim.config.walk_x_max)


static func _enforce_spread(sim: GameSimulation, desired: Dictionary, moving: Array[PlayerState]) -> void:
	if moving.is_empty():
		return
	moving.sort_custom(func(a: PlayerState, b: PlayerState) -> bool:
		return float(desired[a.id]) < float(desired[b.id])
	)
	for i in range(1, moving.size()):
		var prev: float = float(desired[moving[i - 1].id])
		if float(desired[moving[i].id]) < prev + SPREAD_GAP:
			desired[moving[i].id] = prev + SPREAD_GAP
	var overflow: float = float(desired[moving[moving.size() - 1].id]) - sim.config.walk_x_max
	if overflow > 0.0:
		for walker in moving:
			desired[walker.id] = float(desired[walker.id]) - overflow
	for i in range(1, moving.size()):
		var left: float = float(desired[moving[i - 1].id])
		if float(desired[moving[i].id]) < left + SPREAD_GAP:
			desired[moving[i].id] = left + SPREAD_GAP
	for walker in moving:
		desired[walker.id] = clampf(float(desired[walker.id]), sim.config.walk_x_min, sim.config.walk_x_max)
