extends SceneTree

## Choirless Bishop spawn, phases, aura, notes, counterplay, loot, and snapshots.
##   godot --headless --path . -s res://tests/choirless_bishop_test.gd

const STEP := 1.0 / 60.0
const ArtBankScript := preload("res://scripts/view/art_bank.gd")
const SfxScript := preload("res://scripts/view/sfx_player.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_data(db)
	if message == "":
		message = _check_art()
	if message == "":
		message = _check_chapel_waves(db)
	if message == "":
		message = _check_spawn_and_aura(db)
	if message == "":
		message = _check_barrage_and_notes(db)
	if message == "":
		message = _check_summon(db)
	if message == "":
		message = _check_phase_two(db)
	if message == "":
		message = _check_belfry(db)
	if message == "":
		message = _check_flask(db)
	if message == "":
		message = _check_briar_and_spectral(db)
	if message == "":
		message = _check_loot(db)
	if message == "":
		message = _check_snapshot(db)
	if message == "":
		message = _check_audio()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("CHOIRLESS BISHOP PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int, stage_id: String = "cemetery") -> GameSimulation:
	var sim := GameSimulation.new()
	var stage := StageCatalog.by_id(stage_id)
	sim.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(stage), seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], stage_id)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 19
	for player in sim.players:
		player.weapon_id = ""
		player.cooldown = 100.0
		player.ability_id = "flask"
	return sim


func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	var data: EnemyData = sim.enemy_defs.get(type_id)
	foe.hp = sim._spawn_hp(data, type_id) if data != null else 40.0
	if type_id == Rindwalker.ID:
		Rindwalker.arm(sim, foe)
	if type_id == ChoirlessBishop.ID:
		ChoirlessBishop.arm(sim, foe)
	sim.enemies.append(foe)
	sim.next_enemy_id = maxi(sim.next_enemy_id, id + 1)
	return foe


func _check_data(db: ContentDB) -> String:
	var bishop: EnemyData = db.enemies.get("choirless_bishop")
	var colossus: EnemyData = db.enemies.get("grave_colossus")
	if bishop == null:
		return "choirless_bishop data is missing"
	if not bishop.is_boss or not bishop.floats:
		return "the bishop should be a floating boss"
	if bishop.body_height < colossus.body_height * 1.20:
		return "bishop height %.0f is not about 1.25x the colossus" % bishop.body_height
	if bishop.body_radius < colossus.body_radius * 1.40:
		return "bishop width %.0f is not about 1.5x the colossus" % bishop.body_radius
	if bishop.coin_reward < 85:
		return "bishop coin reward is %d" % bishop.coin_reward
	return ""


func _check_art() -> String:
	var art = ArtBankScript.new()
	art.load_all()
	var frames: Dictionary = art.get_frames("choirless_bishop")
	if (frames.get("walk", []) as Array).size() < 2:
		return "bishop is missing hover frames"
	if (frames.get("telegraph", []) as Array).size() < 2:
		return "bishop is missing telegraph frames"
	if (frames.get("attack", []) as Array).size() < 2:
		return "bishop is missing attack frames"
	if (frames.get("hurt", []) as Array).is_empty():
		return "bishop is missing a hurt frame"
	if (frames.get("death", []) as Array).size() < 3:
		return "bishop is missing death frames"
	if (frames.get("p2_walk", []) as Array).is_empty():
		return "bishop is missing phase 2 frames"
	return ""


func _check_chapel_waves(db: ContentDB) -> String:
	var north: WaveData = db.waves[19]
	var orchard: WaveData = db.waves_for_stage(StageCatalog.by_id("orchard"))[19]
	var chapel: WaveData = db.waves_for_stage(StageCatalog.by_id("cemetery"))[19]
	if str(north.lead_with) != "grave_colossus":
		return "northgate wave 20 lost the Grave Colossus"
	if str(orchard.lead_with) != "grave_colossus":
		return "orchard wave 20 lost the Grave Colossus"
	if str(chapel.lead_with) != "choirless_bishop":
		return "chapel wave 20 did not lead with the bishop"
	var chapel30: WaveData = db.waves_for_stage(StageCatalog.by_id("cemetery"))[29]
	if str(chapel30.lead_with) != "choirless_bishop":
		return "chapel wave 30 did not lead with the bishop"
	return ""


