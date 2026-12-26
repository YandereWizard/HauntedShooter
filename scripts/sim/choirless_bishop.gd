extends RefCounted
class_name ChoirlessBishop

## Chapel signature boss. The host owns phase, telegraph, choir aura, summons,
## and the shootable brass-note orbs. Clients only draw the snapshot.

const ID := "choirless_bishop"
const AURA_RADIUS := 180.0
const AURA_SPEED := 0.20
const AURA_KNOCK := 0.55
const BARRAGE_GAP := 5.5
const TELEGRAPH := 1.4
const SUMMON_GAP := 14.0
const NOTE_SPEED := 148.0
const NOTE_HP := 18.0
const NOTE_DAMAGE := 11.0
const NOTE_RADIUS := 16.0
const HOLD_P1 := 340.0
const HOLD_P2 := 210.0
const DRIFT := 10.0
const TOLL_STEP := 0.15
const TOLL_PUSH := 78.0
const BELFRY_STUN := 2.0
const FLASK_STRIP := 3.0
const BRITTLE_TIME := 3.0
const BRITTLE_TAKEN := 0.18
const CORE_CRIT := 0.25
const SPECTRAL_CORE := 1.28
const PHASE2_RATIO := 0.50
const LIFT := 12.0
const COIN_MIN := 85
const COIN_MAX := 110


static func is_bishop(enemy: EnemyState) -> bool:
	return enemy != null and enemy.type_id == ID


static func living(sim: GameSimulation) -> EnemyState:
	if sim == null:
		return null
	for enemy in sim.enemies:
		if enemy.hp > 0.0 and is_bishop(enemy):
			return enemy
	return null


static func arm(sim: GameSimulation, enemy: EnemyState) -> void:
	if not is_bishop(enemy):
		return
	enemy.bishop_phase = 1
	enemy.bishop_windup = 0.0
	enemy.bishop_barrage = 2.4
	enemy.bishop_summon = 4.0
	enemy.bishop_channel = 0.0
	enemy.bishop_toll_hp = 1.0
	enemy.choir_strip_left = 0.0
	enemy.brittle_left = 0.0
	sim.events.append({
		"kind": "bishop_spawn",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, enemy.y),
	})


static func snapshot(sim: GameSimulation) -> Dictionary:
	var notes: Array = []
	for row in sim.bishop_notes:
		notes.append((row as Dictionary).duplicate(true))
	return {
		"notes": notes,
		"next_note_id": sim.next_note_id,
	}


static func apply_snapshot(sim: GameSimulation, data: Dictionary) -> void:
	sim.bishop_notes = []
	sim.next_note_id = int(data.get("next_note_id", 1))
	for row in data.get("notes", []):
		if typeof(row) == TYPE_DICTIONARY:
			sim.bishop_notes.append((row as Dictionary).duplicate(true))


static func reset(sim: GameSimulation) -> void:
	sim.bishop_notes = []
	sim.next_note_id = 1


static func tick(sim: GameSimulation, delta: float) -> void:
	_tick_notes(sim, delta)
	var bishop := living(sim)
	if bishop == null:
		_clear_aura(sim)
		return
	if bishop.choir_strip_left > 0.0:
		bishop.choir_strip_left = maxf(bishop.choir_strip_left - delta, 0.0)
	if bishop.brittle_left > 0.0:
		bishop.brittle_left = maxf(bishop.brittle_left - delta, 0.0)
	_maybe_phase(sim, bishop)
	_tick_aura(sim, bishop)
	if bishop.stun_left > 0.0:
		bishop.bishop_windup = 0.0
		return
	_tick_move(sim, bishop, delta)
	_tick_barrage(sim, bishop, delta)
	_tick_summon(sim, bishop, delta)


static func on_hurt(sim: GameSimulation, enemy: EnemyState, amount: float, crit: bool) -> float:
	if enemy == null or amount <= 0.0:
		return amount
	if not is_bishop(enemy):
		return amount
	if enemy.brittle_left > 0.0:
		amount *= 1.0 + BRITTLE_TAKEN
	if enemy.bishop_phase >= 2 and crit:
		amount *= 1.0 + CORE_CRIT
	return amount


static func after_hurt(sim: GameSimulation, enemy: EnemyState) -> void:
	if not is_bishop(enemy) or enemy.hp <= 0.0:
		return
	_maybe_phase(sim, enemy)
	_maybe_toll(sim, enemy)


