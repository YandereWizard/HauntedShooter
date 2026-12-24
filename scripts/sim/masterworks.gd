extends RefCounted
class_name Masterworks

## Transformative firing modes. Each hook changes how the gun actually shoots.

const HIGH_NOON := "high_noon"
const REAPER := "reaper"
const DEADEYE_CHAIN := "deadeye_chain"
const BULLET_FRENZY := "bullet_frenzy"
const NEVERENDING := "neverending"
const BARRAGE := "barrage"
const POINT_BLANK := "point_blank"
const BOWLING := "bowling"
const ROBIN := "robin"
const CHAIN_REACTION := "chain_reaction"
const SILVER_DUEL := "silver_duel"
const WEREWOLF := "werewolf"
const DOUBLE_CHARGE := "double_charge"
const SALT_CELLAR := "salt_cellar"
const PILLAR := "pillar"
const PROCESSION := "procession"
const CARPET := "carpet"
const GREAT_PUMPKIN := "great_pumpkin"
const SUPERCONDUCTOR := "superconductor"
const FRANKENSTEIN := "frankenstein"
const GRAND_FINALE := "grand_finale"
const TOCCATA := "toccata"


static func owned(sim: GameSimulation, player: PlayerState, behavior: String) -> bool:
	return Specializations.has_behavior(sim, player, player.weapon_id if player != null else "", behavior) or _owned_any(sim, player, behavior)


static func owned_on(sim: GameSimulation, player: PlayerState, weapon_id: String, behavior: String) -> bool:
	return Specializations.has_behavior(sim, player, weapon_id, behavior)


