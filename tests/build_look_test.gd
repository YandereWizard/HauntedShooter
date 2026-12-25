extends SceneTree

## Keystone / Masterwork visual profiles and pre-wave special badges.
##   godot --headless --path . -s res://tests/build_look_test.gd



func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["plain gun", _check_plain(db)],
		["keystone look", _check_keystone(db)],
		["masterwork look", _check_masterwork(db)],
		["path colors", _check_paths(db)],
		["wave badges", _check_badges(db)],
		["future roster", _check_future(db)],
		["telegraph windows", _check_windows(db)],
		["badge portraits", _check_portraits(db)],
		["stage badges", _check_stage_badges(db)],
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
	print("BUILD LOOK PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	return sim


func _grant(player: PlayerState, ids: Array) -> void:
	for id in ids:
		player.gun_ranks[str(id)] = 1


func _check_plain(db: ContentDB) -> String:
	var sim := _fresh(db, 2)
	var player := sim.players[0]
	var look := BuildLook.profile(sim, player, "starter_pistol")
	if bool(look.get("active", false)):
		return "a stock pistol already had a Keystone look"
	_grant(player, ["pistol_a1_quick", "pistol_a2_steady"])
	look = BuildLook.profile(sim, player, "starter_pistol")
	if bool(look.get("active", false)):
		return "rank 2 lit the Keystone look"
	return ""


func _check_keystone(db: ContentDB) -> String:
	var sim := _fresh(db, 3)
	var player := sim.players[0]
	_grant(player, ["pistol_a1_quick", "pistol_a2_steady", "pistol_a3_deadeye"])
	var look := BuildLook.profile(sim, player, "starter_pistol")
	if not bool(look.get("active", false)):
		return "Deadeye did not unlock a Keystone look"
	if str(look.get("tier", "")) != "keystone":
		return "Deadeye look tier was %s" % str(look.get("tier", ""))
	if str(look.get("path_id", "")) != "gunslinger":
		return "Deadeye look path was %s" % str(look.get("path_id", ""))
	if str(look.get("upgrade_id", "")) != "pistol_a3_deadeye":
		return "Deadeye look upgrade was %s" % str(look.get("upgrade_id", ""))
	var muzzle: Color = look.get("muzzle", Color.BLACK)
	if muzzle.is_equal_approx(Color.WHITE) or muzzle.a < 0.9:
		return "Deadeye muzzle tint was blank"
	var owned := BuildLook.owned_keystone(player, "starter_pistol", sim.weapon_upgrades)
	if owned == null or not owned.keystone:
		return "owned_keystone missed Deadeye"
	return ""


func _check_masterwork(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var player := sim.players[0]
	_grant(player, ["pistol_a1_quick", "pistol_a2_steady", "pistol_a3_deadeye", "pistol_a4_fan", "pistol_a5_execution"])
	var look := BuildLook.profile(sim, player, "starter_pistol")
	if str(look.get("tier", "")) != "masterwork":
		return "High Noon did not override the Keystone look"
	if str(look.get("behavior", "")) != "high_noon":
		return "High Noon behavior was %s" % str(look.get("behavior", ""))
	if float(look.get("intensity", 0.0)) < 0.95:
		return "Masterwork intensity stayed at Keystone level"
	var only := _fresh(db, 5)
	_grant(only.players[0], ["pistol_a3_deadeye"])
	var keystone := BuildLook.profile(only, only.players[0], "starter_pistol")
	if float(look.get("pitch", 0.0)) <= float(keystone.get("pitch", 0.0)):
		return "Masterwork harmonic was not pitched above the Keystone"
	return ""


func _check_paths(db: ContentDB) -> String:
	var gold := BuildLook.path_colors("gunslinger")
	var salt := BuildLook.path_colors("seasoned")
	var arcane := BuildLook.path_colors("spirits")
	var moon := BuildLook.path_colors("moonlit")
	if (gold["muzzle"] as Color).is_equal_approx(salt["muzzle"] as Color):
		return "Gunslinger and Seasoned shared a muzzle tint"
	if (arcane["trail"] as Color).is_equal_approx(moon["trail"] as Color):
		return "Spirits and Moonlit shared a trail tint"
	var unknown := BuildLook.path_colors("rindwalker_path")
	if (unknown["muzzle"] as Color).is_equal_approx(Color.WHITE):
		return "an unknown path had no fallback tint"
	var sim := _fresh(db, 6)
	var player := sim.players[0]
	player.owned_weapons.append("blunderbuss")
	_grant(player, ["blunder_b3_pickled"])
	var look := BuildLook.profile(sim, player, "blunderbuss")
	if str(look.get("kind", "")) != "salt":
		return "Pickled did not use the salt ember look"
	return ""


func _check_badges(db: ContentDB) -> String:
	var wave1: WaveData = db.waves[0]
	var first := WaveTelegraph.specials_from_wave(wave1, db.enemies)
	if not first.is_empty():
		return "wave 1 listed a special enemy"
	var wave2: WaveData = db.waves[1]
	var second := WaveTelegraph.specials_from_wave(wave2, db.enemies)
	if second.size() != 1 or str(second[0].get("id", "")) != "fast_skeleton":
		return "wave 2 badges were %s" % str(second)
	if str(second[0].get("name", "")) != "Fast Skeleton":
		return "wave 2 badge hid the Fast Skeleton name"
	var wave8: WaveData = db.waves[7]
	var eight := _ids(WaveTelegraph.specials_from_wave(wave8, db.enemies))
	if not eight.has("rindwalker"):
		return "wave 8 badges missed the Rindwalker (%s)" % ",".join(eight)
	var rind_row := {}
	for row in WaveTelegraph.specials_from_wave(wave8, db.enemies):
		if str(row.get("id", "")) == "rindwalker":
			rind_row = row
	if str(rind_row.get("name", "")) != "Rindwalker":
		return "the Rindwalker badge used %s" % str(rind_row.get("name", ""))
	var wave12: WaveData = db.waves[11]
	var ids := _ids(WaveTelegraph.specials_from_wave(wave12, db.enemies))
	for need in ["heavy_zombie", "fast_skeleton", "banshee", "crawler", "ghoul", "rindwalker"]:
		if not ids.has(need):
			return "wave 12 badges missed %s (%s)" % [need, ",".join(ids)]
	if ids.has("regular_zombie"):
		return "regular zombies appeared on the special strip"
	var wave20: WaveData = db.waves[19]
	var late := WaveTelegraph.specials_from_wave(wave20, db.enemies)
	var late_ids := _ids(late)
	for need in ["coffin_bearer", "troll", "grave_brute", "grave_colossus"]:
		if not late_ids.has(need):
			return "wave 20 badges missed %s" % need
	if late_ids.has("rindwalker"):
		return "wave 20 badges listed a Rindwalker the wave left out"
	var boss := false
	for row in late:
		if str(row.get("id", "")) == "grave_colossus" and bool(row.get("boss", false)):
			boss = true
	if not boss:
		return "the Grave Colossus badge was not marked as a boss"
	return ""


func _check_future(db: ContentDB) -> String:
	var wave := WaveData.new()
	wave.enemy_ids = PackedStringArray(["regular_zombie", "mystery_wight", "fast_skeleton"])
	wave.enemy_counts = PackedInt32Array([4, 2, 1])
	var defs := db.enemies.duplicate()
	var wight := EnemyData.new()
	wight.id = "mystery_wight"
	wight.display_name = "Mystery Wight"
	defs["mystery_wight"] = wight
	var rows := WaveTelegraph.specials_from_wave(wave, defs)
	var ids := _ids(rows)
	if not ids.has("mystery_wight"):
		return "a future enemy id did not appear on the strip"
	if str(rows[0].get("name", "")) != "Mystery Wight":
		return "future badge used %s" % str(rows[0].get("name", ""))
	if int(rows[0].get("count", 0)) != 2:
		return "future enemy count was %d" % int(rows[0].get("count", 0))
	var bare := WaveData.new()
	bare.enemy_ids = PackedStringArray(["mystery_wight"])
	bare.enemy_counts = PackedInt32Array([1])
	var guessed := WaveTelegraph.specials_from_wave(bare, db.enemies)
	if guessed.size() != 1 or str(guessed[0].get("id", "")) != "mystery_wight":
		return "an unknown enemy id was dropped from the strip"
	if str(guessed[0].get("name", "")) != "Mystery Wight":
		return "an unknown enemy did not get a readable name"
	return ""


func _check_windows(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	sim.phase = GameSimulation.Phase.PREP
	sim.wave_index = 1
	if not WaveTelegraph.showing(sim):
		return "the prep countdown hid the wave 2 badges"
	sim.wave_index = 0
	if WaveTelegraph.showing(sim):
		return "wave 1 prep showed an empty special strip as active"
	sim.phase = GameSimulation.Phase.COMBAT
	sim.wave_index = 11
	sim.spawn_queue.clear()
	sim.boss_quiet_done = true
	if WaveTelegraph.showing(sim):
		return "badges stayed up after the wave started"
	sim.wave_index = 19
	sim.spawn_queue = ["grave_colossus", "regular_zombie"]
	sim.boss_quiet_done = false
	if not WaveTelegraph.boss_quiet(sim):
		return "the pre-boss quiet window was not detected"
	if not WaveTelegraph.showing(sim):
		return "the pre-boss quiet window hid the badges"
	if WaveTelegraph.caption(sim) != "The hill goes quiet":
		return "the quiet caption was %s" % WaveTelegraph.caption(sim)
	sim.boss_quiet_done = true
	if WaveTelegraph.showing(sim):
		return "badges stayed up after the Colossus walked on"
	return ""


func _check_portraits(db: ContentDB) -> String:
	var art := ArtBank.new()
	art.load_all()
	for id in ["fast_skeleton", "heavy_zombie", "banshee", "coffin_bearer", "troll", "grave_brute", "grave_colossus", "rindwalker"]:
		if art.portrait(id) == null:
			return "%s is missing a badge portrait" % id
	if art.portrait("mystery_wight") != null:
		return "an unknown enemy already had a portrait"
	var sim := _fresh(db, 8)
	sim.phase = GameSimulation.Phase.PREP
	sim.wave_index = 11
	var ids := _ids(WaveTelegraph.badges(sim))
	if not ids.has("banshee") or not ids.has("rindwalker") or ids.has("regular_zombie"):
		return "prep badges were %s" % ",".join(ids)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue = ["fast_skeleton"]
	sim.boss_quiet_done = true
	if WaveTelegraph.showing(sim):
		return "badges stayed up after combat started"
	sim.wave_index = 19
	sim.spawn_queue = ["grave_colossus"]
	sim.boss_quiet_done = false
	ids = _ids(WaveTelegraph.badges(sim))
	if not ids.has("grave_colossus"):
		return "the quiet window missed the Grave Colossus badge"
	return ""


func _check_stage_badges(db: ContentDB) -> String:
	if db.stages.size() < 3:
		return "expected Stage 1, Stage 2, and Stage 3, found %d" % db.stages.size()
	for stage_id in ["northgate", "cemetery", "orchard"]:
		var stage := StageCatalog.by_id(stage_id)
		if stage == null:
			return "%s did not load for the badge strip" % stage_id
		var sim := _fresh(db, 9)
		sim.phase = GameSimulation.Phase.PREP
		sim.wave_index = 7
		var eight := _ids(WaveTelegraph.badges(sim))
		if not eight.has("rindwalker"):
			return "%s wave 8 badges missed the Rindwalker (%s)" % [stage_id, ",".join(eight)]
		sim.wave_index = 11
		var twelve := _ids(WaveTelegraph.badges(sim))
		if not twelve.has("rindwalker") or twelve.has("regular_zombie"):
			return "%s wave 12 badges were %s" % [stage_id, ",".join(twelve)]
		sim.phase = GameSimulation.Phase.COMBAT
		sim.wave_index = 19
		sim.spawn_queue = ["grave_colossus"]
		sim.boss_quiet_done = false
		var quiet := _ids(WaveTelegraph.badges(sim))
		if not quiet.has("grave_colossus"):
			return "%s quiet window missed the Grave Colossus" % stage_id
		if quiet.has("rindwalker"):
			return "%s wave 20 badges listed a Rindwalker the wave left out" % stage_id
	var orchard := StageCatalog.by_id("orchard")
	if orchard == null:
		return "orchard stage missing for the badge strip"
	var orchard_sim := GameSimulation.new()
	orchard_sim.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(orchard), 9, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	orchard_sim.phase = GameSimulation.Phase.PREP
	orchard_sim.wave_index = 4
	var orchard_five := _ids(WaveTelegraph.badges(orchard_sim))
	if not orchard_five.has("rindwalker"):
		return "orchard wave 5 badges missed the Rindwalker (%s)" % ",".join(orchard_five)
	orchard_sim.wave_index = 7
	var orchard_eight := _ids(WaveTelegraph.badges(orchard_sim))
	if not orchard_eight.has("banshee"):
		return "orchard wave 8 badges missed the Banshee (%s)" % ",".join(orchard_eight)
	orchard_sim.wave_index = 11
	var orchard_twelve := _ids(WaveTelegraph.badges(orchard_sim))
	if not orchard_twelve.has("coffin_bearer"):
		return "orchard wave 12 badges missed the Coffin Bearer (%s)" % ",".join(orchard_twelve)
	return ""


func _ids(rows: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for row in rows:
		out.append(str(row.get("id", "")))
	return out