static func spectral_scale(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> float:
	if not is_bishop(enemy) or enemy.bishop_phase < 2:
		return 1.0
	var owner := sim.player_by_id(owner_id)
	if owner == null or not AbilityRules.spectral_on(owner):
		return 1.0
	return SPECTRAL_CORE


static func speed_scale(enemy: EnemyState) -> float:
	if enemy == null or enemy.choir_aura_left <= 0.0:
		return 1.0
	return 1.0 + AURA_SPEED


static func knock_scale(enemy: EnemyState) -> float:
	if enemy == null or enemy.choir_aura_left <= 0.0:
		return 1.0
	return AURA_KNOCK


static func on_belfry(sim: GameSimulation, enemy: EnemyState) -> void:
	if not is_bishop(enemy) or enemy.hp <= 0.0:
		return
	var cancelled := enemy.bishop_windup > 0.0
	enemy.bishop_windup = 0.0
	enemy.bishop_barrage = maxf(enemy.bishop_barrage, 1.6)
	enemy.stun_left = maxf(enemy.stun_left, BELFRY_STUN)
	enemy.attacking = false
	enemy.swing = 0.0
	sim.events.append({
		"kind": "bishop_stun",
		"enemy_id": enemy.id,
		"cancelled": cancelled,
		"pos": Vector2(enemy.x, enemy.y),
		"duration": BELFRY_STUN,
	})


static func on_flask(sim: GameSimulation, enemy: EnemyState) -> void:
	if not is_bishop(enemy) or enemy.hp <= 0.0:
		return
	enemy.brittle_left = maxf(enemy.brittle_left, BRITTLE_TIME)
	enemy.choir_strip_left = maxf(enemy.choir_strip_left, FLASK_STRIP)
	_clear_aura(sim)
	sim.events.append({
		"kind": "bishop_aura_strip",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, enemy.y),
		"duration": FLASK_STRIP,
	})


static func coins_for(sim: GameSimulation, data: EnemyData) -> int:
	var wave_bonus := maxi(sim.wave_index, 0) / 8
	var amount := float(COIN_MIN + wave_bonus)
	amount *= sim._wave_coin_mult()
	amount *= BloodMoon.coin_multiplier(sim.mutators)
	if not sim.mutators.is_empty():
		amount *= 1.08
	return clampi(int(round(amount)), COIN_MIN, COIN_MAX)


static func note_hit_by_shot(sim: GameSimulation, shot: ProjectileState, previous: Vector2) -> bool:
	if sim.bishop_notes.is_empty():
		return false
	var current := Vector2(shot.x, shot.y)
	var best := -1
	var best_d := INF
	for i in sim.bishop_notes.size():
		var note: Dictionary = sim.bishop_notes[i]
		if float(note.get("hp", 0.0)) <= 0.0:
			continue
		var at := Vector2(float(note["x"]), float(note["y"]))
		var dist := _segment_distance(previous, current, at)
		if dist <= NOTE_RADIUS + 10.0 and dist < best_d:
			best_d = dist
			best = i
	if best < 0:
		return false
	var row: Dictionary = sim.bishop_notes[best]
	row["hp"] = float(row.get("hp", NOTE_HP)) - maxf(shot.damage, 8.0)
	sim.bishop_notes[best] = row
	sim.events.append({
		"kind": "bishop_note_shot",
		"pos": Vector2(float(row["x"]), float(row["y"])),
		"killed": float(row["hp"]) <= 0.0,
	})
	if float(row["hp"]) <= 0.0:
		sim.bishop_notes.remove_at(best)
	return shot.pierce <= 0


static func _tick_move(sim: GameSimulation, bishop: EnemyState, delta: float) -> void:
	var hold := HOLD_P2 if bishop.bishop_phase >= 2 else HOLD_P1
	if bishop.quiet_time > 4.0:
		hold = maxf(hold - 36.0, HOLD_P2 - 20.0)
	var goal_y := sim.config.attack_line_y + hold
	var data: EnemyData = sim.enemy_defs.get(ID)
	var speed := (data.move_speed if data != null else 18.0) * sim._wave_speed_scale()
	if bishop.bishop_phase >= 2:
		speed *= 1.18
	var dy := goal_y - bishop.y
	if absf(dy) > 2.0:
		bishop.y += signf(dy) * minf(absf(dy), speed * delta)
	var goal_x := sim.config.mansion_center_x
	var dx := goal_x - bishop.x
	if absf(dx) > 4.0:
		bishop.x += signf(dx) * minf(absf(dx), speed * 0.55 * delta)
	bishop.attacking = bishop.bishop_windup > 0.0
	bishop.y = clampf(bishop.y, sim.config.attack_line_y + 120.0, sim.config.spawn_y - 8.0)


