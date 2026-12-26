extends RefCounted
class_name AbilityRules

## Kill-charged abilities. The host applies these. Clients only draw the snapshot.

const SWITCH_COST := 42
const PICK_TIMEOUT := 20.0
const DEFAULT_ID := "flask"
const IDS: Array[String] = ["flask", "salt", "spectral", "prayer", "belfry_toll", "grave_briar"]
const BELFRY_CAST := 0.3
const BELFRY_RADIUS := 140.0
const BELFRY_KNOCK := 86.0
const BELFRY_DEAFEN := 3.0
const BELFRY_ECHO_DELAY := 1.2
const BELFRY_ECHO_SCALE := 0.62
const BELFRY_SLAM_STUN := 1.5
const REQUIEM_TIME := 2.5
const REQUIEM_CRIT := 0.20
const BRIAR_RADIUS := 150.0
const BRIAR_TIME := 4.5
const BRIAR_ROOT := 1.5
const BRIAR_ROOT_T1 := 2.2
const BRIAR_SLOW := 0.72
const BRIAR_DPS := 7.0
const BRIAR_MULCH := 0.6
const BRIAR_MULCH_CAP := 3.0
const BRIAR_THORN_DAMAGE := 18.0
const BRIAR_THORN_COUNT := 6
const SALT_AHEAD := 168.0
const MIN_CHARGE := 8
const SHIELD_SLOW_TIME := 1.4
const CONSECRATED_TAKEN := 0.22
const CONSECRATED_TIME := 3.5
const PUDDLE_RADIUS := 85.0
const PUDDLE_TIME := 3.0
const PUDDLE_SLOW_REFRESH := 0.45
const PRAYER_PORCH := 176.0
const PRAYER_STAGGER := 0.45
const SALT_SNAG := 0.55
const SPECTRAL_EXTEND := 0.25
const SPECTRAL_EXTEND_CAP := 2.0
const SPECTRAL_RIND := 1.35
const SPECTRAL_CRACK := 1.22
const SALT_BURST_RADIUS := 1.32
const SALT_BURST_DAMAGE := 1.38

static func charge_value(type_id: String) -> int:
	if type_id == "grave_colossus" or type_id == "choirless_bishop":
		return 5
	if type_id == "troll":
		return 3
	if type_id == "coffin_bearer" or type_id == "grave_brute":
		return 3
	if type_id == "heavy_zombie" or type_id == "rindwalker":
		return 2
	return 1


static func upgrade_for(sim: GameSimulation, ability_id: String) -> AbilityUpgradeData:
	for id in sim.ability_upgrades.keys():
		var data: AbilityUpgradeData = sim.ability_upgrades[id]
		if data != null and data.ability_id == ability_id:
			return data
	return null


static func stacks_of(player: PlayerState, data: AbilityUpgradeData) -> int:
	if player == null or data == null:
		return 0
	return int(player.ability_ranks.get(data.id, 0))


static func stats_for(sim: GameSimulation, player: PlayerState) -> Dictionary:
	var data: AbilityData = sim.abilities.get(player.ability_id) if player != null else null
	if data == null:
		return {}
	var up := upgrade_for(sim, data.id)
	var stacks := stacks_of(player, up)
	var bonus_radius := 0.0
	var bonus_duration := 0.0
	var bonus_damage := 0.0
	var bonus_slow := 0.0
	var bonus_width := 0.0
	var bonus_dps := 0.0
	var bonus_mult := 0.0
	var bonus_knock := 0.0
	var bonus_stun := 0.0
	var bonus_shield := 0.0
	var bonus_repair := 0.0
	var cost := data.charge_cost
	var pierce := data.pierce
	if up != null and stacks > 0:
		bonus_radius = up.radius * float(stacks)
		bonus_duration = up.duration * float(stacks)
		bonus_damage = up.damage * float(stacks)
		bonus_slow = up.slow * float(stacks)
		bonus_width = up.width * float(stacks)
		bonus_dps = up.dps * float(stacks)
		bonus_mult = up.damage_mult * float(stacks)
		bonus_knock = up.knockback * float(stacks)
		bonus_stun = up.stun * float(stacks)
		bonus_shield = up.shield * float(stacks)
		bonus_repair = up.repair * float(stacks)
		cost -= up.charge * stacks
		pierce += up.pierce * stacks
		if stacks >= up.max_stacks:
			pierce += up.capstone_pierce
	cost = maxi(cost, MIN_CHARGE)
	return {
		"id": data.id,
		"name": data.display_name,
		"short": data.short_name if data.short_name != "" else data.display_name,
		"sound": data.sound,
		"cost": cost,
		"duration": data.duration + bonus_duration,
		"damage": data.damage + bonus_damage,
		"slow": clampf(data.slow + bonus_slow, 0.0, 0.55),
		"width": data.width + bonus_width,
		"dps": data.dps + bonus_dps,
		"pierce": pierce,
		"mult": data.damage_mult + bonus_mult,
		"knock": data.knockback + bonus_knock,
		"stun": data.stun + bonus_stun,
		"shield": clampf(data.shield + bonus_shield, 0.0, 0.45),
		"repair": data.repair + bonus_repair,
		"flight": data.flight,
		"arc": data.arc,
		"puddle_radius": (data.puddle_radius if data.puddle_radius > 0.0 else (PUDDLE_RADIUS if data.id == "flask" else 0.0)) + (10.0 * float(stacks) if data.id == "flask" else 0.0),
		"puddle_duration": (data.puddle_duration if data.puddle_duration > 0.0 else (PUDDLE_TIME if data.id == "flask" else 0.0)) + (0.35 * float(stacks) if data.id == "flask" else 0.0),
		"taken": (data.taken if data.taken > 0.0 else (CONSECRATED_TAKEN if data.id == "flask" else 0.0)) + (0.04 * float(stacks) if data.id == "flask" else 0.0),
		"taken_time": (data.taken_time if data.taken_time > 0.0 else (CONSECRATED_TIME if data.id == "flask" else 0.0)) + (0.25 * float(stacks) if data.id == "flask" else 0.0),
		"stacks": stacks,
		"radius": _tuned_radius(data.id, data.radius + bonus_radius, stacks),
	}


