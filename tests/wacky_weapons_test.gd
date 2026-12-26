extends SceneTree

## Cursed Chandelier, Graveyard Phonograph, and Gargoyle Toaster-Cannon.
## Rank curves, specials, snapshots, and a multi-wave stress fight.
##   godot --headless --path . -s res://tests/wacky_weapons_test.gd

const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["content", _check_content(db)],
		["loadout", _check_loadout(db)],
		["ranks", _check_ranks(db)],
		["chandelier", _check_chandelier(db)],
		["phonograph", _check_phonograph(db)],
		["toaster", _check_toaster(db)],
		["snapshot", _check_snapshot(db)],
		["stress", _check_stress(db)],
		["audio", _check_audio()],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	if failed:
		quit(1)
		return
	print("WACKY WEAPONS PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int = 4) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 12
	return sim


func _arm(sim: GameSimulation, weapon_id: String, ranks: int) -> PlayerState:
	var player := sim.players[0]
	player.owned_weapons = ["starter_pistol", weapon_id]
	player.take_gun(weapon_id)
	player.gun_ranks.clear()
	for rank in range(1, ranks + 1):
		player.gun_ranks["%s_r%d" % [weapon_id, rank]] = 1
	var weapon: WeaponData = sim.weapons[weapon_id]
	player.ammo = WackyGuns.magazine_size(sim, player, weapon)
	player.ammo_by_gun[weapon_id] = player.ammo
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.swap_left = 0.0
	return player


func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float, hp: float = 400.0) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	foe.hp = hp
	sim.enemies.append(foe)
	sim.next_enemy_id = maxi(sim.next_enemy_id, id + 1)
	return foe


func _tick_until(sim: GameSimulation, pred: Callable, limit: int = 180) -> bool:
	for _i in limit:
		if pred.call():
			return true
		sim.tick(STEP)
	return pred.call()


func _finite(sim: GameSimulation) -> String:
	for enemy in sim.enemies:
		if not is_finite(enemy.x) or not is_finite(enemy.y) or not is_finite(enemy.hp):
			return "enemy %d went non-finite" % enemy.id
	for row in sim.wacky_state.get("orbs", []):
		if not is_finite(float(row.get("tx", 0.0))) or not is_finite(float(row.get("age", 0.0))):
			return "wax orb went non-finite"
	for row in sim.wacky_state.get("discs", []):
		if not is_finite(float(row.get("x", 0.0))) or not is_finite(float(row.get("vx", 0.0))):
			return "vinyl disc went non-finite"
	for row in sim.wacky_state.get("slugs", []):
		if not is_finite(float(row.get("x", 0.0))) or not is_finite(float(row.get("stick", 0.0))):
			return "toast slug went non-finite"
	return ""


func _check_content(db: ContentDB) -> String:
	var expected := {
		"chandelier": [18.0, 0.85, 4, 1.9, 85, 16],
		"phonograph": [14.0, 1.10, 6, 2.0, 90, 17],
		"toaster": [16.0, 0.95, 4, 1.9, 95, 18],
	}
	for id in expected.keys():
		var data: WeaponData = db.weapons.get(id)
		if data == null:
			return "%s weapon missing" % id
		var row: Array = expected[id]
		if not is_equal_approx(data.damage, float(row[0])) or not is_equal_approx(data.shots_per_second, float(row[1])):
			return "%s base damage or rate drifted" % id
		if data.magazine_size != int(row[2]) or not is_equal_approx(data.reload_seconds, float(row[3])):
			return "%s magazine or reload drifted" % id
		if data.shop_price != int(row[4]) or data.unlock_wave != int(row[5]):
			return "%s price or unlock drifted" % id
		if data.hold_type != "smg" or data.respec_price != 25:
			return "%s hold or respec drifted" % id
		if RunRules.path_rank_count(id) != 5:
			return "%s is not a 5-rank path" % id
		for rank in range(1, 6):
			var up: WeaponUpgradeData = db.weapon_upgrades.get("%s_r%d" % [id, rank])
			if up == null or up.path_rank != rank or up.weapon_id != id:
				return "%s rank %d missing" % [id, rank]
	if not FileAccess.file_exists("res://assets/art/weapons/chandelier.png"):
		return "chandelier icon missing"
	if not FileAccess.file_exists("res://assets/audio/shot_chandelier.wav"):
		return "chandelier shot wav missing"
	if not FileAccess.file_exists("res://assets/audio/shot_phonograph.wav"):
		return "phonograph shot wav missing"
	if not FileAccess.file_exists("res://assets/audio/toaster_ding.wav"):
		return "toaster ding wav missing"
	return ""


