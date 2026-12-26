extends RefCounted
class_name TeslaGun

## Hitscan coil gun. The simulation resolves the arc, the chain, and every
## path behavior. The view only draws the jagged beams from the event, so a
## client snapshot reproduces the same bolts.
## Survivors are not enemies, and anything in the spare set (friendlies) is skipped.

const WEAPON_ID := "tesla"
const AIM_WEDGE_DEGREES := 10.0
const CHAIN_EXTRA := 2
const CHAIN_RANGE := 140.0
const WELDER_RANGE := 1.3
const FALLOFF: Array[float] = [1.0, 0.7, 0.5, 0.4]
const CHARGE_MAX := 1.0
const DUMP_COST := 2
const DUMP_MULT := 2.5
const DUMP_RADIUS := 120.0
const DUMP_HOP := 0.7
const BALL_EVERY := 5
const BALL_LIFE := 3.0
const BALL_DPS := 10.0
const BALL_SPEED := 110.0
const BALL_RADIUS := 28.0
const OVERLOAD_EVERY := 5
const OVERLOAD_HITS := 8
const SKY_DAMAGE := 60.0
const SKY_RADIUS := 60.0
const FRANKEN_CHANCE := 0.2
const FRANKEN_LIFE := 3.0
const FRANKEN_DAMAGE := 15.0
const FRANKEN_REACH := 72.0
const FRANKEN_GAP := 0.7
const FRANKEN_SPEED := 78.0
const HAIR_PAUSE := 0.2
const HEAVY_STUN := 0.4
const CONDUCT_TIME := 2.0
const CONDUCT_BONUS := 0.08
const ARC_FADE := 0.12
const BOLT_VARIANTS := 3
const BOLT_SEGMENTS := 6


static func handles(weapon: WeaponData) -> bool:
	return weapon != null and weapon.id == WEAPON_ID


static func reset(sim: GameSimulation) -> void:
	sim.tesla_state = _blank()


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"charge": (src["charge"] as Dictionary).duplicate(),
		"arcs": (src["arcs"] as Dictionary).duplicate(),
		"balls": _copy_rows(src["balls"]),
		"pals": _copy_rows(src["pals"]),
		"zap": _copy_zap(src["zap"]),
		"frazzle": (src["frazzle"] as Dictionary).duplicate(),
		"spare": (src["spare"] as Dictionary).duplicate(),
		"next_pal": int(src["next_pal"]),
	}


static func apply(sim: GameSimulation, data: Dictionary) -> void:
	var blank := _blank()
	if data.is_empty():
		sim.tesla_state = blank
		return
	blank["charge"] = (data.get("charge", {}) as Dictionary).duplicate()
	blank["arcs"] = (data.get("arcs", {}) as Dictionary).duplicate()
	blank["balls"] = _copy_rows(data.get("balls", []))
	blank["pals"] = _copy_rows(data.get("pals", []))
	blank["zap"] = _copy_zap(data.get("zap", {}))
	blank["frazzle"] = (data.get("frazzle", {}) as Dictionary).duplicate()
	blank["spare"] = (data.get("spare", {}) as Dictionary).duplicate()
	blank["next_pal"] = int(data.get("next_pal", 1))
	sim.tesla_state = blank


static func clear_charge(sim: GameSimulation, player_id: int) -> void:
	(_state(sim)["charge"] as Dictionary).erase(str(player_id))


static func set_charge(sim: GameSimulation, player_id: int, seconds: float) -> void:
	_state(sim)["charge"][str(player_id)] = clampf(seconds, 0.0, CHARGE_MAX)


static func set_arcs(sim: GameSimulation, player_id: int, count: int) -> void:
	_state(sim)["arcs"][str(player_id)] = maxi(count, 0)


static func charge_ratio(sim: GameSimulation, player_id: int) -> float:
	return clampf(float(_state(sim)["charge"].get(str(player_id), 0.0)) / CHARGE_MAX, 0.0, 1.0)


static func frazzle_left(sim: GameSimulation, enemy: EnemyState) -> float:
	if enemy == null:
		return 0.0
	return float(_state(sim)["frazzle"].get(str(enemy.id), 0.0))


## White-alpha 0 means the enemy view keeps its own tint.
static func sprite_tint(sim: GameSimulation, enemy: EnemyState) -> Color:
	if frazzle_left(sim, enemy) > 0.0:
		return Color(1.45, 1.75, 0.72, 1.0)
	var row: Dictionary = _state(sim)["zap"].get(str(enemy.id), {})
	if not row.is_empty() and float(row.get("t", 0.0)) > 0.0:
		return Color(0.55, 0.78, 1.6, 1.0)
	return Color(0, 0, 0, 0)


