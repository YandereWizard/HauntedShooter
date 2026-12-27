extends RefCounted
class_name WackyGuns

## Cursed Chandelier, Graveyard Phonograph, Gargoyle Toaster-Cannon,
## Cuckoo Clock Cannon, and Haunted Vacuum.
## Rank 0 is the weapon resource. Ranks 1-5 rewrite damage, rate, magazine,
## reload, and the special listed on that rank. The view only draws this state.

const CHANDELIER := "chandelier"
const PHONOGRAPH := "phonograph"
const TOASTER := "toaster"
const CUCKOO := "cuckoo"
const VACUUM := "vacuum"
const IDS: Array[String] = [CHANDELIER, PHONOGRAPH, TOASTER, CUCKOO, VACUUM]

const WAX_COAT_TIME := 3.2
const STICK_TIME := 0.6
const DOUBLE_GAP := 0.08
const BALLROOM_EVERY := 4
const SHARD_COUNT := 3
const CRUST_COUNT := 2
const TALLOW_BONUS := 0.20
const NEEDLE_STAGGER := 0.3
const CRISPY_PUSH := 28.0
const SWARM_PUSH := 22.0

## Rank 0-5: damage, shots/s, magazine, reload, then weapon-specific extras.
const CHANDELIER_RANKS := [
	{"damage": 18.0, "rate": 0.85, "mag": 4, "reload": 1.9, "puddle_r": 42.0, "puddle_t": 1.5, "slow": 0.15, "coat": false, "bounce": false, "tallow": false, "twin": false, "ballroom": false},
	{"damage": 21.0, "rate": 0.92, "mag": 5, "reload": 1.8, "puddle_r": 58.0, "puddle_t": 1.5, "slow": 0.25, "coat": true, "bounce": false, "tallow": false, "twin": false, "ballroom": false},
	{"damage": 24.0, "rate": 1.00, "mag": 5, "reload": 1.7, "puddle_r": 58.0, "puddle_t": 1.5, "slow": 0.25, "coat": true, "bounce": true, "tallow": false, "twin": false, "ballroom": false},
	{"damage": 28.0, "rate": 1.08, "mag": 6, "reload": 1.6, "puddle_r": 58.0, "puddle_t": 1.5, "slow": 0.25, "coat": true, "bounce": true, "tallow": true, "twin": false, "ballroom": false},
	{"damage": 33.0, "rate": 1.15, "mag": 7, "reload": 1.5, "puddle_r": 58.0, "puddle_t": 3.0, "slow": 0.25, "coat": true, "bounce": true, "tallow": true, "twin": true, "ballroom": false},
	{"damage": 38.0, "rate": 1.22, "mag": 8, "reload": 1.4, "puddle_r": 58.0, "puddle_t": 3.0, "slow": 0.25, "coat": true, "bounce": true, "tallow": true, "twin": true, "ballroom": true},
]
const PHONOGRAPH_RANKS := [
	{"damage": 14.0, "rate": 1.10, "mag": 6, "reload": 2.0, "bounces": 1, "search": 120.0, "bite": false, "needle": false, "speed": 1.0, "finale": false},
	{"damage": 16.0, "rate": 1.20, "mag": 7, "reload": 1.9, "bounces": 2, "search": 160.0, "bite": false, "needle": false, "speed": 1.0, "finale": false},
	{"damage": 18.0, "rate": 1.30, "mag": 8, "reload": 1.8, "bounces": 2, "search": 160.0, "bite": true, "needle": false, "speed": 1.0, "finale": false},
	{"damage": 21.0, "rate": 1.40, "mag": 9, "reload": 1.7, "bounces": 2, "search": 160.0, "bite": true, "needle": true, "speed": 1.0, "finale": false},
	{"damage": 24.0, "rate": 1.50, "mag": 10, "reload": 1.6, "bounces": 4, "search": 160.0, "bite": true, "needle": true, "speed": 1.2, "finale": false},
	{"damage": 27.0, "rate": 1.65, "mag": 12, "reload": 1.4, "bounces": 5, "search": 160.0, "bite": true, "needle": true, "speed": 1.2, "finale": true},
]
const TOASTER_RANKS := [
	{"damage": 16.0, "rate": 0.95, "mag": 4, "reload": 1.9, "pop": 10.0, "radius": 48.0, "crispy": false, "swarm": false, "twin": false, "offering": false},
	{"damage": 19.0, "rate": 1.05, "mag": 5, "reload": 1.8, "pop": 16.0, "radius": 64.0, "crispy": false, "swarm": false, "twin": false, "offering": false},
	{"damage": 22.0, "rate": 1.12, "mag": 6, "reload": 1.7, "pop": 16.0, "radius": 64.0, "crispy": true, "swarm": false, "twin": false, "offering": false},
	{"damage": 25.0, "rate": 1.20, "mag": 6, "reload": 1.6, "pop": 16.0, "radius": 64.0, "crispy": true, "swarm": true, "twin": false, "offering": false},
	{"damage": 29.0, "rate": 1.28, "mag": 8, "reload": 1.5, "pop": 16.0, "radius": 64.0, "crispy": true, "swarm": true, "twin": true, "offering": false},
	{"damage": 34.0, "rate": 1.38, "mag": 8, "reload": 1.3, "pop": 16.0, "radius": 64.0, "crispy": true, "swarm": true, "twin": true, "offering": true},
]
const CUCKOO_RANKS := [
	{"damage": 12.0, "rate": 0.92, "mag": 5, "reload": 2.1, "gears": 3, "bounces": 1, "chime_every": 4, "bounce_bonus": 0.0, "midnight": false},
	{"damage": 14.0, "rate": 1.00, "mag": 6, "reload": 2.0, "gears": 3, "bounces": 2, "chime_every": 4, "bounce_bonus": 0.0, "midnight": false},
	{"damage": 16.0, "rate": 1.08, "mag": 6, "reload": 1.9, "gears": 4, "bounces": 2, "chime_every": 4, "bounce_bonus": 0.0, "midnight": false},
	{"damage": 19.0, "rate": 1.16, "mag": 7, "reload": 1.8, "gears": 4, "bounces": 2, "chime_every": 3, "bounce_bonus": 0.0, "midnight": false},
	{"damage": 22.0, "rate": 1.24, "mag": 8, "reload": 1.7, "gears": 4, "bounces": 2, "chime_every": 3, "bounce_bonus": 0.20, "midnight": false},
	{"damage": 26.0, "rate": 1.34, "mag": 8, "reload": 1.5, "gears": 4, "bounces": 2, "chime_every": 3, "bounce_bonus": 0.20, "midnight": true},
]
const VACUUM_RANKS := [
	{"damage": 11.0, "rate": 1.05, "mag": 6, "reload": 2.0, "reach": 560.0, "cone": 78.0, "pull": 36.0, "slow": 0.0, "salt": false, "twin": false, "fling": 22.0},
	{"damage": 13.0, "rate": 1.14, "mag": 7, "reload": 1.9, "reach": 620.0, "cone": 86.0, "pull": 42.0, "slow": 0.0, "salt": false, "twin": false, "fling": 22.0},
	{"damage": 15.0, "rate": 1.22, "mag": 7, "reload": 1.8, "reach": 620.0, "cone": 86.0, "pull": 42.0, "slow": 0.22, "salt": false, "twin": false, "fling": 22.0},
	{"damage": 18.0, "rate": 1.30, "mag": 8, "reload": 1.7, "reach": 680.0, "cone": 86.0, "pull": 42.0, "slow": 0.22, "salt": true, "twin": false, "fling": 22.0},
	{"damage": 21.0, "rate": 1.38, "mag": 9, "reload": 1.6, "reach": 680.0, "cone": 92.0, "pull": 46.0, "slow": 0.22, "salt": true, "twin": true, "fling": 28.0},
	{"damage": 25.0, "rate": 1.48, "mag": 10, "reload": 1.4, "reach": 740.0, "cone": 96.0, "pull": 48.0, "slow": 0.22, "salt": true, "twin": true, "fling": 46.0},
]


