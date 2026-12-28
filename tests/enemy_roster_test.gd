extends SceneTree

## New roster: troll, crawler, ghoul, grave brute, and the grave colossus.
##   godot --headless --path . -s res://tests/enemy_roster_test.gd

const STEP := 1.0 / 60.0
const ArtBankScript := preload("res://scripts/view/art_bank.gd")

func _init() -> void:
	call_deferred("_start")

func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_stats(db)
	if message == "":
		message = _check_art()
	if message == "":
		message = _check_troll_regen(db)
	if message == "":
		message = _check_crawler_lunge(db)
	if message == "":
		message = _check_ghoul_frenzy(db)
	if message == "":
		message = _check_brute_shovel(db)
	if message == "":
		message = _check_rewards_and_snapshot(db)
	if message == "":
		message = _check_midgame_roles(db)
	if message == "":
		message = _check_juice(db)
	if message == "":
		message = _check_boss_wave(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("ENEMY ROSTER PASS")
	quit(0)

func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 19
	if sim.players.size() > 0:
		sim.players[0].weapon_id = ""
		sim.players[0].cooldown = 100.0
	return sim

func _plant(type_id: String, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	return foe

func _check_stats(db: ContentDB) -> String:
	var troll: EnemyData = db.enemies["troll"]
	var crawler: EnemyData = db.enemies["crawler"]
	var ghoul: EnemyData = db.enemies["ghoul"]
	var brute: EnemyData = db.enemies["grave_brute"]
	var boss: EnemyData = db.enemies["grave_colossus"]
	var heavy: EnemyData = db.enemies["heavy_zombie"]
	var coffin: EnemyData = db.enemies["coffin_bearer"]
	var regular: EnemyData = db.enemies["regular_zombie"]
	if troll.move_speed >= coffin.move_speed or troll.move_speed >= heavy.move_speed:
		return "troll speed %.0f is not slower than the existing slow enemies" % troll.move_speed
	if troll.body_height <= heavy.body_height or boss.body_height <= heavy.body_height:
		return "troll or colossus is not taller than the heavy zombie"
	if boss.body_height <= troll.body_height:
		return "the colossus should stand taller than the troll"
	if troll.max_health <= heavy.max_health or boss.max_health <= troll.max_health * 1.4:
		return "troll or colossus health is too low"
	if crawler.body_height >= regular.body_height * 0.7:
		return "crawler height %.0f is not low to the ground" % crawler.body_height
	if ghoul.attack_damage <= regular.attack_damage or ghoul.move_speed <= regular.move_speed:
		return "ghoul should hit harder and move faster than a regular zombie"
	if brute.armor < heavy.armor or brute.coin_reward < 4:
		return "grave brute should be armored and pay like a heavy kill"
	if boss.xp_reward <= troll.xp_reward or boss.coin_reward <= brute.coin_reward:
		return "the boss should pay more XP and coins than the other new enemies"
	var wisp: EnemyData = db.enemies.get("lantern_wisp")
	var gargoyle: EnemyData = db.enemies.get("gargoyle_brute")
	if wisp == null or gargoyle == null:
		return "mid-game lantern wisp or gargoyle brute data is missing"
	if not wisp.floats or not wisp.is_spirit:
		return "lantern wisp should float as a spirit"
	if wisp.max_health >= regular.max_health:
		return "lantern wisp should be frailer than a regular zombie"
	if gargoyle.front_armor < 0.30 or gargoyle.max_health <= heavy.max_health:
		return "gargoyle brute should carry a frontal plate and heavy health"
	return ""

func _check_art() -> String:
	var art = ArtBankScript.new()
	art.load_all()
	for id in ["troll", "crawler", "ghoul", "grave_brute", "grave_colossus", "rindwalker", "lantern_wisp", "gargoyle_brute"]:
		var frames: Dictionary = art.get_frames(id)
		if (frames.get("walk", []) as Array).size() < 2:
			return "%s is missing walk frames" % id
		if (frames.get("attack", []) as Array).is_empty():
			return "%s is missing an attack frame" % id
	var boss: Dictionary = art.get_frames("grave_colossus")
	if (boss.get("death", []) as Array).is_empty():
		return "grave colossus is missing its death frame"
	return ""

func _check_troll_regen(db: ContentDB) -> String:
	var sim := _fresh(db, 3)
	var troll := _plant("troll", 980.0, db.config.attack_line_y + 240.0, 80.0)
	sim.enemies = [troll]
	sim.hurt_enemy(troll, 10.0, 1, Vector2(troll.x, troll.y))
	var wounded := troll.hp
	for _i in 90:
		sim.tick(STEP)
	if troll.hp > wounded + 0.05:
		return "troll regenerated before the quiet delay (%.1f -> %.1f)" % [wounded, troll.hp]
	for _i in 180:
		sim.tick(STEP)
	if troll.hp < wounded + 2.0:
		return "troll did not regenerate after the quiet delay (%.1f -> %.1f)" % [wounded, troll.hp]
	var cap: float = sim._enemy_health_cap(troll)
	if troll.hp > cap + 0.05:
		return "troll regenerated past its health cap"
	return ""

func _check_crawler_lunge(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var far := _plant("crawler", 980.0, db.config.attack_line_y + 320.0, 28.0)
	sim.enemies = [far]
	var far_y := far.y
	for _i in 30:
		sim.tick(STEP)
	var far_step := far_y - far.y
	var near := _plant("crawler", 980.0, db.config.house_contact_y(980.0) + 120.0, 28.0)
	near.id = 2
	sim.enemies = [near]
	var near_y := near.y
	for _i in 30:
		sim.tick(STEP)
	var near_step := near_y - near.y
	if near_step < far_step * 1.35:
		return "crawler lunge covered %.1f, far crawl covered %.1f" % [near_step, far_step]
	if db.enemies["crawler"].body_height >= 80.0:
		return "crawler is not low enough to read as a ground crawler"
	return ""

func _check_ghoul_frenzy(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	var calm := _plant("ghoul", 900.0, db.config.attack_line_y + 280.0, 34.0)
	sim.enemies = [calm]
	var calm_y := calm.y
	for _i in 30:
		sim.tick(STEP)
	var calm_step := calm_y - calm.y
	var hurt := _plant("ghoul", 1060.0, db.config.attack_line_y + 280.0, 34.0)
	hurt.id = 2
	sim.enemies = [hurt]
	sim.hurt_enemy(hurt, 4.0, 1, Vector2(hurt.x, hurt.y))
	if hurt.frenzy_left < 1.0:
		return "a hit ghoul did not frenzy"
	var hurt_y := hurt.y
	for _i in 30:
		sim.tick(STEP)
	var frenzy_step := hurt_y - hurt.y
	if frenzy_step < calm_step * 1.15:
		return "frenzied ghoul covered %.1f, calm ghoul covered %.1f" % [frenzy_step, calm_step]
	return ""

func _check_brute_shovel(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	sim.defense_state["gate"] = {"owned": true, "hp": 160.0}
	var brute := _plant("grave_brute", 980.0, db.config.attack_line_y, 132.0)
	brute.attacking = true
	brute.attack_timer = STEP * 0.5
	sim.enemies = [brute]
	var before := sim.defense_hp("gate")
	sim.tick(STEP)
	var dealt := before - sim.defense_hp("gate")
	var bite: float = db.enemies["grave_brute"].attack_damage
	if dealt < bite * 1.4:
		return "grave brute shovel dealt %.1f to the gate, bite is %.1f" % [dealt, bite]
	var house_before := sim.house_hp
	sim.defense_state["gate"] = {"owned": false, "hp": 0.0}
	brute.attack_timer = STEP * 0.5
	sim.house_hp = sim.house_max()
	house_before = sim.house_hp
	sim.tick(STEP)
	var house_dealt := house_before - sim.house_hp
	if absf(house_dealt - bite) > 0.05:
		return "grave brute house bite was %.1f, wanted %.1f" % [house_dealt, bite]
	return ""

func _check_rewards_and_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	var player := sim.players[0]
	player.ability_id = "flask"
	var boss := _plant("grave_colossus", 980.0, db.config.attack_line_y + 180.0, 20.0)
	sim.enemies = [boss]
	var xp_before := sim.xp
	var coins_before := player.coins
	sim.hurt_enemy(boss, 40.0, player.id, Vector2(boss.x, boss.y))
	var gained := sim.xp - xp_before
	var want_xp: float = db.enemies["grave_colossus"].xp_reward * db.waves[19].xp_mult
	if absf(gained - want_xp) > 0.05:
		return "colossus kill granted %.1f XP" % gained
	if player.coins <= coins_before:
		return "colossus kill paid no coins"
	if player.stat_kills_colossus != 1 or player.stat_kills != 1:
		return "colossus kill was not counted"
	var died := false
	for event in sim.events:
		if str(event.get("kind", "")) == "died" and str(event.get("type_id", "")) == "grave_colossus":
			died = true
			if float(event.get("xp", 0.0)) <= 0.0:
				return "colossus death event carried no XP"
	if not died:
		return "colossus death event was missing"
	var troll := _plant("troll", 900.0, db.config.attack_line_y + 200.0, 100.0)
	troll.quiet_time = 1.25
	var ghoul := _plant("ghoul", 1040.0, db.config.attack_line_y + 200.0, 30.0)
	ghoul.id = 2
	ghoul.frenzy_left = 0.8
	sim.enemies = [troll, ghoul]
	var snap := sim.snapshot()
	var restored := GameSimulation.new()
	restored.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	restored.apply_snapshot(snap)
	if restored.enemies.size() != 2:
		return "snapshot lost a new enemy"
	var back_troll: EnemyState = restored.enemies[0]
	var back_ghoul: EnemyState = restored.enemies[1]
	if absf(back_troll.quiet_time - 1.25) > 0.001:
		return "snapshot dropped troll quiet time"
	if absf(back_ghoul.frenzy_left - 0.8) > 0.001:
		return "snapshot dropped ghoul frenzy"
	return ""

func _check_midgame_roles(db: ContentDB) -> String:
	var wave11: WaveData = db.waves[10]
	var wave13: WaveData = db.waves[12]
	if not wave11.enemy_ids.has("lantern_wisp") or wave11.lead_with != "lantern_wisp":
		return "wave 11 should lead with the lantern wisp"
	if wave11.enemy_ids.has("gargoyle_brute"):
		return "gargoyle brute showed up before wave 13"
	if not wave13.enemy_ids.has("gargoyle_brute") or wave13.lead_with != "gargoyle_brute":
		return "wave 13 should lead with the gargoyle brute"
	var sim := _fresh(db, 8)
	var wisp := _plant("lantern_wisp", 980.0, db.config.attack_line_y + 260.0, 40.0)
	LanternWisp.arm(wisp)
	wisp.wisp_gap = 0.0
	var buddy := _plant("regular_zombie", 1000.0, db.config.attack_line_y + 270.0, 54.0)
	buddy.id = 2
	sim.enemies = [wisp, buddy]
	sim.tick(STEP)
	if wisp.wisp_windup <= 0.0:
		return "lantern wisp did not telegraph its buff"
	for _i in 50:
		sim.tick(STEP)
	if buddy.haste_left <= 0.0:
		return "lantern wisp buff missed a nearby zombie"
	var start_x := wisp.x
	var before := start_x
	for _i in 20:
		sim.tick(STEP)
	if absf(wisp.x - before) < 0.4:
		return "lantern wisp did not dart laterally"
	var plated := _plant("gargoyle_brute", 980.0, db.config.attack_line_y + 220.0, 148.0)
	plated.id = 3
	sim.enemies = [plated]
	var hp := plated.hp
	sim.hurt_enemy(plated, 24.0, 1, Vector2(plated.x, plated.y - 20.0), "starter_pistol", "", false)
	var pistol_taken := hp - plated.hp
	plated.hp = hp
	sim.hurt_enemy(plated, 24.0, 1, Vector2(plated.x, plated.y - 20.0), "starter_pistol", "", true)
	var crit_taken := hp - plated.hp
	if crit_taken < pistol_taken * 1.25:
		return "gargoyle frontal plate ignored a crit (%.1f vs %.1f)" % [crit_taken, pistol_taken]
	plated.hp = hp
	sim.hurt_enemy(plated, 24.0, 1, Vector2(plated.x, plated.y - 20.0), "rifle", "", false)
	var rifle_taken := hp - plated.hp
	if rifle_taken < pistol_taken * 1.20:
		return "gargoyle frontal plate ignored a heavy gun (%.1f vs %.1f)" % [rifle_taken, pistol_taken]
	return ""


func _check_juice(db: ContentDB) -> String:
	var sim := _fresh(db, 9)
	var foe := _plant("regular_zombie", 980.0, db.config.attack_line_y + 240.0, 54.0)
	sim.enemies = [foe]
	var y_before := foe.y
	sim.hurt_enemy(foe, 24.0, 1, Vector2(foe.x, foe.y - 40.0), "starter_pistol", "", false)
	if foe.knock_y <= 1.0:
		return "a pistol hit did not apply knockback"
	sim.tick(STEP)
	if foe.y <= y_before:
		return "knockback did not shove the zombie down the hill"
	var heavy := _plant("heavy_zombie", 900.0, db.config.attack_line_y + 240.0, 105.0)
	heavy.id = 2
	sim.enemies = [foe, heavy]
	sim.hurt_enemy(heavy, 24.0, 1, Vector2(heavy.x, heavy.y - 40.0), "starter_pistol", "", false)
	if heavy.knock_y >= foe.knock_y:
		return "a heavy zombie was knocked as far as a regular"
	var snap := sim.snapshot()
	var restored := GameSimulation.new()
	restored.setup(db.config, db.enemies, db.weapons, db.waves, 9, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	restored.apply_snapshot(snap)
	if restored.enemies.is_empty() or absf(restored.enemies[0].knock_y - foe.knock_y) > 0.05:
		return "snapshot dropped knockback"
	return ""


func _check_boss_wave(db: ContentDB) -> String:
	var wave20: WaveData = db.waves[19]
	var wave30: WaveData = db.waves[29]
	if wave20.lead_with != "grave_colossus":
		return "wave 20 should lead with the grave colossus"
	if wave30.lead_with != "grave_colossus":
		return "wave 30 should lead with the grave colossus"
	var early: WaveData = db.waves[4]
	for id in early.enemy_ids:
		if str(id) in ["troll", "crawler", "ghoul", "grave_brute", "grave_colossus", "lantern_wisp", "gargoyle_brute"]:
			return "a new enemy showed up in wave 5"
	return ""
