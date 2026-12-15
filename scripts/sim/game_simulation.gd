extends RefCounted
class_name GameSimulation

## Host-side match simulation. It has no nodes, no drawing, and no idea which
## participant is sitting at this machine. Views read the state (or a snapshot)
## and turn it into sprites. Solo play ticks this locally. In co-op the host
## ticks it and sends [method snapshot] to clients.

enum Phase { PREP, COMBAT, WON, LOST, LEVEL_UP }

const STEP_HINT := 1.0 / 60.0

var config: MatchConfig
var enemy_defs: Dictionary = {}
var weapons: Dictionary = {}
var waves: Array = []
## Character upgrades live on each defender. XP and the level are shared.
## Weapon upgrades stay a separate set.
var upgrades: Dictionary = {}
var progression: ProgressionData
var level: int = 1
var xp: float = 0.0
var pending_level_ups: int = 0

var phase: Phase = Phase.PREP
var phase_time: float = 0.0
var wave_index: int = 0
var house_hp: float = 1.0
var kills: int = 0
var wave_size: int = 0
var wave_killed: int = 0
var damage_to_house: float = 0.0
var spawn_timer: float = 0.0
var spawn_queue: Array[String] = []
var next_enemy_id: int = 1
var next_projectile_id: int = 1

var players: Array[PlayerState] = []
var enemies: Array[EnemyState] = []
var projectiles: Array[ProjectileState] = []

var rng := RandomNumberGenerator.new()
var events: Array = []

func setup(
	match_config: MatchConfig,
	enemy_map: Dictionary,
	weapon_map: Dictionary,
	wave_list: Array,
	seed_value: int,
	player_count: int = 1,
	upgrade_map: Dictionary = {},
	progression_data: ProgressionData = null
) -> void:
	config = match_config
	enemy_defs = enemy_map
	weapons = weapon_map
	waves = wave_list
	upgrades = upgrade_map
	progression = progression_data
	if waves.is_empty():
		push_error("GameSimulation.setup requires at least one wave")
	rng.seed = seed_value
	phase = Phase.PREP
	phase_time = 0.0
	wave_index = 0
	house_hp = config.house_max_hp
	kills = 0
	wave_size = 0
	wave_killed = 0
	damage_to_house = 0.0
	spawn_timer = 0.0
	spawn_queue = []
	next_enemy_id = 1
	next_projectile_id = 1
	players = []
	enemies = []
	projectiles = []
	events = []
	level = 1
	xp = 0.0
	pending_level_ups = 0
	var count := maxi(player_count, 1)
	for i in count:
		var player := PlayerState.new()
		player.id = i + 1
		player.x = _spread_x(i, count)
		player.goal_x = player.x
		player.coat = i % 4
		player.display_name = "Defender" if count == 1 else "Defender %d" % (i + 1)
		player.active = true
		player.weapon_id = config.starting_weapon_id
		var starter: WeaponData = weapons.get(player.weapon_id)
		player.ammo = starter.magazine_size if starter != null else 0
		players.append(player)
	events.append({"kind": "prep", "wave": 1})

func house_max() -> float:
	var bonus := 0.0
	for player in players:
		bonus += _stat_sum(player, UpgradeData.Stat.MAX_HP)
	return config.house_max_hp + bonus

func tick(delta: float) -> void:
	if phase == Phase.WON or phase == Phase.LOST or phase == Phase.LEVEL_UP:
		return
	delta = clampf(delta, 0.0, 0.05)
	if delta <= 0.0:
		return
	if events.size() > 48:
		events = events.slice(events.size() - 24)
	if phase == Phase.PREP:
		phase_time += delta
		_tick_players(delta, false)
		if phase_time >= config.prep_seconds:
			_begin_combat()
		return
	phase_time += delta
	_spawn(delta)
	_move_enemies(delta)
	_tick_players(delta, true)
	_tick_projectiles(delta)
	_remove_dead()
	_enemy_attacks(delta)
	if house_hp <= 0.0:
		house_hp = 0.0
		phase = Phase.LOST
		projectiles.clear()
		events.append({"kind": "lost", "wave": wave_index + 1, "kills": kills})
		return
	if _open_level_up_if_needed():
		return
	if spawn_queue.is_empty() and enemies.is_empty():
		if wave_index >= waves.size() - 1:
			phase = Phase.WON
			projectiles.clear()
			events.append({"kind": "won", "kills": kills})
		else:
			wave_index += 1
			_enter_prep()

func consume_events() -> Array:
	var out := events.duplicate()
	events.clear()
	return out

