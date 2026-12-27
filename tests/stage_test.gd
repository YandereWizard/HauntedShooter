extends SceneTree

## Stage resources, Level 1/2/3/4 switching, orchard and clocktower waves,
## Stage Select, and short Level 3 and Level 4 simulations.
##   godot --headless --path . -s res://tests/stage_test.gd

const STEP := 1.0 / 60.0
const EnvironmentScript := preload("res://scripts/view/environment_view.gd")
const DefenseViewScript := preload("res://scripts/view/defense_view.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var why := _check()
	if why != "":
		push_error(why)
		quit(1)
		return
	print("STAGE PASS")
	quit(0)


func _check() -> String:
	var db := ContentDB.load_default()
	if db.stages.size() < 4:
		return "expected at least four stages, found %d" % db.stages.size()
	var north := StageCatalog.by_id("northgate")
	var cemetery := StageCatalog.by_id("cemetery")
	var orchard := StageCatalog.by_id("orchard")
	var clocktower := StageCatalog.by_id("clocktower")
	if north == null or str(north.id) != "northgate":
		return "northgate stage did not load"
	if cemetery == null or str(cemetery.id) != "cemetery":
		return "cemetery stage did not load"
	if orchard == null or str(orchard.id) != "orchard":
		return "orchard stage did not load"
	if clocktower == null or str(clocktower.id) != "clocktower":
		return "clocktower stage did not load"
	if str(north.display_name) != "Northgate Mansion":
		return "level 1 display name drifted"
	if str(cemetery.display_name) != "Moonlit Cemetery Chapel":
		return "level 2 display name drifted"
	if str(orchard.display_name) != "The Weeping Orchard":
		return "level 3 display name drifted"
	if str(clocktower.display_name) != "Clocktower Graveyard":
		return "level 4 display name drifted"
	if StageCatalog.resolve_id("missing") != "northgate":
		return "unknown stage ids should fall back to northgate"
	if StageCatalog.default_stage().id != "northgate":
		return "default stage is not northgate"
	if north.structure_texture.find("mansion_v2.png") < 0:
		return "level 1 is not using mansion_v2.png"
	if cemetery.structure_texture.find("chapel.png") < 0:
		return "level 2 is not using the chapel sprite"
	if orchard.structure_texture.find("mill.png") < 0:
		return "level 3 is not using the mill sprite"
	if clocktower.structure_texture.find("clocktower.png") < 0:
		return "level 4 is not using the clocktower sprite"
	if north.use_mansion_roof != true:
		return "level 1 should keep the mansion roof"
	if cemetery.use_mansion_roof != false:
		return "level 2 should use the chapel gallery"
	if orchard.use_mansion_roof != false:
		return "level 3 should use the mill loft"
	if clocktower.use_mansion_roof != false:
		return "level 4 should use the clocktower balcony"
	if cemetery.path_style != "cobble":
		return "level 2 path should be cobble"
	if orchard.path_style != "orchard":
		return "level 3 path should be orchard litter"
	if clocktower.path_style != "moss":
		return "level 4 path should be mossy stone"
	if str(clocktower.spawn_style) != "flank":
		return "level 4 should send more bodies up the side gates"
	if absf(cemetery.wave_health_mult - 1.0) > 0.001 or absf(cemetery.wave_speed_mult - 1.0) > 0.001:
		return "level 2 should keep the authored 30-wave balance"
	if str(north.wave_dir) != "":
		return "level 1 should keep the shared wave folder"
	if str(cemetery.wave_dir).find("waves_cemetery") < 0:
		return "level 2 should load the Chapel wave folder"
	if str(orchard.wave_dir).find("waves_orchard") < 0:
		return "level 3 should load its own wave folder"
	if str(clocktower.wave_dir).find("waves_clocktower") < 0:
		return "level 4 should load its own wave folder"

	var mansion := load(north.structure_texture) as Texture2D
	var chapel := load(cemetery.structure_texture) as Texture2D
	var mill := load(orchard.structure_texture) as Texture2D
	var tower := load(clocktower.structure_texture) as Texture2D
	if mansion == null or mansion.get_width() != 980 or mansion.get_height() != 963:
		return "mansion_v2.png is missing or the wrong size"
	if chapel == null or chapel.get_width() != 980 or chapel.get_height() != 963:
		return "chapel.png is missing or the wrong size"
	if mill == null or mill.get_width() != 980 or mill.get_height() != 963:
		return "mill.png is missing or the wrong size"
	if tower == null or tower.get_width() != 980 or tower.get_height() != 963:
		return "clocktower.png is missing or the wrong size"

	if db.waves.size() != 30:
		return "shared wave table drifted (%d)" % db.waves.size()
	var orchard_waves: Array = db.waves_for_stage(orchard)
	if orchard_waves.size() != 30:
		return "orchard wave table is %d waves" % orchard_waves.size()
	var clock_waves: Array = db.waves_for_stage(clocktower)
	if clock_waves.size() != 30:
		return "clocktower wave table is %d waves" % clock_waves.size()
	var clock1: WaveData = clock_waves[0]
	var clock4: WaveData = clock_waves[3]
	var clock6: WaveData = clock_waves[5]
	var clock10: WaveData = clock_waves[9]
	if str(clock1.lead_with) != "fast_skeleton" or not clock1.enemy_ids.has("fast_skeleton"):
		return "clocktower wave 1 should open with a skeleton"
	if not clock4.enemy_ids.has("ghoul"):
		return "clocktower wave 4 should include a Ghoul"
	if not clock6.enemy_ids.has("banshee"):
		return "clocktower wave 6 should include a Banshee"
	if not clock10.enemy_ids.has("coffin_bearer"):
		return "clocktower wave 10 should include a Coffin Bearer"
	if db.waves_for_stage(north).size() != 30 or db.waves_for_stage(cemetery).size() != 30:
		return "levels 1 and 2 lost their 30-wave tables"
	var chapel_waves: Array = db.waves_for_stage(cemetery)
	var chapel20: WaveData = chapel_waves[19]
	var chapel30: WaveData = chapel_waves[29]
	if str(chapel20.lead_with) != "choirless_bishop" or not chapel20.enemy_ids.has("choirless_bishop"):
		return "chapel wave 20 should lead with The Choirless Bishop"
	if chapel20.enemy_ids.has("grave_colossus"):
		return "chapel wave 20 still fields the Grave Colossus"
	if str(chapel30.lead_with) != "choirless_bishop":
		return "chapel wave 30 should lead with The Choirless Bishop"
	var north20: WaveData = db.waves[19]
	if str(north20.lead_with) != "grave_colossus":
		return "northgate wave 20 should keep the Grave Colossus"
	var wave1: WaveData = orchard_waves[0]
	var wave5: WaveData = orchard_waves[4]
	var wave8: WaveData = orchard_waves[7]
	var wave12: WaveData = orchard_waves[11]
	if not wave1.enemy_ids.has("crawler"):
		return "orchard wave 1 should open with a crawler"
	if str(wave5.lead_with) != "rindwalker" or not wave5.enemy_ids.has("rindwalker"):
		return "orchard wave 5 should lead with a Rindwalker"
	if not wave8.enemy_ids.has("banshee"):
		return "orchard wave 8 should include a Banshee"
	if not wave12.enemy_ids.has("coffin_bearer"):
		return "orchard wave 12 should include a Coffin Bearer"
	var shared_wave1: WaveData = db.waves[0]
	if shared_wave1.enemy_ids.has("crawler"):
		return "level 1 wave 1 should stay regulars only"
	var orchard_ids := {}
	for wave in orchard_waves:
		for enemy_id in wave.enemy_ids:
			orchard_ids[str(enemy_id)] = true
	for needed in ["rindwalker", "banshee", "coffin_bearer", "grave_colossus", "troll", "grave_brute"]:
		if not orchard_ids.has(needed):
			return "orchard waves missed %s" % needed

	var env1 = EnvironmentScript.new()
	env1.build(db.config)
	root.add_child(env1)
	if env1.stage == null or str(env1.stage.id) != "northgate":
		env1.queue_free()
		return "default environment did not stay on northgate"
	if env1.mansion == null or str(env1.mansion.texture.resource_path).find("mansion_v2.png") < 0:
		env1.queue_free()
		return "default environment is not the mansion"
	env1.sync_house(db.config.house_max_hp * 0.24, db.config.house_max_hp)
	if env1.damage_stage() != 3:
		env1.queue_free()
		return "level 1 damage stage did not reach 3"
	env1.queue_free()

	var env2 = EnvironmentScript.new()
	env2.build(db.config, cemetery)
	root.add_child(env2)
	if env2.mansion == null or env2.mansion.texture == null:
		env2.queue_free()
		return "level 2 environment did not load the chapel"
	if str(env2.mansion.texture.resource_path).find("chapel.png") < 0:
		env2.queue_free()
		return "level 2 environment is not using chapel.png"
	if env2.mansion.get_child_count() < 7:
		env2.queue_free()
		return "chapel overlays were not parented to the structure"
	env2.sync_house(db.config.house_max_hp, db.config.house_max_hp)
	if env2.damage_stage() != 0:
		env2.queue_free()
		return "intact chapel is not damage stage 0"
	env2.sync_house(db.config.house_max_hp * 0.24, db.config.house_max_hp)
	if env2.damage_stage() != 3:
		env2.queue_free()
		return "low-HP chapel is not damage stage 3"
	env2.hurt()
	env2._process(0.016)
	if env2.mansion.modulate.is_equal_approx(Color.WHITE):
		env2.queue_free()
		return "chapel hit flash did not tint the structure"
	var defenses = DefenseViewScript.new()
	defenses.build(db.config, cemetery)
	root.add_child(defenses)
	defenses.queue_free()
	env2.queue_free()

	var env3 = EnvironmentScript.new()
	env3.build(db.config, orchard)
	root.add_child(env3)
	if env3.stage == null or str(env3.stage.id) != "orchard":
		env3.queue_free()
		return "level 3 environment did not load the orchard"
	if env3.mansion == null or env3.mansion.texture == null:
		env3.queue_free()
		return "level 3 environment did not load the mill"
	if str(env3.mansion.texture.resource_path).find("mill.png") < 0:
		env3.queue_free()
		return "level 3 environment is not using mill.png"
	if env3.mansion.get_child_count() < 7:
		env3.queue_free()
		return "mill overlays were not parented to the structure"
	env3.sync_house(db.config.house_max_hp, db.config.house_max_hp)
	if env3.damage_stage() != 0:
		env3.queue_free()
		return "intact mill is not damage stage 0"
	env3.sync_house(db.config.house_max_hp * 0.24, db.config.house_max_hp)
	if env3.damage_stage() != 3:
		env3.queue_free()
		return "low-HP mill is not damage stage 3"
	env3.hurt()
	env3._process(0.016)
	if env3.mansion.modulate.is_equal_approx(Color.WHITE):
		env3.queue_free()
		return "mill hit flash did not tint the structure"
	var orchard_defenses = DefenseViewScript.new()
	orchard_defenses.build(db.config, orchard)
	root.add_child(orchard_defenses)
	orchard_defenses.queue_free()
	env3.queue_free()

	var env4 = EnvironmentScript.new()
	env4.build(db.config, clocktower)
	root.add_child(env4)
	if env4.stage == null or str(env4.stage.id) != "clocktower":
		env4.queue_free()
		return "level 4 environment did not load the clocktower"
	if env4.mansion == null or env4.mansion.texture == null:
		env4.queue_free()
		return "level 4 environment did not load the clocktower sprite"
	if str(env4.mansion.texture.resource_path).find("clocktower.png") < 0:
		env4.queue_free()
		return "level 4 environment is not using clocktower.png"
	if env4.mansion.get_child_count() < 7:
		env4.queue_free()
		return "clocktower overlays were not parented to the structure"
	env4.sync_house(db.config.house_max_hp, db.config.house_max_hp)
	if env4.damage_stage() != 0:
		env4.queue_free()
		return "intact clocktower is not damage stage 0"
	env4.sync_house(db.config.house_max_hp * 0.24, db.config.house_max_hp)
	if env4.damage_stage() != 3:
		env4.queue_free()
		return "low-HP clocktower is not damage stage 3"
	var clock_defenses = DefenseViewScript.new()
	clock_defenses.build(db.config, clocktower)
	root.add_child(clock_defenses)
	clock_defenses.queue_free()
	env4.queue_free()

	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 11, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.pending_level_ups = 0
	var guard := 0
	while sim.enemies.is_empty() and guard < 2400:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if sim.enemies.is_empty():
		return "level 2 simulation never spawned an enemy"
	guard = 0
	while sim.wave_index < 1 and sim.phase != GameSimulation.Phase.LOST and guard < 7200:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			var picker := sim.player_by_id(1)
			if picker != null and picker.choosing and not picker.offer_ids.is_empty():
				sim.command_choose(1, 0)
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if sim.house_hp <= 0.0:
		return "level 2 simulation lost the chapel before wave 2"
	if db.waves.size() != 30:
		return "stage switch changed the 30-wave table (%d)" % db.waves.size()

	var orchard_sim := GameSimulation.new()
	orchard_sim.setup(db.config, db.enemies, db.weapons, orchard_waves, 11, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	orchard_sim.phase = GameSimulation.Phase.COMBAT
	orchard_sim.pending_level_ups = 0
	guard = 0
	while orchard_sim.enemies.is_empty() and guard < 2400:
		orchard_sim.tick(STEP)
		orchard_sim.consume_events()
		guard += 1
	if orchard_sim.enemies.is_empty():
		return "level 3 simulation never spawned an enemy"
	var saw_crawler := false
	for foe in orchard_sim.enemies:
		if str(foe.type_id) == "crawler":
			saw_crawler = true
	guard = 0
	while orchard_sim.wave_index < 1 and orchard_sim.phase != GameSimulation.Phase.LOST and guard < 7200:
		if orchard_sim.phase == GameSimulation.Phase.LEVEL_UP:
			var orchard_picker := orchard_sim.player_by_id(1)
			if orchard_picker != null and orchard_picker.choosing and not orchard_picker.offer_ids.is_empty():
				orchard_sim.command_choose(1, 0)
		orchard_sim.tick(STEP)
		orchard_sim.consume_events()
		for foe in orchard_sim.enemies:
			if str(foe.type_id) == "crawler":
				saw_crawler = true
		guard += 1
	if orchard_sim.house_hp <= 0.0:
		return "level 3 simulation lost the mill before wave 2"
	if not saw_crawler:
		return "level 3 wave 1 never spawned the orchard crawler"
	if orchard_sim.waves.size() != 30:
		return "level 3 simulation lost the 30-wave table"

	var clock_sim := GameSimulation.new()
	clock_sim.setup(db.config, db.enemies, db.weapons, clock_waves, 11, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	clock_sim.configure_run([], "clocktower")
	clock_sim.phase = GameSimulation.Phase.COMBAT
	clock_sim.pending_level_ups = 0
	guard = 0
	while clock_sim.enemies.is_empty() and guard < 2400:
		clock_sim.tick(STEP)
		clock_sim.consume_events()
		guard += 1
	if clock_sim.enemies.is_empty():
		return "level 4 simulation never spawned an enemy"
	var saw_skeleton := false
	for foe in clock_sim.enemies:
		if str(foe.type_id) == "fast_skeleton":
			saw_skeleton = true
	guard = 0
	while clock_sim.wave_index < 1 and clock_sim.phase != GameSimulation.Phase.LOST and guard < 7200:
		if clock_sim.phase == GameSimulation.Phase.LEVEL_UP:
			var clock_picker := clock_sim.player_by_id(1)
			if clock_picker != null and clock_picker.choosing and not clock_picker.offer_ids.is_empty():
				clock_sim.command_choose(1, 0)
		clock_sim.tick(STEP)
		clock_sim.consume_events()
		for foe in clock_sim.enemies:
			if str(foe.type_id) == "fast_skeleton":
				saw_skeleton = true
		guard += 1
	if clock_sim.house_hp <= 0.0:
		return "level 4 simulation lost the clocktower before wave 2"
	if not saw_skeleton:
		return "level 4 wave 1 never spawned the graveyard skeleton"
	if clock_sim.waves.size() != 30:
		return "level 4 simulation lost the 30-wave table"

	var moon_why := _check_orchard_moon(db, orchard)
	if moon_why != "":
		return moon_why
	var select_why := _check_stage_select()
	if select_why != "":
		return select_why

	var host := CoopSession.new()
	var opened := host.host_lobby(27881, "Host", db)
	if opened != "":
		opened = host.host_lobby(27882, "Host", db)
	if opened != "":
		return opened
	host.set_stage("cemetery")
	if host.stage_id != "cemetery":
		host.leave()
		return "host lobby did not keep the cemetery stage"
	host.set_stage("orchard")
	if host.stage_id != "orchard":
		host.leave()
		return "host lobby did not keep the orchard stage"
	host.set_stage("clocktower")
	if host.stage_id != "clocktower":
		host.leave()
		return "host lobby did not keep the clocktower stage"
	host.set_stage("northgate")
	if host.stage_id != "northgate":
		host.leave()
		return "host lobby did not switch back to northgate"
	host.leave()
	return ""


func _check_orchard_moon(db: ContentDB, orchard: StageData) -> String:
	var env = EnvironmentScript.new()
	root.add_child(env)
	env.build(db.config, orchard)
	if env.stage == null or str(env.stage.id) != "orchard":
		env.queue_free()
		return "orchard moon check did not load Level 3"
	var idle: Vector2 = env.sky_moon_at()
	if absf(idle.x - db.config.moon_x) > 1.0:
		env.queue_free()
		return "orchard idle moon left its painted spot (%s)" % idle
	var half: Vector2 = env.moon_half_size()
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(orchard), 1, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	_pose_wave(sim, {"wave": 1, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	env.snap_moon()
	var start_at: Vector2 = env.sky_moon_at()
	if start_at.x - half.x < 8.0 or start_at.x + half.x > 1912.0:
		env.queue_free()
		return "orchard wave 1 moon clipped the screen edge (%s)" % start_at
	if start_at.x > db.config.mansion_center_x - 280.0:
		env.queue_free()
		return "orchard wave 1 moon is not cleanly on the left sky (%s)" % start_at
	_pose_wave(sim, {"wave": 5, "killed": 17, "size": 18, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var late_at: Vector2 = env.sky_moon_at()
	if late_at.x < start_at.x + 700.0:
		env.queue_free()
		return "orchard wave 5 moon did not travel toward the edge (%s -> %s)" % [start_at, late_at]
	_pose_wave(sim, {"wave": 5, "killed": 18, "size": 18, "phase": GameSimulation.Phase.SHOP})
	env.sync_moon(sim)
	env.snap_moon()
	var shop_at: Vector2 = env.sky_moon_at()
	if shop_at.x < 1920.0 - half.x - 80.0:
		env.queue_free()
		return "orchard shop moon %s is not near the right edge" % shop_at
	_pose_wave(sim, {"wave": 6, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	for _frame in 360:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
	var reset_at: Vector2 = env.sky_moon_at()
	if reset_at.x > start_at.x + 40.0:
		env.queue_free()
		return "orchard moon did not reset for wave 6 (%s, start %s)" % [reset_at, start_at]
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)
	env.queue_free()
	return ""


func _check_stage_select() -> String:
	var net := root.get_node_or_null("Net")
	if net == null:
		return "Net autoload missing for Stage Select"
	net.call("set_stage", "northgate")
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	if packed == null:
		return "main menu scene did not load"
	var menu = packed.instantiate()
	root.add_child(menu)
	if not menu.has_method("_show_stages") or not menu.has_method("_pick_stage"):
		menu.queue_free()
		return "main menu is missing Stage Select hooks"
	menu.call("_show_stages")
	var box := menu.find_child("StageSelect", true, false)
	if box == null:
		menu.queue_free()
		return "Stage Select did not open"
	var cards := 0
	for child in box.get_children():
		if child is HBoxContainer:
			cards = child.get_child_count()
	if cards < 4:
		menu.queue_free()
		return "Stage Select showed %d cards" % cards
	menu.call("_pick_stage", "clocktower")
	var current = net.call("current_stage")
	if current == null or str(current.id) != "clocktower":
		menu.queue_free()
		return "Stage Select did not switch to the clocktower"
	menu.call("_pick_stage", "orchard")
	current = net.call("current_stage")
	if current == null or str(current.id) != "orchard":
		menu.queue_free()
		return "Stage Select did not switch to the orchard"
	menu.call("_pick_stage", "cemetery")
	current = net.call("current_stage")
	if current == null or str(current.id) != "cemetery":
		menu.queue_free()
		return "Stage Select did not switch back to the chapel"
	menu.call("_pick_stage", "northgate")
	current = net.call("current_stage")
	if current == null or str(current.id) != "northgate":
		menu.queue_free()
		return "Stage Select did not switch back to Northgate"
	menu.queue_free()
	return ""


func _pose_wave(sim: GameSimulation, mark: Dictionary) -> void:
	sim.wave_index = int(mark["wave"]) - 1
	sim.wave_killed = int(mark["killed"])
	sim.wave_size = int(mark["size"])
	sim.phase = mark["phase"]
