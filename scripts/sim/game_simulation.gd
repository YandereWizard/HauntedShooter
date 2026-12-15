extends RefCounted
class_name GameSimulation

## Host-side match simulation. It has no nodes, no drawing, and no idea which
## participant is sitting at this machine. Views read the state (or a snapshot)
## and turn it into sprites. A later co-op milestone can tick this on the host
## and send [method snapshot] to clients.

enum Phase { PREP, COMBAT, WON, LOST }

const STEP_HINT := 1.0 / 60.0

var config: MatchConfig
var enemy_defs: Dictionary = {}
var weapons: Dictionary = {}
var waves: Array = []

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
	player_count: int = 1
) -> void:
	config = match_config
	enemy_defs = enemy_map
	weapons = weapon_map
	waves = wave_list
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
	var count := maxi(player_count, 1)
	for i in count:
		var player := PlayerState.new()
		player.id = i + 1
		player.x = config.walk_center()
		player.weapon_id = config.starting_weapon_id
		players.append(player)
	events.append({"kind": "prep", "wave": 1})

func tick(delta: float) -> void:
	if phase == Phase.WON or phase == Phase.LOST:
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
	if player == null or enemy == null or enemy.hp <= 0.0:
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
	while spawn_timer <= 0.0 and not spawn_queue.is_empty() and guard < 6:
		guard += 1
		_spawn_one(spawn_queue.pop_front())
		spawn_timer += wave.spawn_interval
	if spawn_timer < 0.0:
		spawn_timer = 0.0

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
	enemy.hp = data.max_health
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

func _move_enemies(delta: float) -> void:
	for enemy in enemies:
		if enemy.attacking or enemy.hp <= 0.0:
			continue
		var data: EnemyData = enemy_defs.get(enemy.type_id)
		if data == null:
			continue
		enemy.y -= data.move_speed * delta
		if enemy.y <= config.attack_line_y:
			enemy.y = config.attack_line_y
			enemy.attacking = true
			enemy.attack_timer = data.attack_windup

func _enemy_attacks(delta: float) -> void:
	for enemy in enemies:
		if not enemy.attacking or enemy.hp <= 0.0:
			continue
		enemy.attack_timer -= delta
		if enemy.attack_timer > 0.0:
			continue
		var data: EnemyData = enemy_defs.get(enemy.type_id)
		if data == null:
			continue
		house_hp -= data.attack_damage
		damage_to_house += data.attack_damage
		enemy.attack_timer = data.attack_interval
		events.append({
			"kind": "house_hit",
			"damage": data.attack_damage,
			"enemy_id": enemy.id,
			"pos": Vector2(enemy.x, enemy.y),
		})

func _tick_players(delta: float, allow_fire: bool) -> void:
	for player in players:
		player.cooldown = maxf(player.cooldown - delta, 0.0)
		if player.priority_time > 0.0:
			player.priority_time = maxf(player.priority_time - delta, 0.0)
		var target := target_for(player) if allow_fire else null
		var destination := config.walk_center()
		if target != null:
			destination = clampf(target.x, config.walk_x_min, config.walk_x_max)
		player.x = move_toward(player.x, destination, config.player_move_speed * delta)
		player.x = clampf(player.x, config.walk_x_min, config.walk_x_max)
		if not allow_fire or target == null or player.cooldown > 0.0:
			continue
		var weapon: WeaponData = weapons.get(player.weapon_id)
		if weapon == null or weapon.shots_per_second <= 0.0:
			continue
		_fire(player, target, weapon)
		player.cooldown = 1.0 / weapon.shots_per_second

func _fire(player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	var muzzle := muzzle_position(player)
	var velocity := _aim_velocity(muzzle, target, weapon.projectile_speed)
	var shot := ProjectileState.new()
	shot.id = next_projectile_id
	next_projectile_id += 1
	shot.owner_id = player.id
	shot.x = muzzle.x
	shot.y = muzzle.y
	shot.vx = velocity.x
	shot.vy = velocity.y
	shot.damage = weapon.damage
	projectiles.append(shot)
	events.append({
		"kind": "shot",
		"player_id": player.id,
		"pos": muzzle,
		"dir": velocity,
	})

func _aim_velocity(muzzle: Vector2, enemy: EnemyState, speed: float) -> Vector2:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	var center := _body_center(enemy)
	var travel := Vector2.ZERO
	if not enemy.attacking and data != null:
		travel = Vector2(0.0, -data.move_speed)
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
		var leave := shot.age > 1.8 or shot.y > config.spawn_y + 80.0 or shot.y < -120.0
		leave = leave or shot.x < -120.0 or shot.x > 2100.0
		if not hit and not leave:
			keep.append(shot)
	projectiles = keep

func _projectile_hit(shot: ProjectileState, previous: Vector2) -> bool:
	var current := Vector2(shot.x, shot.y)
	var best: EnemyState = null
	var best_d := INF
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		var distance := _swept_distance(previous, current, enemy)
		var limit := config.projectile_hit_radius + body_radius_of(enemy) * 0.85
		if distance <= limit and distance < best_d:
			best_d = distance
			best = enemy
	if best == null:
		return false
	best.hp -= shot.damage
	var killed := best.hp <= 0.0
	events.append({
		"kind": "hit",
		"enemy_id": best.id,
		"pos": current,
		"killed": killed,
	})
	if killed:
		best.hp = 0.0
		kills += 1
		wave_killed += 1
		_clear_priority(best.id)
		events.append({
			"kind": "died",
			"enemy_id": best.id,
			"type_id": best.type_id,
			"pos": Vector2(best.x, best.y),
		})
	return true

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

func _clear_priority(enemy_id: int) -> void:
	for player in players:
		if player.priority_enemy_id == enemy_id:
			player.priority_enemy_id = -1
			player.priority_time = 0.0
