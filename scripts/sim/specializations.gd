extends RefCounted
class_name Specializations

## Level-up paths for the five core guns. Rank 1 of a path locks that gun.
## Critical hits and headshots are the same roll, read through Gunfire.
## Other guns keep their own shop-era behaviors; this file only adds the new trees
## and the shared timers those trees need.

const CORE: Array[String] = ["starter_pistol", "smg", "crossbow", "shotgun", "rifle"]
const CHAIN_CAP := 4
const BOOM_CAP := 8
const RICOCHET_CHANCE := 0.18
const STAGGER_CHANCE := 0.16
const CRIPPLE_CHANCE := 0.22
const SHELL_CHANCE := 0.28
const BARRAGE_HITS := 20
const ENDLESS_HITS := 15
const FAN_TIME := 2.8
const AUTO_TIME := 3.0
const FRENZY_TIME := 4.0
const REAPER_RAMP := 1.45
## The porch is about 410px from the muzzle. Close means the attack line,
## not a zombie still walking the hill.
const POINT_RANGE := 480.0
const BRUTAL_RANGE := 540.0


static func reset(sim: GameSimulation) -> void:
	sim.spec_state = _blank()


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"players": (src["players"] as Dictionary).duplicate(true),
		"bleed": (src["bleed"] as Dictionary).duplicate(true),
		"burn": (src["burn"] as Dictionary).duplicate(true),
		"launched": _copy_rows(src["launched"]),
		"boomed": (src["boomed"] as Dictionary).duplicate(true),
		"depth": int(src["depth"]),
		"booms": int(src["booms"]),
	}


static func apply(sim: GameSimulation, data: Dictionary) -> void:
	var blank := _blank()
	if data.is_empty():
		sim.spec_state = blank
		return
	blank["players"] = (data.get("players", {}) as Dictionary).duplicate(true)
	blank["bleed"] = (data.get("bleed", {}) as Dictionary).duplicate(true)
	blank["burn"] = (data.get("burn", {}) as Dictionary).duplicate(true)
	blank["launched"] = _copy_rows(data.get("launched", []))
	blank["boomed"] = (data.get("boomed", {}) as Dictionary).duplicate(true)
	blank["depth"] = int(data.get("depth", 0))
	blank["booms"] = int(data.get("booms", 0))
	sim.spec_state = blank


static func eligible_weapon_upgrades(sim: GameSimulation, player: PlayerState) -> Array[String]:
	var out: Array[String] = []
	if sim == null or player == null:
		return out
	for id in sim.weapon_upgrades.keys():
		var data: WeaponUpgradeData = sim.weapon_upgrades[id]
		if data == null or not player.owned_weapons.has(data.weapon_id):
			continue
		if data.is_masterwork:
			continue
		if int(player.gun_ranks.get(data.id, 0)) >= data.max_stacks:
			continue
		if WeaponPaths.block_reason(player, data, sim.weapon_upgrades) != "":
			continue
		if data.wave_gate > 0 and sim.reached_wave() < data.wave_gate:
			continue
		out.append(str(id))
	out.sort()
	return out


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