static func _tick_barrage(sim: GameSimulation, bishop: EnemyState, delta: float) -> void:
	if bishop.bishop_windup > 0.0:
		bishop.bishop_windup = maxf(bishop.bishop_windup - delta, 0.0)
		bishop.swing = bishop.bishop_windup
		if bishop.bishop_windup <= 0.0:
			_fire_notes(sim, bishop)
			bishop.bishop_barrage = BARRAGE_GAP
		return
	bishop.bishop_barrage = maxf(bishop.bishop_barrage - delta, 0.0)
	if bishop.bishop_barrage > 0.0:
		return
	bishop.bishop_windup = TELEGRAPH
	bishop.swing = TELEGRAPH
	bishop.attacking = true
	sim.events.append({
		"kind": "bishop_telegraph",
		"enemy_id": bishop.id,
		"pos": Vector2(bishop.x, bishop.y - sim.body_height_of(bishop) * 0.45),
		"duration": TELEGRAPH,
	})


static func _fire_notes(sim: GameSimulation, bishop: EnemyState) -> void:
	var count := 5 if bishop.bishop_phase >= 2 else 3
	var origin := Vector2(bishop.x, bishop.y - sim.body_height_of(bishop) * 0.42)
	var target := Vector2(sim.config.mansion_center_x, sim.config.attack_line_y + 18.0)
	var base := (target - origin).normalized()
	var spread := 0.10 if bishop.bishop_phase >= 2 else 0.16
	for i in count:
		var t := 0.0 if count == 1 else (float(i) / float(count - 1) - 0.5)
		var dir := base.rotated(t * spread * 2.0)
		sim.bishop_notes.append({
			"id": sim.next_note_id,
			"x": origin.x,
			"y": origin.y,
			"vx": dir.x * NOTE_SPEED,
			"vy": dir.y * NOTE_SPEED,
			"hp": NOTE_HP,
			"damage": NOTE_DAMAGE,
			"owner_id": bishop.id,
		})
		sim.next_note_id += 1
	sim.events.append({
		"kind": "bishop_blast",
		"enemy_id": bishop.id,
		"pos": origin,
		"count": count,
		"phase": bishop.bishop_phase,
	})


static func _tick_summon(sim: GameSimulation, bishop: EnemyState, delta: float) -> void:
	bishop.bishop_summon = maxf(bishop.bishop_summon - delta, 0.0)
	if bishop.bishop_summon > 0.0:
		return
	bishop.bishop_summon = SUMMON_GAP
	var rind := (bishop.id + int(sim.match_time)) % 2 == 1
	if rind and sim.enemy_defs.has("rindwalker"):
		_spawn_escort(sim, "rindwalker", bishop.x + 128.0, bishop.y + 18.0)
	else:
		_spawn_escort(sim, "fast_skeleton", bishop.x - 132.0, bishop.y + 22.0)
		_spawn_escort(sim, "fast_skeleton", bishop.x + 132.0, bishop.y + 22.0)
	sim.events.append({
		"kind": "bishop_summon",
		"enemy_id": bishop.id,
		"pos": Vector2(bishop.x, bishop.y),
		"rindwalker": rind,
	})


static func _spawn_escort(sim: GameSimulation, type_id: String, x: float, y: float) -> void:
	var data: EnemyData = sim.enemy_defs.get(type_id)
	if data == null:
		return
	var enemy := EnemyState.new()
	enemy.id = sim.next_enemy_id
	sim.next_enemy_id += 1
	enemy.type_id = type_id
	enemy.x = clampf(x, sim.config.spawn_x_min, sim.config.spawn_x_max)
	enemy.y = clampf(y, sim.config.attack_line_y + 40.0, sim.config.spawn_y - 8.0)
	enemy.hp = sim._spawn_hp(data, type_id)
	enemy.slot_x = enemy.x
	sim._arm_special(enemy)
	Rindwalker.arm(sim, enemy)
	sim.enemies.append(enemy)
	sim.bodies_spawned += 1
	sim.events.append({"kind": "spawned", "enemy_id": enemy.id, "type_id": type_id})