static func handles(weapon: WeaponData) -> bool:
	return weapon != null and IDS.has(weapon.id)


static func is_wacky(weapon_id: String) -> bool:
	return IDS.has(weapon_id)


static func reset(sim: GameSimulation) -> void:
	sim.wacky_state = _blank()


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"orbs": _copy_rows(src["orbs"]),
		"puddles": _copy_rows(src["puddles"]),
		"discs": _copy_rows(src["discs"]),
		"shards": _copy_rows(src["shards"]),
		"slugs": _copy_rows(src["slugs"]),
		"pending": _copy_rows(src["pending"]),
		"coat": _copy_dict(src["coat"]),
		"shots": _copy_dict(src["shots"]),
		"flashes": _copy_rows(src["flashes"]),
		"gears": _copy_rows(src["gears"]),
		"puffs": _copy_rows(src["puffs"]),
	}


static func apply(sim: GameSimulation, data: Dictionary) -> void:
	var blank := _blank()
	if data.is_empty():
		sim.wacky_state = blank
		return
	for key in blank.keys():
		var value = data.get(key, blank[key])
		if value is Dictionary:
			blank[key] = _copy_dict(value)
		elif value is Array:
			blank[key] = _copy_rows(value)
		else:
			blank[key] = value
	sim.wacky_state = blank


static func rank_of(player: PlayerState, weapon_id: String, catalog: Dictionary) -> int:
	var rank := 0
	if player == null:
		return 0
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data != null and data.weapon_id == weapon_id:
			rank = maxi(rank, data.path_rank)
	return clampi(rank, 0, 5)


static func stats(player: PlayerState, weapon_id: String, catalog: Dictionary) -> Dictionary:
	var rank := rank_of(player, weapon_id, catalog)
	if weapon_id == CHANDELIER:
		return CHANDELIER_RANKS[rank]
	if weapon_id == PHONOGRAPH:
		return PHONOGRAPH_RANKS[rank]
	if weapon_id == TOASTER:
		return TOASTER_RANKS[rank]
	if weapon_id == CUCKOO:
		return CUCKOO_RANKS[rank]
	if weapon_id == VACUUM:
		return VACUUM_RANKS[rank]
	return {}