static func crit_chance_bonus(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or player == null:
		return 0.0
	var bonus := 0.0
	var same := _same_hits(sim, player, weapon.id)
	if has_behavior(sim, player, weapon.id, "steady_hands"):
		bonus += minf(float(same) * 0.03, 0.15)
	if has_behavior(sim, player, weapon.id, "target_acquisition"):
		bonus += minf(float(same) * 0.03, 0.15)
	if has_behavior(sim, player, weapon.id, "perfect_aim"):
		bonus += 0.20
	if has_behavior(sim, player, weapon.id, "improved_sights") or has_behavior(sim, player, weapon.id, ""):
		pass
	if _has_rank(sim, player, weapon.id, "rifle_a1_sights"):
		bonus += 0.05
	return bonus


static func _has_rank(sim: GameSimulation, player: PlayerState, weapon_id: String, rank_id: String) -> bool:
	if player == null or int(player.gun_ranks.get(rank_id, 0)) <= 0:
		return false
	var data: WeaponUpgradeData = sim.weapon_upgrades.get(rank_id)
	return data != null and data.weapon_id == weapon_id


static func crit_damage_bonus(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or player == null:
		return 0.0
	var bonus := 0.0
	if has_behavior(sim, player, weapon.id, "deadeye") or has_behavior(sim, player, weapon.id, "precision_rounds"):
		bonus += 0.75
	if has_behavior(sim, player, weapon.id, "perfect_aim"):
		bonus += 1.0
	return bonus


static func rate_scale(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or player == null:
		return 1.0
	var scale := 1.0
	var row := _row(sim, player)
	if has_behavior(sim, player, weapon.id, "magnum"):
		scale *= 0.85
	if has_behavior(sim, player, weapon.id, "fan_hammer") and float(row.get("fan_left", 0.0)) > 0.0:
		scale *= 1.20
	if has_behavior(sim, player, weapon.id, "full_auto") and float(row.get("auto_left", 0.0)) > 0.0:
		scale *= 1.30
	if has_behavior(sim, player, weapon.id, "overdrive"):
		var sustain := int(row.get("sustain", 0))
		scale *= 1.0 + minf(float(sustain) * 0.03, 0.18)
	return scale


static func extra_tighten(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or player == null:
		return 0.0
	var tighten := 0.0
	var row := _row(sim, player)
	if str(row.get("weapon", "")) != weapon.id:
		return 0.0
	if has_behavior(sim, player, weapon.id, "steady_hands"):
		tighten += minf(float(_same_hits(sim, player, weapon.id)) * 0.45, 2.4)
	if has_behavior(sim, player, weapon.id, "recoil_control"):
		tighten += minf(float(int(row.get("sustain", 0))) * 0.38, 2.6)
	return tighten


static func magazine_bonus(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	if weapon == null or player == null or weapon.magazine_size <= 0:
		return 0
	var extra := 0
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = sim.weapon_upgrades.get(str(id))
		if data == null or data.weapon_id != weapon.id or data.behavior != "mag_percent":
			continue
		extra += int(round(float(weapon.magazine_size) * data.amount))
	return extra


static func bonus_pierce(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	if weapon == null or player == null:
		return 0
	var extra := 0
	if has_behavior(sim, player, weapon.id, "reaper"):
		extra += 16
	if has_behavior(sim, player, weapon.id, "heavy_bolts"):
		extra += 3
	return extra


static func armor_factor(sim: GameSimulation, owner: PlayerState, weapon_id: String, enemy: EnemyState) -> float:
	if enemy == null or weapon_id == "":
		return 1.0
	var armor := StatusRules.armor_points(sim, enemy)
	if armor <= 0.0:
		return 1.0
	var ignore := 0.0
	if owner != null:
		if has_behavior(sim, owner, weapon_id, "ap_pistol"):
			ignore = maxf(ignore, 0.30)
		if has_behavior(sim, owner, weapon_id, "ap_rifle"):
			ignore = maxf(ignore, 0.50)
		ignore = maxf(ignore, 0.30 * float(int(owner.stacks.get("can_opener", 0))))
	var effective := armor * (1.0 - clampf(ignore, 0.0, 1.0))
	return 1.0 - clampf(effective, 0.0, 0.75)


static func projectile_bonus(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState) -> float:
	if shot == null:
		return 1.0
	var mult := 1.0
	if bool(shot.extra.get("heavy_bolts", false)):
		mult *= 1.0 + 0.28 * float(int(shot.extra.get("pass_hits", 0)))
	if bool(shot.extra.get("hollow", false)) and enemy != null and not RunRules.is_elite(enemy.type_id):
		mult *= 1.20
	return mult


static func pellet_extra(sim: GameSimulation, player: PlayerState) -> int:
	if has_behavior(sim, player, "shotgun", "extra_pellets"):
		return 2
	return 0


static func double_load(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> bool:
	if weapon == null or weapon.id != "shotgun":
		return false
	if not has_behavior(sim, player, weapon.id, "double_load"):
		return false
	return int(_row(sim, player).get("shots", 0)) % 4 == 0 and int(_row(sim, player).get("shots", 0)) > 0


static func shell_explodes(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> bool:
	if not has_behavior(sim, player, weapon.id, "explosive_shells"):
		return false
	return sim.rng.randf() < SHELL_CHANCE


static func prepare_fire(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var row := _row(sim, player)
	if str(row.get("weapon", "")) != weapon.id:
		row["weapon"] = weapon.id
		row["sustain"] = 0
		row["shots"] = 0
		row["hit_streak"] = 0
		row["same_id"] = -1
		row["same_hits"] = 0
		row["pending"] = []
	var now := sim.match_time
	var gap := now - float(row.get("last", -10.0))
	if gap > 0.55:
		row["sustain"] = 1
	else:
		row["sustain"] = int(row.get("sustain", 0)) + 1
	row["last"] = now
	row["shots"] = int(row.get("shots", 0)) + 1


static func take_execution(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> bool:
	if not has_behavior(sim, player, weapon.id, "quickdraw"):
		return false
	var row := _row(sim, player)
	if not bool(row.get("execution", false)):
		return false
	row["execution"] = false
	return true


static func frenzy_count(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	if weapon == null or not has_behavior(sim, player, weapon.id, "bullet_frenzy"):
		return 0
	var streak := int(_row(sim, player).get("frenzy", 0))
	if streak < 2:
		return 0
	return mini(int(streak / 2), 3)


static func stamp_shot(sim: GameSimulation, player: PlayerState, weapon: WeaponData, shot: ProjectileState, crit: bool) -> void:
	if shot == null or weapon == null:
		return
	shot.extra["crit"] = crit
	shot.extra["headshot"] = crit
	if has_behavior(sim, player, weapon.id, "heavy_bolts"):
		shot.extra["heavy_bolts"] = true
	if has_behavior(sim, player, weapon.id, "hollow_point"):
		shot.extra["hollow"] = true
	if has_behavior(sim, player, weapon.id, "reaper"):
		shot.extra["reaper"] = true
	var pending: Array = _row(sim, player).get("pending", [])
	pending.append(shot.id)
	_row(sim, player)["pending"] = pending


static func on_reload_started(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	if weapon == null:
		return
	_row(sim, player)["empty"] = player.ammo <= 0


static func on_reload_finished(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	if weapon == null:
		return
	var row := _row(sim, player)
	if bool(row.get("empty", false)) and has_behavior(sim, player, weapon.id, "full_auto"):
		row["auto_left"] = AUTO_TIME
		_fx(sim, player, "auto", Vector2(player.x, sim.config.player_feet_y), 70.0, "reload_clack")
	row["empty"] = false


static func on_expire(sim: GameSimulation, shot: ProjectileState) -> void:
	if shot == null or bool(shot.extra.get("bonus", false)):
		return
	var player := sim.player_by_id(shot.owner_id)
	if player == null:
		return
	var row := _row(sim, player)
	var pending: Array = row.get("pending", [])
	if not pending.has(shot.id):
		return
	pending.erase(shot.id)
	row["pending"] = pending
	row["hit_streak"] = 0
	row["same_hits"] = 0
	row["same_id"] = -1


static func on_projectile_hit(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, at: Vector2, killed: bool) -> void:
	if shot == null or enemy == null:
		return
	var player := sim.player_by_id(shot.owner_id)
	var weapon_id := shot.weapon_id
	if player == null or not CORE.has(weapon_id):
		return
	var bonus := bool(shot.extra.get("bonus", false))
	var crit := bool(shot.extra.get("crit", false))
	if not bonus:
		_note_hit(sim, player, shot, enemy)
	shot.extra["pass_hits"] = int(shot.extra.get("pass_hits", 0)) + 1
	if has_behavior(sim, player, weapon_id, "bleed"):
		_bleed(sim, enemy, shot.owner_id, weapon_id, 14.0, 3.5)
	if has_behavior(sim, player, weapon_id, "incendiary"):
		_ignite(sim, enemy, shot.owner_id, weapon_id, 16.0, 4.2, true)
	if bool(shot.extra.get("execution", false)):
		_boom(sim, at, 168.0, maxf(shot.damage * 1.1, 96.0), shot.owner_id, weapon_id, "execution", false, Color("F0C14A"))
	elif bool(shot.extra.get("volatile", false)):
		var radius := 120.0
		if has_behavior(sim, player, weapon_id, "wider_blast"):
			radius *= 1.75
		_boom(sim, at, radius, shot.damage * 0.42, shot.owner_id, weapon_id, "volatile", false, Color("E07A3A"))
	elif bool(shot.extra.get("shell_boom", false)):
		_boom(sim, at, 110.0, shot.damage * 0.85, shot.owner_id, weapon_id, "shell", false, Color("F2A35A"))
	if has_behavior(sim, player, weapon_id, "stagger") and enemy.hp > 0.0 and sim.rng.randf() < STAGGER_CHANCE:
		enemy.stun_left = maxf(enemy.stun_left, 0.38)
		_fx(sim, player, "stagger", at, 36.0, "hit")
	_apply_slow_paths(sim, player, weapon_id, enemy)
	if has_behavior(sim, player, weapon_id, "ricochet") and not bonus and sim.rng.randf() < RICOCHET_CHANCE:
		_ricochet(sim, shot, enemy, at)
	_knock(sim, shot, player, enemy, at)
	if not killed:
		return
	if bool(shot.extra.get("reaper", false)):
		shot.damage *= REAPER_RAMP
		_fx(sim, player, "reaper", at, 48.0, "chime")
	if crit and has_behavior(sim, player, weapon_id, "quickdraw"):
		_refund_round(sim, player, weapon_id)
		var row := _row(sim, player)
		row["crit_row"] = int(row.get("crit_row", 0)) + 1
		if int(row["crit_row"]) >= 3:
			row["crit_row"] = 0
			row["execution"] = true
			_fx(sim, player, "arm", Vector2(player.x, sim.config.player_feet_y), 80.0, "chime")
	elif has_behavior(sim, player, weapon_id, "quickdraw"):
		_row(sim, player)["crit_row"] = 0
	if crit and has_behavior(sim, player, weapon_id, "robin"):
		_refund_round(sim, player, weapon_id)
		_chain_bolt(sim, shot, enemy, at)
	if crit and has_behavior(sim, player, weapon_id, "deadeye_chain"):
		_chain_precision(sim, shot, enemy, at)
	if has_behavior(sim, player, weapon_id, "point_blank"):
		var traveled := Vector2(enemy.x - shot.origin_x, enemy.y - shot.origin_y).length()
		if traveled <= POINT_RANGE:
			_shockwave(sim, shot, player, at)
	if has_behavior(sim, player, weapon_id, "fan_hammer"):
		_row(sim, player)["fan_left"] = FAN_TIME
		_fx(sim, player, "fan", at, 42.0, "shot")
	if has_behavior(sim, player, weapon_id, "bullet_frenzy"):
		var row := _row(sim, player)
		row["frenzy"] = mini(int(row.get("frenzy", 0)) + 1, 15)
		row["frenzy_left"] = FRENZY_TIME


static func on_kill(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String) -> void:
	if enemy == null:
		return
	var key := str(enemy.id)
	var burn: Dictionary = _state(sim)["burn"]
	if not burn.has(key):
		return
	var row: Dictionary = burn[key]
	burn.erase(key)
	var owner := sim.player_by_id(owner_id)
	var gun := weapon_id if weapon_id != "" else str(row.get("weapon", ""))
	if owner == null or not has_behavior(sim, owner, gun, "chain_reaction"):
		return
	var depth := int(_state(sim)["depth"])
	if depth >= CHAIN_CAP or int(_state(sim)["booms"]) >= BOOM_CAP:
		return
	_state(sim)["depth"] = depth + 1
	_state(sim)["booms"] = int(_state(sim)["booms"]) + 1
	var radius := 118.0
	if has_behavior(sim, owner, gun, "wider_blast"):
		radius *= 1.55
	var at := Vector2(enemy.x, enemy.y)
	_boom(sim, at, radius, 72.0, owner_id, gun, "fireball", true, Color("FF6A1A"))
	_state(sim)["depth"] = depth


static func tick(sim: GameSimulation, delta: float) -> void:
	var state := _state(sim)
	if int(state["depth"]) == 0:
		state["booms"] = 0
	for id in state["players"].keys():
		var row: Dictionary = state["players"][id]
		row["fan_left"] = maxf(float(row.get("fan_left", 0.0)) - delta, 0.0)
		row["auto_left"] = maxf(float(row.get("auto_left", 0.0)) - delta, 0.0)
		if float(row.get("frenzy_left", 0.0)) > 0.0:
			row["frenzy_left"] = maxf(float(row["frenzy_left"]) - delta, 0.0)
			if float(row["frenzy_left"]) <= 0.0:
				row["frenzy"] = 0
	_tick_dots(sim, "bleed", delta, false)
	_tick_dots(sim, "burn", delta, true)
	_tick_launched(sim, delta)


static func spawn_bonus(sim: GameSimulation, player: PlayerState, weapon: WeaponData, origin: Vector2, velocity: Vector2, damage: float, pierce: int, kind: String, extra: Dictionary) -> void:
	extra["bonus"] = true
	# A free round is still a shot, so accuracy stays hits over shots fired.
	if player != null:
		player.stat_shots += 1
	BatchGuns._spawn(sim, player.id, weapon.id, origin, velocity, damage, pierce, kind, extra, false)


static func _note_hit(sim: GameSimulation, player: PlayerState, shot: ProjectileState, enemy: EnemyState) -> void:
	var row := _row(sim, player)
	var pending: Array = row.get("pending", [])
	if pending.has(shot.id):
		pending.erase(shot.id)
		row["pending"] = pending
	var same := int(row.get("same_id", -1))
	if same == enemy.id:
		row["same_hits"] = int(row.get("same_hits", 0)) + 1
	else:
		row["same_id"] = enemy.id
		row["same_hits"] = 1
	row["hit_streak"] = int(row.get("hit_streak", 0)) + 1
	var streak := int(row["hit_streak"])
	if has_behavior(sim, player, shot.weapon_id, "neverending") and streak >= ENDLESS_HITS:
		row["hit_streak"] = 0
		_refill(sim, player, shot.weapon_id)
	if has_behavior(sim, player, shot.weapon_id, "barrage") and streak >= BARRAGE_HITS:
		row["hit_streak"] = 0
		_barrage(sim, player, shot)


static func _apply_slow_paths(sim: GameSimulation, player: PlayerState, weapon_id: String, enemy: EnemyState) -> void:
	if enemy.hp <= 0.0:
		return
	var hits := _same_hits(sim, player, weapon_id)
	if has_behavior(sim, player, weapon_id, "suppress"):
		var amount := minf(0.12 * float(hits), 0.48)
		_slow(enemy, amount, 1.15)
	if has_behavior(sim, player, weapon_id, "pinned") and hits >= 4:
		_slow(enemy, 0.78, 1.4)
		_fx(sim, player, "pin", Vector2(enemy.x, enemy.y), 40.0, "")
	if has_behavior(sim, player, weapon_id, "cripple") and sim.rng.randf() < CRIPPLE_CHANCE:
		_slow(enemy, 0.86, 2.6)
		_fx(sim, player, "cripple", Vector2(enemy.x, enemy.y), 46.0, "hit")


static func _knock(sim: GameSimulation, shot: ProjectileState, player: PlayerState, enemy: EnemyState, at: Vector2) -> void:
	if enemy.hp <= 0.0 and not has_behavior(sim, player, shot.weapon_id, "bowling"):
		return
	var traveled := Vector2(enemy.x - shot.origin_x, enemy.y - shot.origin_y).length()
	if has_behavior(sim, player, shot.weapon_id, "brutal_impact") and enemy.type_id == "regular_zombie" and traveled <= BRUTAL_RANGE and enemy.hp > 0.0:
		enemy.y = minf(enemy.y + 72.0, sim.config.spawn_y - 8.0)
		enemy.stun_left = maxf(enemy.stun_left, 0.28)
		if enemy.attacking:
			enemy.attacking = false
			enemy.attack_timer = 0.35
		_fx(sim, player, "shove", at, 50.0, "hit")
	if has_behavior(sim, player, shot.weapon_id, "bowling") and not _heavy(enemy) and not bool(shot.extra.get("bonus", false)):
		_launch(sim, enemy, shot, 1)


static func _shockwave(sim: GameSimulation, shot: ProjectileState, player: PlayerState, at: Vector2) -> void:
	var shell := str(shot.extra.get("shell", shot.id))
	var boomed: Dictionary = _state(sim)["boomed"]
	if boomed.has(shell):
		return
	boomed[shell] = true
	_fx(sim, player, "shock", at, 160.0, "organ")
	var victims: Array[EnemyState] = []
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if sim._body_center(enemy).distance_to(at) > 158.0:
			continue
		victims.append(enemy)
	for enemy in victims:
		var away := Vector2(enemy.x - at.x, enemy.y - at.y)
		if away.length_squared() < 4.0:
			away = Vector2(0.0, 1.0)
		enemy.x += away.normalized().x * 36.0
		enemy.y = minf(enemy.y + 48.0, sim.config.spawn_y - 8.0)
		enemy.stun_left = maxf(enemy.stun_left, 0.55)
		if enemy.attacking:
			enemy.attacking = false
			enemy.attack_timer = 0.4
		sim.hurt_enemy(enemy, 36.0, shot.owner_id, Vector2(enemy.x, enemy.y), shot.weapon_id, "shock")


static func _launch(sim: GameSimulation, enemy: EnemyState, shot: ProjectileState, power: int) -> void:
	if power <= 0 or enemy == null or enemy.hp <= 0.0:
		return
	var vel := Vector2(shot.vx, shot.vy)
	if vel.length_squared() < 4.0:
		vel = Vector2(0.0, 1.0)
	vel = vel.normalized() * (220.0 + float(power) * 40.0)
	enemy.stun_left = maxf(enemy.stun_left, 0.45)
	if enemy.attacking:
		enemy.attacking = false
		enemy.attack_timer = 0.3
	var rows: Array = _state(sim)["launched"]
	rows.append({
		"id": enemy.id,
		"vx": vel.x,
		"vy": maxf(vel.y, 80.0),
		"life": 0.55,
		"power": power,
		"owner": shot.owner_id,
		"weapon": shot.weapon_id,
		"hit": [],
	})
	_fx(sim, sim.player_by_id(shot.owner_id), "bowl", Vector2(enemy.x, enemy.y), 54.0, "shot_shotgun")


static func _tick_launched(sim: GameSimulation, delta: float) -> void:
	var rows: Array = _state(sim)["launched"]
	var keep: Array = []
	for row in rows:
		var life := float(row.get("life", 0.0)) - delta
		if life <= 0.0:
			continue
		var enemy := _enemy(sim, int(row.get("id", -1)))
		if enemy == null or enemy.hp <= 0.0:
			continue
		row["life"] = life
		enemy.stun_left = maxf(enemy.stun_left, 0.2)
		enemy.x += float(row.get("vx", 0.0)) * delta
		enemy.y = minf(enemy.y + float(row.get("vy", 0.0)) * delta, sim.config.spawn_y - 8.0)
		var touched: Array = row.get("hit", [])
		for other in sim.enemies:
			if other == null or other.id == enemy.id or other.hp <= 0.0:
				continue
			if touched.has(other.id):
				continue
			if Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y)) > 42.0:
				continue
			touched.append(other.id)
			other.stun_left = maxf(other.stun_left, 0.7)
			if other.attacking:
				other.attacking = false
				other.attack_timer = 0.45
			sim.hurt_enemy(other, 18.0, int(row.get("owner", -1)), Vector2(other.x, other.y), str(row.get("weapon", "")), "bowl")
			var power := int(row.get("power", 1)) - 1
			if power > 0 and not _heavy(other) and other.hp > 0.0:
				var fake := ProjectileState.new()
				fake.vx = float(row.get("vx", 0.0))
				fake.vy = float(row.get("vy", 120.0))
				fake.owner_id = int(row.get("owner", -1))
				fake.weapon_id = str(row.get("weapon", ""))
				_launch(sim, other, fake, power)
		row["hit"] = touched
		keep.append(row)
	_state(sim)["launched"] = keep


static func _tick_dots(sim: GameSimulation, key: String, delta: float, burning: bool) -> void:
	var table: Dictionary = _state(sim)[key]
	var drop: Array[String] = []
	for id in table.keys():
		var row: Dictionary = table[id]
		var left := float(row.get("left", 0.0)) - delta
		if left <= 0.0:
			drop.append(str(id))
			continue
		row["left"] = left
		var enemy := _enemy(sim, int(id))
		if enemy == null or enemy.hp <= 0.0:
			drop.append(str(id))
			continue
		sim.hurt_enemy(enemy, float(row.get("dps", 0.0)) * delta, int(row.get("owner", -1)), Vector2(enemy.x, enemy.y), str(row.get("weapon", "")), "burn" if burning else "bleed")
		if not burning or not bool(row.get("spread", false)):
			continue
		row["next"] = float(row.get("next", 0.0)) - delta
		if float(row["next"]) > 0.0 or enemy.hp <= 0.0:
			continue
		row["next"] = 0.7
		var near := _nearest_except(sim, enemy, Vector2(enemy.x, enemy.y), 96.0, true)
		if near != null:
			_ignite(sim, near, int(row.get("owner", -1)), str(row.get("weapon", "")), float(row.get("dps", 16.0)), 3.2, true)
			_fx(sim, sim.player_by_id(int(row.get("owner", -1))), "spread", Vector2(near.x, near.y), 36.0, "censer")
	for id in drop:
		table.erase(id)


static func _boom(sim: GameSimulation, at: Vector2, radius: float, damage: float, owner_id: int, weapon_id: String, style: String, ignite: bool, color: Color) -> void:
	_fx(sim, sim.player_by_id(owner_id), style, at, radius, "pumpkin" if style != "shock" else "organ")
	var victims: Array[EnemyState] = []
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if sim._body_center(enemy).distance_to(at) > radius:
			continue
		victims.append(enemy)
	for enemy in victims:
		if ignite:
			_ignite(sim, enemy, owner_id, weapon_id, 18.0, 3.4, true)
		if enemy.hp > 0.0:
			sim.hurt_enemy(enemy, damage, owner_id, Vector2(enemy.x, enemy.y), weapon_id, style)


static func _ricochet(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, at: Vector2) -> void:
	var prey := _nearest_except(sim, enemy, at, 280.0, false)
	if prey == null:
		return
	var aim := sim._body_center(prey) - at
	if aim.length_squared() < 9.0:
		return
	var speed := Vector2(shot.vx, shot.vy).length()
	if speed < 40.0:
		speed = 700.0
	var player := sim.player_by_id(shot.owner_id)
	var weapon: WeaponData = sim.weapons.get(shot.weapon_id)
	if player == null or weapon == null:
		return
	var extra := {"role": "ricochet", "style": "ricochet", "crit": false, "headshot": false}
	spawn_bonus(sim, player, weapon, at, aim.normalized() * speed, shot.damage * 0.7, 0, shot.kind, extra)
	_fx(sim, player, "ricochet", at, 40.0, "shot_smg")


static func _chain_bolt(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, at: Vector2) -> void:
	var links := int(shot.extra.get("chain", 0))
	if links >= CHAIN_CAP:
		return
	var prey := _nearest_except(sim, enemy, at, 420.0, false)
	if prey == null:
		return
	var player := sim.player_by_id(shot.owner_id)
	var weapon: WeaponData = sim.weapons.get(shot.weapon_id)
	if player == null or weapon == null:
		return
	var aim := sim._body_center(prey) - at
	if aim.length_squared() < 9.0:
		return
	var speed := maxf(Vector2(shot.vx, shot.vy).length(), weapon.projectile_speed)
	var extra := {
		"role": "stake",
		"style": "stake",
		"chain": links + 1,
		"crit": true,
		"headshot": true,
		"heavy_bolts": bool(shot.extra.get("heavy_bolts", false)),
	}
	spawn_bonus(sim, player, weapon, at, aim.normalized() * speed, shot.damage, shot.pierce, "stake", extra)
	_fx(sim, player, "robin", at, 56.0, "shot_crossbow")


static func _chain_precision(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, at: Vector2) -> void:
	var links := int(shot.extra.get("chain", 0))
	if links >= CHAIN_CAP:
		return
	var prey := _nearest_except(sim, enemy, at, 520.0, false)
	if prey == null:
		return
	var player := sim.player_by_id(shot.owner_id)
	var weapon: WeaponData = sim.weapons.get(shot.weapon_id)
	if player == null or weapon == null:
		return
	var aim := sim._body_center(prey) - at
	if aim.length_squared() < 9.0:
		return
	var rolled := Gunfire.roll_crit(sim, player, weapon, weapon.damage * Gunfire.damage_factor(
		sim._stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	), true)
	var speed := maxf(Vector2(shot.vx, shot.vy).length(), weapon.projectile_speed)
	var extra := {
		"role": "precision",
		"style": "precision",
		"chain": links + 1,
		"crit": true,
		"headshot": true,
		"hollow": bool(shot.extra.get("hollow", false)),
	}
	spawn_bonus(sim, player, weapon, at, aim.normalized() * speed, float(rolled["damage"]), shot.pierce, "rifle", extra)
	_fx(sim, player, "deadeye", sim._body_center(prey), 48.0, "shot_rifle")


static func _barrage(sim: GameSimulation, player: PlayerState, shot: ProjectileState) -> void:
	var weapon: WeaponData = sim.weapons.get(shot.weapon_id)
	if weapon == null:
		return
	var origin := sim.muzzle_position(player)
	var aim := Vector2(shot.vx, shot.vy)
	if aim.length_squared() < 4.0:
		aim = Vector2(0.0, 1.0)
	aim = aim.normalized()
	var speed := weapon.projectile_speed
	var damage := weapon.damage * Gunfire.damage_factor(
		sim._stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	)
	for i in 8:
		var t := float(i) / 7.0
		var angle := lerpf(-0.08, 0.08, t)
		var extra := {"role": "barrage", "style": "barrage", "crit": false, "headshot": false}
		spawn_bonus(sim, player, weapon, origin, aim.rotated(angle) * speed, damage, 0, "smg", extra)
	_fx(sim, player, "barrage", origin, 120.0, "shot_smg")


static func spawn_frenzy(sim: GameSimulation, player: PlayerState, weapon: WeaponData, origin: Vector2, velocity: Vector2, damage: float) -> void:
	var count := frenzy_count(sim, player, weapon)
	if count <= 0:
		return
	var streak := int(_row(sim, player).get("frenzy", 0))
	var boosted := damage * (1.0 + float(streak) * 0.08)
	var aim := velocity
	if aim.length_squared() < 4.0:
		aim = Vector2(0.0, 1.0)
	for i in count:
		var angle := deg_to_rad((float(i) - float(count - 1) * 0.5) * 1.4)
		var extra := {"role": "frenzy", "style": "frenzy", "crit": false, "headshot": false, "hollow": has_behavior(sim, player, weapon.id, "hollow_point")}
		spawn_bonus(sim, player, weapon, origin, aim.rotated(angle), boosted, 0, "rifle", extra)
	_fx(sim, player, "frenzy", origin, 90.0, "shot_rifle")


static func _refund_round(sim: GameSimulation, player: PlayerState, weapon_id: String) -> void:
	var weapon: WeaponData = sim.weapons.get(weapon_id)
	if weapon == null or player.weapon_id != weapon_id:
		return
	if player.reload_left > 0.0:
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.ammo = 1
	else:
		var cap := sim.magazine_size(player, weapon)
		player.ammo = mini(player.ammo + 1, cap if cap > 0 else player.ammo + 1)
	player.ammo_by_gun[weapon_id] = player.ammo
	_fx(sim, player, "refund", Vector2(player.x, sim.config.player_feet_y), 28.0, "reload_click")


static func _refill(sim: GameSimulation, player: PlayerState, weapon_id: String) -> void:
	var weapon: WeaponData = sim.weapons.get(weapon_id)
	if weapon == null or player.weapon_id != weapon_id:
		return
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = sim.magazine_size(player, weapon)
	player.ammo_by_gun[weapon_id] = player.ammo
	_fx(sim, player, "refill", Vector2(player.x, sim.config.player_feet_y), 64.0, "chime")


static func _bleed(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String, dps: float, time: float) -> void:
	var table: Dictionary = _state(sim)["bleed"]
	var key := str(enemy.id)
	var row: Dictionary = table.get(key, {})
	row["dps"] = maxf(float(row.get("dps", 0.0)), dps)
	row["left"] = maxf(float(row.get("left", 0.0)), time)
	row["owner"] = owner_id
	row["weapon"] = weapon_id
	table[key] = row


static func _ignite(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String, dps: float, time: float, spread: bool) -> void:
	if enemy == null or enemy.hp <= 0.0:
		return
	var table: Dictionary = _state(sim)["burn"]
	var key := str(enemy.id)
	var row: Dictionary = table.get(key, {})
	row["dps"] = maxf(float(row.get("dps", 0.0)), dps)
	row["left"] = maxf(float(row.get("left", 0.0)), time)
	row["owner"] = owner_id
	row["weapon"] = weapon_id
	row["spread"] = bool(row.get("spread", false)) or spread
	if not row.has("next"):
		row["next"] = 0.55
	table[key] = row


static func _slow(enemy: EnemyState, amount: float, time: float) -> void:
	enemy.slow_amount = maxf(enemy.slow_amount, amount)
	enemy.slow_left = maxf(enemy.slow_left, time)


static func _fx(sim: GameSimulation, _player: PlayerState, style: String, at: Vector2, radius: float, sound: String) -> void:
	sim.events.append({
		"kind": "spec_fx",
		"fx": style,
		"pos": at,
		"radius": radius,
		"sound": sound,
	})


static func _armor_rating(sim: GameSimulation, enemy: EnemyState) -> float:
	var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
	if data != null and data.armor > 0.0:
		return data.armor
	return 0.0


static func _heavy(enemy: EnemyState) -> bool:
	return enemy != null and (
		enemy.type_id == "heavy_zombie"
		or enemy.type_id == "coffin_bearer"
		or enemy.type_id == "troll"
		or enemy.type_id == "grave_brute"
		or enemy.type_id == "grave_colossus"
	)


static func _same_hits(sim: GameSimulation, player: PlayerState, weapon_id: String) -> int:
	var row := _row(sim, player)
	if str(row.get("weapon", "")) != weapon_id:
		return 0
	return int(row.get("same_hits", 0))


static func _enemy(sim: GameSimulation, id: int) -> EnemyState:
	for enemy in sim.enemies:
		if enemy.id == id:
			return enemy
	return null


static func _nearest_except(sim: GameSimulation, skip: EnemyState, at: Vector2, reach: float, unburned: bool) -> EnemyState:
	var best: EnemyState = null
	var best_d := reach
	var burn: Dictionary = _state(sim)["burn"]
	for enemy in sim.enemies:
		if enemy == null or enemy == skip or enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if unburned and burn.has(str(enemy.id)):
			continue
		var dist := Vector2(enemy.x, enemy.y).distance_to(at)
		if dist < best_d:
			best_d = dist
			best = enemy
	return best


static func _row(sim: GameSimulation, player: PlayerState) -> Dictionary:
	var players: Dictionary = _state(sim)["players"]
	var key := str(player.id)
	if not players.has(key):
		players[key] = {
			"weapon": "",
			"sustain": 0,
			"shots": 0,
			"hit_streak": 0,
			"same_id": -1,
			"same_hits": 0,
			"pending": [],
			"fan_left": 0.0,
			"auto_left": 0.0,
			"empty": false,
			"execution": false,
			"crit_row": 0,
			"frenzy": 0,
			"frenzy_left": 0.0,
			"last": -10.0,
		}
	return players[key]


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.spec_state.is_empty():
		sim.spec_state = _blank()
	return sim.spec_state


static func _blank() -> Dictionary:
	return {
		"players": {},
		"bleed": {},
		"burn": {},
		"launched": [],
		"boomed": {},
		"depth": 0,
		"booms": 0,
	}


static func _copy_rows(rows) -> Array:
	var out: Array = []
	if rows == null:
		return out
	for row in rows:
		out.append((row as Dictionary).duplicate(true))
	return out