static func intercept_fire(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> bool:
	if player == null or weapon == null:
		return false
	if owned_on(sim, player, weapon.id, HIGH_NOON) and weapon.id == "starter_pistol":
		_high_noon(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, DEADEYE_CHAIN) and weapon.id == "rifle":
		_deadeye_beam(sim, player, target, weapon)
		_spend_round(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, BULLET_FRENZY) and weapon.id == "rifle":
		_burst(sim, player, target, weapon)
		return true
	if owned_on(sim, player, weapon.id, BOWLING) and weapon.id == "shotgun":
		_skull(sim, player, target, weapon)
		_spend_round(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, WEREWOLF) and weapon.id == "revolver":
		_moon_claw(sim, player, target, weapon)
		_spend_round(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, DOUBLE_CHARGE) and weapon.id == "blunderbuss":
		_salt_wall(sim, player, weapon)
		_spend_round(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, PILLAR) and weapon.id == "censer":
		_pillar(sim, player, target, weapon)
		_spend_round(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, CARPET) and weapon.id == "pumpkin":
		_carpet(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, GREAT_PUMPKIN) and weapon.id == "pumpkin":
		_great_pumpkin(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, SUPERCONDUCTOR) and weapon.id == "tesla":
		_tether(sim, player, target, weapon)
		_spend_round(sim, player, weapon)
		return true
	if owned_on(sim, player, weapon.id, GRAND_FINALE) and weapon.id == "organ":
		_finale(sim, player, weapon)
		_spend_round(sim, player, weapon, sim.magazine_size(player, weapon))
		return true
	if owned_on(sim, player, weapon.id, POINT_BLANK) and weapon.id == "shotgun":
		_point_blank(sim, player, target, weapon)
		return true
	if owned_on(sim, player, weapon.id, SALT_CELLAR) and weapon.id == "blunderbuss":
		_salt_cellar(sim, player, weapon)
		return true
	return false


static func modify_shot(sim: GameSimulation, player: PlayerState, weapon: WeaponData, shot: ProjectileState) -> void:
	if shot == null or player == null or weapon == null:
		return
	if owned_on(sim, player, weapon.id, REAPER):
		shot.damage *= 1.60
		shot.pierce = 99
		shot.extra["reaper"] = true
		shot.extra["reaper_pass"] = 0
	if owned_on(sim, player, weapon.id, ROBIN):
		shot.extra["robin"] = true
		shot.extra["robin_hits"] = 0
	if owned_on(sim, player, weapon.id, SILVER_DUEL):
		var row := _row(sim, player)
		row["duel_shots"] = int(row.get("duel_shots", 0)) + 1
		shot.extra["silver_tag"] = true
		if int(row["duel_shots"]) >= 6:
			row["duel_shots"] = 0
			shot.extra["silver_sixth"] = true
			shot.damage *= 1.0 + 0.60 * float(_most_tags(sim))
	if owned_on(sim, player, weapon.id, NEVERENDING):
		shot.extra["belt"] = true
	if owned_on(sim, player, weapon.id, BARRAGE):
		shot.extra["barrage_mw"] = true


static func note_weapon_hit(sim: GameSimulation, player: PlayerState, weapon_id: String, enemy: EnemyState, killed: bool) -> void:
	if player == null or enemy == null:
		return
	var shot := ProjectileState.new()
	shot.owner_id = player.id
	shot.weapon_id = weapon_id
	on_hit(sim, shot, enemy, killed)


static func on_hit(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState, killed: bool) -> void:
	if shot == null or enemy == null:
		return
	var player := sim.player_by_id(shot.owner_id)
	if player == null:
		return
	if bool(shot.extra.get("reaper", false)):
		var passed := int(shot.extra.get("reaper_pass", 0)) + 1
		shot.extra["reaper_pass"] = passed
		shot.damage *= 1.0 + minf(0.15 * float(passed), 0.90) / maxf(1.0 + 0.15 * float(passed - 1), 1.0)
		if killed:
			_reaper_return(sim, shot, enemy)
	if bool(shot.extra.get("robin", false)):
		_robin_steer(sim, shot, enemy)
	if bool(shot.extra.get("silver_tag", false)):
		var data := StatusRules.row(sim, enemy)
		data["silver_tags"] = mini(int(data.get("silver_tags", 0)) + 1, 5)
		StatusRules.write(sim, enemy, data)
	if bool(shot.extra.get("barrage_mw", false)) and not killed:
		_slow_zone(sim, enemy, player)
	if owned_on(sim, player, shot.weapon_id, TOCCATA):
		var row := _row(sim, player)
		row["toccata"] = int(row.get("toccata", 0)) + 1
		if int(row["toccata"]) >= 8 and float(row.get("toccata_cd", 0.0)) <= 0.0:
			row["toccata"] = 0
			row["toccata_cd"] = 12.0
			_dance_hill(sim, player)
	if owned_on(sim, player, shot.weapon_id, PROCESSION) and killed and float(StatusRules.row(sim, enemy).get("burn", 0.0)) > 0.0:
		_raise_spirit(sim, player, enemy)
	if owned_on(sim, player, shot.weapon_id, FRANKENSTEIN) and killed:
		var row := _row(sim, player)
		row["frank_kills"] = int(row.get("frank_kills", 0)) + 1
		if int(row["frank_kills"]) >= 12:
			row["frank_kills"] = 0
			_raise_monster(sim, player)
	if owned_on(sim, player, shot.weapon_id, CHAIN_REACTION):
		_stick_charge(sim, player, enemy)
	if owned_on(sim, player, shot.weapon_id, POINT_BLANK) and killed:
		_point_shock(sim, player, enemy)


static func tick(sim: GameSimulation, delta: float) -> void:
	_tick_rows(sim, delta)
	_tick_zones(sim, delta)
	_tick_spirits(sim, delta)
	_tick_monster(sim, delta)
	_tick_skulls(sim, delta)
	_tick_walls(sim, delta)
	_tick_pumpkins(sim, delta)
	_tick_charges(sim, delta)
	_tick_rings(sim, delta)


static func magazine_override(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> int:
	if weapon == null or player == null:
		return -1
	if owned_on(sim, player, weapon.id, REAPER):
		return 4
	if owned_on(sim, player, weapon.id, NEVERENDING):
		return 0
	if owned_on(sim, player, weapon.id, GREAT_PUMPKIN):
		return 1
	if owned_on(sim, player, weapon.id, DOUBLE_CHARGE):
		return 2
	return -1


static func reload_override(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or player == null:
		return -1.0
	if owned_on(sim, player, weapon.id, HIGH_NOON):
		return 1.5
	if owned_on(sim, player, weapon.id, SILVER_DUEL):
		return 1.0
	if owned_on(sim, player, weapon.id, NEVERENDING):
		return 0.0
	if owned_on(sim, player, weapon.id, CARPET):
		return 3.2
	if owned_on(sim, player, weapon.id, GREAT_PUMPKIN):
		return 3.6
	return -1.0


static func rate_scale(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null or player == null:
		return 1.0
	var scale := 1.0
	if owned_on(sim, player, weapon.id, WEREWOLF):
		scale *= 0.85
	if owned_on(sim, player, weapon.id, NEVERENDING):
		var row := _row(sim, player)
		if float(row.get("vent", 0.0)) > 0.0:
			return 0.05
		var spool := clampf(float(row.get("spool", 0.0)) / 2.5, 0.0, 1.0)
		scale *= lerpf(1.0, 12.0 / 7.5, spool)
	return scale


static func snapshot(sim: GameSimulation) -> Dictionary:
	return (_state(sim) as Dictionary).duplicate(true)


static func apply_snapshot(sim: GameSimulation, data: Dictionary) -> void:
	if data.is_empty():
		sim.masterwork_state = _blank()
		return
	sim.masterwork_state = data.duplicate(true)


static func reset(sim: GameSimulation) -> void:
	sim.masterwork_state = _blank()


static func _high_noon(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var locks: Array[EnemyState] = []
	var marked: Array[EnemyState] = []
	var rest: Array[EnemyState] = []
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy) or not sim._engageable(enemy):
			continue
		if _is_marked(sim, enemy):
			marked.append(enemy)
		else:
			rest.append(enemy)
	marked.append_array(rest)
	var counts := {}
	for enemy in marked:
		if locks.size() >= 4:
			break
		var n := int(counts.get(enemy.id, 0))
		if n >= 2:
			continue
		counts[enemy.id] = n + 1
		locks.append(enemy)
	var damage := _shot_damage(sim, player, weapon) * Gunfire.crit_multiplier(sim, player, weapon)
	for enemy in locks:
		sim.hurt_enemy(enemy, damage, player.id, Vector2(enemy.x, enemy.y), weapon.id, "high_noon")
		sim.events.append({"kind": "shot", "player_id": player.id, "pos": sim.muzzle_position(player), "dir": Vector2(enemy.x, enemy.y) - sim.muzzle_position(player), "crit": true, "weapon_id": weapon.id, "flash": "pistol"})
	player.stat_shots += maxi(locks.size(), 1)
	player.ammo = 0
	sim._begin_reload(player, weapon)
	sim.events.append({"kind": "spec_fx", "fx": "high_noon", "pos": Vector2(player.x, sim.config.player_feet_y), "radius": 90.0, "sound": "chime"})


static func _deadeye_beam(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	if target == null:
		return
	var row := _row(sim, player)
	row["beam"] = int(row.get("beam", 0)) + 1
	var damage := _shot_damage(sim, player, weapon)
	var crit := _is_marked(sim, target) and int(row["beam"]) % 3 == 0
	if crit:
		damage *= Gunfire.crit_multiplier(sim, player, weapon)
	var killed_before := target.hp
	sim.hurt_enemy(target, damage, player.id, Vector2(target.x, target.y), weapon.id, "beam")
	player.stat_shots += 1
	sim.events.append({"kind": "shot", "player_id": player.id, "pos": sim.muzzle_position(player), "dir": Vector2(target.x, target.y) - sim.muzzle_position(player), "crit": crit, "weapon_id": weapon.id, "flash": "rifle"})
	if crit and killed_before > 0.0 and target.hp <= 0.0:
		_chain_beam(sim, player, target, weapon, damage, 1)


static func _chain_beam(sim: GameSimulation, player: PlayerState, from: EnemyState, weapon: WeaponData, damage: float, depth: int) -> void:
	if depth > 5:
		return
	var next := _next_marked_or_near(sim, from)
	if next == null:
		return
	var before := next.hp
	sim.hurt_enemy(next, damage, player.id, Vector2(next.x, next.y), weapon.id, "beam")
	sim.events.append({"kind": "spec_fx", "fx": "deadeye", "pos": Vector2(next.x, next.y), "radius": 48.0, "sound": "shot_rifle"})
	if before > 0.0 and next.hp <= 0.0:
		_chain_beam(sim, player, next, weapon, damage, depth + 1)


static func _burst(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	var row := _row(sim, player)
	var frenzy := float(row.get("frenzy_mw", 0.0)) > 0.0
	var damage := _shot_damage(sim, player, weapon) * 0.50
	var muzzle := sim.muzzle_position(player)
	var speed := weapon.projectile_speed
	for i in 3:
		var aim := sim._aim_velocity(muzzle, target, speed).rotated(deg_to_rad(float(i - 1) * 1.2))
		Specializations.spawn_bonus(sim, player, weapon, muzzle, aim, damage, weapon.base_pierce, "rifle", {"burst": true})
	if not frenzy:
		player.ammo = maxi(player.ammo - 1, 0)
	player.stat_shots += 3


static func heal_monster(sim: GameSimulation, player: PlayerState) -> void:
	if player == null or not owned_on(sim, player, "tesla", FRANKENSTEIN):
		return
	var monster: Dictionary = _state(sim).get("monster", {})
	if monster.is_empty() or not bool(monster.get("alive", false)):
		return
	monster["hp"] = minf(float(monster.get("hp", 0.0)) + 20.0, 300.0)
	_state(sim)["monster"] = monster


static func note_frank_kill(sim: GameSimulation, player: PlayerState) -> void:
	if player == null or not owned_on(sim, player, "tesla", FRANKENSTEIN):
		return
	var row := _row(sim, player)
	row["frank_kills"] = int(row.get("frank_kills", 0)) + 1
	if int(row["frank_kills"]) >= 12:
		row["frank_kills"] = 0
		_raise_monster(sim, player)


static func note_burn_death(sim: GameSimulation, enemy: EnemyState) -> void:
	if enemy == null:
		return
	if float(StatusRules.row(sim, enemy).get("burn", 0.0)) <= 0.0:
		return
	for other in sim.enemies:
		if other.hp <= 0.0:
			continue
		var data := StatusRules.row(sim, other)
		if int(data.get("charges", 0)) <= 0:
			continue
		if Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y)) > 150.0:
			continue
		data["charge_left"] = 0.01
		StatusRules.write(sim, other, data)


static func grow_great_pumpkin(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	if enemy == null:
		return
	var rows: Array = _state(sim).get("pumpkins", [])
	var changed := false
	for row in rows:
		if not bool(row.get("giant", false)):
			continue
		if int(row.get("owner", -1)) == owner_id:
			continue
		if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) > 220.0:
			continue
		row["grown"] = minf(float(row.get("grown", 0.0)) + 0.05, 0.50)
		changed = true
	if changed:
		_state(sim)["pumpkins"] = rows


static func sweep_barrage(sim: GameSimulation, player: PlayerState, weapon: WeaponData, target: EnemyState, shot: ProjectileState) -> void:
	if player == null or weapon == null or shot == null or target == null:
		return
	if not owned_on(sim, player, weapon.id, BARRAGE):
		return
	var extras := 0
	for enemy in sim.enemies:
		if extras >= 2:
			break
		if enemy.id == target.id or enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if Vector2(enemy.x, enemy.y).distance_to(Vector2(target.x, target.y)) > 220.0:
			continue
		var extra := ProjectileState.new()
		extra.id = sim.next_projectile_id
		sim.next_projectile_id += 1
		extra.owner_id = player.id
		extra.x = shot.x
		extra.y = shot.y
		extra.origin_x = shot.origin_x
		extra.origin_y = shot.origin_y
		var aim := sim._aim_velocity(Vector2(shot.x, shot.y), enemy, weapon.projectile_speed)
		extra.vx = aim.x
		extra.vy = aim.y
		extra.damage = shot.damage
		extra.pierce = shot.pierce
		extra.max_range = shot.max_range
		extra.kind = shot.kind
		extra.weapon_id = weapon.id
		extra.extra["barrage_mw"] = true
		sim.projectiles.append(extra)
		extras += 1


static func note_kill_for_frenzy(sim: GameSimulation, player: PlayerState) -> void:
	if player == null or not owned_on(sim, player, "rifle", BULLET_FRENZY):
		return
	var row := _row(sim, player)
	var now := sim.match_time
	if now - float(row.get("frenzy_last", -10.0)) > 3.0:
		row["frenzy_kills"] = 0
	row["frenzy_last"] = now
	row["frenzy_kills"] = int(row.get("frenzy_kills", 0)) + 1
	if int(row["frenzy_kills"]) >= 4:
		row["frenzy_mw"] = 4.0
		row["frenzy_kills"] = 0


static func _skull(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	var damage := _shot_damage(sim, player, weapon) * 7.0 * 0.80
	var rows: Array = _state(sim)["skulls"]
	rows.append({
		"x": player.x,
		"y": sim.config.player_feet_y + 40.0,
		"vy": 220.0,
		"damage": damage,
		"owner": player.id,
		"life": 3.2,
		"hit": [],
	})
	_state(sim)["skulls"] = rows
	player.stat_shots += 1
	sim.events.append({"kind": "spec_fx", "fx": "bowl", "pos": Vector2(player.x, sim.config.attack_line_y), "radius": 60.0, "sound": "shot_shotgun"})


static func _moon_claw(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	if target == null:
		return
	var damage := _shot_damage(sim, player, weapon) * 1.25
	var origin := sim.muzzle_position(player)
	var dir := (sim._body_center(target) - origin).normalized()
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var to := sim._body_center(enemy) - origin
		var along := to.dot(dir)
		if along < 0.0 or along > weapon.max_range:
			continue
		var closest := origin + dir * along
		if closest.distance_to(sim._body_center(enemy)) > 80.0:
			continue
		sim.hurt_enemy(enemy, damage, player.id, Vector2(enemy.x, enemy.y), weapon.id, "moon")
		StatusRules.mark_status(sim, enemy, "lit", 2.0, player)
	player.stat_shots += 1
	sim.events.append({"kind": "shot", "player_id": player.id, "pos": origin, "dir": dir * weapon.projectile_speed, "crit": false, "weapon_id": weapon.id, "flash": "revolver"})


static func _salt_wall(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var damage := _shot_damage(sim, player, weapon) * 1.50
	var rows: Array = _state(sim)["walls"]
	rows.append({"x": player.x, "y": sim.config.attack_line_y, "left": 700.0, "damage": damage, "owner": player.id, "hit": []})
	_state(sim)["walls"] = rows
	player.stat_shots += 1
	sim.events.append({"kind": "spec_fx", "fx": "salt_wall", "pos": Vector2(player.x, sim.config.attack_line_y), "radius": 80.0, "sound": "shot"})


static func _pillar(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	if target == null:
		return
	var row := _row(sim, player)
	if int(row.get("pillar_id", -1)) != target.id:
		row["pillar_id"] = target.id
		row["pillar_time"] = 0.0
	row["pillar_time"] = float(row.get("pillar_time", 0.0)) + 0.2
	var ramp := minf(float(row["pillar_time"]) * 0.25, 1.0)
	var damage := _shot_damage(sim, player, weapon) * (1.0 + ramp) * 0.35
	sim.hurt_enemy(target, damage, player.id, Vector2(target.x, target.y), weapon.id, "pillar")
	StatusRules.mark_status(sim, target, "burn", 1.0, player)
	for enemy in sim.enemies:
		if enemy.id == target.id or enemy.hp <= 0.0:
			continue
		if Vector2(enemy.x, enemy.y).distance_to(Vector2(target.x, target.y)) <= 36.0:
			sim.hurt_enemy(enemy, damage * 0.5, player.id, Vector2(enemy.x, enemy.y), weapon.id, "pillar")
	player.stat_shots += 1
	sim.events.append({"kind": "spec_fx", "fx": "pillar", "pos": Vector2(target.x, target.y), "radius": 40.0, "sound": "censer"})


static func _carpet(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var damage := _shot_damage(sim, player, weapon) * 0.80
	var rows: Array = _state(sim)["pumpkins"]
	for i in 5:
		rows.append({
			"x": player.x + float(i - 2) * 28.0,
			"y": sim.config.attack_line_y + 80.0 + float(i) * 70.0,
			"damage": damage,
			"owner": player.id,
			"life": 1.5,
			"split": true,
		})
	_state(sim)["pumpkins"] = rows
	player.ammo = 0
	player.stat_shots += 5
	sim._begin_reload(player, weapon)
	sim.events.append({"kind": "spec_fx", "fx": "carpet", "pos": Vector2(player.x, sim.config.attack_line_y + 200.0), "radius": 140.0, "sound": "pumpkin"})


static func _great_pumpkin(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var rows: Array = _state(sim)["pumpkins"]
	rows.append({
		"x": player.x,
		"y": sim.config.player_feet_y + 30.0,
		"vy": 180.0,
		"damage": 90.0,
		"burst": 300.0,
		"owner": player.id,
		"life": 3.6,
		"giant": true,
		"grown": 0.0,
		"hit": [],
	})
	_state(sim)["pumpkins"] = rows
	player.ammo = 0
	player.stat_shots += 1
	sim._begin_reload(player, weapon)


static func _tether(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	if target == null:
		return
	var linked: Array[EnemyState] = [target]
	for enemy in sim.enemies:
		if linked.size() >= 5:
			break
		if enemy.id == target.id or enemy.hp <= 0.0:
			continue
		if Vector2(enemy.x, enemy.y).distance_to(Vector2(target.x, target.y)) <= 180.0:
			linked.append(enemy)
	var ids: Array[int] = []
	var first := true
	for enemy in linked:
		ids.append(enemy.id)
		var dps := 130.0 if first else 100.0
		sim.hurt_enemy(enemy, dps * 0.25, player.id, Vector2(enemy.x, enemy.y), weapon.id, "tether")
		StatusRules.mark_status(sim, enemy, "charged", 2.0, player)
		first = false
	var row := _row(sim, player)
	row["tether"] = ids
	row["tether_left"] = 0.6
	player.stat_shots += 1
	sim.events.append({"kind": "spec_fx", "fx": "tether", "pos": Vector2(target.x, target.y), "radius": 80.0, "sound": "tesla"})


static func share_tether(sim: GameSimulation, enemy: EnemyState, applied: float, owner_id: int, style: String) -> void:
	if enemy == null or applied <= 0.0 or style == "tether" or style == "tether_share":
		return
	var players: Dictionary = _state(sim).get("players", {})
	for key in players.keys():
		var row: Dictionary = players[key]
		if float(row.get("tether_left", 0.0)) <= 0.0:
			continue
		var ids: Array = row.get("tether", [])
		if not ids.has(enemy.id):
			continue
		for other_id in ids:
			if int(other_id) == enemy.id:
				continue
			var other := sim.enemy_by_id(int(other_id))
			if other == null or other.hp <= 0.0:
				continue
			sim.hurt_enemy(other, applied * 0.25, owner_id, Vector2(other.x, other.y), "tesla", "tether_share")
		return


static func _spend_round(sim: GameSimulation, player: PlayerState, weapon: WeaponData, amount: int = 1) -> void:
	if player == null or weapon == null or AbilityRules.spectral_on(player):
		return
	var mag := sim.magazine_size(player, weapon)
	if mag <= 0:
		return
	player.ammo = maxi(player.ammo - maxi(amount, 1), 0)
	if player.ammo <= 0:
		sim._begin_reload(player, weapon)


static func _finale(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var row := _row(sim, player)
	if float(row.get("finale", 0.0)) > 0.0:
		return
	row["finale"] = 3.0
	row["finale_pulses"] = 8
	player.stat_shots += 1
	sim.events.append({"kind": "spec_fx", "fx": "finale", "pos": Vector2(player.x, sim.config.attack_line_y), "radius": 200.0, "sound": "organ"})


static func _dance_hill(sim: GameSimulation, player: PlayerState) -> void:
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		StatusRules.apply_hard_control(sim, enemy, 1.5, player)
	for other in sim.players:
		var weapon: WeaponData = sim.weapons.get(other.weapon_id)
		if weapon != null:
			other.reload_left = 0.0
			other.ammo = sim.magazine_size(other, weapon)
	sim.events.append({"kind": "combo", "id": "toccata", "pos": Vector2(sim.config.mansion_center_x, sim.config.attack_line_y)})


static func _point_blank(sim: GameSimulation, player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	if target == null:
		return
	var damage := _shot_damage(sim, player, weapon) * 7.0
	var killed_before := target.hp
	sim.hurt_enemy(target, damage, player.id, Vector2(target.x, target.y), weapon.id, "point_blank")
	player.stat_shots += 1
	player.ammo = maxi(player.ammo - 1, 0)
	sim.events.append({"kind": "spec_fx", "fx": "point_blank", "pos": Vector2(target.x, target.y), "radius": 90.0, "sound": "shot_shotgun"})
	if killed_before > 0.0 and target.hp <= 0.0:
		_point_shock(sim, player, target)


static func _point_shock(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> void:
	if Vector2(player.x, sim.config.player_feet_y).distance_to(Vector2(enemy.x, enemy.y)) > 350.0:
		return
	for other in sim.enemies:
		if other.id == enemy.id or other.hp <= 0.0:
			continue
		if Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y)) <= 120.0:
			sim.hurt_enemy(other, 40.0, player.id, Vector2(other.x, other.y), "shotgun", "shock")
			StatusRules.apply_hard_control(sim, other, 0.4, player)
	player.ammo = mini(player.ammo + 1, Masterworks.magazine_override(sim, player, sim.weapons.get("shotgun")) if Masterworks.magazine_override(sim, player, sim.weapons.get("shotgun")) > 0 else player.ammo + 1)
	sim.events.append({"kind": "spec_fx", "fx": "shock", "pos": Vector2(enemy.x, enemy.y), "radius": 120.0, "sound": "shot_shotgun"})


static func _salt_cellar(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> void:
	var rows: Array = _state(sim)["rings"]
	rows.append({"x": player.x, "y": sim.config.attack_line_y + 80.0, "life": 3.0, "owner": player.id})
	_state(sim)["rings"] = rows
	player.stat_shots += 1
	player.ammo = maxi(player.ammo - 1, 0)
	sim.events.append({"kind": "spec_fx", "fx": "salt_ring", "pos": Vector2(player.x, sim.config.attack_line_y + 80.0), "radius": 140.0, "sound": "shot"})


static func _stick_charge(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> void:
	var data := StatusRules.row(sim, enemy)
	var charges := mini(int(data.get("charges", 0)) + 1, 3)
	data["charges"] = charges
	data["charge_left"] = 4.0
	data["charge_owner"] = player.id
	StatusRules.write(sim, enemy, data)


static func _tick_charges(sim: GameSimulation, delta: float) -> void:
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		var data := StatusRules.row(sim, enemy)
		var left := float(data.get("charge_left", 0.0))
		if left <= 0.0:
			continue
		left -= delta
		data["charge_left"] = left
		StatusRules.write(sim, enemy, data)
		if left > 0.0:
			continue
		var owner := int(data.get("charge_owner", 1))
		var charges := int(data.get("charges", 0))
		data["charges"] = 0
		StatusRules.write(sim, enemy, data)
		for other in sim.enemies:
			if other.hp <= 0.0:
				continue
			if Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y)) <= 110.0:
				sim.hurt_enemy(other, 35.0 * float(maxi(charges, 1)), owner, Vector2(other.x, other.y), "crossbow", "charge")


static func _tick_rings(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim).get("rings", []):
		row["life"] = float(row.get("life", 0.0)) - delta
		if float(row["life"]) <= 0.0:
			continue
		var owner := sim.player_by_id(int(row.get("owner", 1)))
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) > 140.0:
				continue
			sim.hurt_enemy(enemy, 40.0 * delta, int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "blunderbuss", "salt_ring")
			enemy.y = minf(enemy.y + 40.0 * delta, sim.config.spawn_y - 8.0)
			StatusRules.mark_status(sim, enemy, "salted", 1.0, owner)
			if enemy.type_id == "banshee":
				enemy.phase_left = 0.0
		keep.append(row)
	_state(sim)["rings"] = keep


static func _reaper_return(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState) -> void:
	var player := sim.player_by_id(shot.owner_id)
	var weapon: WeaponData = sim.weapons.get(shot.weapon_id)
	if player == null or weapon == null:
		return
	var origin := Vector2(enemy.x, enemy.y)
	var back := Vector2(shot.origin_x, shot.origin_y) - origin
	if back.length_squared() < 4.0:
		back = Vector2(0.0, -1.0)
	Specializations.spawn_bonus(sim, player, weapon, origin, back.normalized() * weapon.projectile_speed, shot.damage * 0.40, 99, shot.kind, {"reaper_return": true})


static func _robin_steer(sim: GameSimulation, shot: ProjectileState, enemy: EnemyState) -> void:
	var hits := int(shot.extra.get("robin_hits", 0)) + 1
	shot.extra["robin_hits"] = hits
	if hits >= 8:
		shot.vx = -shot.vx
		shot.vy = -absf(shot.vy)
		return
	var next := _next_marked_or_near(sim, enemy)
	if next == null:
		return
	var aim := sim._body_center(next) - Vector2(shot.x, shot.y)
	if aim.length_squared() < 4.0:
		return
	var speed := Vector2(shot.vx, shot.vy).length()
	shot.vx = aim.normalized().x * speed
	shot.vy = aim.normalized().y * speed


static func _slow_zone(sim: GameSimulation, enemy: EnemyState, player: PlayerState) -> void:
	var rows: Array = _state(sim)["zones"]
	rows.append({"x": enemy.x, "y": enemy.y, "life": 2.0, "owner": player.id})
	_state(sim)["zones"] = rows
	StatusRules.apply_slow(sim, enemy, 0.25, 1.0, player)
	if enemy.slow_amount >= 0.24:
		StatusRules.apply_hard_control(sim, enemy, 1.0, player)
		StatusRules.mark_status(sim, enemy, "pinned", 2.0, player)


static func _raise_spirit(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> void:
	var rows: Array = _state(sim)["spirits"]
	if rows.size() >= 4:
		return
	rows.append({"x": enemy.x, "y": enemy.y, "life": 5.0, "owner": player.id, "blocked": false})
	_state(sim)["spirits"] = rows
	sim.events.append({"kind": "spec_fx", "fx": "spirit", "pos": Vector2(enemy.x, enemy.y), "radius": 36.0, "sound": "censer"})


static func _raise_monster(sim: GameSimulation, player: PlayerState) -> void:
	_state(sim)["monster"] = {
		"x": sim.config.mansion_center_x,
		"y": sim.config.attack_line_y + 40.0,
		"hp": 300.0,
		"owner": player.id,
		"alive": true,
	}
	sim.events.append({"kind": "spec_fx", "fx": "monster", "pos": Vector2(sim.config.mansion_center_x, sim.config.attack_line_y), "radius": 80.0, "sound": "tesla"})


static func on_swap(sim: GameSimulation, player: PlayerState) -> void:
	if player == null:
		return
	var row := _row(sim, player)
	if float(row.get("spool", 0.0)) > 0.0:
		row["vent"] = maxf(float(row.get("vent", 0.0)), 1.5)
		row["spool"] = 0.0


static func _tick_rows(sim: GameSimulation, delta: float) -> void:
	var players: Dictionary = _state(sim)["players"]
	for key in players.keys():
		var row: Dictionary = players[key]
		var holder := sim.player_by_id(int(key))
		var belting := holder != null and holder.weapon_id == "smg" and owned_on(sim, holder, "smg", NEVERENDING) and sim.phase == GameSimulation.Phase.COMBAT
		if belting and float(row.get("vent", 0.0)) <= 0.0:
			row["spool"] = minf(float(row.get("spool", 0.0)) + delta, 8.0)
			if float(row.get("spool", 0.0)) >= 8.0:
				row["vent"] = 1.5
				row["spool"] = 0.0
		elif not belting:
			row["spool"] = 0.0
		row["vent"] = maxf(float(row.get("vent", 0.0)) - delta, 0.0)
		row["frenzy_mw"] = maxf(float(row.get("frenzy_mw", 0.0)) - delta, 0.0)
		row["toccata_cd"] = maxf(float(row.get("toccata_cd", 0.0)) - delta, 0.0)
		row["tether_left"] = maxf(float(row.get("tether_left", 0.0)) - delta, 0.0)
		if float(row.get("finale", 0.0)) > 0.0:
			row["finale"] = maxf(float(row["finale"]) - delta, 0.0)
			row["finale_gap"] = float(row.get("finale_gap", 0.0)) - delta
			if float(row["finale_gap"]) <= 0.0 and int(row.get("finale_pulses", 0)) > 0:
				row["finale_gap"] = 0.35
				row["finale_pulses"] = int(row["finale_pulses"]) - 1
				_finale_pulse(sim, int(key))


static func _finale_pulse(sim: GameSimulation, player_id: int) -> void:
	var player := sim.player_by_id(player_id)
	if player == null:
		return
	var weapon: WeaponData = sim.weapons.get("organ")
	var damage := _shot_damage(sim, player, weapon) if weapon != null else 40.0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		sim.hurt_enemy(enemy, damage, player.id, Vector2(enemy.x, enemy.y), "organ", "finale")
		if enemy.type_id != "grave_colossus":
			enemy.y = minf(enemy.y + 25.0, sim.config.spawn_y - 8.0)


static func _tick_zones(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["zones"]:
		row["life"] = float(row.get("life", 0.0)) - delta
		if float(row["life"]) <= 0.0:
			continue
		var owner := sim.player_by_id(int(row.get("owner", 0)))
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) <= 160.0:
				StatusRules.apply_slow(sim, enemy, 0.25, 0.4, owner)
		keep.append(row)
	_state(sim)["zones"] = keep


static func _tick_spirits(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["spirits"]:
		row["life"] = float(row.get("life", 0.0)) - delta
		if float(row["life"]) <= 0.0:
			continue
		row["y"] = float(row["y"]) + 70.0 * delta
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) > 34.0:
				continue
			sim.hurt_enemy(enemy, 20.0 * delta, int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "censer", "spirit")
			if not bool(row.get("blocked", false)):
				enemy.y = minf(enemy.y + 18.0, sim.config.spawn_y - 8.0)
				row["blocked"] = true
		keep.append(row)
	_state(sim)["spirits"] = keep


static func _tick_monster(sim: GameSimulation, delta: float) -> void:
	var monster: Dictionary = _state(sim).get("monster", {})
	if monster.is_empty() or not bool(monster.get("alive", false)):
		return
	monster["hp"] = float(monster.get("hp", 0.0))
	if float(monster["hp"]) <= 0.0:
		monster["alive"] = false
		_state(sim)["monster"] = monster
		return
	var prey: EnemyState = null
	var best := INF
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		var dist := absf(enemy.y - float(monster["y"]))
		if dist < best:
			best = dist
			prey = enemy
	if prey != null:
		sim.hurt_enemy(prey, 50.0 * delta, int(monster.get("owner", 1)), Vector2(prey.x, prey.y), "tesla", "monster")
		if prey.y < float(monster["y"]) + 10.0:
			prey.y = minf(prey.y + 30.0 * delta, sim.config.spawn_y - 8.0)
	_state(sim)["monster"] = monster


static func _tick_skulls(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["skulls"]:
		row["life"] = float(row.get("life", 0.0)) - delta
		row["y"] = float(row["y"]) + float(row.get("vy", 220.0)) * delta
		if float(row["life"]) <= 0.0:
			continue
		var hit: Array = row.get("hit", [])
		for enemy in sim.enemies:
			if enemy.hp <= 0.0 or hit.has(enemy.id):
				continue
			if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) > 40.0:
				continue
			hit.append(enemy.id)
			sim.hurt_enemy(enemy, float(row.get("damage", 40.0)), int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "shotgun", "skull")
			var flung := _next_marked_or_near(sim, enemy)
			if flung != null:
				sim.hurt_enemy(flung, 40.0, int(row.get("owner", 1)), Vector2(flung.x, flung.y), "shotgun", "bowl")
				StatusRules.apply_hard_control(sim, flung, 0.5, sim.player_by_id(int(row.get("owner", 1))))
		row["hit"] = hit
		keep.append(row)
	_state(sim)["skulls"] = keep


static func _tick_walls(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["walls"]:
		row["left"] = float(row.get("left", 0.0)) - 280.0 * delta
		row["y"] = float(row["y"]) + 280.0 * delta
		if float(row["left"]) <= 0.0:
			continue
		var hit: Array = row.get("hit", [])
		for enemy in sim.enemies:
			if enemy.hp <= 0.0 or hit.has(enemy.id):
				continue
			if absf(enemy.y - float(row["y"])) > 36.0:
				continue
			hit.append(enemy.id)
			sim.hurt_enemy(enemy, float(row.get("damage", 30.0)), int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "blunderbuss", "salt_wall")
			StatusRules.apply_hard_control(sim, enemy, 0.6, sim.player_by_id(int(row.get("owner", 1))))
			StatusRules.mark_status(sim, enemy, "salted", 2.0, sim.player_by_id(int(row.get("owner", 1))))
		row["hit"] = hit
		keep.append(row)
	_state(sim)["walls"] = keep


static func _tick_pumpkins(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in _state(sim)["pumpkins"]:
		row["life"] = float(row.get("life", 0.0)) - delta
		if bool(row.get("giant", false)):
			row["y"] = float(row["y"]) + float(row.get("vy", 180.0)) * delta
			for enemy in sim.enemies:
				if enemy.hp <= 0.0:
					continue
				if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) > 50.0:
					continue
				sim.hurt_enemy(enemy, float(row.get("damage", 90.0)) * delta, int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "pumpkin", "giant")
				StatusRules.apply_slow(sim, enemy, 0.40, 0.5, sim.player_by_id(int(row.get("owner", 1))))
			if float(row["life"]) <= 0.0:
				var burst := float(row.get("burst", 300.0)) * (1.0 + minf(float(row.get("grown", 0.0)), 0.50))
				for enemy in sim.enemies:
					if enemy.hp <= 0.0:
						continue
					if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) <= 220.0:
						sim.hurt_enemy(enemy, burst, int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "pumpkin", "giant_burst")
				continue
			keep.append(row)
			continue
		if float(row["life"]) <= 0.0:
			for enemy in sim.enemies:
				if enemy.hp <= 0.0:
					continue
				if Vector2(enemy.x, enemy.y).distance_to(Vector2(float(row["x"]), float(row["y"]))) <= 90.0:
					sim.hurt_enemy(enemy, float(row.get("damage", 40.0)), int(row.get("owner", 1)), Vector2(enemy.x, enemy.y), "pumpkin", "carpet")
			if bool(row.get("split", false)):
				for i in 3:
					keep.append({
						"x": float(row["x"]) + float(i - 1) * 24.0,
						"y": float(row["y"]) + 20.0,
						"damage": 25.0,
						"owner": int(row.get("owner", 1)),
						"life": 0.35,
						"split": false,
					})
			continue
		keep.append(row)
	_state(sim)["pumpkins"] = keep


static func _shot_damage(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	if weapon == null:
		return 10.0
	var damage := weapon.damage * Gunfire.damage_factor(
		sim._stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	)
	damage *= 1.0 + WeaponPaths.keystone_bonus(player, weapon.id, sim.weapon_upgrades)
	return damage


static func _is_marked(sim: GameSimulation, enemy: EnemyState) -> bool:
	for player in sim.players:
		if player.priority_enemy_id == enemy.id and player.priority_time > 0.0:
			return true
	return false


static func _next_marked_or_near(sim: GameSimulation, from: EnemyState) -> EnemyState:
	var marked: EnemyState = null
	var near: EnemyState = null
	var best := 520.0
	for enemy in sim.enemies:
		if enemy.id == from.id or enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var dist := Vector2(enemy.x, enemy.y).distance_to(Vector2(from.x, from.y))
		if dist >= best:
			continue
		if _is_marked(sim, enemy):
			marked = enemy
			best = dist
		elif marked == null:
			near = enemy
			best = dist
	return marked if marked != null else near


static func _most_tags(sim: GameSimulation) -> int:
	var best := 0
	for enemy in sim.enemies:
		best = maxi(best, int(StatusRules.row(sim, enemy).get("silver_tags", 0)))
	return best


static func _owned_any(sim: GameSimulation, player: PlayerState, behavior: String) -> bool:
	if player == null:
		return false
	for weapon_id in player.owned_weapons:
		if Specializations.has_behavior(sim, player, weapon_id, behavior):
			return true
	return false


static func _row(sim: GameSimulation, player: PlayerState) -> Dictionary:
	var players: Dictionary = _state(sim)["players"]
	var key := str(player.id)
	if not players.has(key):
		players[key] = {}
	return players[key]


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.masterwork_state.is_empty():
		sim.masterwork_state = _blank()
	return sim.masterwork_state


static func _blank() -> Dictionary:
	return {
		"players": {},
		"zones": [],
		"spirits": [],
		"skulls": [],
		"walls": [],
		"pumpkins": [],
		"monster": {},
		"rings": [],
	}