static func _tick_notes(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in sim.bishop_notes:
		row["x"] = float(row["x"]) + float(row["vx"]) * delta
		row["y"] = float(row["y"]) + float(row["vy"]) * delta
		if float(row.get("hp", 0.0)) <= 0.0:
			continue
		if float(row["y"]) <= sim.config.attack_line_y + 28.0:
			_note_strike(sim, row)
			continue
		if float(row["y"]) < -40.0 or float(row["x"]) < -80.0 or float(row["x"]) > 2000.0:
			continue
		keep.append(row)
	sim.bishop_notes = keep


static func _note_strike(sim: GameSimulation, row: Dictionary) -> void:
	var damage := float(row.get("damage", NOTE_DAMAGE))
	var at := Vector2(float(row["x"]), float(row["y"]))
	if sim._gate_up():
		sim._hurt_defense("gate", damage, at, ID)
	elif sim._boards_up():
		sim._hurt_defense("boards", damage, at, ID)
	else:
		sim.house_hp -= damage
		sim.damage_to_house += damage
		sim.events.append({
			"kind": "house_hit",
			"damage": damage,
			"enemy_id": int(row.get("owner_id", 0)),
			"type_id": ID,
			"pos": at,
		})
	sim.events.append({"kind": "bishop_note_hit", "pos": at, "damage": damage})


static func _tick_aura(sim: GameSimulation, bishop: EnemyState) -> void:
	var active := bishop.choir_strip_left <= 0.0
	var origin := Vector2(bishop.x, bishop.y)
	var radius_sq := AURA_RADIUS * AURA_RADIUS
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or is_bishop(enemy):
			continue
		var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
		if data != null and data.is_boss:
			enemy.choir_aura_left = 0.0
			continue
		if active and origin.distance_squared_to(Vector2(enemy.x, enemy.y)) <= radius_sq:
			enemy.choir_aura_left = 0.25
		else:
			enemy.choir_aura_left = 0.0


static func _clear_aura(sim: GameSimulation) -> void:
	for enemy in sim.enemies:
		enemy.choir_aura_left = 0.0


static func _maybe_phase(sim: GameSimulation, bishop: EnemyState) -> void:
	if bishop.bishop_phase >= 2:
		return
	var cap := sim._enemy_health_cap(bishop)
	if cap <= 0.0 or bishop.hp > cap * PHASE2_RATIO:
		return
	bishop.bishop_phase = 2
	bishop.bishop_toll_hp = bishop.hp / cap
	sim.events.append({
		"kind": "bishop_shatter",
		"enemy_id": bishop.id,
		"pos": Vector2(bishop.x, bishop.y),
		"phase": 2,
	})


static func _maybe_toll(sim: GameSimulation, bishop: EnemyState) -> void:
	if bishop.bishop_phase < 2:
		return
	var cap := sim._enemy_health_cap(bishop)
	if cap <= 0.0:
		return
	var ratio := bishop.hp / cap
	while bishop.bishop_toll_hp - ratio >= TOLL_STEP - 0.0001:
		bishop.bishop_toll_hp -= TOLL_STEP
		_shockwave(sim, bishop)


static func _shockwave(sim: GameSimulation, bishop: EnemyState) -> void:
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or is_bishop(enemy):
			continue
		enemy.y = maxf(enemy.y - TOLL_PUSH, sim.config.attack_line_y - 8.0)
		enemy.attacking = false
	sim.events.append({
		"kind": "bishop_toll",
		"enemy_id": bishop.id,
		"pos": Vector2(bishop.x, bishop.y),
		"radius": 220.0,
	})


static func _segment_distance(start: Vector2, finish: Vector2, point: Vector2) -> float:
	var span := finish - start
	var length_sq := span.length_squared()
	if length_sq <= 0.001:
		return start.distance_to(point)
	var t := clampf((point - start).dot(span) / length_sq, 0.0, 1.0)
	return (start + span * t).distance_to(point)