static func magazine_size(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	if not handles(weapon):
		return -1
	return int(stats(player, weapon.id, sim.weapon_upgrades).get("mag", weapon.magazine_size))


static func reload_seconds(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if not handles(weapon):
		return -1.0
	var base := float(stats(player, weapon.id, sim.weapon_upgrades).get("reload", weapon.reload_seconds))
	var faster := clampf(sim._stat_sum(player, UpgradeData.Stat.RELOAD_SPEED), 0.0, 0.65)
	return base * (1.0 - faster)


static func shots_per_second(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if not handles(weapon):
		return -1.0
	var rate := float(stats(player, weapon.id, sim.weapon_upgrades).get("rate", weapon.shots_per_second))
	rate *= 1.0 + sim._stat_sum(player, UpgradeData.Stat.FIRE_RATE)
	if player.fire_slow_left > 0.0:
		rate *= 1.0 - clampf(player.fire_slow_amount, 0.0, 0.8)
	return maxf(rate, 0.05)


static func coated(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null:
		return false
	return float(_state(sim)["coat"].get(str(enemy.id), 0.0)) > 0.0


static func taken_multiplier(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String, style: String) -> float:
	if enemy == null or not coated(sim, enemy):
		return 1.0
	var owner := sim.player_by_id(owner_id)
	if owner == null:
		return 1.0
	var tallow := false
	for gun_id in owner.owned_weapons:
		if str(gun_id) == CHANDELIER and bool(stats(owner, CHANDELIER, sim.weapon_upgrades).get("tallow", false)):
			tallow = true
			break
	if not tallow:
		return 1.0
	if _is_burn_or_blast(weapon_id, style):
		return 1.0 + TALLOW_BONUS
	return 1.0


static func tick_holder(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, delta: float, allow_fire: bool) -> void:
	var ghost := AbilityRules.spectral_on(player)
	if ghost and player.reload_left > 0.0:
		sim._finish_reload(player, weapon)
	if not ghost and player.reload_left > 0.0:
		player.reload_left = maxf(player.reload_left - delta, 0.0)
		if player.reload_left > 0.0:
			return
		sim._finish_reload(player, weapon)
	var mag := magazine_size(sim, player, weapon)
	if not ghost and mag > 0 and player.ammo <= 0:
		_begin_reload(sim, player, weapon)
		return
	if not ghost and mag > 0 and player.ammo < mag and target == null and player.no_target_time >= weapon.idle_reload_seconds:
		_begin_reload(sim, player, weapon)
		return
	if not allow_fire or player.swap_left > 0.0 or player.cooldown > 0.0:
		return
	if target == null:
		return
	if weapon.id == CHANDELIER:
		_fire_chandelier(sim, player, weapon, target, ghost)
	elif weapon.id == PHONOGRAPH:
		_fire_phonograph(sim, player, weapon, target, ghost)
	elif weapon.id == CUCKOO:
		_fire_cuckoo(sim, player, weapon, target, ghost)
	elif weapon.id == VACUUM:
		_fire_vacuum(sim, player, weapon, target, ghost)
	else:
		_fire_toaster(sim, player, weapon, target, ghost)


static func tick_world(sim: GameSimulation, delta: float) -> void:
	_decay_coat(sim, delta)
	_tick_orbs(sim, delta)
	_tick_puddles(sim, delta)
	_tick_discs(sim, delta)
	_tick_shards(sim, delta)
	_tick_pending(sim, delta)
	_tick_slugs(sim, delta)
	_tick_gears(sim, delta)
	_tick_puffs(sim, delta)
	_decay_flashes(sim, delta)


static func on_kill(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String, style: String) -> void:
	if enemy == null:
		return
	_state(sim)["coat"].erase(str(enemy.id))
	if style != "ding":
		return
	var owner := sim.player_by_id(owner_id)
	if owner == null:
		return
	if not bool(stats(owner, TOASTER, sim.weapon_upgrades).get("offering", false)):
		return
	if (_state(sim)["slugs"] as Array).size() >= 24:
		return
	_eject_crust(sim, enemy, owner_id)


static func _fire_chandelier(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	var row := stats(player, weapon.id, sim.weapon_upgrades)
	var muzzle := sim.muzzle_position(player)
	var aim := sim._body_center(target)
	var shots := int(_state(sim)["shots"].get(str(player.id), 0)) + 1
	_state(sim)["shots"][str(player.id)] = shots
	var ballroom := bool(row["ballroom"]) and shots % BALLROOM_EVERY == 0
	var count := 2 if bool(row["twin"]) and not ballroom else 1
	var damage := _scaled(sim, player, float(row["damage"]))
	for i in count:
		var land := aim
		if count == 2:
			land.x += -18.0 if i == 0 else 18.0
		_spawn_orb(sim, player.id, muzzle, land, damage, row, ballroom, false)
	_after_shot(sim, player, weapon, ghost, muzzle, "shot_chandelier")


static func _spawn_orb(sim: GameSimulation, owner: int, origin: Vector2, land: Vector2, damage: float, row: Dictionary, ballroom: bool, flaming: bool) -> void:
	var dist := origin.distance_to(land)
	var flight := clampf(dist / 680.0, 0.32, 0.88)
	(_state(sim)["orbs"] as Array).append({
		"ox": origin.x, "oy": origin.y, "tx": land.x, "ty": land.y,
		"age": 0.0, "flight": flight, "h": clampf(dist * 0.34, 90.0, 220.0),
		"owner": owner, "damage": damage, "puddle_r": float(row["puddle_r"]),
		"puddle_t": float(row["puddle_t"]), "slow": float(row["slow"]),
		"coat": bool(row["coat"]), "bounce": bool(row["bounce"]) and not ballroom,
		"bounced": false, "ballroom": ballroom, "flaming": flaming or ballroom,
	})


static func _fire_phonograph(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	var row := stats(player, weapon.id, sim.weapon_upgrades)
	var muzzle := sim.muzzle_position(player)
	var aim := sim._body_center(target)
	var dir := aim - muzzle
	if dir.length_squared() < 1.0:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var speed := 620.0 * float(row["speed"])
	(_state(sim)["discs"] as Array).append({
		"x": muzzle.x, "y": muzzle.y, "vx": dir.x * speed, "vy": dir.y * speed,
		"owner": player.id, "damage": _scaled(sim, player, float(row["damage"])),
		"bounces": 0, "max_bounces": int(row["bounces"]), "search": float(row["search"]),
		"bite": bool(row["bite"]), "needle": bool(row["needle"]), "finale": bool(row["finale"]),
		"cyan": float(row["speed"]) > 1.0, "hit": [], "life": 2.4,
	})
	_after_shot(sim, player, weapon, ghost, muzzle, "shot_phonograph")


static func _fire_toaster(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	var row := stats(player, weapon.id, sim.weapon_upgrades)
	var muzzle := sim.muzzle_position(player)
	_launch_slug(sim, player, target, row, muzzle)
	if bool(row["twin"]):
		(_state(sim)["pending"] as Array).append({
			"t": DOUBLE_GAP, "owner": player.id, "tx": target.x, "ty": target.y, "id": target.id,
		})
	_after_shot(sim, player, weapon, ghost, muzzle, "shot_toaster")


static func _launch_slug(sim: GameSimulation, player: PlayerState, target: EnemyState, row: Dictionary, muzzle: Vector2) -> void:
	var aim := sim._body_center(target) if target != null else muzzle + Vector2(0, 180)
	var dist := muzzle.distance_to(aim)
	(_state(sim)["slugs"] as Array).append({
		"ox": muzzle.x, "oy": muzzle.y, "tx": aim.x, "ty": aim.y,
		"age": 0.0, "flight": clampf(dist / 700.0, 0.28, 0.8), "h": clampf(dist * 0.22, 50.0, 140.0),
		"owner": player.id, "damage": _scaled(sim, player, float(row["damage"])),
		"pop": float(row["pop"]), "radius": float(row["radius"]),
		"crispy": bool(row["crispy"]), "swarm": bool(row["swarm"]),
		"stuck": false, "stick": 0.0, "enemy": target.id if target != null else -1,
		"x": muzzle.x, "y": muzzle.y,
	})


static func _tick_orbs(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["orbs"]:
		var item: Dictionary = raw
		item["age"] = float(item["age"]) + delta
		if float(item["age"]) < float(item["flight"]):
			keep.append(item)
			continue
		var land := Vector2(float(item["tx"]), float(item["ty"]))
		if bool(item["ballroom"]) and not bool(item.get("shattered", false)):
			_shatter_ballroom(sim, item, land)
			continue
		_land_orb(sim, item, land)
		if bool(item["bounce"]) and not bool(item["bounced"]):
			item["bounced"] = true
			item["ox"] = land.x
			item["oy"] = land.y
			item["tx"] = land.x
			item["ty"] = minf(land.y + 96.0, sim.config.spawn_y - 12.0)
			item["age"] = 0.0
			item["flight"] = 0.28
			item["h"] = 42.0
			item["puddle_r"] = float(item["puddle_r"]) * 0.62
			keep.append(item)
	_state(sim)["orbs"] = keep


static func _land_orb(sim: GameSimulation, item: Dictionary, land: Vector2) -> void:
	var owner := int(item["owner"])
	var hit := false
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if land.distance_to(sim._body_center(enemy)) > 28.0 + sim.body_radius_of(enemy) * 0.3:
			continue
		sim.hurt_enemy(enemy, float(item["damage"]), owner, sim._body_center(enemy), CHANDELIER, "wax")
		hit = true
		if bool(item["coat"]):
			_coat(sim, enemy)
		if bool(item["flaming"]):
			HordeGuns._ignite(sim, enemy, owner, 5.0, 1.6)
	_add_puddle(sim, land, float(item["puddle_r"]), float(item["puddle_t"]), float(item["slow"]), bool(item["coat"]), owner)
	_push_flash(sim, {"kind": "splat", "x": land.x, "y": land.y, "r": float(item["puddle_r"]), "life": 0.28})
	sim.events.append({"kind": "wacky", "sound": "chandelier_splat", "player_id": owner, "pos": land})
	if hit:
		_note_hit(sim, owner)


static func _shatter_ballroom(sim: GameSimulation, item: Dictionary, land: Vector2) -> void:
	var owner := int(item["owner"])
	var row := CHANDELIER_RANKS[5]
	for i in 4:
		var ang := float(i) * TAU / 4.0 + 0.3
		var dest := land + Vector2(cos(ang), sin(ang)) * 54.0
		_spawn_orb(sim, owner, land, dest, float(item["damage"]) * 0.55, row, false, true)
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if land.distance_to(sim._body_center(enemy)) > 90.0:
			continue
		if Rindwalker.is_cracked(enemy):
			HordeGuns._ignite(sim, enemy, owner, 6.0, 2.0)
			Rindwalker.relight(sim, enemy)
	_push_flash(sim, {"kind": "ballroom", "x": land.x, "y": land.y, "r": 90.0, "life": 0.4})
	sim.events.append({"kind": "wacky", "sound": "chandelier_splat", "player_id": owner, "pos": land})


static func _tick_puddles(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["puddles"]:
		var puddle: Dictionary = raw
		puddle["t"] = float(puddle["t"]) - delta
		if float(puddle["t"]) <= 0.0:
			continue
		var at := Vector2(float(puddle["x"]), float(puddle["y"]))
		for enemy in sim.enemies:
			if not _hostile(sim, enemy):
				continue
			if at.distance_to(sim._body_center(enemy)) > float(puddle["r"]):
				continue
			enemy.slow_amount = maxf(enemy.slow_amount, float(puddle["slow"]))
			enemy.slow_left = maxf(enemy.slow_left, 0.25)
			if bool(puddle.get("coat", false)):
				_coat(sim, enemy)
		keep.append(puddle)
	_state(sim)["puddles"] = keep


static func _tick_discs(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["discs"]:
		var disc: Dictionary = raw
		disc["life"] = float(disc["life"]) - delta
		disc["x"] = float(disc["x"]) + float(disc["vx"]) * delta
		disc["y"] = float(disc["y"]) + float(disc["vy"]) * delta
		if float(disc["life"]) <= 0.0 or float(disc["y"]) > sim.config.spawn_y + 20.0:
			continue
		var at := Vector2(float(disc["x"]), float(disc["y"]))
		var struck: EnemyState = null
		for enemy in sim.enemies:
			if not _hostile(sim, enemy):
				continue
			if (disc["hit"] as Array).has(enemy.id):
				continue
			if at.distance_to(sim._body_center(enemy)) > 22.0 + sim.body_radius_of(enemy) * 0.35:
				continue
			struck = enemy
			break
		if struck != null:
			var bounce_n := int(disc["bounces"])
			var amount := float(disc["damage"])
			if bool(disc["bite"]):
				amount *= 1.0 + 0.10 * float(bounce_n)
			sim.hurt_enemy(struck, amount, int(disc["owner"]), sim._body_center(struck), PHONOGRAPH, "vinyl")
			(disc["hit"] as Array).append(struck.id)
			_note_hit(sim, int(disc["owner"]))
			sim.events.append({"kind": "wacky", "sound": "phonograph_ping", "player_id": int(disc["owner"]), "pos": at, "bounce": bounce_n})
			if bounce_n < int(disc["max_bounces"]):
				var nxt := _nearest_unhit(sim, disc["hit"], sim._body_center(struck), float(disc["search"]))
				if nxt != null:
					if bool(disc["needle"]):
						_needle(sim, struck, int(disc["owner"]))
						_needle(sim, nxt, int(disc["owner"]))
					var dest := sim._body_center(nxt)
					var dir := dest - at
					if dir.length_squared() < 1.0:
						dir = Vector2.DOWN
					else:
						dir = dir.normalized()
					var speed := Vector2(float(disc["vx"]), float(disc["vy"])).length()
					disc["vx"] = dir.x * speed
					disc["vy"] = dir.y * speed
					disc["bounces"] = bounce_n + 1
					if bool(disc["finale"]) and int(disc["bounces"]) >= int(disc["max_bounces"]):
						_shatter_lp(sim, disc, at)
						continue
					keep.append(disc)
					continue
			if bool(disc["finale"]) and bounce_n >= int(disc["max_bounces"]):
				_shatter_lp(sim, disc, at)
				continue
			continue
		keep.append(disc)
	_state(sim)["discs"] = keep


static func _shatter_lp(sim: GameSimulation, disc: Dictionary, at: Vector2) -> void:
	var owner := int(disc["owner"])
	var player := sim.player_by_id(owner)
	var crit_mult := 1.5
	if sim.progression != null:
		crit_mult = sim.progression.base_crit_multiplier
	var shard_dmg := float(disc["damage"]) * crit_mult
	for i in SHARD_COUNT:
		var ang := -0.7 + float(i) * 0.7
		var dir := Vector2(sin(ang), cos(ang)).normalized()
		(_state(sim)["shards"] as Array).append({
			"x": at.x, "y": at.y, "vx": dir.x * 340.0, "vy": dir.y * 340.0,
			"life": 0.38, "owner": owner, "damage": shard_dmg, "hit": false,
		})
	_push_flash(sim, {"kind": "lp", "x": at.x, "y": at.y, "r": 48.0, "life": 0.3})
	if player != null:
		player.stat_crits += 1


static func _tick_shards(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["shards"]:
		var shard: Dictionary = raw
		if bool(shard["hit"]) or float(shard["life"]) <= 0.0:
			continue
		shard["life"] = float(shard["life"]) - delta
		shard["x"] = float(shard["x"]) + float(shard["vx"]) * delta
		shard["y"] = float(shard["y"]) + float(shard["vy"]) * delta
		var at := Vector2(float(shard["x"]), float(shard["y"]))
		for enemy in sim.enemies:
			if not _hostile(sim, enemy):
				continue
			if at.distance_to(sim._body_center(enemy)) > 20.0 + sim.body_radius_of(enemy) * 0.3:
				continue
			sim.hurt_enemy(enemy, float(shard["damage"]), int(shard["owner"]), sim._body_center(enemy), PHONOGRAPH, "vinyl_shard", true)
			shard["hit"] = true
			break
		if not bool(shard["hit"]) and float(shard["life"]) > 0.0:
			keep.append(shard)
	_state(sim)["shards"] = keep


static func _tick_pending(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["pending"]:
		var row: Dictionary = raw
		row["t"] = float(row["t"]) - delta
		if float(row["t"]) > 0.0:
			keep.append(row)
			continue
		var player := sim.player_by_id(int(row["owner"]))
		if player == null:
			continue
		var target := sim.enemy_by_id(int(row["id"]))
		var stats_row := stats(player, TOASTER, sim.weapon_upgrades)
		_launch_slug(sim, player, target, stats_row, sim.muzzle_position(player))
	_state(sim)["pending"] = keep


static func _tick_slugs(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["slugs"]:
		var slug: Dictionary = raw
		if bool(slug["stuck"]):
			var prey := sim.enemy_by_id(int(slug["enemy"]))
			if prey != null and prey.hp > 0.0:
				slug["x"] = prey.x
				slug["y"] = prey.y - 24.0
			slug["stick"] = float(slug["stick"]) - delta
			if float(slug["stick"]) > 0.0:
				keep.append(slug)
				continue
			_ding(sim, slug)
			continue
		slug["age"] = float(slug["age"]) + delta
		var at := arc_point(slug)
		slug["x"] = at.x
		slug["y"] = at.y
		if float(slug["age"]) < float(slug["flight"]):
			keep.append(slug)
			continue
		var land := Vector2(float(slug["tx"]), float(slug["ty"]))
		var stuck_on := _nearest_at(sim, land, 36.0)
		if stuck_on != null:
			sim.hurt_enemy(stuck_on, float(slug["damage"]), int(slug["owner"]), sim._body_center(stuck_on), TOASTER, "toast")
			_note_hit(sim, int(slug["owner"]))
			slug["stuck"] = true
			slug["stick"] = STICK_TIME
			slug["enemy"] = stuck_on.id
			slug["x"] = stuck_on.x
			slug["y"] = stuck_on.y - 24.0
			keep.append(slug)
		else:
			slug["stuck"] = true
			slug["stick"] = STICK_TIME
			slug["x"] = land.x
			slug["y"] = land.y
			keep.append(slug)
	_state(sim)["slugs"] = keep


static func _ding(sim: GameSimulation, slug: Dictionary) -> void:
	var at := Vector2(float(slug["x"]), float(slug["y"]))
	var owner := int(slug["owner"])
	var radius := float(slug["radius"])
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if at.distance_to(sim._body_center(enemy)) > radius + sim.body_radius_of(enemy) * 0.25:
			continue
		sim.hurt_enemy(enemy, float(slug["pop"]), owner, sim._body_center(enemy), TOASTER, "ding")
		if enemy.hp <= 0.0:
			continue
		if bool(slug["crispy"]) and (enemy.type_id == "crawler" or enemy.type_id == "fast_skeleton"):
			_shove(sim, enemy, CRISPY_PUSH)
		if bool(slug["swarm"]):
			_push_apart(sim, enemy, at)
	_push_flash(sim, {"kind": "ding", "x": at.x, "y": at.y, "r": radius, "life": 0.32})
	sim.events.append({"kind": "wacky", "sound": "toaster_ding", "player_id": owner, "pos": at})


static func _eject_crust(sim: GameSimulation, enemy: EnemyState, owner: int) -> void:
	var origin := Vector2(enemy.x, enemy.y - 20.0)
	for i in CRUST_COUNT:
		var prey := _nearest_except(sim, enemy, origin, 180.0)
		var dest := origin + Vector2(-30.0 if i == 0 else 30.0, 40.0)
		var prey_id := -1
		if prey != null:
			dest = sim._body_center(prey)
			prey_id = prey.id
		(_state(sim)["slugs"] as Array).append({
			"ox": origin.x, "oy": origin.y, "tx": dest.x, "ty": dest.y,
			"age": 0.0, "flight": 0.22, "h": 36.0, "owner": owner,
			"damage": 8.0, "pop": 12.0, "radius": 40.0, "crispy": false, "swarm": false,
			"stuck": false, "stick": 0.0, "enemy": prey_id, "x": origin.x, "y": origin.y,
			"crust": true,
		})


static func _needle(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	if enemy == null or enemy.hp <= 0.0:
		return
	enemy.stun_left = maxf(enemy.stun_left, NEEDLE_STAGGER)
	enemy.attacking = false
	enemy.swing = 0.0
	if enemy.type_id == "banshee":
		enemy.shriek_windup = 0.0
		enemy.shriek_gap = maxf(enemy.shriek_gap, 1.6)
		sim.events.append({"kind": "wacky", "sound": "phonograph_ping", "player_id": owner_id, "pos": Vector2(enemy.x, enemy.y)})


static func _coat(sim: GameSimulation, enemy: EnemyState) -> void:
	_state(sim)["coat"][str(enemy.id)] = WAX_COAT_TIME


static func _decay_coat(sim: GameSimulation, delta: float) -> void:
	var coat: Dictionary = _state(sim)["coat"]
	var drop: Array[String] = []
	for id in coat.keys():
		coat[id] = float(coat[id]) - delta
		if float(coat[id]) <= 0.0:
			drop.append(str(id))
	for id in drop:
		coat.erase(id)


static func _add_puddle(sim: GameSimulation, at: Vector2, radius: float, time: float, slow: float, coat: bool, owner: int) -> void:
	var puddles: Array = _state(sim)["puddles"]
	if puddles.size() >= 16:
		puddles.pop_front()
	puddles.append({"x": at.x, "y": at.y, "r": radius, "t": time, "slow": slow, "coat": coat, "owner": owner})


static func _after_shot(sim: GameSimulation, player: PlayerState, weapon: WeaponData, ghost: bool, muzzle: Vector2, sound: String) -> void:
	player.stat_shots += 1
	player.cooldown = 1.0 / maxf(shots_per_second(sim, player, weapon), 0.05)
	if not ghost:
		player.ammo -= 1
		if player.ammo <= 0:
			_begin_reload(sim, player, weapon)
	sim.events.append({"kind": "wacky", "sound": sound, "player_id": player.id, "pos": muzzle})
	sim.events.append({
		"kind": "shot", "player_id": player.id, "pos": muzzle, "dir": Vector2.DOWN,
		"crit": false, "sound": sound, "flash": weapon.flash_style, "weapon_id": weapon.id,
	})


static func _fire_cuckoo(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	var row := stats(player, weapon.id, sim.weapon_upgrades)
	var muzzle := sim.muzzle_position(player)
	var aim := sim._body_center(target)
	var dir := aim - muzzle
	if dir.length_squared() < 1.0:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var shots := int(_state(sim)["shots"].get(str(player.id), 0)) + 1
	_state(sim)["shots"][str(player.id)] = shots
	var count := int(row["gears"])
	var damage := _scaled(sim, player, float(row["damage"]))
	for i in count:
		var spread := (float(i) - float(count - 1) * 0.5) * 0.11
		var shot_dir := dir.rotated(spread)
		(_state(sim)["gears"] as Array).append({
			"x": muzzle.x, "y": muzzle.y, "vx": shot_dir.x * 540.0, "vy": shot_dir.y * 540.0,
			"owner": player.id, "damage": damage, "bounces": 0, "max_bounces": int(row["bounces"]),
			"bounce_bonus": float(row["bounce_bonus"]), "hit": [], "life": 1.8, "spin": 0.0,
		})
	var chime_every := maxi(int(row["chime_every"]), 1)
	if shots % chime_every == 0:
		_cuckoo_chime(sim, player, target, row, damage)
	_after_shot(sim, player, weapon, ghost, muzzle, "shot_phonograph")
	if shots % chime_every == 0:
		sim.events.append({"kind": "wacky", "sound": "chime", "player_id": player.id, "pos": aim})


static func _cuckoo_chime(sim: GameSimulation, player: PlayerState, target: EnemyState, row: Dictionary, damage: float) -> void:
	var at := sim._body_center(target)
	var radius := 90.0 if bool(row["midnight"]) else 54.0
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		if at.distance_to(sim._body_center(enemy)) > radius + sim.body_radius_of(enemy) * 0.25:
			continue
		enemy.stun_left = maxf(enemy.stun_left, 0.28)
		enemy.attacking = false
		enemy.swing = 0.0
		if bool(row["midnight"]):
			sim.hurt_enemy(enemy, damage * 0.45, player.id, sim._body_center(enemy), CUCKOO, "chime")
			_note_hit(sim, player.id)
	_push_flash(sim, {"kind": "chime", "x": at.x, "y": at.y, "r": radius, "life": 0.32})


static func _tick_gears(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["gears"]:
		var gear: Dictionary = raw
		gear["life"] = float(gear["life"]) - delta
		gear["spin"] = float(gear.get("spin", 0.0)) + delta * 14.0
		gear["x"] = float(gear["x"]) + float(gear["vx"]) * delta
		gear["y"] = float(gear["y"]) + float(gear["vy"]) * delta
		if float(gear["life"]) <= 0.0 or float(gear["y"]) > sim.config.spawn_y + 20.0:
			continue
		var at := Vector2(float(gear["x"]), float(gear["y"]))
		var struck: EnemyState = null
		for enemy in sim.enemies:
			if not _hostile(sim, enemy):
				continue
			if (gear["hit"] as Array).has(enemy.id):
				continue
			if at.distance_to(sim._body_center(enemy)) > 20.0 + sim.body_radius_of(enemy) * 0.32:
				continue
			struck = enemy
			break
		if struck != null:
			var bounce_n := int(gear["bounces"])
			var amount := float(gear["damage"])
			if bounce_n > 0:
				amount *= 1.0 + float(gear.get("bounce_bonus", 0.0))
			sim.hurt_enemy(struck, amount, int(gear["owner"]), sim._body_center(struck), CUCKOO, "gear")
			(gear["hit"] as Array).append(struck.id)
			_note_hit(sim, int(gear["owner"]))
			if bounce_n < int(gear["max_bounces"]):
				var nxt := _nearest_unhit(sim, gear["hit"], sim._body_center(struck), 150.0)
				if nxt != null:
					var dest := sim._body_center(nxt)
					var dir := dest - at
					if dir.length_squared() < 1.0:
						dir = Vector2.DOWN
					else:
						dir = dir.normalized()
					var speed := Vector2(float(gear["vx"]), float(gear["vy"])).length()
					gear["vx"] = dir.x * speed
					gear["vy"] = dir.y * speed
					gear["bounces"] = bounce_n + 1
					keep.append(gear)
					continue
			continue
		keep.append(gear)
	_state(sim)["gears"] = keep


static func _fire_vacuum(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, ghost: bool) -> void:
	var row := stats(player, weapon.id, sim.weapon_upgrades)
	var muzzle := sim.muzzle_position(player)
	_vacuum_puff(sim, player, target, row, muzzle)
	if bool(row["twin"]):
		(_state(sim)["puffs"] as Array).append({
			"t": 0.10, "owner": player.id, "tx": target.x, "ty": target.y, "id": target.id, "pending": true,
		})
	_after_shot(sim, player, weapon, ghost, muzzle, "organ")


static func _vacuum_puff(sim: GameSimulation, player: PlayerState, target: EnemyState, row: Dictionary, muzzle: Vector2) -> void:
	var aim := sim._body_center(target) if target != null else muzzle + Vector2(0, 160)
	var dir := aim - muzzle
	if dir.length_squared() < 1.0:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var reach := float(row["reach"])
	var cone := float(row["cone"])
	var pull := float(row["pull"])
	var damage := _scaled(sim, player, float(row["damage"]))
	var focus := muzzle + dir * minf(reach * 0.55, muzzle.distance_to(aim))
	for enemy in sim.enemies:
		if not _hostile(sim, enemy):
			continue
		var body := sim._body_center(enemy)
		var offset := body - muzzle
		var along := offset.dot(dir)
		if along < 8.0 or along > reach:
			continue
		var lateral := absf(offset.x * dir.y - offset.y * dir.x)
		if lateral > cone:
			continue
		sim.hurt_enemy(enemy, damage, player.id, body, VACUUM, "vacuum")
		_note_hit(sim, player.id)
		var toward := focus - Vector2(enemy.x, enemy.y)
		if toward.length_squared() > 1.0:
			toward = toward.normalized()
			enemy.x = clampf(enemy.x + toward.x * pull, 48.0, 1872.0)
			enemy.y = clampf(enemy.y + toward.y * pull * 0.45, 80.0, sim.config.spawn_y - 8.0)
		if float(row["slow"]) > 0.0:
			enemy.slow_amount = maxf(enemy.slow_amount, float(row["slow"]))
			enemy.slow_left = maxf(enemy.slow_left, 0.8)
		if bool(row["salt"]) and enemy.type_id == "banshee":
			enemy.phase_left = 0.0
			enemy.stun_left = maxf(enemy.stun_left, 0.35)
			sim.events.append({"kind": "wacky", "sound": "salt_snag", "player_id": player.id, "pos": body})
		_shove(sim, enemy, float(row["fling"]))
	_push_flash(sim, {"kind": "vacuum", "x": focus.x, "y": focus.y, "r": cone, "life": 0.28})
	sim.events.append({"kind": "wacky", "sound": "salt_flash", "player_id": player.id, "pos": focus})


static func _tick_puffs(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["puffs"]:
		var row: Dictionary = raw
		if not bool(row.get("pending", false)):
			continue
		row["t"] = float(row["t"]) - delta
		if float(row["t"]) > 0.0:
			keep.append(row)
			continue
		var player := sim.player_by_id(int(row["owner"]))
		if player == null:
			continue
		var target := sim.enemy_by_id(int(row["id"]))
		_vacuum_puff(sim, player, target, stats(player, VACUUM, sim.weapon_upgrades), sim.muzzle_position(player))
	_state(sim)["puffs"] = keep


static func _begin_reload(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	if player.reload_left > 0.0 or magazine_size(sim, player, weapon) <= 0:
		return
	var duration := sim._reload_seconds(player, weapon)
	player.reload_duration = duration
	player.reload_left = duration
	sim.events.append({"kind": "reload_started", "player_id": player.id})
	var reload_sound := "chandelier_reload"
	if weapon.id == PHONOGRAPH:
		reload_sound = "phonograph_reload"
	elif weapon.id == TOASTER:
		reload_sound = "toaster_reload"
	elif weapon.id == CUCKOO:
		reload_sound = "reload_click"
	elif weapon.id == VACUUM:
		reload_sound = "reload_clack"
	sim.events.append({"kind": "wacky", "sound": reload_sound, "player_id": player.id})


static func _scaled(sim: GameSimulation, player: PlayerState, base: float) -> float:
	var amount := base * Gunfire.damage_factor(sim._stat_sum(player, UpgradeData.Stat.DAMAGE), 0.0)
	if AbilityRules.spectral_on(player):
		amount *= float(AbilityRules.stats_for(sim, player).get("mult", 1.0))
	return amount


static func _is_burn_or_blast(weapon_id: String, style: String) -> bool:
	if style in ["burn", "ding", "flask", "explosion", "rind_burst", "wax_fire", "crust"]:
		return true
	return weapon_id in ["censer", "pumpkin", "toaster"]


static func _hostile(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null or enemy.hp <= 0.0:
		return false
	if not sim._engageable(enemy) or sim.is_untargetable(enemy):
		return false
	return true


static func _nearest_except(sim: GameSimulation, skip: EnemyState, at: Vector2, limit: float) -> EnemyState:
	var skip_ids: Array = []
	if skip != null:
		skip_ids.append(skip.id)
	return _nearest_unhit(sim, skip_ids, at, limit)


static func _nearest_unhit(sim: GameSimulation, skip_ids: Array, at: Vector2, limit: float) -> EnemyState:
	var best: EnemyState = null
	var best_d := limit
	for enemy in sim.enemies:
		if not _hostile(sim, enemy) or skip_ids.has(enemy.id):
			continue
		var dist := at.distance_to(sim._body_center(enemy))
		if dist < best_d:
			best = enemy
			best_d = dist
	return best


static func _nearest_at(sim: GameSimulation, at: Vector2, limit: float) -> EnemyState:
	return _nearest_except(sim, null, at, limit)


static func _shove(sim: GameSimulation, enemy: EnemyState, pixels: float) -> void:
	enemy.y = minf(enemy.y + pixels, sim.config.spawn_y - 8.0)
	if enemy.attacking:
		enemy.attacking = false
		enemy.swing = 0.0


static func _push_apart(sim: GameSimulation, enemy: EnemyState, at: Vector2) -> void:
	var dir := Vector2(enemy.x, enemy.y) - at
	if dir.length_squared() < 1.0:
		dir = Vector2.RIGHT
	else:
		dir = dir.normalized()
	enemy.x = clampf(enemy.x + dir.x * SWARM_PUSH, 48.0, 1872.0)
	enemy.y = clampf(enemy.y + absf(dir.y) * SWARM_PUSH * 0.35, 80.0, sim.config.spawn_y - 8.0)


static func _note_hit(sim: GameSimulation, owner_id: int) -> void:
	var player := sim.player_by_id(owner_id)
	if player != null:
		player.stat_hits += 1


static func _push_flash(sim: GameSimulation, flash: Dictionary) -> void:
	var flashes: Array = _state(sim)["flashes"]
	if flashes.size() >= 24:
		flashes.pop_front()
	flashes.append(flash)


static func _decay_flashes(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for raw in _state(sim)["flashes"]:
		var flash: Dictionary = raw
		flash["life"] = float(flash["life"]) - delta
		if float(flash["life"]) > 0.0:
			keep.append(flash)
	_state(sim)["flashes"] = keep


static func arc_point(row: Dictionary) -> Vector2:
	var flight := maxf(float(row.get("flight", 0.4)), 0.05)
	var u := clampf(float(row.get("age", 0.0)) / flight, 0.0, 1.0)
	var origin := Vector2(float(row.get("ox", 0.0)), float(row.get("oy", 0.0)))
	var land := Vector2(float(row.get("tx", 0.0)), float(row.get("ty", 0.0)))
	var pos := origin.lerp(land, u)
	pos.y -= sin(u * PI) * float(row.get("h", 80.0))
	return pos


static func _blank() -> Dictionary:
	return {
		"orbs": [],
		"puddles": [],
		"discs": [],
		"shards": [],
		"slugs": [],
		"pending": [],
		"coat": {},
		"shots": {},
		"flashes": [],
		"gears": [],
		"puffs": [],
	}


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.wacky_state.is_empty() or not sim.wacky_state.has("orbs"):
		sim.wacky_state = _blank()
		return sim.wacky_state
	var blank := _blank()
	for key in blank.keys():
		if not sim.wacky_state.has(key):
			sim.wacky_state[key] = blank[key]
	return sim.wacky_state


static func _copy_rows(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		if row is Dictionary:
			var copy: Dictionary = (row as Dictionary).duplicate()
			if copy.has("hit") and copy["hit"] is Array:
				copy["hit"] = (copy["hit"] as Array).duplicate()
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