func _check_spawn_and_aura(db: ContentDB) -> String:
	var sim := _fresh(db, 3)
	var y := db.config.attack_line_y + 340.0
	var bishop := _plant(sim, 1, "choirless_bishop", 980.0, y)
	var escort := _plant(sim, 2, "fast_skeleton", 1040.0, y + 10.0)
	var far := _plant(sim, 3, "regular_zombie", 980.0, y + 260.0)
	sim.tick(STEP)
	if bishop.bishop_phase != 1:
		return "bishop did not start in phase 1"
	if escort.choir_aura_left <= 0.0:
		return "choir aura missed a nearby skeleton"
	if far.choir_aura_left > 0.0:
		return "choir aura reached a body outside 180px"
	var boosted := ChoirlessBishop.speed_scale(escort)
	if boosted < 1.19:
		return "choir aura speed scale was %.2f" % boosted
	if sim.float_lift_of(bishop) < 8.0:
		return "bishop hover lift was %.1f" % sim.float_lift_of(bishop)
	return ""


func _check_barrage_and_notes(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var bishop := _plant(sim, 1, "choirless_bishop", 980.0, db.config.attack_line_y + 340.0)
	bishop.bishop_barrage = 0.0
	bishop.bishop_summon = 99.0
	sim.tick(STEP)
	if bishop.bishop_windup < 1.2:
		return "organ chord telegraph did not start (%.2f)" % bishop.bishop_windup
	for _i in 90:
		sim.tick(STEP)
	if sim.bishop_notes.size() != 3:
		return "phase 1 barrage fired %d notes" % sim.bishop_notes.size()
	var note: Dictionary = sim.bishop_notes[0]
	var shot := ProjectileState.new()
	shot.id = 50
	shot.owner_id = 1
	shot.x = float(note["x"])
	shot.y = float(note["y"])
	shot.vx = 0.0
	shot.vy = -400.0
	shot.damage = 24.0
	shot.origin_x = shot.x
	shot.origin_y = shot.y + 20.0
	sim.projectiles.append(shot)
	sim.tick(STEP)
	if sim.bishop_notes.size() >= 3:
		return "a defender shot did not break a brass-note orb"
	return ""


func _check_summon(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	var bishop := _plant(sim, 1, "choirless_bishop", 980.0, db.config.attack_line_y + 340.0)
	bishop.bishop_summon = 0.0
	bishop.bishop_barrage = 99.0
	var before := sim.enemies.size()
	sim.tick(STEP)
	if sim.enemies.size() <= before:
		return "choir summon spawned nobody"
	var escorts := 0
	for enemy in sim.enemies:
		if enemy.type_id == "fast_skeleton" or enemy.type_id == "rindwalker":
			escorts += 1
	if escorts < 1:
		return "choir summon did not add skeletons or a rindwalker"
	return ""


func _check_phase_two(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	var bishop := _plant(sim, 1, "choirless_bishop", 980.0, db.config.attack_line_y + 340.0)
	var cap := sim._enemy_health_cap(bishop)
	sim.hurt_enemy(bishop, cap * 0.62, 1, Vector2(bishop.x, bishop.y), "starter_pistol", "", true)
	if bishop.bishop_phase != 2:
		return "bishop stayed in phase 1 at %.0f / %.0f" % [bishop.hp, cap]
	var plain := bishop.hp
	sim.hurt_enemy(bishop, 20.0, 1, Vector2(bishop.x, bishop.y), "starter_pistol", "", false)
	var plain_taken := plain - bishop.hp
	var crit_before := bishop.hp
	sim.hurt_enemy(bishop, 20.0, 1, Vector2(bishop.x, bishop.y), "starter_pistol", "", true)
	var crit_taken := crit_before - bishop.hp
	if crit_taken < plain_taken * 1.20:
		return "phase 2 core crit was %.1f vs plain %.1f" % [crit_taken, plain_taken]
	bishop.bishop_barrage = 0.0
	bishop.bishop_windup = 0.0
	bishop.bishop_summon = 99.0
	sim.bishop_notes.clear()
	sim.tick(STEP)
	for _i in 90:
		sim.tick(STEP)
	if sim.bishop_notes.size() != 5:
		return "crescendo volley fired %d notes" % sim.bishop_notes.size()
	var escort := _plant(sim, 8, "regular_zombie", 900.0, bishop.y - 20.0)
	var before_y := escort.y
	var hp_before := bishop.hp
	sim.hurt_enemy(bishop, cap * 0.20, 1, Vector2(bishop.x, bishop.y), "starter_pistol")
	if escort.y >= before_y - 10.0:
		return "shattered toll did not push the front line (%.1f -> %.1f, hp %.1f -> %.1f)" % [before_y, escort.y, hp_before, bishop.hp]
	for _j in 240:
		sim.tick(STEP)
	if bishop.y > db.config.attack_line_y + 280.0:
		return "phase 2 bishop did not drift closer (y=%.1f)" % bishop.y
	return ""


func _check_belfry(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	sim.players[0].ability_id = "belfry_toll"
	sim.players[0].ability_charge = 40
	var bishop := _plant(sim, 1, "choirless_bishop", sim.players[0].x, db.config.attack_line_y + 220.0)
	bishop.bishop_barrage = 0.0
	bishop.bishop_summon = 99.0
	sim.tick(STEP)
	if bishop.bishop_windup <= 0.0:
		return "belfry test never entered the telegraph"
	sim.command_priority(sim.players[0].id, bishop.id)
	if not sim.command_cast(sim.players[0].id):
		return "belfry toll did not cast"
	for _i in 30:
		sim.tick(STEP)
	if bishop.bishop_windup > 0.0:
		return "belfry toll did not cancel the organ telegraph"
	if bishop.stun_left < 1.6:
		return "belfry toll stun was %.2f, wanted 2.0s" % bishop.stun_left
	return ""


func _check_flask(db: ContentDB) -> String:
	var sim := _fresh(db, 8)
	sim.players[0].ability_id = "flask"
	sim.players[0].ability_charge = 40
	var bishop := _plant(sim, 1, "choirless_bishop", sim.players[0].x, db.config.attack_line_y + 240.0)
	var escort := _plant(sim, 2, "fast_skeleton", bishop.x + 40.0, bishop.y + 8.0)
	sim.tick(STEP)
	if escort.choir_aura_left <= 0.0:
		return "flask test started without a choir aura"
	sim.command_priority(sim.players[0].id, bishop.id)
	if not sim.command_cast(sim.players[0].id):
		return "holy water flask did not cast"
	for _i in 50:
		sim.tick(STEP)
	if bishop.brittle_left <= 0.0:
		return "holy water did not apply brittle"
	if bishop.choir_strip_left <= 0.0:
		return "holy water did not strip the choir aura"
	sim.tick(STEP)
	if escort.choir_aura_left > 0.0:
		return "choir aura stayed up after the flask strip"
	return ""


func _check_briar_and_spectral(db: ContentDB) -> String:
	var sim := _fresh(db, 9)
	sim.players[0].ability_id = "grave_briar"
	sim.players[0].ability_charge = 40
	var bishop := _plant(sim, 1, "choirless_bishop", sim.players[0].x, db.config.attack_line_y + 250.0)
	var escort := _plant(sim, 2, "fast_skeleton", bishop.x + 36.0, bishop.y + 6.0)
	sim.command_priority(sim.players[0].id, escort.id)
	if not sim.command_cast(sim.players[0].id):
		return "grave briar did not cast"
	for _i in 50:
		sim.tick(STEP)
	if escort.stun_left <= 0.0:
		return "grave briar did not pin the escort beside the bishop"
	var cap := sim._enemy_health_cap(bishop)
	sim.hurt_enemy(bishop, cap * 0.62, 1, Vector2(bishop.x, bishop.y), "starter_pistol")
	sim.players[0].ability_id = "spectral"
	sim.players[0].ability_left = 4.0
	var before := bishop.hp
	var scale := ChoirlessBishop.spectral_scale(sim, bishop, sim.players[0].id)
	if scale < 1.2:
		return "spectral rounds did not bonus the exposed core (%.2f)" % scale
	sim.hurt_enemy(bishop, 20.0 * scale, sim.players[0].id, Vector2(bishop.x, bishop.y), "starter_pistol", "", true)
	if bishop.hp >= before:
		return "spectral core hit dealt no damage"
	return ""


func _check_loot(db: ContentDB) -> String:
	var orbs: Array = XpOrbs.drops("choirless_bishop", 96.0)
	var large := 0
	var medium := 0
	var small := 0
	for orb in orbs:
		match str(orb.get("tier", "")):
			"large":
				large += 1
			"medium":
				medium += 1
			_:
				small += 1
	if large != 2 or medium != 4 or small != 8:
		return "bishop fountain was %d/%d/%d, wanted 2/4/8" % [large, medium, small]
	if absf(XpOrbs.total(orbs) - 96.0) > 0.001:
		return "bishop fountain lost XP"
	var sim := _fresh(db, 10)
	var bishop := _plant(sim, 1, "choirless_bishop", 980.0, db.config.attack_line_y + 300.0)
	sim.hurt_enemy(bishop, 9999.0, 1, Vector2(bishop.x, bishop.y), "starter_pistol")
	var died := {}
	for event in sim.events:
		if str(event.get("kind", "")) == "died" and str(event.get("type_id", "")) == "choirless_bishop":
			died = event
	if died.is_empty():
		return "bishop death event missing"
	var drop: Array = died.get("orbs", [])
	if drop.size() != 14:
		return "bishop death spawned %d orbs" % drop.size()
	var coins := int(died.get("coins", 0))
	if coins < 85 or coins > 110:
		return "bishop coins were %d, wanted 85-110" % coins
	return ""


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 11)
	var bishop := _plant(sim, 1, "choirless_bishop", 980.0, db.config.attack_line_y + 340.0)
	bishop.bishop_barrage = 0.0
	bishop.bishop_summon = 99.0
	sim.tick(STEP)
	for _i in 90:
		sim.tick(STEP)
	var escort := _plant(sim, 4, "fast_skeleton", 1020.0, bishop.y)
	sim.tick(STEP)
	var snap := sim.snapshot()
	var restored := GameSimulation.new()
	var stage := StageCatalog.by_id("cemetery")
	restored.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(stage), 11, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	restored.apply_snapshot(snap)
	var back := ChoirlessBishop.living(restored)
	if back == null:
		return "snapshot lost the bishop"
	if back.bishop_phase != bishop.bishop_phase:
		return "snapshot dropped bishop phase"
	if restored.bishop_notes.size() != sim.bishop_notes.size():
		return "snapshot dropped brass-note orbs"
	var aura := false
	for enemy in restored.enemies:
		if enemy.choir_aura_left > 0.0:
			aura = true
	if not aura:
		return "snapshot dropped the choir aura"
	if escort.choir_aura_left <= 0.0:
		return "source sim lost the escort aura before snapshot"
	return ""


func _check_audio() -> String:
	var sfx = SfxScript.new()
	sfx.setup()
	if not sfx.has_stream("bishop_spawn") or not sfx.has_stream("bishop_blast") or not sfx.has_stream("bishop_shatter"):
		sfx.free()
		return "bishop SFX cues did not load"
	sfx.free()
	return ""
