extends RefCounted
class_name HordeGuns

## Censer, pumpkin launcher, and pipe organ. The view only draws what this file
## records. A client snapshot reproduces the same streams, lobs, and waves.
##
## The censer's 260px is measured down the hill from the porch. The muzzle sits
## on the roof, so the ray is that hill reach plus the roof-to-porch gap.
## Tesla, for comparison, is 52 damage, 2 arcs/s, 5 charge, and a 3.5s recharge.

const CENSER := "censer"
const PUMPKIN := "pumpkin"
const ORGAN := "organ"

const HILL_REACH := 260.0
const CHAIN_BONUS := 40.0
const CENSER_CONE := 6.0
const SWING_DEG := 32.0
const FUEL_PER_SEC := 15.0
const TICK_GAP := 0.2
const BURN_DPS := 4.0
const BURN_TIME := 2.0
const HOLY_DPS := 8.0
const HOLY_TIME := 3.0
const HAZE_TIME := 1.5
const HAZE_SLOW := 0.15
const HAZE_RADIUS := 58.0
const EMBER_SPEED := 220.0
const GHOST_TIME := 4.0
const GHOST_DPS := 6.0
const GHOST_SPEED := 86.0
const GHOST_REACH := 34.0
const SOUL_EVERY := 3

const SPLASH_RADIUS := 120.0
const BURST_BONUS := 15.0
const CLUSTER_DAMAGE := 20.0
const CLUSTER_RADIUS := 32.0
const SEED_DAMAGE := 8.0
const SEED_COUNT := 5
const SEED_SPEED := 280.0
const GIANT_EVERY := 4
const GIANT_RADIUS := 140.0
const SQUASH_DAMAGE := 30.0
const ROLL_TIME := 2.0
const ROLL_SPEED := 150.0
const GRIN_TIME := 2.0
const GRIN_SLOW := 0.20
const BOUNCE_DROP := 110.0

const ORGAN_CONE := 12.0
const ORGAN_PUSH := 36.0
const BASS_PUSH := 16.0
const FINALE_MULT := 1.5
const FINALE_PUSH := 24.0
const CHOIR_EVERY := 3
const CHOIR_SLOW := 0.30
const CHOIR_TIME := 1.5
const WOBBLE_TIME := 1.0
const DANCE_TIME := 0.8
const CHORD_PUSH := 64.0
const CHORD_STUN := 0.6
const CHORD_COOLDOWN := 8.0


static func handles(weapon: WeaponData) -> bool:
	return weapon != null and (weapon.id == CENSER or weapon.id == PUMPKIN or weapon.id == ORGAN)


static func reset(sim: GameSimulation) -> void:
	sim.horde_state = _blank()


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"burn": _copy_dict(src["burn"]),
		"haze": _copy_rows(src["haze"]),
		"embers": _copy_rows(src["embers"]),
		"ghosts": _copy_rows(src["ghosts"]),
		"grins": _copy_rows(src["grins"]),
		"pumpkins": _copy_rows(src["pumpkins"]),
		"seeds": _copy_rows(src["seeds"]),
		"rollers": _copy_rows(src["rollers"]),
		"flashes": _copy_rows(src["flashes"]),
		"stream": _copy_dict(src["stream"]),
		"wobble": _copy_dict(src["wobble"]),
		"dance": _copy_dict(src["dance"]),
		"fuel_acc": _copy_dict(src["fuel_acc"]),
		"tick_acc": _copy_dict(src["tick_acc"]),
		"shots": _copy_dict(src["shots"]),
		"burn_kills": _copy_dict(src["burn_kills"]),
		"chord_at": _copy_dict(src["chord_at"]),
		"burn_clock": float(src.get("burn_clock", 0.0)),
	}


static func apply(sim: GameSimulation, data: Dictionary) -> void:
	var blank := _blank()
	if data.is_empty():
		sim.horde_state = blank
		return
	for key in blank.keys():
		var value = data.get(key, blank[key])
		if value is Dictionary:
			blank[key] = _copy_dict(value)
		elif value is Array:
			blank[key] = _copy_rows(value)
		else:
			blank[key] = value
	sim.horde_state = blank


static func on_swap(sim: GameSimulation, player_id: int) -> void:
	var state := _state(sim)
	state["fuel_acc"].erase(str(player_id))
	state["tick_acc"].erase(str(player_id))
	state["stream"].erase(str(player_id))


static func burn_left(sim: GameSimulation, enemy: EnemyState) -> float:
	if enemy == null:
		return 0.0
	var row: Dictionary = _state(sim)["burn"].get(str(enemy.id), {})
	return float(row.get("t", 0.0))


