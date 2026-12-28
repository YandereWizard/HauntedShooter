extends SceneTree

## Clocktower Graveyard loads, draws, and plays a short night.
##   godot --headless --path . -s res://tests/clocktower_stage_test.gd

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
	print("CLOCKTOWER PASS")
	quit(0)


func _check() -> String:
	var db := ContentDB.load_default()
	var stage := StageCatalog.by_id("clocktower")
	if stage == null or str(stage.id) != "clocktower":
		return "clocktower stage did not load"
	if str(stage.display_name) != "Clocktower Graveyard":
		return "clocktower display name drifted"
	if str(stage.health_label) != "Clocktower":
		return "clocktower health label drifted"
	if str(stage.card_kicker) != "Level 4":
		return "clocktower card kicker drifted"
	var waves: Array = db.waves_for_stage(stage)
	if waves.size() != 30:
		return "clocktower wave table is %d waves" % waves.size()
	var wave20: WaveData = waves[19]
	var wave30: WaveData = waves[29]
	if str(wave20.lead_with) != "grave_colossus":
		return "clocktower wave 20 should lead with the Grave Colossus"
	if str(wave30.set_piece) != "finale":
		return "clocktower wave 30 should keep the finale set piece"
	var wave11: WaveData = waves[10]
	var wave13: WaveData = waves[12]
	if not wave11.enemy_ids.has("lantern_wisp"):
		return "clocktower wave 11 should include the Lantern Wisp"
	if wave11.enemy_ids.has("gargoyle_brute"):
		return "clocktower wave 11 should not include the Gargoyle Brute yet"
	if not wave13.enemy_ids.has("gargoyle_brute"):
		return "clocktower wave 13 should include the Gargoyle Brute"

	var env = EnvironmentScript.new()
	env.build(db.config, stage)
	root.add_child(env)
	if env.mansion == null or env.mansion.texture == null:
		env.queue_free()
		return "clocktower environment did not load the structure"
	if str(env.mansion.texture.resource_path).find("clocktower.png") < 0:
		env.queue_free()
		return "clocktower environment is not using clocktower.png"
	var gate_tex := load("res://assets/art/clocktower/cemetery_gate.png") as Texture2D
	if gate_tex == null:
		env.queue_free()
		return "clocktower cemetery gate art did not load"
	var idle: Vector2 = env.sky_moon_at()
	if absf(idle.x - db.config.moon_x) > 1.0:
		env.queue_free()
		return "clocktower idle moon left its painted spot (%s)" % idle
	var defenses = DefenseViewScript.new()
	defenses.build(db.config, stage)
	root.add_child(defenses)
	defenses.queue_free()

	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], "clocktower")
	for player in sim.players:
		sim.command_pick(player.id, "flask")
		sim.command_pick_ready(player.id)
	sim.pending_level_ups = 0
	var guard := 0
	while sim.enemies.is_empty() and guard < 2400:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if sim.enemies.is_empty():
		env.queue_free()
		return "clocktower simulation never spawned an enemy"
	var flank := 0
	var center := 0
	for foe in sim.enemies:
		if foe.x < 0.0 or foe.x > 1920.0:
			flank += 1
		else:
			center += 1
	guard = 0
	while sim.wave_index < 2 and sim.phase != GameSimulation.Phase.LOST and guard < 10800:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			var picker := sim.player_by_id(1)
			if picker != null and picker.choosing and not picker.offer_ids.is_empty():
				sim.command_choose(1, 0)
		if sim.phase == GameSimulation.Phase.SHOP:
			for player in sim.players:
				sim.command_shop_ready(player.id, true)
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if sim.house_hp <= 0.0:
		env.queue_free()
		return "clocktower simulation lost the tower before wave 3"
	if sim.wave_index < 1:
		env.queue_free()
		return "clocktower simulation stalled on wave %d" % (sim.wave_index + 1)

	var duo := GameSimulation.new()
	duo.setup(db.config, db.enemies, db.weapons, waves, 8, 2, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	duo.configure_run([], "clocktower")
	for player in duo.players:
		duo.command_pick(player.id, "flask")
		duo.command_pick_ready(player.id)
	duo.pending_level_ups = 0
	guard = 0
	while duo.enemies.is_empty() and guard < 2400:
		duo.tick(STEP)
		duo.consume_events()
		guard += 1
	if duo.enemies.is_empty():
		env.queue_free()
		return "2p clocktower simulation never spawned an enemy"
	if duo.players.size() != 2:
		env.queue_free()
		return "2p clocktower simulation lost a defender"

	var trio := GameSimulation.new()
	trio.setup(db.config, db.enemies, db.weapons, waves, 9, 3, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	trio.configure_run([], "clocktower")
	for player in trio.players:
		trio.command_pick(player.id, "flask")
		trio.command_pick_ready(player.id)
	trio.pending_level_ups = 0
	guard = 0
	while trio.wave_index < 1 and trio.phase != GameSimulation.Phase.LOST and guard < 10800:
		if trio.phase == GameSimulation.Phase.LEVEL_UP:
			for player in trio.players:
				if player.choosing and not player.offer_ids.is_empty():
					trio.command_choose(player.id, 0)
		trio.tick(STEP)
		trio.consume_events()
		guard += 1
	if trio.house_hp <= 0.0:
		env.queue_free()
		return "3p clocktower simulation lost the tower before wave 2"

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var side := 0
	for _i in 60:
		var spot := SpawnLanes.pick(db.config, rng, [], "flank")
		if spot.x < 0.0 or spot.x > 1920.0:
			side += 1
	if side < 28:
		env.queue_free()
		return "clocktower flank lanes only rolled %d side spawns in 60" % side

	env.queue_free()
	return ""