static func taken_multiplier(sim: GameSimulation, enemy: EnemyState, attacker_id: int = -1) -> float:
	if enemy == null:
		return 1.0
	var row: Dictionary = _state(sim)["zap"].get(str(enemy.id), {})
	if row.is_empty() or float(row.get("t", 0.0)) <= 0.0:
		return 1.0
	return 1.0


static func spare(sim: GameSimulation, enemy_id: int) -> void:
	_state(sim)["spare"][str(enemy_id)] = true


static func balls(sim: GameSimulation) -> Array:
	return _state(sim)["balls"]


static func pals(sim: GameSimulation) -> Array:
	return _state(sim)["pals"]


static func has_behavior(sim: GameSimulation, player: PlayerState, behavior: String) -> bool:
	if player == null or behavior == "":
		return false
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = sim.weapon_upgrades.get(str(id))
		if data != null and data.weapon_id == WEAPON_ID and data.behavior == behavior:
			return true
	return false


static func tick_holder(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, delta: float, allow_fire: bool) -> void:
	var ghost := AbilityRules.spectral_on(player)
	if ghost and player.reload_left > 0.0:
		sim._finish_reload(player, weapon)
	if not ghost and player.reload_left > 0.0:
		player.reload_left = maxf(player.reload_left - delta, 0.0)
		if player.reload_left > 0.0:
			clear_charge(sim, player.id)
			return
		sim._finish_reload(player, weapon)
	var mag := sim._magazine_size(player, weapon)
	if not ghost and mag > 0 and player.ammo <= 0:
		clear_charge(sim, player.id)
		sim._begin_reload(player, weapon)
		return
	if not ghost and mag > 0 and player.ammo < mag and target == null and player.no_target_time >= weapon.idle_reload_seconds:
		clear_charge(sim, player.id)
		sim._begin_reload(player, weapon)
		return
	if not allow_fire:
		clear_charge(sim, player.id)
		return
	if target == null:
		_release_if_held(sim, player, weapon)
		return
	var charging := float(_state(sim)["charge"].get(str(player.id), 0.0)) > 0.0
	if player.cooldown > 0.0 and not charging:
		return
	if _wants_dump(sim, player) and (ghost or player.ammo >= DUMP_COST):
		var charge := float(_state(sim)["charge"].get(str(player.id), 0.0)) + delta
		if charge >= CHARGE_MAX:
			_fire_arc(sim, player, weapon, target, CHARGE_MAX, true)
		else:
			set_charge(sim, player.id, charge)
		return
	clear_charge(sim, player.id)
	_fire_arc(sim, player, weapon, target, 0.0, false)


static func tick_world(sim: GameSimulation, delta: float) -> void:
	_decay_marks(sim, delta)
	_tick_balls(sim, delta)
	_tick_pals(sim, delta)