func command_priority(player_id: int, enemy_id: int) -> void:
	if phase != Phase.COMBAT:
		return
	var player := player_by_id(player_id)
	var enemy := enemy_by_id(enemy_id)
	if player == null or not player.active or enemy == null or enemy.hp <= 0.0:
		return
	player.priority_enemy_id = enemy_id
	player.priority_time = config.priority_seconds

func player_by_id(player_id: int) -> PlayerState:
	for player in players:
		if player.id == player_id:
			return player
	return null

func enemy_by_id(enemy_id: int) -> EnemyState:
	for enemy in enemies:
		if enemy.id == enemy_id:
			return enemy
	return null

func target_for(player: PlayerState) -> EnemyState:
	if player.priority_time > 0.0:
		var pinned := enemy_by_id(player.priority_enemy_id)
		if pinned != null and pinned.hp > 0.0:
			return pinned
		player.priority_time = 0.0
		player.priority_enemy_id = -1
	return nearest_enemy(player)

## Read-only target query for views. Does not change priority timers.
func current_target(player: PlayerState) -> EnemyState:
	if player.priority_time > 0.0:
		var pinned := enemy_by_id(player.priority_enemy_id)
		if pinned != null and pinned.hp > 0.0:
			return pinned
	return nearest_enemy(player)

func nearest_enemy(player: PlayerState) -> EnemyState:
	var best: EnemyState = null
	var best_d := INF
	var origin := Vector2(player.x, config.player_feet_y)
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		var distance := origin.distance_squared_to(_body_center(enemy))
		if distance < best_d:
			best_d = distance
			best = enemy
	return best

func enemies_remaining() -> int:
	var alive := 0
	for enemy in enemies:
		if enemy.hp > 0.0:
			alive += 1
	return alive + spawn_queue.size()

## 1 at the house, 0.67 at the far spawn. Fire Rate stacks multiply both ends.
const AIM_FAR_SCALE := 0.67

func aimed_shots_per_second(player: PlayerState, weapon: WeaponData, target: EnemyState) -> float:
	var stacks := 1.0 + _stat_sum(player, UpgradeData.Stat.FIRE_RATE)
	return weapon.shots_per_second * aim_rate_scale(player, target) * stacks