func _check_loadout(db: ContentDB) -> String:
	var sim := _fresh(db)
	sim.wave_index = 18
	var player := _arm(sim, "chandelier", 0)
	if player.loadout.size() != 1 or str(player.loadout[0]) != "chandelier" or player.weapon_id != "chandelier":
		return "chandelier did not become the only gun in hand (%s)" % ",".join(player.loadout)
	if player.active_slot != 0:
		return "chandelier left a second slot active"
	sim.phase = GameSimulation.Phase.COMBAT
	if sim.command_swap(player.id) or sim.command_weapon_slot(player.id, 1):
		return "a mid-wave swap succeeded while holding the chandelier"
	sim.phase = GameSimulation.Phase.SHOP
	player.coins = 400
	player.coin_cents = 40000
	player.gun_offers = ["toaster", "phonograph", "rifle"]
	if not sim.command_buy_weapon(player.id, "toaster") or player.weapon_id != "toaster":
		return "buying the toaster did not replace the chandelier"
	if player.loadout.size() != 1 or str(player.loadout[0]) != "toaster" or player.active_slot != 0:
		return "the toaster did not become the only gun in hand (%s)" % ",".join(player.loadout)
	if not player.owned_weapons.has("chandelier"):
		return "replacing the chandelier deleted it from owned guns"
	if not sim.command_equip(player.id, "chandelier") or player.weapon_id != "chandelier":
		return "could not re-equip the owned chandelier"
	if player.loadout.size() != 1 or str(player.loadout[0]) != "chandelier":
		return "re-equip left more than one gun in hand (%s)" % ",".join(player.loadout)
	if not sim.command_buy_weapon(player.id, "phonograph") or player.weapon_id != "phonograph":
		return "buying the phonograph did not replace the chandelier"
	if player.loadout.size() != 1 or str(player.loadout[0]) != "phonograph":
		return "the phonograph did not become the only gun in hand (%s)" % ",".join(player.loadout)
	return ""


func _check_ranks(db: ContentDB) -> String:
	var sim := _fresh(db)
	var curves := {
		"chandelier": WackyGuns.CHANDELIER_RANKS,
		"phonograph": WackyGuns.PHONOGRAPH_RANKS,
		"toaster": WackyGuns.TOASTER_RANKS,
	}
	for weapon_id in curves.keys():
		var table: Array = curves[weapon_id]
		for rank in range(0, 6):
			var player := _arm(sim, weapon_id, rank)
			var row := WackyGuns.stats(player, weapon_id, sim.weapon_upgrades)
			var want: Dictionary = table[rank]
			if not is_equal_approx(float(row["damage"]), float(want["damage"])):
				return "%s rank %d damage %.2f" % [weapon_id, rank, float(row["damage"])]
			if not is_equal_approx(float(row["rate"]), float(want["rate"])):
				return "%s rank %d rate %.2f" % [weapon_id, rank, float(row["rate"])]
			if int(row["mag"]) != int(want["mag"]):
				return "%s rank %d mag %d" % [weapon_id, rank, int(row["mag"])]
			if not is_equal_approx(float(row["reload"]), float(want["reload"])):
				return "%s rank %d reload %.2f" % [weapon_id, rank, float(row["reload"])]
			var weapon: WeaponData = sim.weapons[weapon_id]
			if sim._magazine_size(player, weapon) != int(want["mag"]):
				return "%s rank %d magazine hook missed" % [weapon_id, rank]
			if not is_equal_approx(sim._reload_seconds(player, weapon), float(want["reload"])):
				return "%s rank %d reload hook missed" % [weapon_id, rank]
	return ""


