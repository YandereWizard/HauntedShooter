extends SceneTree

## Stage resources, Level 1/Level 2 switching, and a short Level 2 simulation.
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
	if db.stages.size() < 2:
		return "expected at least two stages, found %d" % db.stages.size()
	var north := StageCatalog.by_id("northgate")
	var cemetery := StageCatalog.by_id("cemetery")
	if north == null or str(north.id) != "northgate":
		return "northgate stage did not load"
	if cemetery == null or str(cemetery.id) != "cemetery":
		return "cemetery stage did not load"
	if str(north.display_name) != "Northgate Mansion":
		return "level 1 display name drifted"
	if str(cemetery.display_name) != "Moonlit Cemetery Chapel":
		return "level 2 display name drifted"
	if StageCatalog.resolve_id("missing") != "northgate":
		return "unknown stage ids should fall back to northgate"
	if StageCatalog.default_stage().id != "northgate":
		return "default stage is not northgate"
	if north.structure_texture.find("mansion_v2.png") < 0:
		return "level 1 is not using mansion_v2.png"
	if cemetery.structure_texture.find("chapel.png") < 0:
		return "level 2 is not using the chapel sprite"
	if north.use_mansion_roof != true:
		return "level 1 should keep the mansion roof"
	if cemetery.use_mansion_roof != false:
		return "level 2 should use the chapel gallery"
	if cemetery.path_style != "cobble":
		return "level 2 path should be cobble"
	if absf(cemetery.wave_health_mult - 1.0) > 0.001 or absf(cemetery.wave_speed_mult - 1.0) > 0.001:
		return "level 2 should keep the authored 30-wave balance"

	var mansion := load(north.structure_texture) as Texture2D
	var chapel := load(cemetery.structure_texture) as Texture2D
	if mansion == null or mansion.get_width() != 980 or mansion.get_height() != 963:
		return "mansion_v2.png is missing or the wrong size"
	if chapel == null or chapel.get_width() != 980 or chapel.get_height() != 963:
		return "chapel.png is missing or the wrong size"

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
	host.set_stage("northgate")
	if host.stage_id != "northgate":
		host.leave()
		return "host lobby did not switch back to northgate"
	host.leave()
	return ""