static func on_recharged(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	if not handles(weapon) or player == null or not has_behavior(sim, player, "its_alive"):
		return
	var target := _closest_to_house(sim)
	if target == null:
		return
	var center := sim._body_center(target)
	var hit_ids: Array[int] = []
	for enemy in sim.enemies:
		if not _can_zap(sim, enemy):
			continue
		if sim._body_center(enemy).distance_to(center) > SKY_RADIUS:
			continue
		hit_ids.append(enemy.id)
		sim.hurt_enemy(enemy, SKY_DAMAGE, player.id, sim._body_center(enemy), WEAPON_ID)
	sim.events.append({
		"kind": "tesla_sky",
		"player_id": player.id,
		"pos": center,
		"top": Vector2(center.x, 36.0),
		"hits": hit_ids.size(),
		"sound": "thunder",
		"fade": 0.28,
	})


static func on_kill(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	if enemy == null or int(_state(sim).get("arc_owner", -1)) != owner_id:
		return
	var player := sim.player_by_id(owner_id)
	if player == null or not has_behavior(sim, player, "frankenstein"):
		return
	Masterworks.note_frank_kill(sim, player)
	if sim.rng.randf() > FRANKEN_CHANCE:
		return
	var pals: Array = _state(sim)["pals"]
	var next := int(_state(sim)["next_pal"])
	_state(sim)["next_pal"] = next + 1
	pals.append({
		"id": next,
		"x": enemy.x,
		"y": enemy.y,
		"life": FRANKEN_LIFE,
		"punch": 0.25,
		"owner": owner_id,
		"type": "regular_zombie",
	})


static func _fire_arc(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, charge: float, dumping: bool) -> void:
	var muzzle := sim.muzzle_position(player)
	var aim_center := sim._body_center(target)
	var aim_dir := aim_center - muzzle
	if aim_dir.length_squared() < 0.001:
		aim_dir = Vector2.DOWN
	else:
		aim_dir = aim_dir.normalized()
	var snapped := _auto_target(sim, muzzle, aim_dir, target)
	var dir := sim._body_center(snapped) - muzzle
	if dir.length_squared() < 0.001:
		dir = aim_dir
	else:
		dir = dir.normalized()
	var spread := deg_to_rad(sim.cone_degrees(player, snapped))
	if spread > 0.0:
		dir = dir.rotated(sim.aim_rng.randf_range(-spread, spread))
	var arc_n := int(_state(sim)["arcs"].get(str(player.id), 0)) + 1
	_state(sim)["arcs"][str(player.id)] = arc_n
	var overload := has_behavior(sim, player, "superconductor") and arc_n % OVERLOAD_EVERY == 0
	var drop_ball := has_behavior(sim, player, "ball_lightning") and arc_n % BALL_EVERY == 0
	var full := has_behavior(sim, player, "superconductor")
	var welder := has_behavior(sim, player, "arc_welder")
	var reach := CHAIN_RANGE * (WELDER_RANGE if welder else 1.0)
	var extra := CHAIN_EXTRA + (1 if welder else 0)
	if overload:
		extra = OVERLOAD_HITS - 1
	var rolled := _rolled_damage(sim, player, weapon)
	var base := float(rolled["damage"])
	var dump_mult := 1.0
	if dumping:
		dump_mult = lerpf(1.0, DUMP_MULT, clampf(charge / CHARGE_MAX, 0.0, 1.0))
	var first := _ray_hit(sim, muzzle, dir, weapon.max_range)
	var links: Array = []
	var hit_ids: Array[int] = []
	_state(sim)["arc_owner"] = player.id
	if first != null:
		var point := sim._body_center(first)
		links.append([muzzle, point])
		_zap(sim, player, first, base * dump_mult * _falloff(0, full), point, bool(rolled["crit"]))
		hit_ids.append(first.id)
		if drop_ball:
			(_state(sim)["balls"] as Array).append({
				"x": point.x,
				"y": point.y,
				"life": BALL_LIFE,
				"owner": player.id,
			})
		if dumping:
			_dump_chain(sim, player, first, base * dump_mult, full, overload, reach, hit_ids, links, bool(rolled["crit"]))
		else:
			_hop_chain(sim, player, first, base * dump_mult, full, extra, reach, hit_ids, links, bool(rolled["crit"]))
	else:
		var tip := muzzle + dir * (weapon.max_range if weapon.max_range > 0.0 else 720.0)
		links.append([muzzle, tip])
		if drop_ball:
			(_state(sim)["balls"] as Array).append({
				"x": tip.x,
				"y": tip.y,
				"life": BALL_LIFE,
				"owner": player.id,
			})
	_state(sim)["arc_owner"] = -1
	clear_charge(sim, player.id)
	var ghost := AbilityRules.spectral_on(player)
	var rate := sim.aimed_shots_per_second(player, weapon, target)
	player.cooldown = 0.05 if dumping else 1.0 / maxf(rate, 0.01)
	player.stat_shots += 1
	if first != null:
		sim.note_connected_shot(player.id, bool(rolled["crit"]))
	if not ghost:
		var cost := DUMP_COST if dumping else 1
		player.ammo -= cost
		if player.ammo <= 0:
			sim._begin_reload(player, weapon)
	var totals := Gunfire.accuracy_totals(player, weapon.id, sim.weapon_upgrades)
	var cap := Gunfire.bloom_cap(weapon, float(totals["cap_cut"]))
	player.bloom = minf(player.bloom + Gunfire.bloom_kick(weapon, float(totals["bloom_cut"])), cap)
	var frames: Array = []
	var amp := 64.0 if overload else (52.0 if dumping else 44.0)
	for _variant in BOLT_VARIANTS:
		var drawn: Array = []
		for link in links:
			drawn.append(_jag(sim.aim_rng, link[0], link[1], amp))
		frames.append(drawn)
	sim.events.append({
		"kind": "tesla_arc",
		"player_id": player.id,
		"frames": frames,
		"thick": dumping,
		"overload": overload,
		"hits": hit_ids.size(),
		"sound": "thunder" if overload else "zap",
		"fade": ARC_FADE,
		"crit": bool(rolled["crit"]),
		"headshot": bool(rolled["crit"]),
	})


static func _dump_chain(sim: GameSimulation, player: PlayerState, first: EnemyState, boosted: float, full: bool, overload: bool, reach: float, hit_ids: Array[int], links: Array, crit: bool = false) -> void:
	var origin := sim._body_center(first)
	var near: Array = []
	for enemy in sim.enemies:
		if not _can_zap(sim, enemy) or hit_ids.has(enemy.id):
			continue
		var center := sim._body_center(enemy)
		var dist := origin.distance_to(center)
		if dist <= DUMP_RADIUS:
			near.append({"enemy": enemy, "dist": dist, "center": center})
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(float(a["dist"]) - float(b["dist"])) > 0.01:
			return float(a["dist"]) < float(b["dist"])
		return (a["enemy"] as EnemyState).id < (b["enemy"] as EnemyState).id
	)
	for row in near:
		var enemy: EnemyState = row["enemy"]
		var center: Vector2 = row["center"]
		var hop := 1.0 if full else DUMP_HOP
		links.append([origin, center])
		_zap(sim, player, enemy, boosted * hop, center, crit)
		hit_ids.append(enemy.id)
	if not overload:
		return
	var guard := 0
	while hit_ids.size() < OVERLOAD_HITS and guard < OVERLOAD_HITS:
		guard += 1
		var nxt := _nearest_from(sim, origin, hit_ids, reach)
		if nxt == null:
			break
		var center := sim._body_center(nxt)
		links.append([origin, center])
		_zap(sim, player, nxt, boosted * (1.0 if full else DUMP_HOP), center, crit)
		hit_ids.append(nxt.id)


static func _hop_chain(sim: GameSimulation, player: PlayerState, first: EnemyState, base: float, full: bool, extra: int, reach: float, hit_ids: Array[int], links: Array, crit: bool = false) -> void:
	var current := first
	for hop in extra:
		var nxt := _nearest_from(sim, sim._body_center(current), hit_ids, reach)
		if nxt == null:
			break
		var center := sim._body_center(nxt)
		links.append([sim._body_center(current), center])
		_zap(sim, player, nxt, base * _falloff(hop + 1, full), center, crit)
		hit_ids.append(nxt.id)
		current = nxt


static func _zap(sim: GameSimulation, player: PlayerState, enemy: EnemyState, amount: float, at: Vector2, crit: bool = false) -> void:
	if has_behavior(sim, player, "static_hair"):
		_state(sim)["frazzle"][str(enemy.id)] = HAIR_PAUSE
		enemy.stun_left = maxf(enemy.stun_left, HAIR_PAUSE)
	if has_behavior(sim, player, "static_hair") and enemy.type_id == "heavy_zombie":
		enemy.stun_left = maxf(enemy.stun_left, HEAVY_STUN)
	if has_behavior(sim, player, "conductive"):
		_state(sim)["zap"][str(enemy.id)] = {"t": CONDUCT_TIME, "amt": CONDUCT_BONUS, "owner": player.id}
		StatusRules.mark_status(sim, enemy, "charged", CONDUCT_TIME, player)
	var extra_hop := StatusRules.combo_ready(sim, enemy, "conduct") and float(StatusRules.row(sim, enemy).get("charged", 0.0)) > 0.0 and enemy.slow_left > 0.0
	if extra_hop:
		StatusRules.consume_combo(sim, enemy, "conduct")
		sim.events.append({"kind": "combo", "id": "conduct", "pos": Vector2(enemy.x, enemy.y)})
	sim.hurt_enemy(enemy, amount, player.id, at, WEAPON_ID, "", crit)
	Masterworks.heal_monster(sim, player)
	if extra_hop:
		var nxt := _nearest_from(sim, sim._body_center(enemy), [enemy.id], CHAIN_RANGE)
		if nxt != null:
			sim.hurt_enemy(nxt, amount * 0.7, player.id, sim._body_center(nxt), WEAPON_ID, "", crit)


static func _release_if_held(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var charge := float(_state(sim)["charge"].get(str(player.id), 0.0))
	if charge < 0.25 or not _wants_dump(sim, player):
		clear_charge(sim, player.id)
		return
	var ghost := AbilityRules.spectral_on(player)
	if not ghost and player.ammo < DUMP_COST:
		clear_charge(sim, player.id)
		return
	var target := sim.current_target(player)
	if target == null:
		clear_charge(sim, player.id)
		return
	_fire_arc(sim, player, weapon, target, charge, true)


static func _wants_dump(sim: GameSimulation, player: PlayerState) -> bool:
	return has_behavior(sim, player, "capacitor")


static func _rolled_damage(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> Dictionary:
	var amount := weapon.damage * Gunfire.damage_factor(
		sim._stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	)
	if AbilityRules.spectral_on(player):
		var ghost: Dictionary = AbilityRules.stats_for(sim, player)
		amount *= float(ghost.get("mult", 1.0))
	var rolled := Gunfire.roll_crit(sim, player, weapon, amount)
	return {"damage": float(rolled["damage"]), "crit": bool(rolled["crit"]), "headshot": bool(rolled["headshot"])}


static func _falloff(hop: int, full: bool) -> float:
	if full:
		return 1.0
	if hop >= 0 and hop < FALLOFF.size():
		return FALLOFF[hop]
	return FALLOFF[FALLOFF.size() - 1]


static func _auto_target(sim: GameSimulation, muzzle: Vector2, aim_dir: Vector2, fallback: EnemyState) -> EnemyState:
	var best: EnemyState = null
	var best_d := INF
	var best_id := 1 << 30
	for enemy in sim.enemies:
		if not _can_zap(sim, enemy):
			continue
		var to := sim._body_center(enemy) - muzzle
		if to.length_squared() < 1.0:
			continue
		var angle := absf(rad_to_deg(aim_dir.angle_to(to.normalized())))
		if angle > AIM_WEDGE_DEGREES:
			continue
		var dist := to.length()
		if dist < best_d - 0.01 or (absf(dist - best_d) <= 0.01 and enemy.id < best_id):
			best = enemy
			best_d = dist
			best_id = enemy.id
	return best if best != null else fallback


static func _ray_hit(sim: GameSimulation, muzzle: Vector2, dir: Vector2, max_range: float) -> EnemyState:
	var best: EnemyState = null
	var best_along := INF
	var best_id := 1 << 30
	for enemy in sim.enemies:
		if not _can_zap(sim, enemy):
			continue
		var along := _along_ray(sim, muzzle, dir, enemy, max_range)
		if along < 0.0:
			continue
		if along < best_along - 0.01 or (absf(along - best_along) <= 0.01 and enemy.id < best_id):
			best = enemy
			best_along = along
			best_id = enemy.id
	return best


static func _along_ray(sim: GameSimulation, muzzle: Vector2, dir: Vector2, enemy: EnemyState, max_range: float) -> float:
	var feet := Vector2(enemy.x, enemy.y)
	var head := Vector2(enemy.x, enemy.y - sim.body_height_of(enemy))
	var limit := sim.config.projectile_hit_radius + sim.body_radius_of(enemy) * 0.85
	var best_perp := INF
	var best_along := -1.0
	for i in 5:
		var point := feet.lerp(head, float(i) / 4.0)
		var along := (point - muzzle).dot(dir)
		if along < 0.0:
			continue
		if max_range > 0.0 and along > max_range:
			continue
		var perp := point.distance_to(muzzle + dir * along)
		if perp < best_perp:
			best_perp = perp
			best_along = along
	if best_perp <= limit:
		return best_along
	return -1.0


static func _nearest_from(sim: GameSimulation, origin: Vector2, hit_ids: Array, reach: float) -> EnemyState:
	var best: EnemyState = null
	var best_d := INF
	var best_id := 1 << 30
	for enemy in sim.enemies:
		if not _can_zap(sim, enemy) or hit_ids.has(enemy.id):
			continue
		var dist := origin.distance_to(sim._body_center(enemy))
		if dist > reach:
			continue
		if dist < best_d - 0.01 or (absf(dist - best_d) <= 0.01 and enemy.id < best_id):
			best = enemy
			best_d = dist
			best_id = enemy.id
	return best


static func _closest_to_house(sim: GameSimulation) -> EnemyState:
	var best: EnemyState = null
	var best_y := INF
	var best_id := 1 << 30
	for enemy in sim.enemies:
		if not _can_zap(sim, enemy):
			continue
		if enemy.y < best_y - 0.01 or (absf(enemy.y - best_y) <= 0.01 and enemy.id < best_id):
			best = enemy
			best_y = enemy.y
			best_id = enemy.id
	return best


static func _can_zap(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null or enemy.hp <= 0.0:
		return false
	if _state(sim)["spare"].has(str(enemy.id)):
		return false
	if sim.is_untargetable(enemy):
		return false
	return sim._engageable(enemy)


static func _jag(rng: RandomNumberGenerator, a: Vector2, b: Vector2, amp: float) -> Array:
	var pts: Array = [a]
	var axis := b - a
	var length := axis.length()
	if length < 1.0:
		pts.append(b)
		return pts
	var forward := axis / length
	var side := Vector2(-forward.y, forward.x)
	for i in range(1, BOLT_SEGMENTS):
		var t := float(i) / float(BOLT_SEGMENTS)
		var envelope := sin(t * PI)
		var wobble := rng.randf_range(-amp, amp) * envelope
		pts.append(a + axis * t + side * wobble)
	pts.append(b)
	return pts


static func _decay_marks(sim: GameSimulation, delta: float) -> void:
	var zap: Dictionary = _state(sim)["zap"]
	var drop_zap: Array[String] = []
	for id in zap.keys():
		var row: Dictionary = zap[id]
		row["t"] = float(row["t"]) - delta
		if float(row["t"]) <= 0.0:
			drop_zap.append(str(id))
	for id in drop_zap:
		zap.erase(id)
	var hair: Dictionary = _state(sim)["frazzle"]
	var drop_hair: Array[String] = []
	for id in hair.keys():
		hair[id] = float(hair[id]) - delta
		if float(hair[id]) <= 0.0:
			drop_hair.append(str(id))
	for id in drop_hair:
		hair.erase(id)


static func _tick_balls(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for ball in _state(sim)["balls"]:
		ball["life"] = float(ball["life"]) - delta
		ball["y"] = float(ball["y"]) + BALL_SPEED * delta
		if float(ball["life"]) <= 0.0:
			continue
		var at := Vector2(float(ball["x"]), float(ball["y"]))
		var owner := int(ball["owner"])
		for enemy in sim.enemies:
			if not _can_zap(sim, enemy):
				continue
			if sim._body_center(enemy).distance_to(at) > BALL_RADIUS + sim.body_radius_of(enemy) * 0.35:
				continue
			sim.hurt_enemy(enemy, BALL_DPS * delta, owner, sim._body_center(enemy), WEAPON_ID)
		keep.append(ball)
	_state(sim)["balls"] = keep


static func _tick_pals(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	var floor_y := sim.config.spawn_y + 20.0
	for pal in _state(sim)["pals"]:
		pal["life"] = float(pal["life"]) - delta
		if float(pal["life"]) <= 0.0:
			continue
		if float(pal["y"]) < floor_y:
			pal["y"] = minf(float(pal["y"]) + FRANKEN_SPEED * delta, floor_y)
		pal["punch"] = float(pal["punch"]) - delta
		if float(pal["punch"]) <= 0.0:
			pal["punch"] = FRANKEN_GAP
			var at := Vector2(float(pal["x"]), float(pal["y"]))
			var owner := int(pal["owner"])
			for enemy in sim.enemies:
				if not _can_zap(sim, enemy):
					continue
				if at.distance_to(Vector2(enemy.x, enemy.y)) > FRANKEN_REACH:
					continue
				sim.hurt_enemy(enemy, FRANKEN_DAMAGE, owner, sim._body_center(enemy), WEAPON_ID)
		keep.append(pal)
	_state(sim)["pals"] = keep


static func _blank() -> Dictionary:
	return {
		"charge": {},
		"arcs": {},
		"balls": [],
		"pals": [],
		"zap": {},
		"frazzle": {},
		"spare": {},
		"next_pal": 1,
		"arc_owner": -1,
	}


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.tesla_state.is_empty() or not sim.tesla_state.has("balls"):
		sim.tesla_state = _blank()
	return sim.tesla_state


static func _copy_rows(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		if typeof(row) == TYPE_DICTIONARY:
			out.append((row as Dictionary).duplicate())
	return out


static func _copy_zap(src: Dictionary) -> Dictionary:
	var out := {}
	for id in src.keys():
		var row = src[id]
		if typeof(row) == TYPE_DICTIONARY:
			out[str(id)] = (row as Dictionary).duplicate()
	return out
