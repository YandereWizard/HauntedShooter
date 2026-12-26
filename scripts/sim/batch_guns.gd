extends RefCounted
class_name BatchGuns

## Coffin Shotgun, Silver Revolver, Salt Blunderbuss, and Stake Crossbow.
## Flat tracks stay in Gunfire. Anything a path rank changes is read from
## [member WeaponUpgradeData.behavior] here, the same way the coil does.
## The roof sits about 370px from an enemy on the steps. The left stretch of
## wall is further, and the next rank stands packed behind the steps. Close
## blasts still cover that bunch. Pellets and salt keep flying down the hill,
## spreading and losing damage instead of stopping at a hard range.

const IDS: Array[String] = ["shotgun", "revolver", "blunderbuss", "crossbow"]
const PELLET_COUNT := 7
## Full pellet damage through the porch, the wall, and the first ranks on the hill.
const PELLET_FULL := 860.0
## Falloff finishes around the hidden spawn. Hits past this keep the floor.
const PELLET_FALL := 1200.0
const PELLET_FLOOR := 0.32
const PELLET_CHOKE_FULL := 100.0
const PELLET_CHOKE_FALL := 80.0
const PELLET_CHOKE_FLOOR := 0.28
## Kept so older shop comments still name the full-damage band.
const PELLET_FADE_START := PELLET_FULL
const PELLET_FADE_END := PELLET_FALL
const BAT_TURN := 6.2
## Full salt damage through the porch, the wall, and the rank behind them.
const BLAST_FULL := 540.0
const BLAST_FALL := 1180.0
const BLAST_FLOOR := 0.25
const BLAST_BARREL_FULL := 80.0
## Extra aim wander at the spawn, in degrees. The hit cone itself stays 18°.
const BLAST_SCATTER_FAR := 6.0
const BLAST_BARREL_SCATTER := 0.5
## Past the steps, the wall, and the rank standing just behind them.
const BLAST_HILL := 300.0
## Pellets and salt keep flying to the far spawn. Lifetime, not a hard drop.
const HILL_RANGE := 2000.0
const SALT_RADIUS := 78.0
const SALT_LIFE := 2.0
const RING_RADIUS := 168.0
const RING_PUSH := 40.0
const STAKE_LIFE := 8.0
const STONE_CAP := 3
const TRIP_DAMAGE := 20.0
const TRIP_STUN := 0.4
const SMASH_DPS := 30.0


static func handles(weapon: WeaponData) -> bool:
	return weapon != null and IDS.has(weapon.id)


static func reset(sim: GameSimulation) -> void:
	sim.batch_state = _blank()


static func clear_field(sim: GameSimulation) -> void:
	var state := _state(sim)
	state["gleam"] = {}
	state["salt"] = []
	state["stakes"] = []
	state["stones"] = []


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"gleam": (src["gleam"] as Dictionary).duplicate(),
		"wolf": (src["wolf"] as Dictionary).duplicate(),
		"shots": (src["shots"] as Dictionary).duplicate(),
		"salt": _copy_rows(src["salt"]),
		"stakes": _copy_rows(src["stakes"]),
		"stones": _copy_rows(src["stones"]),
	}


static func apply(sim: GameSimulation, data: Dictionary) -> void:
	var blank := _blank()
	if data.is_empty():
		sim.batch_state = blank
		return
	blank["gleam"] = (data.get("gleam", {}) as Dictionary).duplicate()
	blank["wolf"] = (data.get("wolf", {}) as Dictionary).duplicate()
	blank["shots"] = (data.get("shots", {}) as Dictionary).duplicate()
	blank["salt"] = _copy_rows(data.get("salt", []))
	blank["stakes"] = _copy_rows(data.get("stakes", []))
	blank["stones"] = _copy_rows(data.get("stones", []))
	sim.batch_state = blank


