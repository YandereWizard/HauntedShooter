extends SceneTree

## Post-run stats, persistent personal bests, and Blood Moon mutators.
##   godot --headless --path . -s res://tests/blood_moon_test.gd

const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_default_off(db)
	if message == "":
		message = _check_stats_tracking(db)
	if message == "":
		message = _check_records()
	if message == "":
		message = _check_crimson_tide(db)
	if message == "":
		message = _check_cursed_porcelain(db)
	if message == "":
		message = _check_restless_dead(db)
	if message == "":
		message = _check_endless_fog(db)
	if message == "":
		message = _check_iron_harvest(db)
	if message == "":
		message = _check_snapshot(db)
	if message == "":
		message = _check_lobby_sync(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("BLOOD MOON PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int, mutators = []) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run(mutators, "northgate")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	return sim


func _plant(sim: GameSimulation, id: int, type_id: String, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = sim.players[0].x
	foe.y = sim.config.attack_line_y
	foe.slot_x = foe.x
	foe.hp = hp
	sim.enemies.append(foe)
	return foe


func _check_default_off(db: ContentDB) -> String:
	if not BloodMoon.sanitize([]).is_empty():
		return "empty mutators should stay empty"
	if BloodMoon.coin_multiplier([]) != 1.0:
		return "default coin multiplier drifted"
	if BloodMoon.spawn_interval_scale([]) != 1.0:
		return "default spawn scale drifted"
	if BloodMoon.gate_hp_scale([]) != 1.0:
		return "default gate scale drifted"
	if BloodMoon.crit_damage_scale([]) != 1.0:
		return "default crit scale drifted"
	if BloodMoon.ability_charge_scale([]) != 1.0:
		return "default charge scale drifted"
	if BloodMoon.elite_hp_scale([]) != 1.0:
		return "default elite hp scale drifted"
	if BloodMoon.fog_on([]):
		return "fog should be off by default"
	var plain := _fresh(db, 3)
	var marked := _fresh(db, 3, [])
	if plain.mutators.size() != 0 or marked.mutators.size() != 0:
		return "setup left mutators on"
	plain.wave_index = 7
	marked.wave_index = 7
	var wave: WaveData = db.waves[7]
	var a: Array[String] = plain._build_queue(wave)
	var b: Array[String] = marked._build_queue(wave)
	if a.size() != b.size():
		return "default queue size changed"
	for i in a.size():
		if a[i] != b[i]:
			return "default queue order changed"
	var gate: DefenseData = db.defenses.get("gate")
	if gate == null:
		return "gate data missing"
	if absf(plain.defense_max("gate") - gate.max_hp) > 0.01:
		return "default gate max hp drifted"
	var rifle: WeaponData = db.weapons.get("rifle")
	var player := plain.players[0]
	if absf(Gunfire.crit_multiplier(plain, player, rifle) - Gunfire.crit_multiplier(marked, player, rifle)) > 0.001:
		return "default crit multiplier drifted"
	return ""


func _check_stats_tracking(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var player := sim.players[0]
	player.ability_id = "flask"
	player.ability_charge = 40
	player.stat_shots = 0
	player.stat_hits = 0
	player.stat_crits = 0
	var foe := _plant(sim, 11, "regular_zombie", 8.0)
	sim.hurt_enemy(foe, 20.0, player.id, Vector2(foe.x, foe.y), "starter_pistol")
	if player.stat_kills != 1:
		return "kill was not counted"
	var banshee := _plant(sim, 12, "banshee", 4.0)
	sim.hurt_enemy(banshee, 20.0, player.id, Vector2(banshee.x, banshee.y), "starter_pistol")
	var coffin := _plant(sim, 13, "coffin_bearer", 4.0)
	sim.hurt_enemy(coffin, 20.0, player.id, Vector2(coffin.x, coffin.y), "starter_pistol")
	if player.stat_kills_banshee != 1 or player.stat_kills_coffin != 1:
		return "banshee/coffin stops were not counted"
	var shot := ProjectileState.new()
	shot.owner_id = player.id
	shot.extra = {"crit": true, "headshot": true}
	sim._note_shot_hit(shot)
	if player.stat_hits != 1 or player.stat_crits != 1:
		return "headshot/crit connect was not counted"
	if not sim.command_cast(player.id):
		# Combat phase is required; fixture already set COMBAT.
		if player.stat_abilities != 1:
			return "ability cast was not counted"
	elif player.stat_abilities != 1:
		return "ability cast was not counted"
	var first := EnemyState.new()
	first.id = 21
	first.type_id = Rindwalker.ID
	first.x = 900.0
	first.y = sim.config.attack_line_y + 40.0
	first.hp = 10.0
	Rindwalker.arm(sim, first)
	first.rind_phase = Rindwalker.CRACKED
	first.lit_left = 4.0
	first.rind_hp = 0.0
	sim.enemies.append(first)
	Rindwalker.detonate(sim, first, player.id, "starter_pistol", 1)
	if player.stat_rind_chains != 1:
		return "rindwalker chain detonation was not counted"
	if player.stat_coins_earned <= 0:
		return "coins earned stayed at 0"
	var snap := sim.snapshot()
	player.stat_crits = 0
	player.stat_rind_chains = 0
	sim.apply_snapshot(snap)
	var restored := sim.players[0]
	if restored.stat_crits != 1 or restored.stat_rind_chains != 1:
		return "snapshot dropped headshot or chain stats"
	if restored.stat_kills_banshee != 1 or restored.stat_abilities != 1:
		return "snapshot dropped special stops or ability casts"
	return ""


func _check_records() -> String:
	MatchRecords.store_path = "user://records_blood_moon_test.cfg"
	MatchRecords.clear()
	var first := MatchRecords.consider_run({
		"wave": 6,
		"kills": 20,
		"crits": 4,
		"rind_chains": 1,
		"coins": 40,
		"abilities": 2,
		"score": 880,
	})
	if not bool(first["new_wave"]) or not bool(first["new_kills"]) or not bool(first["new_crits"]) or not bool(first["new_score"]):
		return "first run should earn new-best badges"
	var loaded := MatchRecords.load_best()
	if int(loaded["wave"]) != 6 or int(loaded["kills"]) != 20 or int(loaded["crits"]) != 4:
		return "personal bests did not persist"
	if int(loaded["rind_chains"]) != 1 or int(loaded["coins"]) != 40 or int(loaded["abilities"]) != 2:
		return "chain, coin, or ability bests did not persist"
	if int(loaded["score"]) != 880:
		return "best score did not persist"
	var second := MatchRecords.consider_run({
		"wave": 5,
		"kills": 25,
		"crits": 3,
		"rind_chains": 1,
		"coins": 30,
		"abilities": 1,
		"score": 640,
	})
	if bool(second["new_wave"]):
		return "a lower wave should not be a new best"
	if not bool(second["new_kills"]):
		return "a higher kill total should be a new best"
	if int(second["wave"]) != 6 or int(second["kills"]) != 25:
		return "saved bests did not keep the higher values"
	var again := MatchRecords.load_best()
	if int(again["kills"]) != 25 or int(again["crits"]) != 4:
		return "reload lost the updated kill best or the held crit best"
	if int(again["score"]) != 880:
		return "a lower score replaced the saved best"
	var scored := BloodMoon.run_score(20, 6, 4, 400.0, [])
	if scored <= 0:
		return "run score stayed at 0"
	var boosted := BloodMoon.run_score(20, 6, 4, 400.0, [BloodMoon.CRIMSON_TIDE])
	if boosted <= scored:
		return "Blood Moon score multiplier did not raise the run score"
	MatchRecords.clear()
	MatchRecords.store_path = MatchRecords.PATH
	return ""


func _check_crimson_tide(db: ContentDB) -> String:
	var plain := _fresh(db, 5)
	var tide := _fresh(db, 5, [BloodMoon.CRIMSON_TIDE])
	plain.wave_index = 2
	tide.wave_index = 2
	var wave: WaveData = db.waves[2]
	var plain_gap := plain._next_spawn_gap(wave)
	var tide_gap := tide._next_spawn_gap(wave)
	if tide_gap >= plain_gap:
		return "crimson tide did not speed the wave (%.3f vs %.3f)" % [tide_gap, plain_gap]
	var foe_a := _plant(plain, 31, "regular_zombie", 4.0)
	var foe_b := _plant(tide, 32, "regular_zombie", 4.0)
	plain.hurt_enemy(foe_a, 20.0, 1, Vector2(foe_a.x, foe_a.y), "starter_pistol")
	tide.hurt_enemy(foe_b, 20.0, 1, Vector2(foe_b.x, foe_b.y), "starter_pistol")
	if tide.players[0].coin_cents <= plain.players[0].coin_cents:
		return "crimson tide did not raise coins (%d vs %d cents)" % [tide.players[0].coin_cents, plain.players[0].coin_cents]
	return ""


func _check_cursed_porcelain(db: ContentDB) -> String:
	var plain := _fresh(db, 6)
	var cursed := _fresh(db, 6, [BloodMoon.CURSED_PORCELAIN])
	if cursed.defense_max("gate") >= plain.defense_max("gate"):
		return "cursed porcelain did not lower gate hp"
	var rifle: WeaponData = db.weapons.get("rifle")
	var before := Gunfire.crit_multiplier(plain, plain.players[0], rifle)
	var after := Gunfire.crit_multiplier(cursed, cursed.players[0], rifle)
	if after <= before:
		return "cursed porcelain did not raise crit damage"
	if absf(after / before - 1.25) > 0.02:
		return "cursed porcelain crit bonus was %.3f, expected 1.25" % (after / before)
	return ""


func _check_restless_dead(db: ContentDB) -> String:
	var plain := _fresh(db, 8)
	var restless := _fresh(db, 8, [BloodMoon.RESTLESS_DEAD])
	plain.wave_index = 11
	restless.wave_index = 11
	var wave: WaveData = db.waves[11]
	var base: Array[String] = plain._build_queue(wave)
	var mixed: Array[String] = restless._build_queue(wave)
	if mixed.size() < base.size():
		return "restless dead shrank the wave"
	var specials_base := 0
	var specials_mixed := 0
	for type_id in base:
		if BloodMoon.SPECIALS.has(type_id):
			specials_base += 1
	for type_id in mixed:
		if BloodMoon.SPECIALS.has(type_id):
			specials_mixed += 1
	if specials_mixed <= specials_base:
		return "restless dead did not add specials (%d vs %d)" % [specials_mixed, specials_base]
	var orchard := GameSimulation.new()
	var orchard_stage := StageCatalog.by_id("orchard")
	orchard.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(orchard_stage), 8, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	orchard.configure_run([BloodMoon.RESTLESS_DEAD], "orchard")
	orchard.phase = GameSimulation.Phase.COMBAT
	orchard.wave_index = 5
	var orchard_wave: WaveData = orchard.waves[5]
	var orchard_mixed: Array[String] = orchard._build_queue(orchard_wave)
	var saw_ghoul := false
	for type_id in orchard_mixed:
		if type_id == "ghoul":
			saw_ghoul = true
	if not saw_ghoul:
		return "orchard restless dead hid the wave-6 Ghoul debut"
	if BloodMoon.debut_wave(orchard.waves, "ghoul") != 6:
		return "orchard ghoul debut was not read from the stage wave table"
	if BloodMoon.debut_wave(db.waves, "ghoul") != 10:
		return "northgate ghoul debut drifted"
	plain.players[0].ability_id = "flask"
	restless.players[0].ability_id = "flask"
	AbilityRules.add_charge(plain, plain.players[0], 2)
	AbilityRules.add_charge(restless, restless.players[0], 2)
	if restless.players[0].ability_charge <= plain.players[0].ability_charge:
		return "restless dead did not speed ability charge"
	return ""


func _check_endless_fog(db: ContentDB) -> String:
	var plain := _fresh(db, 9)
	var fog := _fresh(db, 9, [BloodMoon.ENDLESS_FOG])
	if not BloodMoon.fog_on(fog.mutators):
		return "endless fog flag stayed off"
	if BloodMoon.fog_on(plain.mutators):
		return "default run turned fog on"
	var foe_a := _plant(plain, 41, "regular_zombie", 4.0)
	var foe_b := _plant(fog, 42, "regular_zombie", 4.0)
	plain.hurt_enemy(foe_a, 20.0, 1, Vector2(foe_a.x, foe_a.y), "starter_pistol")
	fog.hurt_enemy(foe_b, 20.0, 1, Vector2(foe_b.x, foe_b.y), "starter_pistol")
	if fog.players[0].coin_cents <= plain.players[0].coin_cents:
		return "endless fog did not raise the bounty"
	if BloodMoon.range_scale(fog.mutators) >= 0.999:
		return "endless fog did not shorten gun range"
	if absf(fog.shot_range(1000.0) - 880.0) > 0.1:
		return "endless fog range scale was %.1f, wanted 880" % fog.shot_range(1000.0)
	return ""


func _check_iron_harvest(db: ContentDB) -> String:
	var plain := _fresh(db, 10)
	var iron := _fresh(db, 10, [BloodMoon.IRON_HARVEST])
	var heavy: EnemyData = db.enemies["heavy_zombie"]
	var plain_hp := plain._spawn_hp(heavy, "heavy_zombie")
	var iron_hp := iron._spawn_hp(heavy, "heavy_zombie")
	if iron_hp <= plain_hp:
		return "iron harvest did not toughen elites"
	var regular: EnemyData = db.enemies["regular_zombie"]
	if absf(plain._spawn_hp(regular, "regular_zombie") - iron._spawn_hp(regular, "regular_zombie")) > 0.01:
		return "iron harvest changed regular health"
	var foe_a := _plant(plain, 51, "heavy_zombie", 4.0)
	var foe_b := _plant(iron, 52, "heavy_zombie", 4.0)
	plain.hurt_enemy(foe_a, 20.0, 1, Vector2(foe_a.x, foe_a.y), "starter_pistol")
	iron.hurt_enemy(foe_b, 20.0, 1, Vector2(foe_b.x, foe_b.y), "starter_pistol")
	if iron.players[0].coin_cents <= plain.players[0].coin_cents:
		return "iron harvest did not add the extra elite reward"
	var harvest := BloodMoon.entry(BloodMoon.IRON_HARVEST)
	if str(harvest.get("reward", "")).find("+30% elite coins") < 0:
		return "iron harvest reward copy did not name the elite coin payout"
	return ""


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 12, [BloodMoon.CRIMSON_TIDE, BloodMoon.ENDLESS_FOG])
	sim.configure_run([BloodMoon.CRIMSON_TIDE, BloodMoon.ENDLESS_FOG], "cemetery")
	var snap := sim.snapshot()
	sim.mutators = []
	sim.stage_id = "northgate"
	sim.apply_snapshot(snap)
	if not BloodMoon.has(sim.mutators, BloodMoon.CRIMSON_TIDE) or not BloodMoon.has(sim.mutators, BloodMoon.ENDLESS_FOG):
		return "snapshot dropped mutators"
	if sim.stage_id != "cemetery":
		return "snapshot dropped the stage"
	sim.configure_run([BloodMoon.IRON_HARVEST], "orchard")
	if sim.stage_id != "orchard" or not BloodMoon.has(sim.mutators, BloodMoon.IRON_HARVEST):
		return "orchard run dropped the stage or mutators"
	sim.configure_run([], "orchard")
	if sim.stage_id != "orchard" or not sim.mutators.is_empty():
		return "orchard default-off left mutators on"
	return ""


func _check_lobby_sync(db: ContentDB) -> String:
	var host := CoopSession.new()
	var opened := host.host_lobby(27991, "Host", db)
	if opened != "":
		opened = host.host_lobby(27992, "Host", db)
	if opened != "":
		return opened
	host.set_mutators([BloodMoon.IRON_HARVEST, "not_a_mutator"])
	if host.mutators.size() != 1 or host.mutators[0] != BloodMoon.IRON_HARVEST:
		host.leave()
		return "host lobby kept an unknown mutator or dropped iron harvest"
	host.set_mutators([])
	if not host.mutators.is_empty():
		host.leave()
		return "host lobby could not turn mutators back off"
	host.leave()
	return ""