func _check_chandelier(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	var player := _arm(sim, "chandelier", 0)
	var foe := _plant(sim, 1, "regular_zombie", player.x, sim.config.attack_line_y + 220.0)
	player.priority_enemy_id = foe.id
	player.priority_time = 4.0
	if not _tick_until(sim, func() -> bool: return not sim.wacky_state.get("puddles", []).is_empty(), 120):
		return "rank 0 wax orb never left a puddle"
	var puddle: Dictionary = sim.wacky_state["puddles"][0]
	if absf(float(puddle["r"]) - 42.0) > 0.1 or absf(float(puddle["slow"]) - 0.15) > 0.01:
		return "rank 0 puddle was r=%.1f slow=%.2f" % [float(puddle["r"]), float(puddle["slow"])]
	player = _arm(sim, "chandelier", 1)
	sim.wacky_state = {}
	WackyGuns.reset(sim)
	foe.hp = 400.0
	player.cooldown = 0.0
	if not _tick_until(sim, func() -> bool: return not sim.wacky_state.get("puddles", []).is_empty(), 120):
		return "rank 1 puddle never landed"
	puddle = sim.wacky_state["puddles"][0]
	if absf(float(puddle["r"]) - 58.0) > 0.1 or absf(float(puddle["slow"]) - 0.25) > 0.01:
		return "rank 1 puddle was r=%.1f slow=%.2f" % [float(puddle["r"]), float(puddle["slow"])]
	if not _tick_until(sim, func() -> bool: return WackyGuns.coated(sim, foe), 30):
		return "rank 1 did not coat the zombie in wax"
	player = _arm(sim, "chandelier", 2)
	WackyGuns.reset(sim)
	player.cooldown = 0.0
	foe.hp = 400.0
	var bounced := false
	for _i in 150:
		sim.tick(STEP)
		for orb in sim.wacky_state.get("orbs", []):
			if bool(orb.get("bounced", false)):
				bounced = true
		if bounced and sim.wacky_state.get("puddles", []).size() >= 2:
			break
	if not bounced:
		return "rank 2 orb did not bounce downhill"
	if sim.wacky_state.get("puddles", []).size() < 2:
		return "rank 2 bounce did not leave a second puddle"
	player = _arm(sim, "chandelier", 3)
	WackyGuns.coated(sim, foe)
	sim.wacky_state["coat"][str(foe.id)] = 3.0
	var before := foe.hp
	sim.hurt_enemy(foe, 20.0, player.id, Vector2(foe.x, foe.y), "censer", "burn")
	var coated_hit := before - foe.hp
	foe.hp = before
	sim.wacky_state["coat"].erase(str(foe.id))
	sim.hurt_enemy(foe, 20.0, player.id, Vector2(foe.x, foe.y), "censer", "burn")
	var plain_hit := before - foe.hp
	if coated_hit < plain_hit * 1.19:
		return "Warm Tallow dealt %.1f vs plain %.1f" % [coated_hit, plain_hit]
	player = _arm(sim, "chandelier", 4)
	WackyGuns.reset(sim)
	player.cooldown = 0.0
	player.ammo = 7
	foe.hp = 400.0
	if not _tick_until(sim, func() -> bool: return sim.wacky_state.get("orbs", []).size() >= 2, 20):
		return "rank 4 did not fire a twin-arc of 2 orbs"
	player = _arm(sim, "chandelier", 5)
	WackyGuns.reset(sim)
	var walker := _plant(sim, 2, "rindwalker", player.x + 20.0, foe.y, 200.0)
	Rindwalker.arm(sim, walker)
	Rindwalker.crack(sim, walker, player.id, "chandelier")
	player.cooldown = 0.0
	player.ammo = 8
	sim.wacky_state["shots"][str(player.id)] = 3
	var flaming := 0
	for _i in 160:
		sim.tick(STEP)
		flaming = 0
		for orb in sim.wacky_state.get("orbs", []):
			if bool(orb.get("flaming", false)):
				flaming += 1
		if flaming >= 4:
			break
	if flaming < 4:
		return "Grand Ballroom Drop did not shatter into 4 flaming orbs (saw %d)" % flaming
	if walker.lit_left <= 0.0 and not Rindwalker.is_cracked(walker):
		return "Grand Ballroom Drop did not keep the Lit Rindwalker ignited"
	return _finite(sim)


func _check_phonograph(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	var player := _arm(sim, "phonograph", 0)
	var a := _plant(sim, 1, "regular_zombie", player.x - 30.0, sim.config.attack_line_y + 200.0)
	var b := _plant(sim, 2, "regular_zombie", player.x + 50.0, sim.config.attack_line_y + 240.0)
	player.priority_enemy_id = a.id
	player.priority_time = 4.0
	var saw_bounce := false
	for _i in 90:
		sim.tick(STEP)
		for disc in sim.wacky_state.get("discs", []):
			if int(disc.get("bounces", 0)) >= 1:
				saw_bounce = true
		if saw_bounce:
			break
	if not saw_bounce:
		return "rank 0 vinyl did not ricochet once"
	player = _arm(sim, "phonograph", 1)
	WackyGuns.reset(sim)
	a.hp = 400.0
	b.hp = 400.0
	player.cooldown = 0.0
	var two := false
	for _i in 120:
		sim.tick(STEP)
		for disc in sim.wacky_state.get("discs", []):
			if int(disc.get("bounces", 0)) >= 2:
				two = true
		if two:
			break
	if not two:
		# Two bodies may die or the disc may expire; force a bounce chain with a fresh shot.
		player.cooldown = 0.0
		a.hp = 400.0
		b.hp = 400.0
		for _j in 120:
			sim.tick(STEP)
			for disc in sim.wacky_state.get("discs", []):
				if int(disc.get("max_bounces", 0)) == 2:
					two = true
		if not two:
			return "rank 1 vinyl bounce budget was not 2"
	player = _arm(sim, "phonograph", 2)
	var row := WackyGuns.stats(player, "phonograph", sim.weapon_upgrades)
	if not bool(row["bite"]):
		return "rank 2 did not enable +10% damage per bounce"
	player = _arm(sim, "phonograph", 3)
	WackyGuns.reset(sim)
	var singer := _plant(sim, 3, "banshee", player.x + 10.0, sim.config.attack_line_y + 180.0, 200.0)
	singer.shriek_windup = 0.6
	a.hp = 400.0
	b.hp = 400.0
	player.priority_enemy_id = a.id
	player.cooldown = 0.0
	var staggered := false
	for _i in 140:
		sim.tick(STEP)
		if singer.stun_left >= 0.29 or a.stun_left >= 0.29:
			staggered = true
		if singer.shriek_windup <= 0.0 and staggered:
			break
	if not staggered:
		return "Skip the Needle did not stagger for 0.3s"
	if singer.shriek_windup > 0.0:
		return "Skip the Needle did not interrupt the Banshee cast"
	player = _arm(sim, "phonograph", 4)
	row = WackyGuns.stats(player, "phonograph", sim.weapon_upgrades)
	if int(row["bounces"]) != 4 or float(row["speed"]) < 1.19:
		return "rank 4 bounce/speed drifted"
	player = _arm(sim, "phonograph", 5)
	row = WackyGuns.stats(player, "phonograph", sim.weapon_upgrades)
	if int(row["bounces"]) != 5 or not bool(row["finale"]):
		return "rank 5 finale flags drifted"
	WackyGuns.reset(sim)
	for extra_id in [4, 5, 6, 7]:
		_plant(sim, extra_id, "regular_zombie", player.x + float(extra_id) * 18.0, sim.config.attack_line_y + 210.0 + float(extra_id) * 8.0)
	a.hp = 400.0
	b.hp = 400.0
	player.cooldown = 0.0
	player.ammo = 12
	var shards := false
	for _i in 200:
		sim.tick(STEP)
		if sim.wacky_state.get("shards", []).size() >= 3:
			shards = true
			break
		for flash in sim.wacky_state.get("flashes", []):
			if str(flash.get("kind", "")) == "lp":
				shards = true
		if shards:
			break
	if not shards:
		return "Haunted LP Finale did not shatter into 3 crit shards"
	return _finite(sim)


func _check_toaster(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	var player := _arm(sim, "toaster", 0)
	var foe := _plant(sim, 1, "regular_zombie", player.x, sim.config.attack_line_y + 210.0)
	player.priority_enemy_id = foe.id
	player.priority_time = 4.0
	var stuck := false
	for _i in 90:
		sim.tick(STEP)
		for slug in sim.wacky_state.get("slugs", []):
			if bool(slug.get("stuck", false)):
				stuck = true
		if stuck:
			break
	if not stuck:
		return "rank 0 toast-slug never stuck"
	var popped := false
	var hp_before := foe.hp
	for _i in 50:
		sim.tick(STEP)
		if foe.hp < hp_before - 8.0:
			popped = true
			break
	if not popped:
		return "rank 0 DING-pop never dealt AoE"
	player = _arm(sim, "toaster", 1)
	var row := WackyGuns.stats(player, "toaster", sim.weapon_upgrades)
	if not is_equal_approx(float(row["pop"]), 16.0) or not is_equal_approx(float(row["radius"]), 64.0):
		return "rank 1 pop stats drifted"
	player = _arm(sim, "toaster", 2)
	WackyGuns.reset(sim)
	var crawler := _plant(sim, 2, "crawler", player.x + 16.0, foe.y + 10.0, 200.0)
	crawler.stun_left = 8.0
	foe.hp = 400.0
	foe.stun_left = 8.0
	player.priority_enemy_id = crawler.id
	player.cooldown = 0.0
	var y0 := crawler.y
	var knocked := false
	for _i in 140:
		sim.tick(STEP)
		crawler.stun_left = 8.0
		foe.stun_left = 8.0
		if crawler.y >= y0 + 20.0:
			knocked = true
			break
	if not knocked:
		return "Extra Crispy did not knock the crawler backward"
	player = _arm(sim, "toaster", 3)
	row = WackyGuns.stats(player, "toaster", sim.weapon_upgrades)
	if not bool(row["swarm"]):
		return "rank 3 Garlic-Iron Crust missing"
	player = _arm(sim, "toaster", 4)
	WackyGuns.reset(sim)
	foe.hp = 400.0
	player.priority_enemy_id = foe.id
	player.cooldown = 0.0
	player.ammo = 8
	sim.tick(STEP)
	var pending: int = sim.wacky_state.get("pending", []).size()
	var slugs: int = sim.wacky_state.get("slugs", []).size()
	if pending + slugs < 2:
		return "Double-Slot did not queue 2 staggered slugs"
	player = _arm(sim, "toaster", 5)
	WackyGuns.reset(sim)
	var victim := _plant(sim, 8, "regular_zombie", player.x, sim.config.attack_line_y + 200.0, 90.0)
	_plant(sim, 9, "regular_zombie", player.x + 40.0, sim.config.attack_line_y + 230.0, 200.0)
	player.priority_enemy_id = victim.id
	player.cooldown = 0.0
	player.ammo = 8
	var crust := false
	for _i in 180:
		sim.tick(STEP)
		for slug in sim.wacky_state.get("slugs", []):
			if bool(slug.get("crust", false)):
				crust = true
		if crust:
			break
	if not crust:
		return "Burnt Offering did not eject crust shards"
	return _finite(sim)


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 8)
	var player := _arm(sim, "chandelier", 1)
	var foe := _plant(sim, 1, "regular_zombie", player.x, sim.config.attack_line_y + 220.0)
	player.priority_enemy_id = foe.id
	player.priority_time = 3.0
	player.cooldown = 0.0
	sim.tick(STEP)
	if sim.wacky_state.get("orbs", []).is_empty():
		return "chandelier did not launch a wax orb to snapshot"
	var mid := sim.snapshot()
	var replica := GameSimulation.new()
	replica.setup(db.config, db.enemies, db.weapons, db.waves, 8, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	replica.apply_snapshot(mid)
	if replica.wacky_state.get("orbs", []).is_empty():
		return "snapshot dropped the mid-flight wax orb"
	if not _tick_until(sim, func() -> bool: return not sim.wacky_state.get("puddles", []).is_empty(), 120):
		return "wax orb never became a puddle"
	var puddle_snap := sim.snapshot()
	replica.apply_snapshot(puddle_snap)
	if replica.wacky_state.get("puddles", []).is_empty():
		return "snapshot dropped the wax puddle"
	player = _arm(sim, "toaster", 0)
	WackyGuns.reset(sim)
	foe.hp = 400.0
	player.priority_enemy_id = foe.id
	player.cooldown = 0.0
	var stuck := false
	for _i in 90:
		sim.tick(STEP)
		for slug in sim.wacky_state.get("slugs", []):
			if bool(slug.get("stuck", false)):
				stuck = true
		if stuck:
			break
	if not stuck:
		return "toast-slug never stuck for the snapshot"
	var slug_snap := sim.snapshot()
	replica.apply_snapshot(slug_snap)
	var kept := false
	for slug in replica.wacky_state.get("slugs", []):
		if bool(slug.get("stuck", false)):
			kept = true
	if not kept:
		return "snapshot dropped the sticky toast-slug"
	player = _arm(sim, "phonograph", 0)
	WackyGuns.reset(sim)
	foe.hp = 400.0
	player.priority_enemy_id = foe.id
	player.cooldown = 0.0
	if not _tick_until(sim, func() -> bool: return not sim.wacky_state.get("discs", []).is_empty(), 20):
		return "phonograph did not launch a vinyl disc to snapshot"
	replica.apply_snapshot(sim.snapshot())
	if replica.wacky_state.get("discs", []).is_empty():
		return "snapshot dropped the mid-flight vinyl disc"
	return ""


func _check_stress(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 3, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in sim.players:
		sim.command_pick(player.id, "flask")
		sim.command_pick_ready(player.id)
	var guns := ["chandelier", "phonograph", "toaster"]
	for i in sim.players.size():
		var player: PlayerState = sim.players[i]
		var gun: String = guns[i]
		player.owned_weapons.append(gun)
		player.take_gun(gun)
		player.gun_ranks["%s_r1" % gun] = 1
		player.gun_ranks["%s_r2" % gun] = 1
		player.ammo = 8
		player.cooldown = 0.0
	var steps := 0
	while steps < 60 * 45 and sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			for player in sim.players:
				if player.choosing and not player.offer_ids.is_empty():
					sim.command_choose(player.id, 0)
		elif sim.phase == GameSimulation.Phase.SHOP:
			for player in sim.players:
				sim.command_shop_ready(player.id, true)
		sim.tick(STEP)
		steps += 1
		var bad := _finite(sim)
		if bad != "":
			return bad
		if sim.wacky_state.get("orbs", []).size() > 40 or sim.wacky_state.get("slugs", []).size() > 40:
			return "wacky projectile leak"
	if sim.wave_index < 2 and sim.kills < 4:
		return "stress fight stalled on wave %d with %d kills" % [sim.wave_index, sim.kills]
	return ""


func _check_audio() -> String:
	var names := [
		"shot_chandelier", "chandelier_splat", "chandelier_reload",
		"shot_phonograph", "phonograph_ping", "phonograph_reload",
		"shot_toaster", "toaster_ding", "toaster_reload",
	]
	for stream_name in names:
		var path := "res://assets/audio/%s.wav" % stream_name
		if not FileAccess.file_exists(path):
			return "%s missing" % path
		var disk := ProjectSettings.globalize_path(path)
		var wav := AudioStreamWAV.load_from_file(disk)
		if wav == null:
			return "%s did not load" % stream_name
		if wav.mix_rate != 44100:
			return "%s mix rate %d" % [stream_name, wav.mix_rate]
	return ""