static func is_spirit(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null:
		return false
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	if data != null and data.is_spirit:
		return true
	var id := enemy.type_id
	return id == "banshee" or id.contains("spirit") or id.contains("ghost")


static func is_heavy(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null:
		return false
	if enemy.type_id == "heavy_zombie" or enemy.type_id == "coffin_bearer" or enemy.type_id == "troll" or enemy.type_id == "grave_brute" or enemy.type_id == "grave_colossus":
		return true
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	return data != null and data.max_health >= 80.0


static func gleam_left(sim: GameSimulation, enemy: EnemyState) -> float:
	if enemy == null:
		return 0.0
	return float(_state(sim)["gleam"].get(str(enemy.id), 0.0))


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


static func magazine_bonus(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	if weapon == null or weapon.id != "shotgun":
		return 0
	if has_behavior(sim, player, "shotgun", "bandolier"):
		return 2
	return 0


static func reload_scale(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon != null and weapon.id == "shotgun" and has_behavior(sim, player, "shotgun", "bandolier"):
		return 0.9
	return 1.0


static func rate_scale(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or weapon.id != "revolver":
		return 1.0
	if _wolf_left(sim, player) > 0.0:
		return 0.85
	return 1.0


static func survivor_mult(sim: GameSimulation, enemy: EnemyState) -> float:
	if gleam_left(sim, enemy) > 0.0:
		return 1.1
	return 1.0


static func on_reload(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	if weapon == null or player == null or weapon.id != "revolver":
		return
	if has_behavior(sim, player, "revolver", "werewolf"):
		_state(sim)["wolf"][str(player.id)] = 3.0


## Full-damage salt reach. The blast itself is not capped here: a far body
## can still be hit, just for less, and the aim wanders more.
static func blast_reach(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	var muzzle := sim.muzzle_position(player)
	var porch := sim._anchor_distance(muzzle, player.x, sim.config.attack_line_y)
	var hill := BLAST_FULL - porch
	if hill < BLAST_HILL:
		hill = BLAST_HILL
	if weapon != null and has_behavior(sim, player, weapon.id, "long_barrel"):
		hill += BLAST_BARREL_FULL
	return porch + hill


static func pellet_curve(choke: bool) -> Dictionary:
	if choke:
		return {
			"start": PELLET_FULL + PELLET_CHOKE_FULL,
			"finish": PELLET_FALL + PELLET_CHOKE_FALL,
			"floor": PELLET_CHOKE_FLOOR,
		}
	return {"start": PELLET_FULL, "finish": PELLET_FALL, "floor": PELLET_FLOOR}


static func blast_curve(long_barrel: bool) -> Dictionary:
	var start := BLAST_FULL + (BLAST_BARREL_FULL if long_barrel else 0.0)
	return {"start": start, "finish": BLAST_FALL, "floor": BLAST_FLOOR}


static func falloff_scale(traveled: float, start: float, finish: float, floor_mult: float) -> float:
	if finish <= start:
		return 1.0
	var t := clampf((traveled - start) / (finish - start), 0.0, 1.0)
	return lerpf(1.0, floor_mult, t)


## Returns ammo spent and any extra pause. The caller still applies the fire-rate cooldown.
static func fire(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> Dictionary:
	match weapon.id:
		"shotgun":
			return _fire_shotgun(sim, player, target, weapon)
		"revolver":
			return _fire_revolver(sim, player, target, weapon)
		"blunderbuss":
			return _fire_blunder(sim, player, target, weapon)
		"crossbow":
			return _fire_crossbow(sim, player, target, weapon)
		_:
			return {"ammo": 1, "pause": 0.0}


static func steer(sim: GameSimulation, shot: ProjectileState, delta: float) -> void:
	if shot == null or shot.extra.is_empty():
		return
	var arm := float(shot.extra.get("arm", 0.0))
	if arm > 0.0:
		shot.extra["arm"] = arm - delta
		return
	var turn := float(shot.extra.get("homing", 0.0))
	if turn <= 0.0:
		return
	var prey := _nearest(sim, shot)
	if prey == null:
		return
	var want := sim._body_center(prey) - Vector2(shot.x, shot.y)
	if want.length_squared() < 9.0:
		return
	var vel := Vector2(shot.vx, shot.vy)
	var speed := vel.length()
	if speed < 1.0:
		return
	var diff := wrapf(want.angle() - vel.angle(), -PI, PI)
	var step := clampf(diff, -turn * delta, turn * delta)
	var next := Vector2.from_angle(vel.angle() + step) * speed
	shot.vx = next.x
	shot.vy = next.y


static func outgoing_damage(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState) -> float:
	var amount := shot.damage
	if shot.extra.is_empty():
		return amount
	var start := float(shot.extra.get("fade_start", 0.0))
	var finish := float(shot.extra.get("fade_end", 0.0))
	if finish > start and str(shot.extra.get("role", "")) != "bat":
		var traveled := Vector2(shot.x - shot.origin_x, shot.y - shot.origin_y).length()
		var floor_mult := float(shot.extra.get("fade_floor", PELLET_FLOOR))
		amount *= falloff_scale(traveled, start, finish, floor_mult)
	if float(shot.extra.get("spirit", 0.0)) > 0.0 and is_spirit(sim, enemy):
		amount *= 1.0 + float(shot.extra["spirit"])
	if float(shot.extra.get("heavy", 0.0)) > 0.0 and is_heavy(sim, enemy):
		amount *= 1.0 + float(shot.extra["heavy"])
	amount *= Specializations.projectile_bonus(sim, shot, enemy)
	return amount


static func on_struck(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, _at: Vector2) -> void:
	if shot == null or enemy == null or shot.extra.is_empty():
		return
	if bool(shot.extra.get("gleam", false)):
		_state(sim)["gleam"][str(enemy.id)] = 2.0
	var flinch := float(shot.extra.get("flinch", 0.0))
	if flinch > 0.0:
		enemy.stun_left = maxf(enemy.stun_left, flinch)


static func on_killed(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, at: Vector2) -> void:
	if shot == null or shot.extra.is_empty():
		return
	var bounce := float(shot.extra.get("ricochet", 0.0))
	if bounce <= 0.0:
		return
	var prey := _nearest_except(sim, enemy, at, 260.0)
	if prey == null:
		return
	var origin := at
	var aim := sim._body_center(prey) - origin
	if aim.length_squared() < 4.0:
		return
	var speed := Vector2(shot.vx, shot.vy).length()
	if speed < 40.0:
		speed = 880.0
	var extra := {"role": "silver", "style": "silver"}
	_spawn(sim, shot.owner_id, shot.weapon_id, origin, aim.normalized() * speed, shot.damage * bounce, 0, "silver", extra, false)
	var owner := sim.player_by_id(shot.owner_id)
	if owner != null:
		owner.stat_shots += 1


static func on_expire(sim: GameSimulation, shot: ProjectileState) -> void:
	if shot == null or shot.extra.is_empty() or str(shot.extra.get("role", "")) != "stake":
		return
	if not bool(shot.extra.get("stick", false)):
		return
	var player := sim.player_by_id(shot.owner_id)
	var at := Vector2(shot.x, shot.y)
	if player != null and has_behavior(sim, player, "crossbow", "splinters"):
		var stakes: Array = _state(sim)["stakes"]
		stakes.append({
			"x": at.x,
			"y": at.y,
			"life": STAKE_LIFE,
			"owner": shot.owner_id,
		})
	_maybe_sprout(sim, player, at)


static func impede(sim: GameSimulation, enemy: EnemyState, delta: float) -> bool:
	if enemy == null or enemy.hp <= 0.0 or sim.is_untargetable(enemy):
		return false
	_salt_touch(sim, enemy)
	var stone := _stone_hitting(sim, enemy)
	if not stone.is_empty():
		if bool(stone.get("smash", false)) and is_heavy(sim, enemy):
			stone["hp"] = float(stone.get("hp", 1.0)) - SMASH_DPS * delta
			if float(stone["hp"]) <= 0.0:
				_drop_stone(sim, stone)
				return false
		return true
	var stake := _stake_hitting(sim, enemy)
	if stake.is_empty():
		return false
	_trip(sim, enemy, stake)
	return true


static func tick_world(sim: GameSimulation, delta: float) -> void:
	var state := _state(sim)
	_decay_map(state["gleam"], delta)
	_decay_map(state["wolf"], delta)
	state["salt"] = _decay_rows(state["salt"], delta)
	state["stakes"] = _decay_rows(state["stakes"], delta)
	state["stones"] = _decay_rows(state["stones"], delta)


static func _fire_shotgun(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> Dictionary:
	Specializations.prepare_fire(sim, player, weapon)
	var count := PELLET_COUNT + Specializations.pellet_extra(sim, player)
	if has_behavior(sim, player, "shotgun", "heavy_buck"):
		count += 1
	if Specializations.double_load(sim, player, weapon):
		count += PELLET_COUNT
	var bats := 0
	var bat_flat := -1.0
	var bat_pierce := 0
	var scatter := false
	if has_behavior(sim, player, "shotgun", "belfry"):
		bats = count
		bat_flat = 8.0
		scatter = true
	elif has_behavior(sim, player, "shotgun", "swarm"):
		bats = 4
		bat_pierce = 1
	elif has_behavior(sim, player, "shotgun", "roosting"):
		bats = 2
	var pause := 0.0
	var ammo := 1
	if has_behavior(sim, player, "shotgun", "double_barrel") and player.ammo >= 2:
		count *= 2
		bats *= 2
		pause = 0.6
		ammo = 2
	var muzzle := sim.muzzle_position(player)
	var speed := weapon.projectile_speed * (1.0 + sim._stat_sum(player, UpgradeData.Stat.PROJECTILE_SPEED))
	var base := sim._aim_velocity(muzzle, target, speed)
	var spread := deg_to_rad(sim.cone_degrees(player, target))
	var choke := has_behavior(sim, player, "shotgun", "choke")
	if choke:
		spread *= 0.75
	if scatter:
		spread *= 1.65
	var curve := pellet_curve(choke)
	var scaled := _scaled_damage(sim, player, weapon)
	var crit := _roll_crit(sim, player, weapon, scaled)
	var damage: float = crit["damage"]
	var bat_damage := damage
	if bat_flat > 0.0:
		bat_damage = bat_flat * (damage / maxf(weapon.damage, 0.01))
	var pierce := _pierce_of(sim, player, weapon)
	var screech := 0.3 if has_behavior(sim, player, "shotgun", "screech") else 0.0
	var which := _bat_indexes(count, bats)
	var shell_boom := Specializations.shell_explodes(sim, player, weapon)
	var shell_id := player.stat_shots + 1
	var is_crit := bool(crit["crit"])
	for i in count:
		var angle := 0.0
		if count > 1 and spread > 0.0:
			var t := float(i) / float(count - 1)
			angle = lerpf(-spread, spread, t)
			angle += sim.aim_rng.randf_range(-spread * 0.06, spread * 0.06)
		elif spread > 0.0:
			angle = sim.aim_rng.randf_range(-spread, spread)
		var is_bat: bool = bool(which.get(i, false))
		var extra := {
			"role": "bat" if is_bat else "pellet",
			"style": "bat" if is_bat else "pellet",
			"fade_start": 0.0 if is_bat else float(curve["start"]),
			"fade_end": 0.0 if is_bat else float(curve["finish"]),
			"fade_floor": 0.0 if is_bat else float(curve["floor"]),
			"crit": is_crit,
			"headshot": is_crit,
			"shell": shell_id,
			"shell_boom": shell_boom and i == int(count / 2),
		}
		var shot_pierce := pierce
		var shot_damage := damage
		if is_bat:
			extra["homing"] = BAT_TURN
			extra["arm"] = 0.32 if scatter else 0.08
			extra["flinch"] = screech
			shot_pierce += bat_pierce
			shot_damage = bat_damage
		_spawn(sim, player.id, weapon.id, muzzle, base.rotated(angle), shot_damage, shot_pierce, str(extra["style"]), extra)
		if sim.projectiles.size() > 0:
			var spawned := sim.projectiles[sim.projectiles.size() - 1]
			spawned.max_range = HILL_RANGE
			Specializations.stamp_shot(sim, player, weapon, spawned, is_crit)
	player.stat_shots += count
	_muzzle(sim, player, weapon, muzzle, base, bool(crit["crit"]))
	return {"ammo": ammo, "pause": pause}


static func _fire_revolver(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> Dictionary:
	var muzzle := sim.muzzle_position(player)
	var speed := weapon.projectile_speed * (1.0 + sim._stat_sum(player, UpgradeData.Stat.PROJECTILE_SPEED))
	var velocity := sim._aim_velocity(muzzle, target, speed)
	var spread := deg_to_rad(sim.cone_degrees(player, target))
	if spread > 0.0:
		velocity = velocity.rotated(sim.aim_rng.randf_range(-spread, spread))
	var scaled := _scaled_damage(sim, player, weapon)
	if player.ammo == 1 and has_behavior(sim, player, "revolver", "sixth_shot"):
		scaled *= 2.0
	var crit := _roll_crit(sim, player, weapon, scaled)
	var n := _bump_counter(sim, player, "revolver")
	var wolf := _wolf_left(sim, player) > 0.0
	var moon := wolf or (has_behavior(sim, player, "revolver", "full_moon") and n % 6 == 0)
	var pierce := _pierce_of(sim, player, weapon)
	if wolf:
		pierce += 16
	elif moon:
		pierce += 2
	var kind := "moon" if moon else "silver"
	var extra := {
		"role": kind,
		"style": kind,
		"spirit": 0.25,
		"gleam": has_behavior(sim, player, "revolver", "gleam"),
		"ricochet": 0.5 if has_behavior(sim, player, "revolver", "ricochet") else 0.0,
	}
	_spawn(sim, player.id, weapon.id, muzzle, velocity, float(crit["damage"]), pierce, kind, extra, false)
	player.stat_shots += 1
	_muzzle(sim, player, weapon, muzzle, velocity, bool(crit["crit"]))
	return {"ammo": 1, "pause": 0.0}


static func _fire_blunder(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> Dictionary:
	var muzzle := sim.muzzle_position(player)
	var aim := sim._body_center(target) - muzzle
	if aim.length_squared() < 1.0:
		aim = Vector2.DOWN
	else:
		aim = aim.normalized()
	var long_barrel := has_behavior(sim, player, "blunderbuss", "long_barrel")
	var curve := blast_curve(long_barrel)
	var distance_t := sim.aim_distance_t(player, target)
	var scatter := BLAST_SCATTER_FAR * distance_t
	if long_barrel:
		scatter *= BLAST_BARREL_SCATTER
	if scatter > 0.0:
		aim = aim.rotated(sim.aim_rng.randf_range(-deg_to_rad(scatter), deg_to_rad(scatter)))
	var reach := muzzle.distance_to(sim._body_center(target))
	reach = maxf(reach, blast_reach(sim, player, weapon))
	var degrees := weapon.spread_degrees
	if has_behavior(sim, player, "blunderbuss", "wide_bell"):
		degrees += 4.0
	var half := deg_to_rad(degrees)
	var scaled := _scaled_damage(sim, player, weapon)
	var crit := _roll_crit(sim, player, weapon, scaled)
	var damage: float = crit["damage"]
	var stagger := 0.6 if has_behavior(sim, player, "blunderbuss", "double_charge") else 0.3
	var n := _bump_counter(sim, player, "blunderbuss")
	var sneeze := has_behavior(sim, player, "blunderbuss", "sneeze") and n % 3 == 0
	var pickled := has_behavior(sim, player, "blunderbuss", "pickled")
	var hit_any := false
	var spot := muzzle + aim * muzzle.distance_to(sim._body_center(target))
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var to := sim._body_center(enemy) - muzzle
		var dist := to.length()
		if dist < 1.0:
			continue
		if absf(aim.angle_to(to)) > half:
			continue
		var amount := damage * falloff_scale(dist, float(curve["start"]), float(curve["finish"]), float(curve["floor"]))
		if pickled and (enemy.slow_left > 0.0 or enemy.stun_left > 0.0):
			amount *= 1.2
		var before := enemy.hp
		sim.hurt_enemy(enemy, amount, player.id, sim._body_center(enemy), weapon.id, "salt")
		if enemy.hp < before:
			hit_any = true
		var stop := 0.5 if sneeze else stagger
		if enemy.hp > 0.0:
			enemy.stun_left = maxf(enemy.stun_left, stop)
		spot = Vector2(enemy.x, enemy.y)
	if has_behavior(sim, player, "blunderbuss", "salt_shaker"):
		var salts: Array = _state(sim)["salt"]
		salts.append({"x": spot.x, "y": spot.y, "life": SALT_LIFE, "radius": SALT_RADIUS})
	if has_behavior(sim, player, "blunderbuss", "salt_cellar"):
		var plant := blast_reach(sim, player, weapon)
		var center := muzzle + aim * minf(plant * 0.65, plant)
		for enemy in sim.enemies:
			if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
				continue
			if Vector2(enemy.x, enemy.y).distance_to(center) > RING_RADIUS:
				continue
			enemy.y = minf(enemy.y + RING_PUSH, sim.config.spawn_y - 8.0)
			if enemy.attacking:
				enemy.attacking = false
				enemy.attack_timer = 0.0
				enemy.swing = 0.0
		sim.events.append({"kind": "batch_fx", "fx": "ring", "pos": center, "radius": RING_RADIUS})
	player.stat_shots += 1
	if hit_any:
		player.stat_hits += 1
		if bool(crit["crit"]):
			player.stat_crits += 1
	_muzzle(sim, player, weapon, muzzle, aim * 100.0, bool(crit["crit"]))
	sim.events.append({
		"kind": "batch_fx",
		"fx": "cone",
		"pos": muzzle,
		"dir": aim,
		"reach": maxf(reach, 640.0),
		"half": half + deg_to_rad(scatter),
		"owner": player.id,
	})
	sim.events.append({
		"kind": "batch_fx",
		"fx": "salt",
		"pos": muzzle + aim * minf(muzzle.distance_to(sim._body_center(target)) * 0.55, 720.0),
		"dir": aim,
		"owner": player.id,
	})
	return {"ammo": 1, "pause": 0.0}


static func _fire_crossbow(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> Dictionary:
	Specializations.prepare_fire(sim, player, weapon)
	var muzzle := sim.muzzle_position(player)
	var speed := weapon.projectile_speed * (1.0 + sim._stat_sum(player, UpgradeData.Stat.PROJECTILE_SPEED))
	var aim := sim._body_center(target) - muzzle
	if aim.length_squared() < 1.0:
		aim = Vector2.DOWN
	else:
		aim = aim.normalized() * speed
	var spread := deg_to_rad(sim.cone_degrees(player, target))
	if spread > 0.0:
		aim = aim.rotated(sim.aim_rng.randf_range(-spread, spread))
	var scaled := _scaled_damage(sim, player, weapon)
	var crit := _roll_crit(sim, player, weapon, scaled)
	var pierce := _pierce_of(sim, player, weapon)
	var stick := has_behavior(sim, player, "crossbow", "splinters") or has_behavior(sim, player, "crossbow", "cemetery") or has_behavior(sim, player, "crossbow", "grave_markers") or has_behavior(sim, player, "crossbow", "burial")
	var is_crit := bool(crit["crit"])
	var extra := {
		"role": "stake",
		"style": "stake",
		"stick": stick,
		"heavy": 0.4 if has_behavior(sim, player, "crossbow", "heart_strike") else 0.0,
		"crit": is_crit,
		"headshot": is_crit,
		"volatile": has_behavior(sim, player, "crossbow", "volatile"),
		"heavy_bolts": has_behavior(sim, player, "crossbow", "heavy_bolts"),
	}
	_spawn(sim, player.id, weapon.id, muzzle, aim, float(crit["damage"]), pierce, "stake", extra, false)
	if sim.projectiles.size() > 0:
		Specializations.stamp_shot(sim, player, weapon, sim.projectiles[sim.projectiles.size() - 1], is_crit)
	player.stat_shots += 1
	_muzzle(sim, player, weapon, muzzle, aim, bool(crit["crit"]))
	return {"ammo": 1, "pause": 0.0}


static func _maybe_sprout(sim: GameSimulation, player: PlayerState, at: Vector2) -> void:
	if player == null:
		return
	var cemetery := has_behavior(sim, player, "crossbow", "cemetery")
	var burial := has_behavior(sim, player, "crossbow", "burial")
	var markers := has_behavior(sim, player, "crossbow", "grave_markers")
	if not cemetery and not burial and not markers:
		return
	var stones: Array = _state(sim)["stones"]
	if stones.size() >= STONE_CAP:
		return
	if not cemetery and sim.rng.randf() > 0.5:
		return
	var stone := {
		"x": at.x,
		"y": at.y,
		"life": 2.0,
		"hp": 999.0,
		"holder": -1,
		"block_all": false,
		"block_heavy": false,
		"smash": false,
	}
	if cemetery:
		stone["life"] = 10.0
		stone["hp"] = 60.0
		stone["block_all"] = true
		stone["block_heavy"] = true
		stone["smash"] = true
	elif burial:
		stone["life"] = 4.0
		stone["hp"] = 48.0
		stone["block_heavy"] = true
		stone["smash"] = true
	stones.append(stone)


static func _salt_touch(sim: GameSimulation, enemy: EnemyState) -> void:
	var salts: Array = _state(sim)["salt"]
	for patch in salts:
		var radius := float(patch.get("radius", SALT_RADIUS))
		if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(patch["x"]), float(patch["y"]))) <= radius:
			enemy.slow_left = maxf(enemy.slow_left, 0.2)
			enemy.slow_amount = maxf(enemy.slow_amount, 0.25)
			return


static func _stone_hitting(sim: GameSimulation, enemy: EnemyState) -> Dictionary:
	var stones: Array = _state(sim)["stones"]
	var best: Dictionary = {}
	var best_d := 9999.0
	for stone in stones:
		if not _enemy_at_stone(enemy, stone):
			continue
		var heavy := is_heavy(sim, enemy)
		var block_all := bool(stone.get("block_all", false))
		var block_heavy := bool(stone.get("block_heavy", false))
		if heavy and not block_heavy and not block_all:
			continue
		if not block_all:
			var holder := int(stone.get("holder", -1))
			if holder == -1:
				stone["holder"] = enemy.id
			elif holder != enemy.id:
				continue
		var gap := absf(enemy.x - float(stone["x"]))
		if gap < best_d:
			best_d = gap
			best = stone
	return best


static func _enemy_at_stone(enemy: EnemyState, stone: Dictionary) -> bool:
	if absf(enemy.x - float(stone["x"])) > 52.0:
		return false
	var sy := float(stone["y"])
	return enemy.y >= sy - 14.0 and enemy.y <= sy + 46.0


static func _stake_hitting(sim: GameSimulation, enemy: EnemyState) -> Dictionary:
	var stakes: Array = _state(sim)["stakes"]
	for stake in stakes:
		var at := Vector2(float(stake["x"]), float(stake["y"]))
		if sim._distance_to_body(at, enemy) <= 36.0 or Vector2(enemy.x, enemy.y).distance_to(at) <= 30.0:
			return stake
	return {}


static func _trip(sim: GameSimulation, enemy: EnemyState, stake: Dictionary) -> void:
	var owner := int(stake.get("owner", 0))
	sim.hurt_enemy(enemy, TRIP_DAMAGE, owner, Vector2(enemy.x, enemy.y - 20.0), "crossbow", "stake")
	if enemy.hp > 0.0:
		enemy.stun_left = maxf(enemy.stun_left, TRIP_STUN)
	_drop_row(_state(sim)["stakes"], stake)


static func _drop_stone(sim: GameSimulation, stone: Dictionary) -> void:
	_drop_row(_state(sim)["stones"], stone)


static func _drop_row(rows: Array, row: Dictionary) -> void:
	var keep: Array = []
	for item in rows:
		if item != row:
			keep.append(item)
	rows.clear()
	for item in keep:
		rows.append(item)


static func _bat_indexes(count: int, bats: int) -> Dictionary:
	var which := {}
	if bats <= 0 or count <= 0:
		return which
	if bats >= count:
		for i in count:
			which[i] = true
		return which
	var edge := int(bats / 2.0)
	for i in edge:
		which[i] = true
		which[count - 1 - i] = true
	if bats % 2 == 1:
		which[int(count / 2.0)] = true
	return which


static func _scaled_damage(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	var amount := weapon.damage * Gunfire.damage_factor(
		sim._stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	)
	if AbilityRules.spectral_on(player):
		amount *= float(AbilityRules.stats_for(sim, player).get("mult", 1.0))
	return amount


static func _pierce_of(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	var pierce := Gunfire.pierce_count(
		weapon,
		sim._stat_sum(player, UpgradeData.Stat.PIERCE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.PIERCE, sim.weapon_upgrades)
	)
	if AbilityRules.spectral_on(player):
		pierce += int(AbilityRules.stats_for(sim, player).get("pierce", 0))
		var bishop := ChoirlessBishop.living(sim)
		if bishop != null and bishop.bishop_phase >= 2:
			pierce += 2
	pierce += Specializations.bonus_pierce(sim, player, weapon)
	return pierce


static func _roll_crit(sim: GameSimulation, player: PlayerState, weapon: WeaponData, amount: float) -> Dictionary:
	return Gunfire.roll_crit(sim, player, weapon, amount)


static func _spawn(sim: GameSimulation, owner_id: int, weapon_id: String, origin: Vector2, velocity: Vector2, damage: float, pierce: int, kind: String, extra: Dictionary, spectral: bool = false) -> void:
	var shot := ProjectileState.new()
	shot.id = sim.next_projectile_id
	sim.next_projectile_id += 1
	shot.owner_id = owner_id
	shot.x = origin.x
	shot.y = origin.y
	shot.origin_x = origin.x
	shot.origin_y = origin.y
	shot.vx = velocity.x
	shot.vy = velocity.y
	shot.damage = damage
	shot.pierce = pierce
	shot.kind = kind
	shot.weapon_id = weapon_id
	var owner := sim.player_by_id(owner_id)
	shot.spectral = spectral or (owner != null and AbilityRules.spectral_on(owner))
	shot.extra = extra.duplicate()
	var weapon: WeaponData = sim.weapons.get(weapon_id)
	if weapon != null:
		shot.max_range = sim.shot_range(weapon.max_range)
	if owner != null and weapon != null:
		Masterworks.modify_shot(sim, owner, weapon, shot)
	sim.projectiles.append(shot)


static func _muzzle(sim: GameSimulation, player: PlayerState, weapon: WeaponData, muzzle: Vector2, direction: Vector2, crit: bool) -> void:
	var totals := Gunfire.accuracy_totals(player, weapon.id, sim.weapon_upgrades)
	var cap := Gunfire.bloom_cap(weapon, float(totals["cap_cut"]))
	player.bloom = minf(player.bloom + Gunfire.bloom_kick(weapon, float(totals["bloom_cut"])), cap)
	sim.events.append({
		"kind": "shot",
		"player_id": player.id,
		"pos": muzzle,
		"dir": direction,
		"crit": crit,
		"headshot": crit,
		"sound": weapon.shot_sound if weapon.shot_sound != "" else "shot",
		"flash": weapon.flash_style if weapon.flash_style != "" else "pistol",
		"spectral": AbilityRules.spectral_on(player),
		"weapon_id": weapon.id,
	})


static func _bump_counter(sim: GameSimulation, player: PlayerState, weapon_id: String) -> int:
	var key := "%d:%s" % [player.id, weapon_id]
	var shots: Dictionary = _state(sim)["shots"]
	var n := int(shots.get(key, 0)) + 1
	shots[key] = n
	return n


static func _wolf_left(sim: GameSimulation, player: PlayerState) -> float:
	if player == null:
		return 0.0
	return float(_state(sim)["wolf"].get(str(player.id), 0.0))


static func _nearest(sim: GameSimulation, shot: ProjectileState) -> EnemyState:
	var best: EnemyState = null
	var best_d := INF
	var at := Vector2(shot.x, shot.y)
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or shot.hit_ids.has(enemy.id):
			continue
		var dist := at.distance_squared_to(sim._body_center(enemy))
		if dist < best_d:
			best_d = dist
			best = enemy
	return best


static func _nearest_except(sim: GameSimulation, skip: EnemyState, at: Vector2, limit: float) -> EnemyState:
	var best: EnemyState = null
	var best_d := limit * limit
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or enemy == skip:
			continue
		var dist := at.distance_squared_to(sim._body_center(enemy))
		if dist < best_d:
			best_d = dist
			best = enemy
	return best


static func _decay_map(bucket: Dictionary, delta: float) -> void:
	var drop: Array = []
	for id in bucket.keys():
		var left := float(bucket[id]) - delta
		if left <= 0.0:
			drop.append(id)
		else:
			bucket[id] = left
	for id in drop:
		bucket.erase(id)


static func _decay_rows(rows: Array, delta: float) -> Array:
	var keep: Array = []
	for row in rows:
		row["life"] = float(row.get("life", 0.0)) - delta
		if float(row["life"]) > 0.0:
			keep.append(row)
	return keep


static func _copy_rows(rows) -> Array:
	var out: Array = []
	for row in rows:
		out.append((row as Dictionary).duplicate())
	return out


static func _blank() -> Dictionary:
	return {
		"gleam": {},
		"wolf": {},
		"shots": {},
		"salt": [],
		"stakes": [],
		"stones": [],
	}


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.batch_state.is_empty() or not sim.batch_state.has("gleam"):
		sim.batch_state = _blank()
	return sim.batch_state