static func dancing(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null:
		return false
	return float(_state(sim)["dance"].get(str(enemy.id), 0.0)) > 0.0


static func porch_count(sim: GameSimulation, player: PlayerState) -> int:
	var muzzle := sim.muzzle_position(player)
	var reach := censer_reach(sim, player)
	var count := 0
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if muzzle.distance_to(sim._body_center(enemy)) <= reach:
			count += 1
	return count


static func censer_reach(sim: GameSimulation, player: PlayerState) -> float:
	return _porch_gap(sim) + HILL_REACH + (CHAIN_BONUS if has_behavior(sim, player, CENSER, "long_chain") else 0.0)


static func tick_holder(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, delta: float, allow_fire: bool) -> void:
	var ghost := AbilityRules.spectral_on(player)
	if ghost and player.reload_left > 0.0:
		sim._finish_reload(player, weapon)
	if not ghost and player.reload_left > 0.0:
		player.reload_left = maxf(player.reload_left - delta, 0.0)
		if player.reload_left > 0.0:
			_state(sim)["stream"].erase(str(player.id))
			return
		sim._finish_reload(player, weapon)
	var mag := sim._magazine_size(player, weapon)
	if not ghost and mag > 0 and player.ammo <= 0:
		_state(sim)["stream"].erase(str(player.id))
		_begin_reload(sim, player, weapon)
		return
	if not ghost and mag > 0 and player.ammo < mag and target == null and player.no_target_time >= weapon.idle_reload_seconds:
		_state(sim)["stream"].erase(str(player.id))
		_begin_reload(sim, player, weapon)
		return
	if not allow_fire or player.swap_left > 0.0:
		_state(sim)["stream"].erase(str(player.id))
		return
	if weapon.id == CENSER:
		_tick_censer(sim, player, weapon, target, delta, ghost)
	elif weapon.id == PUMPKIN:
		_tick_pumpkin(sim, player, weapon, target, ghost)
	else:
		_tick_organ(sim, player, weapon, target, ghost)


static func tick_world(sim: GameSimulation, delta: float) -> void:
	_decay_status(sim, delta)
	_tick_burns(sim, delta)
	_tick_zones(sim, delta)
	_tick_embers(sim, delta)
	_tick_ghosts(sim, delta)
	_tick_pumpkins(sim, delta)
	_tick_seeds(sim, delta)
	_tick_rollers(sim, delta)
	_decay_flashes(sim, delta)


static func on_kill(sim: GameSimulation, enemy: EnemyState, _owner_id: int) -> void:
	if enemy == null:
		return
	var row: Dictionary = _state(sim)["burn"].get(str(enemy.id), {})
	if row.is_empty() or float(row.get("t", 0.0)) <= 0.0:
		return
	var owner := sim.player_by_id(int(row.get("owner", -1)))
	if owner == null:
		return
	if has_behavior(sim, owner, CENSER, "ghost_embers"):
		_spawn_ember(sim, enemy, owner.id)
	if has_behavior(sim, owner, CENSER, "procession"):
		var kills := int(_state(sim)["burn_kills"].get(str(owner.id), 0)) + 1
		_state(sim)["burn_kills"][str(owner.id)] = kills
		if kills % SOUL_EVERY == 0:
			_spawn_ghost(sim, enemy, owner.id)


static func has_behavior(sim: GameSimulation, player: PlayerState, weapon_id: String, behavior: String) -> bool:
	if player == null or behavior == "":
		return false
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = sim.weapon_upgrades.get(str(id))
		if data != null and data.weapon_id == weapon_id and data.behavior == behavior:
			return true
	return false


static func _tick_censer(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, delta: float, ghost: bool) -> void:
	var muzzle := sim.muzzle_position(player)
	var reach := censer_reach(sim, player)
	var aim := _aim_point(sim, muzzle, target, reach)
	if aim.is_empty():
		_state(sim)["stream"].erase(str(player.id))
		return
	var dir := (aim["at"] as Vector2) - muzzle
	if dir.length_squared() < 1.0:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	if has_behavior(sim, player, CENSER, "swinging"):
		dir = dir.rotated(sin(sim.match_time * 2.6 + float(player.id)) * deg_to_rad(SWING_DEG))
	var rate := _rate_mult(sim, player, weapon, target)
	var state := _state(sim)
	var fuel_key := str(player.id)
	var end_dist := clampf(muzzle.distance_to(aim["at"]), 36.0, reach)
	if not ghost:
		var fuel_acc := float(state["fuel_acc"].get(fuel_key, 0.0)) + delta * rate
		var whole := int(fuel_acc * FUEL_PER_SEC)
		fuel_acc -= float(whole) / FUEL_PER_SEC
		state["fuel_acc"][fuel_key] = fuel_acc
		player.ammo = maxi(player.ammo - mini(whole, player.ammo), 0)
	var tick_acc := float(state["tick_acc"].get(fuel_key, 0.0)) + delta * rate
	var guard := 0
	while tick_acc >= TICK_GAP and guard < 4:
		tick_acc -= TICK_GAP
		guard += 1
		_censer_tick(sim, player, weapon, muzzle, dir, reach)
	state["tick_acc"][fuel_key] = tick_acc
	state["stream"][fuel_key] = {
		"x": muzzle.x,
		"y": muzzle.y,
		"dx": dir.x,
		"dy": dir.y,
		"reach": reach,
		"end": end_dist,
		"life": 0.2,
		"swing": has_behavior(sim, player, CENSER, "swinging"),
	}
	if not ghost and player.ammo <= 0:
		_begin_reload(sim, player, weapon)


static func _censer_tick(sim: GameSimulation, player: PlayerState, weapon: WeaponData, muzzle: Vector2, dir: Vector2, reach: float) -> void:
	var profile := _burn_profile(sim, player)
	var rolled := _rolled_hit(sim, player, weapon)
	var amount := float(rolled["damage"])
	var hit := false
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if not _in_cone(sim, muzzle, dir, enemy, reach, CENSER_CONE):
			continue
		hit = true
		var at := sim._body_center(enemy)
		var before := enemy.hp
		sim.hurt_enemy(enemy, amount, player.id, at, CENSER, "", bool(rolled["crit"]))
		Masterworks.note_weapon_hit(sim, player, CENSER, enemy, before > 0.0 and enemy.hp <= 0.0)
		_ignite(sim, enemy, player.id, profile.x, profile.y)
		if has_behavior(sim, player, CENSER, "incense_haze"):
			_add_zone(sim, "haze", at, HAZE_RADIUS, HAZE_TIME, HAZE_SLOW)
	if has_behavior(sim, player, CENSER, "incense_haze"):
		var mid := muzzle + dir * minf(reach * 0.55, 180.0)
		_add_zone(sim, "haze", mid, HAZE_RADIUS, HAZE_TIME, HAZE_SLOW)
	_count_shot(player, hit, bool(rolled["crit"]))
	_push_flash(sim, {
		"kind": "stream",
		"x": muzzle.x,
		"y": muzzle.y,
		"dx": dir.x,
		"dy": dir.y,
		"reach": reach,
		"life": 0.16,
	})
	sim.events.append({"kind": "horde", "sound": "censer", "player_id": player.id})


static func _tick_pumpkin(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	if target == null or player.cooldown > 0.0:
		return
	var muzzle := sim.muzzle_position(player)
	var aim := _clump_aim(sim, target)
	if not target.attacking:
		var body: EnemyData = sim.enemy_defs.get(target.type_id)
		if body != null and body.move_speed > 0.0:
			var guess := clampf(muzzle.distance_to(aim) / 700.0, 0.38, 0.9)
			var climb := body.move_speed * sim._wave_speed_scale() * guess * 0.8
			aim.y = maxf(aim.y - climb, muzzle.y + 48.0)
	var dir := aim - muzzle
	if dir.length_squared() < 1.0:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var spread := deg_to_rad(sim.cone_degrees(player, target))
	if spread > 0.0:
		dir = dir.rotated(sim.aim_rng.randf_range(-spread, spread))
	var dist := muzzle.distance_to(aim)
	if weapon.max_range > 0.0:
		dist = minf(dist, weapon.max_range)
	var land := muzzle + dir * dist
	var shots := int(_state(sim)["shots"].get(str(player.id), 0)) + 1
	_state(sim)["shots"][str(player.id)] = shots
	var giant := has_behavior(sim, player, PUMPKIN, "great_pumpkin") and shots % GIANT_EVERY == 0
	var flight := clampf(dist / 700.0, 0.38, 0.9)
	var pumpkin_roll := _rolled_hit(sim, player, weapon)
	(_state(sim)["pumpkins"] as Array).append({
		"ox": muzzle.x,
		"oy": muzzle.y,
		"tx": land.x,
		"ty": land.y,
		"age": 0.0,
		"flight": flight,
		"h": clampf(dist * 0.38, 140.0, 260.0),
		"owner": player.id,
		"damage": float(pumpkin_roll["damage"]),
		"crit": bool(pumpkin_roll["crit"]),
		"radius": _splash_radius(sim, player),
		"bounce": has_behavior(sim, player, PUMPKIN, "bouncy") and not giant,
		"bounced": false,
		"giant": giant,
		"cluster": has_behavior(sim, player, PUMPKIN, "cluster"),
		"seeds": has_behavior(sim, player, PUMPKIN, "seeds"),
		"grin": has_behavior(sim, player, PUMPKIN, "grinning"),
	})
	_count_shot(player, false)
	player.cooldown = 1.0 / maxf(_rate_mult(sim, player, weapon, target) * weapon.shots_per_second, 0.05)
	if not ghost:
		player.ammo -= 1
		if player.ammo <= 0:
			_begin_reload(sim, player, weapon)
	_kick_bloom(sim, player, weapon)
	sim.events.append({"kind": "horde", "sound": "pumpkin", "player_id": player.id, "pos": muzzle})


static func _tick_organ(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	if target == null or player.cooldown > 0.0:
		return
	var muzzle := sim.muzzle_position(player)
	var aim := sim._body_center(target)
	var dir := aim - muzzle
	if dir.length_squared() < 1.0:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var spread := deg_to_rad(sim.cone_degrees(player, target))
	if spread > 0.0:
		dir = dir.rotated(sim.aim_rng.randf_range(-spread, spread))
	var notes := int(_state(sim)["shots"].get(str(player.id), 0)) + 1
	_state(sim)["shots"][str(player.id)] = notes
	var reach := weapon.max_range if weapon.max_range > 0.0 else 1100.0
	var push := ORGAN_PUSH + (BASS_PUSH if has_behavior(sim, player, ORGAN, "deep_bass") else 0.0)
	var organ_roll := _rolled_hit(sim, player, weapon)
	var amount := float(organ_roll["damage"])
	if has_behavior(sim, player, ORGAN, "grand_finale"):
		amount *= FINALE_MULT
		push += FINALE_PUSH
	var choir := has_behavior(sim, player, ORGAN, "choir") and notes % CHOIR_EVERY == 0
	var last := not ghost and player.ammo <= 1
	var chord := last and has_behavior(sim, player, ORGAN, "toccata") and _chord_ready(sim, player)
	var hit := false
	var tip := muzzle + dir * minf(muzzle.distance_to(aim), 640.0)
	var far := -1.0
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if not _in_cone(sim, muzzle, dir, enemy, reach, ORGAN_CONE):
			continue
		_organ_hit(sim, player, enemy, amount, push, choir, bool(organ_roll["crit"]))
		hit = true
		var along := (sim._body_center(enemy) - muzzle).dot(dir)
		if along > far:
			far = along
			tip = sim._body_center(enemy)
	if chord:
		_play_chord(sim, player)
	_count_shot(player, hit, bool(organ_roll["crit"]))
	player.cooldown = 1.0 / maxf(_rate_mult(sim, player, weapon, target) * weapon.shots_per_second, 0.05)
	if not ghost:
		player.ammo -= 1
		if player.ammo <= 0:
			_begin_reload(sim, player, weapon)
	_kick_bloom(sim, player, weapon)
	_push_flash(sim, {
		"kind": "chord" if chord else "wave",
		"x": muzzle.x,
		"y": muzzle.y,
		"tx": tip.x,
		"ty": tip.y,
		"dx": dir.x,
		"dy": dir.y,
		"life": 0.45 if chord else 0.28,
	})
	sim.events.append({
		"kind": "horde",
		"sound": "organ_chord" if chord else "organ",
		"player_id": player.id,
		"pos": muzzle,
	})


static func _organ_hit(sim: GameSimulation, player: PlayerState, enemy: EnemyState, amount: float, push: float, choir: bool, crit: bool = false) -> void:
	var before := enemy.hp
	sim.hurt_enemy(enemy, amount, player.id, sim._body_center(enemy), ORGAN, "", crit)
	Masterworks.note_weapon_hit(sim, player, ORGAN, enemy, before > 0.0 and enemy.hp <= 0.0)
	if enemy.hp <= 0.0:
		return
	_shove(sim, enemy, push)
	if has_behavior(sim, player, ORGAN, "off_key"):
		_state(sim)["wobble"][str(enemy.id)] = WOBBLE_TIME
	if choir:
		_apply_slow(enemy, CHOIR_SLOW, CHOIR_TIME)
	# Coffin bearers burst into fast skeletons, so this is the rank that stops that spill.
	if has_behavior(sim, player, ORGAN, "dancing") and enemy.type_id == "fast_skeleton":
		enemy.stun_left = maxf(enemy.stun_left, DANCE_TIME)
		_state(sim)["dance"][str(enemy.id)] = DANCE_TIME


static func _play_chord(sim: GameSimulation, player: PlayerState) -> void:
	_state(sim)["chord_at"][str(player.id)] = sim.match_time
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		_shove(sim, enemy, CHORD_PUSH)
		if enemy.hp > 0.0:
			enemy.stun_left = maxf(enemy.stun_left, CHORD_STUN)


static func _chord_ready(sim: GameSimulation, player: PlayerState) -> bool:
	var last := float(_state(sim)["chord_at"].get(str(player.id), -100.0))
	return sim.match_time - last >= CHORD_COOLDOWN


static func _tick_pumpkins(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["pumpkins"]:
		var item: Dictionary = row
		item["age"] = float(item["age"]) + delta
		if float(item["age"]) < float(item["flight"]):
			keep.append(item)
			continue
		var land := Vector2(float(item["tx"]), float(item["ty"]))
		if bool(item["bounce"]) and not bool(item["bounced"]):
			item["bounced"] = true
			item["ox"] = land.x
			item["oy"] = land.y
			item["tx"] = land.x
			item["ty"] = minf(land.y + BOUNCE_DROP, sim.config.spawn_y - 12.0)
			item["age"] = 0.0
			item["flight"] = 0.34
			item["h"] = 56.0
			keep.append(item)
			continue
		_explode_pumpkin(sim, item, land)
	_state(sim)["pumpkins"] = keep


static func _explode_pumpkin(sim: GameSimulation, item: Dictionary, land: Vector2) -> void:
	var owner := int(item["owner"])
	var radius := float(item["radius"])
	var damage := float(item["damage"])
	if bool(item["giant"]):
		(_state(sim)["rollers"] as Array).append({
			"x": land.x,
			"y": land.y,
			"life": ROLL_TIME,
			"owner": owner,
			"radius": GIANT_RADIUS,
			"splash": damage,
			"grin": bool(item["grin"]),
			"cluster": bool(item["cluster"]),
			"seeds": bool(item["seeds"]),
			"crit": bool(item.get("crit", false)),
			"hits": [],
		})
		_push_flash(sim, {"kind": "burst", "x": land.x, "y": land.y, "r": 48.0, "life": 0.35, "giant": true, "trail": _arc_trail(item)})
		return
	if _splash(sim, owner, land, radius, damage, PUMPKIN, bool(item.get("crit", false))):
		_note_connect(sim, owner, bool(item.get("crit", false)))
	if bool(item["grin"]):
		_add_zone(sim, "grins", land, radius, GRIN_TIME, GRIN_SLOW)
	if bool(item["cluster"]):
		_cluster(sim, owner, land)
	if bool(item["seeds"]):
		_spray_seeds(sim, owner, land)
	_push_flash(sim, {"kind": "burst", "x": land.x, "y": land.y, "r": radius, "life": 0.4, "giant": false, "trail": _arc_trail(item)})


static func _cluster(sim: GameSimulation, owner: int, land: Vector2) -> void:
	for i in 3:
		var angle := float(i) * TAU / 3.0 + 0.4
		var at := land + Vector2(cos(angle), sin(angle)) * 42.0
		_splash(sim, owner, at, CLUSTER_RADIUS, CLUSTER_DAMAGE, PUMPKIN)
		_push_flash(sim, {"kind": "burst", "x": at.x, "y": at.y, "r": CLUSTER_RADIUS, "life": 0.22, "giant": false})


static func _spray_seeds(sim: GameSimulation, owner: int, land: Vector2) -> void:
	for i in SEED_COUNT:
		var angle := -0.7 + float(i) * 0.35
		var dir := Vector2(sin(angle), cos(angle)).normalized()
		(_state(sim)["seeds"] as Array).append({
			"x": land.x,
			"y": land.y,
			"vx": dir.x * SEED_SPEED,
			"vy": dir.y * SEED_SPEED,
			"life": 0.42,
			"owner": owner,
			"hit": false,
		})


static func _tick_seeds(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["seeds"]:
		var seed: Dictionary = row
		if bool(seed["hit"]) or float(seed["life"]) <= 0.0:
			continue
		seed["life"] = float(seed["life"]) - delta
		seed["x"] = float(seed["x"]) + float(seed["vx"]) * delta
		seed["y"] = float(seed["y"]) + float(seed["vy"]) * delta
		var at := Vector2(float(seed["x"]), float(seed["y"]))
		for enemy in sim.enemies:
			if not _hostile(sim, enemy):
				continue
			if at.distance_to(sim._body_center(enemy)) > 22.0 + sim.body_radius_of(enemy) * 0.35:
				continue
			sim.hurt_enemy(enemy, SEED_DAMAGE, int(seed["owner"]), sim._body_center(enemy), PUMPKIN)
			seed["hit"] = true
			break
		if not bool(seed["hit"]) and float(seed["life"]) > 0.0:
			keep.append(seed)
	_state(sim)["seeds"] = keep


static func _tick_rollers(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["rollers"]:
		var roller: Dictionary = row
		roller["life"] = float(roller["life"]) - delta
		roller["y"] = minf(float(roller["y"]) + ROLL_SPEED * delta, sim.config.spawn_y - 16.0)
		var at := Vector2(float(roller["x"]), float(roller["y"]))
		var hits: Array = roller["hits"]
		for enemy in sim.enemies:
			if not _hostile(sim, enemy) or hits.has(enemy.id):
				continue
			if at.distance_to(sim._body_center(enemy)) > GIANT_RADIUS:
				continue
			hits.append(enemy.id)
			sim.hurt_enemy(enemy, SQUASH_DAMAGE, int(roller["owner"]), sim._body_center(enemy), PUMPKIN)
		if float(roller["life"]) > 0.0:
			keep.append(roller)
			continue
		_splash(sim, int(roller["owner"]), at, GIANT_RADIUS, float(roller["splash"]), PUMPKIN, bool(roller.get("crit", false)))
		if bool(roller["grin"]):
			_add_zone(sim, "grins", at, GIANT_RADIUS, GRIN_TIME, GRIN_SLOW)
		if bool(roller["cluster"]):
			_cluster(sim, int(roller["owner"]), at)
		if bool(roller["seeds"]):
			_spray_seeds(sim, int(roller["owner"]), at)
		_push_flash(sim, {"kind": "burst", "x": at.x, "y": at.y, "r": GIANT_RADIUS, "life": 0.4, "giant": true})
	_state(sim)["rollers"] = keep


static func _splash(sim: GameSimulation, owner: int, at: Vector2, radius: float, damage: float, weapon_id: String, crit: bool = false) -> bool:
	if damage <= 0.0:
		return false
	var hit := false
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if at.distance_to(sim._body_center(enemy)) > radius + sim.body_radius_of(enemy) * 0.25:
			continue
		hit = true
		sim.hurt_enemy(enemy, damage, owner, sim._body_center(enemy), weapon_id, "", crit)
	return hit


static func _tick_embers(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["embers"]:
		var ember: Dictionary = row
		var target := _nearest_enemy(sim, Vector2(float(ember["x"]), float(ember["y"])), -1)
		if target == null:
			continue
		var at := Vector2(float(ember["x"]), float(ember["y"]))
		var goal := sim._body_center(target)
		var step := EMBER_SPEED * delta
		if at.distance_to(goal) <= step + 8.0:
			var owner := sim.player_by_id(int(ember["owner"]))
			var profile := _burn_profile(sim, owner)
			_ignite(sim, target, int(ember["owner"]), profile.x, profile.y)
			continue
		var next := at.move_toward(goal, step)
		ember["x"] = next.x
		ember["y"] = next.y
		keep.append(ember)
	_state(sim)["embers"] = keep


static func _tick_ghosts(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	var floor_y := sim.config.spawn_y - 12.0
	for row in _state(sim)["ghosts"]:
		var ghost: Dictionary = row
		ghost["t"] = float(ghost["t"]) - delta
		if float(ghost["t"]) <= 0.0:
			continue
		ghost["y"] = minf(float(ghost["y"]) + GHOST_SPEED * delta, floor_y)
		var at := Vector2(float(ghost["x"]), float(ghost["y"]))
		for enemy in sim.enemies:
			if not _hostile(sim, enemy):
				continue
			if at.distance_to(Vector2(enemy.x, enemy.y)) > GHOST_REACH + sim.body_radius_of(enemy) * 0.4:
				continue
			_ignite(sim, enemy, int(ghost["owner"]), GHOST_DPS, 0.3)
		keep.append(ghost)
	_state(sim)["ghosts"] = keep


static func _tick_burns(sim: GameSimulation, delta: float) -> void:
	var state := _state(sim)
	var clock := float(state["burn_clock"]) + delta
	var pulse := false
	if clock >= TICK_GAP:
		clock -= TICK_GAP
		pulse = true
	state["burn_clock"] = clock
	var burn: Dictionary = state["burn"]
	var drop: Array[String] = []
	for id in burn.keys():
		var row: Dictionary = burn[id]
		row["t"] = float(row["t"]) - delta
		if float(row["t"]) <= 0.0:
			drop.append(str(id))
			continue
		if not pulse:
			continue
		var enemy := sim.enemy_by_id(int(id))
		if not _hostile(sim, enemy):
			continue
		var owner := int(row.get("owner", -1))
		var weapon_id := str(row.get("weapon", CENSER))
		sim.hurt_enemy(enemy, float(row["dps"]) * TICK_GAP, owner, sim._body_center(enemy), weapon_id)
	for id in drop:
		burn.erase(id)


static func _tick_zones(sim: GameSimulation, delta: float) -> void:
	for key in ["haze", "grins"]:
		var keep: Array = []
		for row in _state(sim)[key]:
			var zone: Dictionary = row
			zone["t"] = float(zone["t"]) - delta
			if float(zone["t"]) <= 0.0:
				continue
			var at := Vector2(float(zone["x"]), float(zone["y"]))
			var radius := float(zone["r"])
			var slow := float(zone["slow"])
			for enemy in sim.enemies:
				if not _hostile(sim, enemy):
					continue
				if at.distance_to(sim._body_center(enemy)) > radius:
					continue
				_apply_slow(enemy, slow, 0.25)
			keep.append(zone)
		_state(sim)[key] = keep


static func _decay_status(sim: GameSimulation, delta: float) -> void:
	for key in ["wobble", "dance"]:
		var table: Dictionary = _state(sim)[key]
		var drop: Array[String] = []
		for id in table.keys():
			table[id] = float(table[id]) - delta
			if float(table[id]) <= 0.0:
				drop.append(str(id))
		for id in drop:
			table.erase(id)
	for enemy in sim.enemies:
		var left := float(_state(sim)["wobble"].get(str(enemy.id), 0.0))
		if left <= 0.0 or enemy.hp <= 0.0:
			continue
		var sway := cos(sim.match_time * 15.7 + float(enemy.id)) * 250.0 * delta
		enemy.x = clampf(enemy.x + sway, 48.0, 1872.0)


static func _decay_flashes(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["flashes"]:
		var flash: Dictionary = row
		flash["life"] = float(flash["life"]) - delta
		if float(flash["life"]) > 0.0:
			keep.append(flash)
	_state(sim)["flashes"] = keep
	var streams: Dictionary = _state(sim)["stream"]
	var drop: Array[String] = []
	for id in streams.keys():
		var row: Dictionary = streams[id]
		row["life"] = float(row.get("life", 0.0)) - delta
		if float(row["life"]) <= 0.0:
			drop.append(str(id))
	for id in drop:
		streams.erase(id)


static func _ignite(sim: GameSimulation, enemy: EnemyState, owner: int, dps: float, time: float) -> void:
	if enemy == null or dps <= 0.0 or time <= 0.0:
		return
	var key := str(enemy.id)
	var row: Dictionary = _state(sim)["burn"].get(key, {})
	var next_dps := maxf(float(row.get("dps", 0.0)), dps)
	var next_t := maxf(float(row.get("t", 0.0)), time)
	var weapon_id := str(row.get("weapon", CENSER))
	_state(sim)["burn"][key] = {
		"t": next_t,
		"dps": next_dps,
		"owner": owner if row.is_empty() else int(row.get("owner", owner)),
		"weapon": weapon_id,
	}
	Rindwalker.relight(sim, enemy)


static func _burn_profile(sim: GameSimulation, player: PlayerState) -> Vector2:
	if has_behavior(sim, player, CENSER, "holy_fire"):
		return Vector2(HOLY_DPS, HOLY_TIME)
	return Vector2(BURN_DPS, BURN_TIME)


static func _spawn_ember(sim: GameSimulation, enemy: EnemyState, owner: int) -> void:
	var embers: Array = _state(sim)["embers"]
	if embers.size() >= 8:
		return
	embers.append({
		"x": enemy.x,
		"y": enemy.y - 30.0,
		"owner": owner,
	})


static func _spawn_ghost(sim: GameSimulation, enemy: EnemyState, owner: int) -> void:
	var ghosts: Array = _state(sim)["ghosts"]
	if ghosts.size() >= 4:
		return
	ghosts.append({
		"x": enemy.x,
		"y": enemy.y,
		"t": GHOST_TIME,
		"owner": owner,
	})


static func _add_zone(sim: GameSimulation, key: String, at: Vector2, radius: float, time: float, slow: float) -> void:
	var zones: Array = _state(sim)[key]
	for row in zones:
		var zone: Dictionary = row
		if Vector2(float(zone["x"]), float(zone["y"])).distance_to(at) < radius * 0.45:
			zone["t"] = maxf(float(zone["t"]), time)
			return
	if zones.size() >= 10:
		zones.pop_front()
	zones.append({"x": at.x, "y": at.y, "r": radius, "t": time, "slow": slow})


static func _push_flash(sim: GameSimulation, flash: Dictionary) -> void:
	var flashes: Array = _state(sim)["flashes"]
	if flashes.size() >= 24:
		flashes.pop_front()
	flashes.append(flash)


static func _shove(sim: GameSimulation, enemy: EnemyState, pixels: float) -> void:
	if pixels <= 0.0 or enemy == null:
		return
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	var goal_y := enemy.y
	if data != null:
		goal_y = sim._attack_goal(enemy, data).y
	enemy.y = minf(enemy.y + pixels, sim.config.spawn_y - 8.0)
	if enemy.y > goal_y + 6.0:
		enemy.attacking = false
		enemy.swing = 0.0


static func _apply_slow(enemy: EnemyState, amount: float, time: float) -> void:
	enemy.slow_amount = maxf(enemy.slow_amount, amount)
	enemy.slow_left = maxf(enemy.slow_left, time)


static func _clump_aim(sim: GameSimulation, target: EnemyState) -> Vector2:
	var best_at := sim._body_center(target)
	var best_count := 0
	var best_y := best_at.y
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		var at := sim._body_center(enemy)
		var count := 0
		var sum := Vector2.ZERO
		for other in sim.enemies:
			if not _hostile(sim, other):
				continue
			var other_at := sim._body_center(other)
			if at.distance_to(other_at) <= SPLASH_RADIUS:
				count += 1
				sum += other_at
		if count > best_count or (count == best_count and at.y < best_y):
			best_count = count
			best_y = at.y
			best_at = sum / float(maxi(count, 1))
	return best_at


static func _splash_radius(sim: GameSimulation, player: PlayerState) -> float:
	var radius := SPLASH_RADIUS
	if has_behavior(sim, player, PUMPKIN, "wider_burst"):
		radius += BURST_BONUS
	return radius


static func _aim_point(sim: GameSimulation, muzzle: Vector2, target: EnemyState, reach: float) -> Dictionary:
	if target != null and _hostile(sim, target) and muzzle.distance_to(sim._body_center(target)) <= reach:
		return {"at": sim._body_center(target)}
	var nearest := _nearest_in_reach(sim, muzzle, reach)
	if nearest == null:
		return {}
	return {"at": sim._body_center(nearest)}


static func _arc_trail(item: Dictionary) -> Array:
	var trail: Array = []
	var flight := maxf(float(item.get("flight", 0.4)), 0.05)
	var steps := 8
	for i in steps:
		var sample: Dictionary = item.duplicate()
		sample["age"] = flight * float(i) / float(steps - 1)
		var point := arc_point(sample)
		trail.append(point.x)
		trail.append(point.y)
	return trail


static func arc_point(row: Dictionary) -> Vector2:
	var flight := maxf(float(row.get("flight", 0.4)), 0.05)
	var u := clampf(float(row.get("age", 0.0)) / flight, 0.0, 1.0)
	var origin := Vector2(float(row.get("ox", 0.0)), float(row.get("oy", 0.0)))
	var land := Vector2(float(row.get("tx", 0.0)), float(row.get("ty", 0.0)))
	var pos := origin.lerp(land, u)
	pos.y -= sin(u * PI) * float(row.get("h", 80.0))
	return pos


static func _nearest_in_reach(sim: GameSimulation, muzzle: Vector2, reach: float) -> EnemyState:
	return _nearest_enemy(sim, muzzle, reach)


static func _nearest_enemy(sim: GameSimulation, origin: Vector2, reach: float) -> EnemyState:
	var best: EnemyState = null
	var best_d := INF
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		var dist := origin.distance_to(sim._body_center(enemy))
		if reach > 0.0 and dist > reach:
			continue
		if dist < best_d:
			best = enemy
			best_d = dist
	return best


static func _in_cone(sim: GameSimulation, muzzle: Vector2, dir: Vector2, enemy: EnemyState, reach: float, half_deg: float) -> bool:
	var center := sim._body_center(enemy)
	var to := center - muzzle
	var along := to.dot(dir)
	if along < -sim.body_radius_of(enemy) or along > reach:
		return false
	var limit := tan(deg_to_rad(half_deg)) * maxf(along, 1.0) + sim.body_radius_of(enemy) * 0.85
	var perp := (to - dir * along).length()
	return perp <= limit


static func _porch_gap(sim: GameSimulation) -> float:
	var muzzle_y := sim.config.player_feet_y - sim.config.player_height * 0.32
	var line := sim.config.attack_line_y
	var center_y := line - 108.0 * sim.config.depth_scale(line) * 0.45
	return maxf(center_y - muzzle_y, 0.0)


static func _rate_mult(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState) -> float:
	if target == null:
		return 1.0
	return sim.aimed_shots_per_second(player, weapon, target) / maxf(weapon.shots_per_second, 0.05)


static func _rolled_damage(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	return float(_rolled_hit(sim, player, weapon)["damage"])


static func _rolled_hit(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> Dictionary:
	var amount := weapon.damage * Gunfire.damage_factor(
		sim._stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	)
	if AbilityRules.spectral_on(player):
		amount *= float(AbilityRules.stats_for(sim, player).get("mult", 1.0))
	if weapon != null and weapon.id == ORGAN and has_behavior(sim, player, ORGAN, "toccata"):
		amount *= 1.20
	return Gunfire.roll_crit(sim, player, weapon, amount)


static func _reload_time(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	var seconds := sim._reload_seconds(player, weapon)
	if has_behavior(sim, player, weapon.id, "pumpkin_rack") or has_behavior(sim, player, weapon.id, "bellows"):
		seconds *= 0.9
	return seconds


static func _begin_reload(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	if player.reload_left > 0.0 or sim._magazine_size(player, weapon) <= 0:
		return
	var duration := _reload_time(sim, player, weapon)
	if duration <= 0.0:
		player.ammo = sim._magazine_size(player, weapon)
		return
	player.reload_duration = duration
	player.reload_left = duration
	sim.events.append({"kind": "reload_started", "player_id": player.id})


static func _kick_bloom(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var totals := Gunfire.accuracy_totals(player, weapon.id, sim.weapon_upgrades)
	var cap := Gunfire.bloom_cap(weapon, float(totals["cap_cut"]))
	player.bloom = minf(player.bloom + Gunfire.bloom_kick(weapon, float(totals["bloom_cut"])), cap)


static func _count_shot(player: PlayerState, connected: bool, crit: bool = false) -> void:
	player.stat_shots += 1
	if connected:
		player.stat_hits += 1
		if crit:
			player.stat_crits += 1


static func _note_connect(sim: GameSimulation, owner_id: int, crit: bool = false) -> void:
	var player := sim.player_by_id(owner_id)
	if player != null:
		player.stat_hits += 1
		if crit:
			player.stat_crits += 1


static func _hostile(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null or enemy.hp <= 0.0:
		return false
	if not sim._engageable(enemy) or sim.is_untargetable(enemy):
		return false
	var spare = sim.tesla_state.get("spare", {})
	if spare is Dictionary and (spare as Dictionary).has(str(enemy.id)):
		return false
	return true


static func _blank() -> Dictionary:
	return {
		"burn": {},
		"haze": [],
		"embers": [],
		"ghosts": [],
		"grins": [],
		"pumpkins": [],
		"seeds": [],
		"rollers": [],
		"flashes": [],
		"stream": {},
		"wobble": {},
		"dance": {},
		"fuel_acc": {},
		"tick_acc": {},
		"shots": {},
		"burn_kills": {},
		"chord_at": {},
		"burn_clock": 0.0,
	}


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.horde_state.is_empty() or not sim.horde_state.has("burn"):
		sim.horde_state = _blank()
		return sim.horde_state
	var blank := _blank()
	for key in blank.keys():
		if not sim.horde_state.has(key):
			sim.horde_state[key] = blank[key]
	return sim.horde_state


static func _copy_rows(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		if row is Dictionary:
			var copy: Dictionary = (row as Dictionary).duplicate()
			if copy.has("hits") and copy["hits"] is Array:
				copy["hits"] = (copy["hits"] as Array).duplicate()
			out.append(copy)
	return out


static func _copy_dict(src: Dictionary) -> Dictionary:
	var out := {}
	for id in src.keys():
		var value = src[id]
		if value is Dictionary:
			out[str(id)] = (value as Dictionary).duplicate()
		else:
			out[str(id)] = value
	return out