func aim_rate_scale(player: PlayerState, target: EnemyState) -> float:
	if player == null or target == null:
		return 1.0
	var muzzle := muzzle_position(player)
	var dist := muzzle.distance_to(_body_center(target))
	var near_d := _aim_anchor(player, config.attack_line_y)
	var far_d := _aim_anchor(player, config.spawn_y)
	if far_d <= near_d + 1.0:
		return 1.0
	var t := clampf((dist - near_d) / (far_d - near_d), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(1.0, AIM_FAR_SCALE, t)

func _aim_anchor(player: PlayerState, feet_y: float) -> float:
	var height := 108.0 * config.depth_scale(feet_y)
	var center := Vector2(player.x, feet_y - height * 0.45)
	return muzzle_position(player).distance_to(center)

func muzzle_position(player: PlayerState) -> Vector2:
	return Vector2(
		player.x + config.muzzle_x,
		config.player_feet_y - config.player_height * config.muzzle_height_frac
	)

func body_height_of(enemy: EnemyState) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return 100.0
	return data.body_height * config.depth_scale(enemy.y)

func body_radius_of(enemy: EnemyState) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return 20.0
	return data.body_radius * config.depth_scale(enemy.y)

func snapshot() -> Dictionary:
	var player_rows: Array = []
	for player in players:
		player_rows.append(player.to_dict())
	var enemy_rows: Array = []
	for enemy in enemies:
		enemy_rows.append(enemy.to_dict())
	var shot_rows: Array = []
	for shot in projectiles:
		shot_rows.append(shot.to_dict())
	return {
		"phase": phase,
		"phase_time": phase_time,
		"wave_index": wave_index,
		"house_hp": house_hp,
		"kills": kills,
		"wave_size": wave_size,
		"wave_killed": wave_killed,
		"damage_to_house": damage_to_house,
		"spawn_timer": spawn_timer,
		"spawn_queue": spawn_queue.duplicate(),
		"next_enemy_id": next_enemy_id,
		"next_projectile_id": next_projectile_id,
		"rng_seed": rng.seed,
		"rng_state": rng.state,
		"level": level,
		"xp": xp,
		"pending_level_ups": pending_level_ups,
		"players": player_rows,
		"enemies": enemy_rows,
		"projectiles": shot_rows,
	}

func apply_snapshot(data: Dictionary) -> void:
	phase = int(data["phase"]) as Phase
	phase_time = float(data["phase_time"])
	wave_index = int(data["wave_index"])
	house_hp = float(data["house_hp"])
	kills = int(data["kills"])
	wave_size = int(data["wave_size"])
	wave_killed = int(data["wave_killed"])
	damage_to_house = float(data["damage_to_house"])
	spawn_timer = float(data["spawn_timer"])
	spawn_queue = []
	for entry in data["spawn_queue"]:
		spawn_queue.append(str(entry))
	next_enemy_id = int(data["next_enemy_id"])
	next_projectile_id = int(data["next_projectile_id"])
	rng.seed = int(data["rng_seed"])
	rng.state = int(data["rng_state"])
	level = int(data.get("level", 1))
	xp = float(data.get("xp", 0.0))
	pending_level_ups = int(data.get("pending_level_ups", 0))
	players = []
	for row in data["players"]:
		players.append(PlayerState.from_dict(row))
	enemies = []
	for row in data["enemies"]:
		enemies.append(EnemyState.from_dict(row))
	projectiles = []
	for row in data["projectiles"]:
		projectiles.append(ProjectileState.from_dict(row))
	events.clear()

func _enter_prep() -> void:
	phase = Phase.PREP
	phase_time = 0.0
	spawn_queue = []
	spawn_timer = 0.0
	events.append({"kind": "prep", "wave": wave_index + 1})

func _begin_combat() -> void:
	phase = Phase.COMBAT
	phase_time = 0.0
	var wave: WaveData = waves[wave_index]
	spawn_queue = _build_queue(wave)
	wave_size = spawn_queue.size()
	wave_killed = 0
	spawn_timer = 0.0
	events.append({"kind": "wave_started", "wave": wave_index + 1, "size": wave_size})

func _build_queue(wave: WaveData) -> Array[String]:
	var buckets: Array = []
	var lead: Array[String] = []
	for i in wave.enemy_ids.size():
		var type_id := str(wave.enemy_ids[i])
		var count := int(wave.enemy_counts[i]) if i < wave.enemy_counts.size() else 0
		count = _scaled_count(count)
		if count <= 0 or not enemy_defs.has(type_id):
			continue
		var bucket: Array[String] = []
		for _n in count:
			bucket.append(type_id)
		if type_id == wave.lead_with:
			lead = bucket
		else:
			buckets.append(bucket)
	_shuffle(buckets)
	var queue: Array[String] = []
	for type_id in lead:
		queue.append(type_id)
	var pending := true
	while pending:
		pending = false
		for bucket in buckets:
			if bucket.size() > 0:
				queue.append(bucket.pop_back())
				pending = true
	return queue

func _shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp

func _spawn(delta: float) -> void:
	if spawn_queue.is_empty():
		return
	var wave: WaveData = waves[wave_index]
	spawn_timer -= delta
	var guard := 0
	var cap := maxi(config.max_live_enemies, 1)
	while spawn_timer <= 0.0 and not spawn_queue.is_empty() and guard < 6:
		if _live_enemy_count() >= cap:
			# The interval already elapsed. Hold the next body until a slot
			# opens, without letting a long wait dump several at once.
			spawn_timer = 0.0
			return
		guard += 1
		_spawn_one(spawn_queue.pop_front())
		spawn_timer += wave.spawn_interval
	if spawn_timer < 0.0:
		spawn_timer = 0.0

func _live_enemy_count() -> int:
	var alive := 0
	for enemy in enemies:
		if enemy.hp > 0.0:
			alive += 1
	return alive

func _spawn_one(type_id: String) -> void:
	var data: EnemyData = enemy_defs.get(type_id)
	if data == null:
		return
	var enemy := EnemyState.new()
	enemy.id = next_enemy_id
	next_enemy_id += 1
	enemy.type_id = type_id
	enemy.x = _spawn_x()
	enemy.y = config.spawn_y
	enemy.hp = data.max_health * _health_multiplier() * _wave_health_scale()
	enemy.slot_x = _pick_slot_x()
	enemies.append(enemy)
	events.append({"kind": "spawned", "enemy_id": enemy.id, "type_id": type_id})

func _spawn_x() -> float:
	var chosen := rng.randf_range(config.spawn_x_min, config.spawn_x_max)
	for _attempt in 8:
		var candidate := rng.randf_range(config.spawn_x_min, config.spawn_x_max)
		var clear := true
		for enemy in enemies:
			if absf(enemy.x - candidate) < 72.0 and absf(enemy.y - config.spawn_y) < 90.0:
				clear = false
				break
		chosen = candidate
		if clear:
			break
	return chosen

func _pick_slot_x() -> float:
	var left := config.house_front_x_min
	var right := config.house_front_x_max
	if right <= left:
		return config.mansion_center_x
	var used: Array[float] = []
	for enemy in enemies:
		if enemy.slot_x >= left and enemy.slot_x <= right:
			used.append(enemy.slot_x)
	if used.is_empty():
		return rng.randf_range(left, right)
	used.sort()
	var best_gap := used[0] - left
	var best_x := left + best_gap * 0.5
	for i in used.size() - 1:
		var gap := used[i + 1] - used[i]
		if gap > best_gap:
			best_gap = gap
			best_x = used[i] + gap * 0.5
	var tail := right - used[used.size() - 1]
	if tail > best_gap:
		best_x = used[used.size() - 1] + tail * 0.5
	return clampf(best_x, left, right)

func _attack_goal(enemy: EnemyState, data: EnemyData) -> Vector2:
	var x := enemy.slot_x
	if x < config.house_front_x_min or x > config.house_front_x_max:
		x = clampf(enemy.x, config.house_front_x_min, config.house_front_x_max)
	var reach := maxf(data.attack_range, 0.0)
	var y := config.house_contact_y(x) + reach
	y = minf(y, config.spawn_y - 4.0)
	return Vector2(x, y)

func _impact_point(enemy: EnemyState, data: EnemyData) -> Vector2:
	var goal := _attack_goal(enemy, data)
	var contact_y := goal.y - maxf(data.attack_range, 0.0)
	# Strike the boards at chest height so the chips land on the wall, not the shoes.
	return Vector2(goal.x, contact_y - body_height_of(enemy) * 0.58)

func _move_enemies(delta: float) -> void:
	for enemy in enemies:
		if enemy.attacking or enemy.hp <= 0.0:
			continue
		var data: EnemyData = enemy_defs.get(enemy.type_id)
		if data == null or data.move_speed <= 0.0:
			continue
		var goal := _attack_goal(enemy, data)
		var y_left := enemy.y - goal.y
		var x_left := goal.x - enemy.x
		var step := data.move_speed * delta
		# Climb at full move_speed. Close the slot sideways over the same
		# climb so reaching the house does not add a long detour, and so they
		# are spread across the front when they get there.
		if y_left <= step:
			enemy.y = goal.y
			if absf(x_left) <= step:
				enemy.x = goal.x
				enemy.attacking = true
				enemy.attack_timer = data.attack_windup
				enemy.swing = maxf(data.attack_windup, 0.18)
			else:
				enemy.x += signf(x_left) * step
		else:
			enemy.y -= step
			enemy.x += x_left * (step / y_left)

func _enemy_attacks(delta: float) -> void:
	for enemy in enemies:
		if not enemy.attacking or enemy.hp <= 0.0:
			continue
		var data: EnemyData = enemy_defs.get(enemy.type_id)
		if data == null:
			continue
		enemy.swing = maxf(enemy.swing - delta, 0.0)
		enemy.attack_timer -= delta
		var wind := maxf(data.attack_windup, 0.0)
		if enemy.swing <= 0.0 and wind > 0.0 and enemy.attack_timer <= wind and enemy.attack_timer > 0.0:
			enemy.swing = enemy.attack_timer
		if enemy.attack_timer > 0.0:
			continue
		house_hp -= data.attack_damage
		damage_to_house += data.attack_damage
		var follow := clampf(data.attack_interval * 0.4, 0.16, 0.32)
		enemy.attack_timer = data.attack_interval
		enemy.swing = maxf(enemy.swing, follow)
		events.append({
			"kind": "house_hit",
			"damage": data.attack_damage,
			"enemy_id": enemy.id,
			"type_id": enemy.type_id,
			"pos": _impact_point(enemy, data),
		})

func _tick_players(delta: float, allow_fire: bool) -> void:
	var targets := {}
	for player in players:
		if not player.active:
			player.goal_x = player.x
			continue
		player.cooldown = maxf(player.cooldown - delta, 0.0)
		if player.priority_time > 0.0:
			player.priority_time = maxf(player.priority_time - delta, 0.0)
		targets[player.id] = target_for(player) if allow_fire else null
	var destinations := _destinations(targets, allow_fire)
	for player in players:
		if not player.active:
			continue
		var destination: float = float(destinations[player.id])
		player.goal_x = destination
		var move_speed := config.player_move_speed * (1.0 + _stat_sum(player, UpgradeData.Stat.MOVE_SPEED))
		player.x = move_toward(player.x, destination, move_speed * delta)
		player.x = clampf(player.x, config.walk_x_min, config.walk_x_max)
		var weapon: WeaponData = weapons.get(player.weapon_id)
		if weapon == null or weapon.shots_per_second <= 0.0:
			continue
		var target: EnemyState = targets.get(player.id)
		if target == null:
			player.no_target_time += delta
		else:
			player.no_target_time = 0.0
		if player.reload_left > 0.0:
			player.reload_left = maxf(player.reload_left - delta, 0.0)
			if player.reload_left > 0.0:
				continue
			_finish_reload(player, weapon)
		var mag := _magazine_size(weapon)
		if mag > 0 and player.ammo <= 0:
			_begin_reload(player, weapon)
			continue
		if mag > 0 and player.ammo < mag and player.no_target_time >= weapon.idle_reload_seconds:
			_begin_reload(player, weapon)
			continue
		if not allow_fire or target == null or player.cooldown > 0.0:
			continue
		var rate := aimed_shots_per_second(player, weapon, target)
		_fire(player, target, weapon)
		player.cooldown = 1.0 / maxf(rate, 0.01)
		if mag > 0:
			player.ammo -= 1
			if player.ammo <= 0:
				_begin_reload(player, weapon)

func _fire(player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	var muzzle := muzzle_position(player)
	var speed := weapon.projectile_speed * (1.0 + _stat_sum(player, UpgradeData.Stat.PROJECTILE_SPEED))
	var velocity := _aim_velocity(muzzle, target, speed)
	var shot := ProjectileState.new()
	shot.id = next_projectile_id
	next_projectile_id += 1
	shot.owner_id = player.id
	shot.x = muzzle.x
	shot.y = muzzle.y
	shot.origin_x = muzzle.x
	shot.origin_y = muzzle.y
	shot.vx = velocity.x
	shot.vy = velocity.y
	shot.damage = weapon.damage * (1.0 + _stat_sum(player, UpgradeData.Stat.DAMAGE))
	shot.pierce = int(round(_stat_sum(player, UpgradeData.Stat.PIERCE)))
	shot.max_range = weapon.max_range
	var crit_chance := clampf(_stat_sum(player, UpgradeData.Stat.CRIT_CHANCE), 0.0, 0.8)
	var crit := false
	if crit_chance > 0.0 and rng.randf() < crit_chance:
		var multiplier := 1.5
		if progression != null:
			multiplier = progression.base_crit_multiplier
		multiplier += _stat_sum(player, UpgradeData.Stat.CRIT_DAMAGE)
		shot.damage *= multiplier
		crit = true
	projectiles.append(shot)
	events.append({
		"kind": "shot",
		"player_id": player.id,
		"pos": muzzle,
		"dir": velocity,
		"crit": crit,
	})

func _approach_velocity(enemy: EnemyState) -> Vector2:
	if enemy.attacking or enemy.hp <= 0.0:
		return Vector2.ZERO
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null or data.move_speed <= 0.0:
		return Vector2.ZERO
	var goal := _attack_goal(enemy, data)
	var y_left := enemy.y - goal.y
	var x_left := goal.x - enemy.x
	if y_left <= 0.5:
		if absf(x_left) <= 0.5:
			return Vector2.ZERO
		return Vector2(signf(x_left) * data.move_speed, 0.0)
	return Vector2(x_left / y_left * data.move_speed, -data.move_speed)

func _aim_velocity(muzzle: Vector2, enemy: EnemyState, speed: float) -> Vector2:
	var center := _body_center(enemy)
	var travel := _approach_velocity(enemy)
	var to_target := center - muzzle
	var a := travel.dot(travel) - speed * speed
	var b := 2.0 * to_target.dot(travel)
	var c := to_target.dot(to_target)
	var lead_time := -1.0
	if absf(a) < 0.0001:
		if absf(b) > 0.0001:
			lead_time = -c / b
	else:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var root := sqrt(disc)
			var t1 := (-b - root) / (2.0 * a)
			var t2 := (-b + root) / (2.0 * a)
			if t1 > 0.001 and (t2 <= 0.001 or t1 < t2):
				lead_time = t1
			elif t2 > 0.001:
				lead_time = t2
	var aim := center
	if lead_time > 0.0 and lead_time < 2.0:
		aim = center + travel * lead_time
	var direction := aim - muzzle
	if direction.length_squared() < 0.001:
		direction = Vector2(0.0, 1.0)
	return direction.normalized() * speed

func _tick_projectiles(delta: float) -> void:
	var keep: Array[ProjectileState] = []
	for shot in projectiles:
		var previous := Vector2(shot.x, shot.y)
		shot.x += shot.vx * delta
		shot.y += shot.vy * delta
		shot.age += delta
		var hit := _projectile_hit(shot, previous)
		var leave := shot.age > 1.6 or shot.y > config.spawn_y + 80.0 or shot.y < -120.0
		leave = leave or shot.x < -120.0 or shot.x > 2100.0
		if shot.max_range > 0.0:
			var traveled := Vector2(shot.x - shot.origin_x, shot.y - shot.origin_y).length()
			if traveled >= shot.max_range:
				leave = true
		if not hit and not leave:
			keep.append(shot)
	projectiles = keep

func _projectile_hit(shot: ProjectileState, previous: Vector2) -> bool:
	var current := Vector2(shot.x, shot.y)
	var best: EnemyState = null
	var best_d := INF
	for enemy in enemies:
		if enemy.hp <= 0.0 or shot.hit_ids.has(enemy.id):
			continue
		var distance := _swept_distance(previous, current, enemy)
		var limit := config.projectile_hit_radius + body_radius_of(enemy) * 0.85
		if distance <= limit and distance < best_d:
			best_d = distance
			best = enemy
	if best == null:
		return false
	var guard := 0
	while best != null and guard < 8:
		guard += 1
		best.hp -= shot.damage
		shot.hit_ids.append(best.id)
		var killed := best.hp <= 0.0
		events.append({
			"kind": "hit",
			"enemy_id": best.id,
			"pos": current,
			"amount": shot.damage,
			"killed": killed,
		})
		if killed:
			best.hp = 0.0
			kills += 1
			wave_killed += 1
			_clear_priority(best.id)
			var gained := _grant_xp(best, shot.owner_id)
			events.append({
				"kind": "died",
				"enemy_id": best.id,
				"type_id": best.type_id,
				"pos": Vector2(best.x, best.y),
				"height": body_height_of(best),
				"xp": gained,
			})
		if shot.pierce <= 0:
			return true
		shot.pierce -= 1
		best = null
		best_d = INF
		for enemy in enemies:
			if enemy.hp <= 0.0 or shot.hit_ids.has(enemy.id):
				continue
			var distance := _swept_distance(previous, current, enemy)
			var limit := config.projectile_hit_radius + body_radius_of(enemy) * 0.85
			if distance <= limit and distance < best_d:
				best_d = distance
				best = enemy
	return false

func _swept_distance(start: Vector2, finish: Vector2, enemy: EnemyState) -> float:
	var best := INF
	for i in 5:
		var point := start.lerp(finish, float(i) / 4.0)
		best = minf(best, _distance_to_body(point, enemy))
	return best

func _distance_to_body(point: Vector2, enemy: EnemyState) -> float:
	var feet := Vector2(enemy.x, enemy.y)
	var head := Vector2(enemy.x, enemy.y - body_height_of(enemy))
	var span := head - feet
	var length_sq := span.length_squared()
	var t := 0.0
	if length_sq > 0.001:
		t = clampf((point - feet).dot(span) / length_sq, 0.0, 1.0)
	return point.distance_to(feet + span * t)

func _body_center(enemy: EnemyState) -> Vector2:
	return Vector2(enemy.x, enemy.y - body_height_of(enemy) * 0.45)

func _remove_dead() -> void:
	var keep: Array[EnemyState] = []
	for enemy in enemies:
		if enemy.hp > 0.0:
			keep.append(enemy)
	enemies = keep

## Credits the kill immediately. The HUD may draw the bar behind the real total
## while soul wisps are still in flight; that delay is presentation only.
func _grant_xp(enemy: EnemyState, owner_id: int) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return 0.0
	var owner := player_by_id(owner_id)
	var mult := 1.0
	if owner != null:
		mult += _stat_sum(owner, UpgradeData.Stat.XP_GAIN)
	var gained := data.xp_reward * mult
	xp += gained
	if progression == null:
		return gained
	while true:
		var need := progression.xp_to_reach(level + 1)
		if is_inf(need) or xp + 0.001 < need:
			break
		level += 1
		pending_level_ups += 1
	return gained

func _open_level_up_if_needed() -> bool:
	if pending_level_ups <= 0:
		return false
	var anyone := false
	for player in players:
		player.offer_ids = []
		player.reroll_available = false
		player.choosing = false
		player.resolved = false
		if not player.active:
			continue
		var offer := _roll_offer(player, [])
		if offer.is_empty():
			player.resolved = true
			continue
		player.offer_ids = offer
		player.reroll_available = true
		player.choosing = true
		anyone = true
	if not anyone:
		pending_level_ups = 0
		events.append({"kind": "level_skipped", "level": level})
		return false
	pending_level_ups -= 1
	phase = Phase.LEVEL_UP
	events.append({
		"kind": "level_up",
		"level": level,
		"waiting": _choosing_name_list(),
	})
	return true

## Marks a dropped or returning defender. A reconnect during a level-up still
## owes a card. A drop stops blocking the rest of the team.
func set_player_active(player_id: int, active: bool) -> void:
	var player := player_by_id(player_id)
	if player == null or player.active == active:
		if player != null and active and phase == Phase.LEVEL_UP and not player.resolved and not player.choosing:
			_offer_returning_player(player)
		return
	player.active = active
	if not active:
		player.choosing = false
		player.priority_time = 0.0
		player.priority_enemy_id = -1
		if phase == Phase.LEVEL_UP and not _someone_choosing():
			_resume_after_cards()
		return
	if phase == Phase.LEVEL_UP and not player.resolved:
		_offer_returning_player(player)

func choosing_names() -> PackedStringArray:
	var names := PackedStringArray()
	for entry in _choosing_name_list():
		names.append(str(entry))
	return names

func command_choose(player_id: int, index: int) -> bool:
	if phase != Phase.LEVEL_UP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or not player.choosing:
		return false
	if index < 0 or index >= player.offer_ids.size():
		return false
	var id := player.offer_ids[index]
	if not _apply_upgrade(player, id):
		return false
	player.choosing = false
	player.resolved = true
	player.reroll_available = false
	player.offer_ids = []
	events.append({
		"kind": "upgrade_picked",
		"id": id,
		"player_id": player.id,
		"stacks": int(player.stacks.get(id, 0)),
	})
	if not _someone_choosing():
		_resume_after_cards()
	return true

func command_reroll(player_id: int) -> bool:
	if phase != Phase.LEVEL_UP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or not player.choosing or not player.reroll_available:
		return false
	player.reroll_available = false
	var previous: Array = []
	for id in player.offer_ids:
		previous.append(id)
	player.offer_ids = _roll_offer(player, previous)
	events.append({
		"kind": "reroll",
		"player_id": player.id,
		"offer": player.offer_ids.duplicate(),
	})
	return true

func _offer_returning_player(player: PlayerState) -> void:
	var offer := _roll_offer(player, [])
	if offer.is_empty():
		player.resolved = true
		player.choosing = false
		player.offer_ids = []
		if not _someone_choosing():
			_resume_after_cards()
		return
	player.offer_ids = offer
	player.reroll_available = true
	player.choosing = true

func _someone_choosing() -> bool:
	for player in players:
		if player.active and player.choosing:
			return true
	return false

func _choosing_name_list() -> Array:
	var names: Array = []
	for player in players:
		if not player.active or not player.choosing:
			continue
		var label := player.display_name if player.display_name != "" else "Player %d" % player.id
		names.append(label)
	return names

func _resume_after_cards() -> void:
	for player in players:
		if not player.choosing:
			player.offer_ids = []
			player.reroll_available = false
	if _open_level_up_if_needed():
		return
	if house_hp <= 0.0:
		house_hp = 0.0
		phase = Phase.LOST
		projectiles.clear()
		events.append({"kind": "lost", "wave": wave_index + 1, "kills": kills})
		return
	if spawn_queue.is_empty() and enemies.is_empty():
		if wave_index >= waves.size() - 1:
			phase = Phase.WON
			projectiles.clear()
			events.append({"kind": "won", "kills": kills})
		else:
			wave_index += 1
			_enter_prep()
		return
	phase = Phase.COMBAT

func _apply_upgrade(player: PlayerState, id: String) -> bool:
	var data: UpgradeData = upgrades.get(id)
	if data == null:
		return false
	var have := int(player.stacks.get(id, 0))
	if have >= data.max_stacks:
		return false
	player.stacks[id] = have + 1
	if data.stat == UpgradeData.Stat.REPAIR:
		house_hp = minf(house_hp + data.amount, house_max())
	elif data.stat == UpgradeData.Stat.MAX_HP:
		house_hp = minf(house_hp + data.amount, house_max())
	return true

func _roll_offer(player: PlayerState, avoid: Array) -> Array[String]:
	var pool: Array = []
	for id in upgrades.keys():
		var data: UpgradeData = upgrades.get(id)
		if data == null:
			continue
		if int(player.stacks.get(id, 0)) < data.max_stacks:
			pool.append(str(id))
	pool.sort()
	_shuffle(pool)
	var fresh: Array[String] = []
	var held: Array[String] = []
	for id in pool:
		if avoid.has(id):
			held.append(id)
		else:
			fresh.append(id)
	var picked: Array[String] = []
	for id in fresh:
		if picked.size() >= 3:
			break
		picked.append(id)
	if picked.size() < 3:
		for id in held:
			if picked.size() >= 3:
				break
			picked.append(id)
	return picked

func _magazine_size(weapon: WeaponData) -> int:
	return maxi(weapon.magazine_size, 0)

func _reload_seconds(player: PlayerState, weapon: WeaponData) -> float:
	var faster := clampf(_stat_sum(player, UpgradeData.Stat.RELOAD_SPEED), 0.0, 0.65)
	return weapon.reload_seconds * (1.0 - faster)

func _begin_reload(player: PlayerState, weapon: WeaponData) -> void:
	if player.reload_left > 0.0 or _magazine_size(weapon) <= 0:
		return
	var duration := _reload_seconds(player, weapon)
	if duration <= 0.0:
		player.ammo = _magazine_size(weapon)
		return
	player.reload_duration = duration
	player.reload_left = duration
	events.append({"kind": "reload_started", "player_id": player.id})

func _finish_reload(player: PlayerState, weapon: WeaponData) -> void:
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = _magazine_size(weapon)
	player.no_target_time = 0.0
	events.append({"kind": "reload_finished", "player_id": player.id})

func _stat_sum(player: PlayerState, stat: UpgradeData.Stat) -> float:
	var total := 0.0
	if player == null:
		return 0.0
	for id in player.stacks.keys():
		var data: UpgradeData = upgrades.get(id)
		if data != null and data.stat == stat:
			total += data.amount * float(player.stacks[id])
	return total

func _quantity_multiplier() -> float:
	var extra := maxi(players.size() - 1, 0)
	return 1.0 + float(extra) * config.quantity_scale_per_extra_player

func _health_multiplier() -> float:
	var extra := maxi(players.size() - 1, 0)
	return 1.0 + float(extra) * config.health_scale_per_extra_player

func _wave_health_scale() -> float:
	if wave_index < 0 or wave_index >= waves.size():
		return 1.0
	var wave: WaveData = waves[wave_index]
	if wave.health_scale <= 0.0:
		return 1.0
	return wave.health_scale

func _scaled_count(count: int) -> int:
	if count <= 0:
		return 0
	return maxi(int(round(float(count) * _quantity_multiplier())), 1)

func _spread_x(index: int, count: int) -> float:
	if count <= 1:
		return config.walk_center()
	var left := config.walk_x_min + 28.0
	var right := config.walk_x_max - 28.0
	return lerpf(left, right, float(index) / float(count - 1))

func _player_index(player: PlayerState) -> int:
	for i in players.size():
		if players[i].id == player.id:
			return i
	return 0

func _home_x(player: PlayerState) -> float:
	return _spread_x(_player_index(player), players.size())

func _formation_offset(player: PlayerState) -> float:
	var count := players.size()
	if count <= 1:
		return 0.0
	var center := (float(count) - 1.0) * 0.5
	return (float(_player_index(player)) - center) * 170.0

func _destinations(targets: Dictionary, allow_fire: bool) -> Dictionary:
	var desired := {}
	var moving: Array[PlayerState] = []
	for player in players:
		if not player.active:
			desired[player.id] = player.x
			continue
		var dest := _home_x(player)
		if allow_fire:
			var target: EnemyState = targets.get(player.id)
			if target != null:
				dest = clampf(target.x + _formation_offset(player), config.walk_x_min, config.walk_x_max)
		desired[player.id] = dest
		moving.append(player)
	moving.sort_custom(func(a: PlayerState, b: PlayerState) -> bool:
		return float(desired[a.id]) < float(desired[b.id])
	)
	var gap := 140.0
	for i in range(1, moving.size()):
		var prev: float = float(desired[moving[i - 1].id])
		if float(desired[moving[i].id]) < prev + gap:
			desired[moving[i].id] = prev + gap
	if not moving.is_empty():
		var overflow: float = float(desired[moving[moving.size() - 1].id]) - config.walk_x_max
		if overflow > 0.0:
			for walker in moving:
				desired[walker.id] = desired[walker.id] - overflow
		for i in range(1, moving.size()):
			var left: float = float(desired[moving[i - 1].id])
			if float(desired[moving[i].id]) < left + gap:
				desired[moving[i].id] = left + gap
		for walker in moving:
			desired[walker.id] = clampf(float(desired[walker.id]), config.walk_x_min, config.walk_x_max)
	return desired

func _clear_priority(enemy_id: int) -> void:
	for player in players:
		if player.priority_enemy_id == enemy_id:
			player.priority_enemy_id = -1
			player.priority_time = 0.0