static func _tuned_radius(ability_id: String, radius: float, stacks: int) -> float:
	if ability_id == "belfry_toll" and stacks >= 1:
		return radius * 1.25
	if ability_id == "grave_briar" and radius <= 0.0:
		return BRIAR_RADIUS
	return radius


static func charge_cost(sim: GameSimulation, player: PlayerState) -> int:
	var stats := stats_for(sim, player)
	return int(stats.get("cost", 0))


static func spectral_on(player: PlayerState) -> bool:
	return player != null and player.ability_id == "spectral" and player.ability_left > 0.02


static func extend_spectral(player: PlayerState) -> void:
	if not spectral_on(player):
		return
	var room := SPECTRAL_EXTEND_CAP - player.spectral_extra
	if room <= 0.0:
		return
	var add := minf(SPECTRAL_EXTEND, room)
	player.spectral_extra += add
	player.ability_left += add


static func spectral_punch(sim: GameSimulation, enemy: EnemyState, owner_id: int, weapon_id: String) -> float:
	if enemy == null or weapon_id == "" or not Rindwalker.is_rindwalker(enemy):
		return 1.0
	var owner := sim.player_by_id(owner_id)
	if not spectral_on(owner):
		return 1.0
	if Rindwalker.is_shut(enemy):
		return SPECTRAL_RIND
	if Rindwalker.is_cracked(enemy):
		return SPECTRAL_CRACK
	return 1.0


static func grant_charge(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	var owner := sim.player_by_id(owner_id)
	if owner != null:
		add_charge(sim, owner, charge_value(enemy.type_id))
	if enemy == null:
		return
	for pid in StatusRules.assists_for(sim, enemy, owner_id):
		var helper := sim.player_by_id(pid)
		if helper == null:
			continue
		helper.assist_halves += 1
		if helper.assist_halves >= 2:
			helper.assist_halves -= 2
			add_charge(sim, helper, 1)


static func add_charge(sim: GameSimulation, player: PlayerState, amount: int) -> void:
	if player == null or player.ability_id == "" or amount <= 0:
		return
	var cost := charge_cost(sim, player)
	if cost <= 0:
		return
	if player.ability_charge >= cost and int(player.stacks.get("overflow", 0)) > 0:
		player.assist_halves += 1
		return
	var gained := amount
	if sim != null:
		gained = maxi(int(ceil(float(amount) * BloodMoon.ability_charge_scale(sim.mutators))), amount)
	player.ability_charge = mini(player.ability_charge + gained, cost)


static func price(data: AbilityUpgradeData, have: int) -> int:
	if data == null:
		return 0
	return Economy.stack_price(data.price, have)


static func cast(sim: GameSimulation, player: PlayerState) -> bool:
	if sim.phase != GameSimulation.Phase.COMBAT or sim.menu_hold:
		return false
	if player == null or not player.active or player.ability_id == "":
		return false
	var stats := stats_for(sim, player)
	if stats.is_empty():
		return false
	var cost := int(stats["cost"])
	if player.ability_charge < cost:
		return false
	if player.ability_id == "spectral" and player.ability_left > 0.05:
		return false
	player.ability_charge -= cost
	match player.ability_id:
		"flask":
			_throw_flask(sim, player, stats)
		"salt":
			_lay_salt(sim, player, stats)
		"spectral":
			_open_spectral(sim, player, stats)
		"prayer":
			_pray(sim, player, stats)
		"belfry_toll":
			_drop_bell(sim, player, stats)
		"grave_briar":
			_throw_briar(sim, player, stats)
		_:
			player.ability_charge += cost
			return false
	sim.events.append({
		"kind": "ability",
		"id": player.ability_id,
		"player_id": player.id,
		"sound": str(stats["sound"]),
		"pos": Vector2(player.x, sim.config.player_feet_y),
	})
	player.stat_abilities += 1
	Callings.on_ability(sim, player)
	return true


static func auto_cast(sim: GameSimulation, player: PlayerState) -> bool:
	if player == null or sim.phase != GameSimulation.Phase.COMBAT:
		return false
	var cost := charge_cost(sim, player)
	if cost <= 0 or player.ability_charge < cost:
		return false
	if spectral_on(player):
		return false
	var alive := 0
	var in_reach := 0
	var below := 0
	var line_y := sim.config.attack_line_y + SALT_AHEAD
	var stats := stats_for(sim, player)
	var reach := float(stats.get("radius", 0.0))
	var origin := Vector2(player.x, sim.config.player_feet_y - sim.config.player_height * 0.35)
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		alive += 1
		if enemy.y > line_y - 20.0:
			below += 1
		if origin.distance_to(_body_point(sim, enemy)) <= reach:
			in_reach += 1
	var ok := alive >= 6
	if player.ability_id == "flask":
		# Puddle slow holds a porch pack, so the buyer waits for a thicker crowd.
		ok = alive >= 8
	if player.ability_id == "prayer":
		var biting := 0
		for enemy in sim.enemies:
			if enemy.hp > 0.0 and enemy.attacking:
				biting += 1
		var ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
		ok = not sim.house_shield_on() and (biting >= 1 or ratio < 0.68)
	elif player.ability_id == "salt":
		ok = below >= 2
	elif player.ability_id == "belfry_toll":
		ok = alive >= 5
	elif player.ability_id == "grave_briar":
		ok = alive >= 5
	if not ok:
		return false
	return sim.command_cast(player.id)


static func tick_status(sim: GameSimulation, delta: float) -> void:
	for enemy in sim.enemies:
		if enemy.stun_left > 0.0:
			enemy.stun_left = maxf(enemy.stun_left - delta, 0.0)
		if enemy.slow_left > 0.0:
			enemy.slow_left = maxf(enemy.slow_left - delta, 0.0)
			if enemy.slow_left <= 0.0:
				enemy.slow_amount = 0.0
		if enemy.deafened_left > 0.0:
			enemy.deafened_left = maxf(enemy.deafened_left - delta, 0.0)
			if enemy.deafened_left <= 0.0:
				enemy.deafened_miss = false


static func move_scale(enemy: EnemyState) -> float:
	if enemy.slow_left <= 0.0:
		return 1.0
	return 1.0 - clampf(enemy.slow_amount, 0.0, 0.88)


static func hold_salt(sim: GameSimulation, enemy: EnemyState) -> void:
	for line in sim.salts:
		var half := float(line["half_width"])
		var line_x := float(line["x"])
		if enemy.x < line_x - half or enemy.x > line_x + half:
			continue
		var gate_y := float(line["y"]) + 12.0
		if enemy.y < gate_y - 70.0:
			continue
		if enemy.y < gate_y:
			enemy.y = gate_y
			enemy.attacking = false
			enemy.swing = 0.0
		if enemy.y <= gate_y + 3.0:
			line["pressed"] = int(line.get("pressed", 0)) + 1
			var owner := sim.player_by_id(int(line.get("owner_id", line.get("owner", 0))))
			_snag_banshee(sim, enemy, owner)
			if owner != null:
				var up := upgrade_for(sim, "salt")
				if stacks_of(owner, up) >= 3:
					var crossed: Array = line.get("tier3", [])
					if crossed.size() < 3 and not crossed.has(enemy.id):
						crossed.append(enemy.id)
						line["tier3"] = crossed
						StatusRules.apply_hard_control(sim, enemy, 0.4, owner)


static func tick_effects(sim: GameSimulation, delta: float) -> void:
	for player in sim.players:
		if player.ability_left > 0.0:
			player.ability_left = maxf(player.ability_left - delta, 0.0)
	_tick_flasks(sim, delta)
	_tick_salts(sim, delta)
	_tick_shield(sim, delta)
	_tick_puddles(sim, delta)
	_tick_bells(sim, delta)
	_tick_briars(sim, delta)
	for player in sim.players:
		if player.requiem_crit_left > 0.0:
			player.requiem_crit_left = maxf(player.requiem_crit_left - delta, 0.0)


static func clear_effects(sim: GameSimulation) -> void:
	sim.flasks.clear()
	sim.salts.clear()
	sim.splashes.clear()
	sim.bells.clear()
	sim.briars.clear()
	sim.clear_house_shield(false)
	for player in sim.players:
		player.ability_left = 0.0
		player.spectral_extra = 0.0


static func effect_snapshot(sim: GameSimulation) -> Dictionary:
	return {
		"next_effect_id": sim.next_effect_id,
		"pick_time": sim.pick_time,
		"flasks": _copy_rows(sim.flasks),
		"salts": _copy_rows(sim.salts),
		"splashes": _copy_rows(sim.splashes),
		"bells": _copy_rows(sim.bells),
		"briars": _copy_rows(sim.briars),
		"house_shield": sim.house_shield,
		"house_shield_max": sim.house_shield_max,
		"house_shield_left": sim.house_shield_left,
		"house_shield_duration": sim.house_shield_duration,
		"house_shield_slow": sim.house_shield_slow,
		"house_shield_stun": sim.house_shield_stun,
		"house_shield_repair": sim.house_shield_repair,
	}


static func apply_effects(sim: GameSimulation, data: Dictionary) -> void:
	sim.next_effect_id = int(data.get("next_effect_id", 1))
	sim.pick_time = float(data.get("pick_time", 0.0))
	sim.flasks = _copy_rows(data.get("flasks", []))
	sim.salts = _copy_rows(data.get("salts", []))
	sim.splashes = _copy_rows(data.get("splashes", []))
	sim.bells = _copy_rows(data.get("bells", []))
	sim.briars = _copy_rows(data.get("briars", []))
	sim.house_shield = float(data.get("house_shield", 0.0))
	sim.house_shield_max = float(data.get("house_shield_max", 0.0))
	sim.house_shield_left = float(data.get("house_shield_left", 0.0))
	sim.house_shield_duration = float(data.get("house_shield_duration", 0.0))
	sim.house_shield_slow = float(data.get("house_shield_slow", 0.0))
	sim.house_shield_stun = float(data.get("house_shield_stun", 0.0))
	sim.house_shield_repair = float(data.get("house_shield_repair", 0.0))


static func _throw_flask(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	var muzzle := sim.muzzle_position(player)
	var target := _aim_point(sim, player)
	var row := {
		"id": _next_id(sim),
		"owner_id": player.id,
		"age": 0.0,
		"flight": float(stats["flight"]),
		"sx": muzzle.x,
		"sy": muzzle.y,
		"tx": target.x,
		"ty": target.y,
		"arc": float(stats["arc"]),
		"radius": float(stats["radius"]),
		"damage": float(stats["damage"]),
		"slow": float(stats["slow"]),
		"slow_time": float(stats["duration"]),
		"puddle_radius": float(stats.get("puddle_radius", PUDDLE_RADIUS)),
		"puddle_duration": float(stats.get("puddle_duration", PUDDLE_TIME)),
		"taken": float(stats.get("taken", CONSECRATED_TAKEN)),
		"taken_time": float(stats.get("taken_time", CONSECRATED_TIME)),
	}
	_place_flask(row)
	sim.flasks.append(row)


static func _lay_salt(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	var width := maxf(float(stats["width"]), 40.0)
	var half := width * 0.5
	var x := clampf(player.x, sim.config.spawn_x_min + half, sim.config.spawn_x_max - half)
	sim.salts.append({
		"id": _next_id(sim),
		"owner_id": player.id,
		"x": x,
		"y": sim.config.attack_line_y + SALT_AHEAD,
		"half_width": half,
		"time_left": float(stats["duration"]),
		"duration": float(stats["duration"]),
		"dps": float(stats["dps"]),
		"pressed": 0,
	})


static func _open_spectral(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	player.ability_left = float(stats["duration"])
	player.spectral_extra = 0.0
	var weapon: WeaponData = sim.weapons.get(player.weapon_id)
	if weapon != null and player.reload_left > 0.0:
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.ammo = sim.magazine_size(player, weapon)


static func _pray(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	var amount := sim.house_max() * float(stats.get("shield", 0.0))
	var duration := maxf(float(stats.get("duration", 0.0)), 0.2)
	sim.house_shield = maxf(sim.house_shield, amount)
	sim.house_shield_max = maxf(sim.house_shield_max, amount)
	sim.house_shield_left = duration
	sim.house_shield_duration = duration
	sim.house_shield_slow = maxf(sim.house_shield_slow, float(stats.get("slow", 0.0)))
	sim.house_shield_stun = maxf(sim.house_shield_stun, float(stats.get("stun", 0.0)))
	sim.house_shield_repair = maxf(sim.house_shield_repair, float(stats.get("repair", 0.0)))
	_prayer_pulse(sim, player, stats)
	sim.events.append({
		"kind": "house_shield",
		"player_id": player.id,
		"amount": sim.house_shield,
		"duration": duration,
		"pos": Vector2(sim.config.mansion_center_x, sim.config.mansion_bottom_y - 80.0),
	})


static func absorb_house_hit(sim: GameSimulation, enemy: EnemyState, amount: float) -> float:
	if amount <= 0.0 or not sim.house_shield_on():
		return amount
	var soaked := minf(sim.house_shield, amount)
	sim.house_shield -= soaked
	var left := amount - soaked
	if soaked > 0.0:
		if enemy != null:
			if sim.house_shield_stun > 0.0:
				enemy.stun_left = maxf(enemy.stun_left, sim.house_shield_stun)
				enemy.attacking = false
				enemy.swing = 0.0
			if sim.house_shield_slow > 0.0:
				_apply_slow(enemy, sim.house_shield_slow, SHIELD_SLOW_TIME)
		sim.events.append({
			"kind": "house_shield_hit",
			"damage": soaked,
			"enemy_id": enemy.id if enemy != null else -1,
			"pos": Vector2(enemy.x, enemy.y) if enemy != null else Vector2(sim.config.mansion_center_x, sim.config.attack_line_y),
		})
	if sim.house_shield <= 0.05:
		sim.clear_house_shield(false)
		_prayer_stagger(sim)
		sim.events.append({
			"kind": "house_shield_break",
			"pos": Vector2(sim.config.mansion_center_x, sim.config.mansion_bottom_y - 80.0),
		})
	return left


static func _tick_shield(sim: GameSimulation, delta: float) -> void:
	if sim.house_shield_left <= 0.0:
		if sim.house_shield > 0.0:
			sim.clear_house_shield(false)
		return
	sim.house_shield_left = maxf(sim.house_shield_left - delta, 0.0)
	if sim.house_shield_left > 0.0:
		return
	var held := sim.house_shield > 0.05
	var repair := sim.house_shield_repair
	sim.clear_house_shield(held)
	_prayer_stagger(sim)
	if held and repair > 0.0:
		sim.house_hp = minf(sim.house_hp + repair, sim.house_max())
		sim.events.append({
			"kind": "house_shield_held",
			"repair": repair,
			"pos": Vector2(sim.config.mansion_center_x, sim.config.mansion_bottom_y - 80.0),
		})
	else:
		sim.events.append({
			"kind": "house_shield_break",
			"pos": Vector2(sim.config.mansion_center_x, sim.config.mansion_bottom_y - 80.0),
		})


static func _tick_flasks(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in sim.flasks:
		row["age"] = float(row["age"]) + delta
		_place_flask(row)
		if float(row["age"]) + 0.0001 < float(row["flight"]):
			keep.append(row)
			continue
		if briar_seed_landed(sim, row):
			plant_briar_from_seed(sim, row)
		else:
			_splash(sim, row)
	sim.flasks = keep


static func _splash(sim: GameSimulation, row: Dictionary) -> void:
	var at := Vector2(float(row["tx"]), float(row["ty"]))
	var radius := float(row["radius"])
	var owner := sim.player_by_id(int(row["owner_id"]))
	var taken := float(row.get("taken", CONSECRATED_TAKEN))
	var taken_time := float(row.get("taken_time", CONSECRATED_TIME))
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if _distance_to_body(sim, at, enemy) > radius:
			continue
		_apply_slow(enemy, float(row["slow"]), float(row["slow_time"]))
		StatusRules.apply_consecrated(sim, enemy, taken, taken_time, owner)
		ChoirlessBishop.on_flask(sim, enemy)
		sim.hurt_enemy(enemy, float(row["damage"]), int(row["owner_id"]), at, "", "flask")
	var puddle_radius := maxf(float(row.get("puddle_radius", PUDDLE_RADIUS)), radius)
	var linger := maxf(float(row.get("puddle_duration", PUDDLE_TIME)), 0.4)
	sim.splashes.append({
		"id": _next_id(sim),
		"owner_id": int(row["owner_id"]),
		"x": at.x,
		"y": at.y,
		"radius": puddle_radius,
		"slow": float(row["slow"]),
		"taken": taken,
		"taken_time": taken_time,
		"time_left": linger,
		"duration": linger,
		"kind": "flask",
	})
	sim.events.append({
		"kind": "ability",
		"id": "flask_splash",
		"player_id": int(row["owner_id"]),
		"sound": "flask_shatter",
		"pos": at,
	})


static func _tick_salts(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for line in sim.salts:
		line["time_left"] = float(line["time_left"]) - delta
		line["pressed"] = 0
		if float(line["time_left"]) <= 0.0:
			continue
		var half := float(line["half_width"])
		var gate_y := float(line["y"]) + 12.0
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			if enemy.x < float(line["x"]) - half or enemy.x > float(line["x"]) + half:
				continue
			if enemy.y > gate_y + 4.0 or enemy.y < gate_y - 2.0:
				continue
			sim.hurt_enemy(enemy, float(line["dps"]) * delta, int(line["owner_id"]), Vector2(enemy.x, enemy.y))
			_snag_banshee(sim, enemy, sim.player_by_id(int(line["owner_id"])))
		keep.append(line)
	sim.salts = keep


static func on_salt_line(sim: GameSimulation, enemy: EnemyState) -> bool:
	if enemy == null:
		return false
	if sim != null and float(StatusRules.row(sim, enemy).get("salted", 0.0)) > 0.0:
		return true
	for line in sim.salts:
		var half := float(line["half_width"])
		if enemy.x < float(line["x"]) - half or enemy.x > float(line["x"]) + half:
			continue
		var gate_y := float(line["y"]) + 12.0
		if enemy.y > gate_y + 8.0 or enemy.y < gate_y - 10.0:
			continue
		return true
	return false


static func salt_holds_banshee(sim: GameSimulation, enemy: EnemyState) -> bool:
	return enemy != null and enemy.type_id == "banshee" and on_salt_line(sim, enemy)


static func _tick_puddles(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for splash in sim.splashes:
		splash["time_left"] = float(splash["time_left"]) - delta
		if float(splash["time_left"]) <= 0.0:
			continue
		if str(splash.get("kind", "")) == "flask":
			_soak_puddle(sim, splash)
		keep.append(splash)
	sim.splashes = keep


static func _soak_puddle(sim: GameSimulation, splash: Dictionary) -> void:
	var at := Vector2(float(splash["x"]), float(splash["y"]))
	var radius := float(splash["radius"])
	var owner := sim.player_by_id(int(splash.get("owner_id", 0)))
	var slow := float(splash.get("slow", 0.4))
	var taken := float(splash.get("taken", CONSECRATED_TAKEN))
	var taken_time := float(splash.get("taken_time", CONSECRATED_TIME))
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if _distance_to_body(sim, at, enemy) > radius:
			continue
		_apply_slow(enemy, slow, PUDDLE_SLOW_REFRESH)
		StatusRules.apply_consecrated(sim, enemy, taken, taken_time, owner)
		ChoirlessBishop.on_flask(sim, enemy)


static func _prayer_pulse(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	var knock := maxf(float(stats.get("knock", 0.0)), 64.0)
	var porch := sim.config.attack_line_y + PRAYER_PORCH
	var cleansed := 0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if enemy.haste_left > 0.0:
			enemy.haste_left = 0.0
			enemy.haste_amount = 0.0
			cleansed += 1
		if enemy.y > porch:
			continue
		var push := knock
		if enemy.type_id == "grave_colossus" or enemy.type_id == "choirless_bishop":
			push *= 0.35
		push *= ChoirlessBishop.knock_scale(enemy)
		enemy.y = minf(enemy.y + push, sim.config.spawn_y - 4.0)
		enemy.attacking = false
		enemy.swing = 0.0
		enemy.attack_timer = 0.35
	sim.porch_dim_left = 0.0
	sim.events.append({
		"kind": "prayer_pulse",
		"player_id": player.id,
		"cleansed": cleansed,
		"pos": Vector2(sim.config.mansion_center_x, sim.config.attack_line_y + 12.0),
		"radius": 260.0,
	})


static func _prayer_stagger(sim: GameSimulation) -> void:
	var porch := sim.config.attack_line_y + PRAYER_PORCH
	var staggered := 0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or enemy.y > porch:
			continue
		enemy.stun_left = maxf(enemy.stun_left, PRAYER_STAGGER)
		enemy.attacking = false
		enemy.swing = 0.0
		staggered += 1
	sim.events.append({
		"kind": "prayer_stagger",
		"count": staggered,
		"pos": Vector2(sim.config.mansion_center_x, sim.config.attack_line_y + 8.0),
		"radius": 240.0,
	})


static func _snag_banshee(sim: GameSimulation, enemy: EnemyState, owner: PlayerState) -> void:
	if enemy == null or enemy.type_id != "banshee" or enemy.hp <= 0.0:
		return
	var interrupted := enemy.shriek_windup > 0.0
	var fresh := enemy.stun_left < SALT_SNAG * 0.45
	enemy.shriek_windup = 0.0
	enemy.shriek_gap = maxf(enemy.shriek_gap, 1.6)
	enemy.stun_left = maxf(enemy.stun_left, SALT_SNAG)
	enemy.attacking = false
	enemy.swing = 0.0
	if owner != null:
		StatusRules.note_touch(sim, enemy, owner.id, "salt")
	if interrupted or fresh:
		sim.events.append({
			"kind": "salt_snag",
			"enemy_id": enemy.id,
			"pos": Vector2(enemy.x, enemy.y),
		})


static func _apply_slow(enemy: EnemyState, amount: float, time: float) -> void:
	enemy.slow_amount = maxf(enemy.slow_amount, amount)
	enemy.slow_left = maxf(enemy.slow_left, time)


static func _aim_point(sim: GameSimulation, player: PlayerState) -> Vector2:
	var target := sim.current_target(player)
	if target == null:
		target = sim.nearest_enemy(player)
	if target == null:
		return Vector2(player.x, sim.config.attack_line_y + 180.0)
	return _body_point(sim, target)


static func _place_flask(row: Dictionary) -> void:
	var flight := maxf(float(row["flight"]), 0.05)
	var t := clampf(float(row["age"]) / flight, 0.0, 1.0)
	var x := lerpf(float(row["sx"]), float(row["tx"]), t)
	var y := lerpf(float(row["sy"]), float(row["ty"]), t)
	y -= sin(t * PI) * float(row["arc"])
	row["x"] = x
	row["y"] = y


static func _body_point(sim: GameSimulation, enemy: EnemyState) -> Vector2:
	return Vector2(enemy.x, enemy.y - sim.body_height_of(enemy) * 0.45)


static func _distance_to_body(sim: GameSimulation, point: Vector2, enemy: EnemyState) -> float:
	return point.distance_to(_body_point(sim, enemy))


static func _next_id(sim: GameSimulation) -> int:
	var id := sim.next_effect_id
	sim.next_effect_id += 1
	return id


static func _copy_rows(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		if typeof(row) == TYPE_DICTIONARY:
			out.append((row as Dictionary).duplicate(true))
	return out


static func deafened_blocks_bite(enemy: EnemyState) -> bool:
	if enemy == null or not enemy.deafened_miss:
		return false
	enemy.deafened_miss = false
	return true


static func on_kill(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	if enemy == null:
		return
	_requiem_on_kill(sim, enemy, owner_id)
	_mulch_on_kill(sim, enemy, owner_id)


static func on_rind_burst(sim: GameSimulation, at: Vector2, owner_id: int) -> void:
	for briar in sim.briars:
		var origin := Vector2(float(briar["x"]), float(briar["y"]))
		if origin.distance_to(at) > float(briar["radius"]) + 8.0:
			continue
		_briar_shrapnel(sim, briar, owner_id, 14.0)
		if int(briar.get("stacks", 0)) >= 3:
			_overgrown_reckoning(sim, briar, owner_id)


static func _drop_bell(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	var target := _aim_point(sim, player)
	sim.bells.append({
		"id": _next_id(sim),
		"owner_id": player.id,
		"x": target.x,
		"y": target.y,
		"age": 0.0,
		"cast": maxf(float(stats.get("flight", BELFRY_CAST)), 0.05),
		"radius": float(stats.get("radius", BELFRY_RADIUS)),
		"damage": float(stats.get("damage", 12.0)),
		"knock": maxf(float(stats.get("knock", BELFRY_KNOCK)), 48.0),
		"stacks": int(stats.get("stacks", 0)),
		"echo": false,
		"rung": false,
	})


static func _throw_briar(sim: GameSimulation, player: PlayerState, stats: Dictionary) -> void:
	var muzzle := sim.muzzle_position(player)
	var target := _aim_point(sim, player)
	var row := {
		"id": _next_id(sim),
		"owner_id": player.id,
		"age": 0.0,
		"flight": maxf(float(stats.get("flight", 0.48)), 0.05),
		"sx": muzzle.x,
		"sy": muzzle.y,
		"tx": target.x,
		"ty": target.y,
		"arc": float(stats.get("arc", 88.0)),
		"radius": float(stats.get("radius", BRIAR_RADIUS)),
		"duration": maxf(float(stats.get("duration", BRIAR_TIME)), 0.4),
		"dps": maxf(float(stats.get("dps", BRIAR_DPS)), 1.0),
		"stacks": int(stats.get("stacks", 0)),
		"kind": "briar_seed",
	}
	_place_flask(row)
	sim.flasks.append(row)


static func _tick_bells(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for row in sim.bells:
		row["age"] = float(row["age"]) + delta
		if not bool(row.get("rung", false)) and float(row["age"]) + 0.0001 >= float(row.get("cast", BELFRY_CAST)):
			_ring_bell(sim, row)
			row["rung"] = true
			if int(row.get("stacks", 0)) >= 2 and not bool(row.get("echo", false)):
				sim.bells.append({
					"id": _next_id(sim),
					"owner_id": int(row["owner_id"]),
					"x": float(row["x"]),
					"y": float(row["y"]),
					"age": 0.0,
					"cast": BELFRY_ECHO_DELAY,
					"radius": float(row["radius"]) * BELFRY_ECHO_SCALE,
					"damage": float(row["damage"]) * 0.55,
					"knock": float(row["knock"]) * 0.7,
					"stacks": int(row["stacks"]),
					"echo": true,
					"rung": false,
				})
		if float(row["age"]) < float(row.get("cast", BELFRY_CAST)) + 0.55:
			keep.append(row)
	sim.bells = keep


static func _ring_bell(sim: GameSimulation, row: Dictionary) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]))
	var radius := float(row["radius"])
	var knock := float(row["knock"])
	var owner_id := int(row["owner_id"])
	var stacks := int(row.get("stacks", 0))
	var hit_ids: Array = []
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if _distance_to_body(sim, at, enemy) > radius:
			continue
		hit_ids.append(enemy.id)
		var slammed := stacks >= 1 and _slammed_into_crowd_or_gate(sim, enemy, hit_ids)
		var away := Vector2(enemy.x, enemy.y) - at
		if away.length() < 1.0:
			away = Vector2(0.0, 1.0)
		away = away.normalized()
		var push := knock
		if enemy.type_id == "grave_colossus" or enemy.type_id == "choirless_bishop":
			push *= 0.35
		push *= ChoirlessBishop.knock_scale(enemy)
		enemy.x = clampf(enemy.x + away.x * push, sim.config.spawn_x_min, sim.config.spawn_x_max)
		enemy.y = clampf(enemy.y + away.y * push, sim.config.attack_line_y - 40.0, sim.config.spawn_y - 4.0)
		enemy.attacking = false
		enemy.swing = 0.0
		enemy.stun_left = maxf(enemy.stun_left, 0.35)
		enemy.deafened_left = BELFRY_DEAFEN
		enemy.deafened_miss = true
		if enemy.type_id == "banshee":
			_snag_banshee(sim, enemy, sim.player_by_id(owner_id))
		if Rindwalker.is_shut(enemy):
			Rindwalker.crack(sim, enemy, owner_id, "belfry_toll")
		ChoirlessBishop.on_belfry(sim, enemy)
		sim.hurt_enemy(enemy, float(row["damage"]), owner_id, Vector2(enemy.x, enemy.y), "", "belfry")
		if slammed:
			enemy.stun_left = maxf(enemy.stun_left, BELFRY_SLAM_STUN)
	sim.events.append({
		"kind": "ability",
		"id": "belfry_echo" if bool(row.get("echo", false)) else "belfry_toll",
		"player_id": owner_id,
		"sound": "ability_belfry",
		"pos": at,
		"radius": radius,
	})


static func _slammed_into_crowd_or_gate(sim: GameSimulation, enemy: EnemyState, _hit_ids: Array) -> bool:
	if enemy.y <= sim.config.attack_line_y + 36.0:
		return true
	for other in sim.enemies:
		if other.id == enemy.id or other.hp <= 0.0:
			continue
		if Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y)) <= 42.0:
			return true
	return false


static func _requiem_on_kill(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	var owner := sim.player_by_id(owner_id)
	if owner == null or owner.ability_id != "belfry_toll":
		return
	var up := upgrade_for(sim, "belfry_toll")
	if stacks_of(owner, up) < 3:
		return
	var inside := enemy.deafened_left > 2.4
	if not inside:
		for row in sim.bells:
			if not bool(row.get("rung", false)):
				continue
			var at := Vector2(float(row["x"]), float(row["y"]))
			if _distance_to_body(sim, at, enemy) <= float(row["radius"]) + 48.0:
				inside = true
				break
	if not inside:
		return
	owner.requiem_crit_left = REQUIEM_TIME
	var at := Vector2(enemy.x, enemy.y)
	for other in sim.enemies:
		if other.id == enemy.id or other.hp <= 0.0:
			continue
		if Vector2(other.x, other.y).distance_to(at) > 90.0:
			continue
		var away := (Vector2(other.x, other.y) - at).normalized()
		other.x += away.x * 48.0
		other.y = minf(other.y + absf(away.y) * 36.0 + 24.0, sim.config.spawn_y - 4.0)
		other.attacking = false
	sim.events.append({
		"kind": "ability",
		"id": "requiem_toll",
		"player_id": owner_id,
		"sound": "ability_belfry",
		"pos": at,
		"radius": 90.0,
	})


static func plant_briar_from_seed(sim: GameSimulation, row: Dictionary) -> void:
	var stacks := int(row.get("stacks", 0))
	var duration := float(row.get("duration", BRIAR_TIME))
	sim.briars.append({
		"id": _next_id(sim),
		"owner_id": int(row["owner_id"]),
		"x": float(row["tx"]),
		"y": float(row["ty"]),
		"radius": float(row.get("radius", BRIAR_RADIUS)),
		"time_left": duration,
		"duration": duration,
		"dps": float(row.get("dps", BRIAR_DPS)),
		"stacks": stacks,
		"rooted": {},
		"mulch": 0.0,
	})
	sim.events.append({
		"kind": "ability",
		"id": "grave_briar",
		"player_id": int(row["owner_id"]),
		"sound": "ability_briar",
		"pos": Vector2(float(row["tx"]), float(row["ty"])),
		"radius": float(row.get("radius", BRIAR_RADIUS)),
	})


static func _tick_briars(sim: GameSimulation, delta: float) -> void:
	var keep: Array = []
	for briar in sim.briars:
		briar["time_left"] = float(briar["time_left"]) - delta
		var at := Vector2(float(briar["x"]), float(briar["y"]))
		var radius := float(briar["radius"])
		var stacks := int(briar.get("stacks", 0))
		var root_time := BRIAR_ROOT_T1 if stacks >= 1 else BRIAR_ROOT
		var rooted: Dictionary = briar.get("rooted", {})
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			if _distance_to_body(sim, at, enemy) > radius:
				continue
			var key := str(enemy.id)
			if not rooted.has(key):
				rooted[key] = root_time
				enemy.stun_left = maxf(enemy.stun_left, root_time)
				enemy.attacking = false
				enemy.swing = 0.0
			var left := float(rooted[key]) - delta
			rooted[key] = left
			if left > 0.0:
				enemy.stun_left = maxf(enemy.stun_left, left)
			else:
				_apply_slow(enemy, BRIAR_SLOW, 0.45)
			var dps := float(briar["dps"])
			if stacks >= 1 and (enemy.type_id == "crawler" or enemy.type_id == "fast_skeleton") and left > 0.0:
				dps *= 2.0
			sim.hurt_enemy(enemy, dps * delta, int(briar["owner_id"]), Vector2(enemy.x, enemy.y), "", "briar")
		briar["rooted"] = rooted
		if float(briar["time_left"]) <= 0.0:
			if stacks >= 3:
				_overgrown_reckoning(sim, briar, int(briar["owner_id"]))
			continue
		keep.append(briar)
	sim.briars = keep


static func _mulch_on_kill(sim: GameSimulation, enemy: EnemyState, owner_id: int) -> void:
	for briar in sim.briars:
		var at := Vector2(float(briar["x"]), float(briar["y"]))
		if _distance_to_body(sim, at, enemy) > float(briar["radius"]):
			continue
		if int(briar.get("stacks", 0)) < 2:
			continue
		var gained := minf(BRIAR_MULCH, BRIAR_MULCH_CAP - float(briar.get("mulch", 0.0)))
		if gained <= 0.0:
			continue
		briar["mulch"] = float(briar.get("mulch", 0.0)) + gained
		briar["time_left"] = float(briar["time_left"]) + gained
		briar["duration"] = float(briar["duration"]) + gained
		var data: EnemyData = sim.enemy_defs.get(enemy.type_id)
		var bonus := 4.0
		if data != null:
			bonus = maxf(data.xp_reward * 0.5, 2.0)
		sim.xp += bonus
		sim.events.append({
			"kind": "died",
			"enemy_id": enemy.id,
			"type_id": enemy.type_id,
			"pos": Vector2(enemy.x, enemy.y),
			"height": sim.body_height_of(enemy),
			"xp": bonus,
			"orbs": [{"tier": XpOrbs.TIER_SMALL, "xp": bonus}],
			"coins": 0,
			"owner_id": owner_id,
			"mulch": true,
		})


static func _briar_shrapnel(sim: GameSimulation, briar: Dictionary, owner_id: int, damage: float) -> void:
	var at := Vector2(float(briar["x"]), float(briar["y"]))
	var radius := float(briar["radius"]) + 70.0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if _distance_to_body(sim, at, enemy) > radius:
			continue
		sim.hurt_enemy(enemy, damage, owner_id, Vector2(enemy.x, enemy.y), "", "briar_shrapnel")
	sim.events.append({
		"kind": "ability",
		"id": "briar_shrapnel",
		"player_id": owner_id,
		"sound": "ability_briar",
		"pos": at,
		"radius": radius,
	})


static func _overgrown_reckoning(sim: GameSimulation, briar: Dictionary, owner_id: int) -> void:
	var at := Vector2(float(briar["x"]), float(briar["y"]))
	var hits := 0
	var ranked: Array = []
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		ranked.append(enemy)
	ranked.sort_custom(func(a: EnemyState, b: EnemyState) -> bool:
		return Vector2(a.x, a.y).distance_to(at) < Vector2(b.x, b.y).distance_to(at)
	)
	for enemy in ranked:
		if hits >= BRIAR_THORN_COUNT:
			break
		if Vector2(enemy.x, enemy.y).distance_to(at) > float(briar["radius"]) + 160.0:
			continue
		sim.hurt_enemy(enemy, BRIAR_THORN_DAMAGE, owner_id, Vector2(enemy.x, enemy.y), "", "bone_thorn")
		hits += 1
	sim.events.append({
		"kind": "ability",
		"id": "overgrown_reckoning",
		"player_id": owner_id,
		"sound": "ability_briar",
		"pos": at,
		"radius": float(briar["radius"]) + 160.0,
	})


static func briar_seed_landed(sim: GameSimulation, row: Dictionary) -> bool:
	return str(row.get("kind", "")) == "briar_seed"
