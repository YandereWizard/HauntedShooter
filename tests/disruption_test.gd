extends SceneTree

## Banshee backline shriek and Coffin Bearer gate spill.
##   godot --headless --path . -s res://tests/disruption_test.gd

const STEP := 1.0 / 60.0
const EnvironmentScript := preload("res://scripts/view/environment_view.gd")
const SfxScript := preload("res://scripts/view/sfx_player.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_shriek_haste(db)
	if message == "":
		message = _check_porch_dim(db)
	if message == "":
		message = _check_coffin_early_kill(db)
	if message == "":
		message = _check_coffin_gate_spill(db)
	if message == "":
		message = _check_coffin_slam_spill(db)
	if message == "":
		message = _check_snapshot(db)
	if message == "":
		message = _check_shriek_audio()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("DISRUPTION PASS")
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


func _plant(type_id: String, id: int, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	return foe


func _check_shriek_haste(db: ContentDB) -> String:
	var sim := _fresh(db, 3)
	var hill := db.config.attack_line_y + 260.0
	var banshee := _plant("banshee", 1, 980.0, hill, 44.0)
	banshee.shriek_gap = STEP
	banshee.phase_gap = 8.0
	var near := _plant("regular_zombie", 2, 980.0, hill + 40.0, 80.0)
	var far := _plant("regular_zombie", 3, 980.0, hill + GameSimulation.BANSHEE_SHRIEK_RADIUS + 80.0, 80.0)
	var boss := _plant("grave_colossus", 4, 1000.0, hill + 20.0, 700.0)
	sim.enemies = [banshee, near, far, boss]
	var saw_telegraph := false
	var steps := 0
	while banshee.shriek_windup <= 0.0 and steps < 8:
		sim.tick(STEP)
		for event in sim.events:
			if str(event.get("kind", "")) == "shriek_telegraph":
				saw_telegraph = true
		sim.consume_events()
		steps += 1
	if not saw_telegraph:
		return "banshee shriek had no telegraph pulse"
	if banshee.shriek_windup <= 0.0:
		return "banshee shriek skipped the telegraph window"
	if near.haste_left > 0.0:
		return "haste landed before the shriek telegraph finished"
	steps = 0
	var saw_shriek := false
	while banshee.shriek_windup > 0.0 and steps < 60:
		sim.tick(STEP)
		for event in sim.events:
			if str(event.get("kind", "")) == "shriek":
				saw_shriek = true
				if absf(float(event.get("radius", 0.0)) - GameSimulation.BANSHEE_SHRIEK_RADIUS) > 0.1:
					return "shriek radius drifted from the haste circle"
		sim.consume_events()
		steps += 1
	if not saw_shriek:
		return "banshee never released the shriek"
	if near.haste_left < 2.8 or absf(near.haste_amount - GameSimulation.BANSHEE_HASTE) > 0.001:
		return "nearby undead were not hasted (left %.2f amount %.2f)" % [near.haste_left, near.haste_amount]
	if far.haste_left > 0.0:
		return "a body outside the shriek radius was hasted"
	if boss.haste_left > 0.0:
		return "the grave colossus took banshee haste"
	if banshee.haste_left > 0.0:
		return "the shrieking banshee hasted herself"
	var data: EnemyData = db.enemies["regular_zombie"]
	var open_scale := 1.0
	near.haste_left = 0.0
	near.haste_amount = 0.0
	var base := sim._roster_speed_scale(near, data)
	near.haste_left = GameSimulation.BANSHEE_HASTE_TIME
	near.haste_amount = GameSimulation.BANSHEE_HASTE
	var hasted := sim._roster_speed_scale(near, data)
	if absf(base - open_scale) > 0.001:
		return "regular speed scale started at %.2f" % base
	if absf(hasted - (1.0 + GameSimulation.BANSHEE_HASTE)) > 0.001:
		return "hasted speed scale was %.2f" % hasted
	# A second shriek refreshes the timer and does not stack the amount.
	near.haste_left = 1.1
	near.haste_amount = GameSimulation.BANSHEE_HASTE
	banshee.shriek_gap = 0.0
	banshee.shriek_windup = STEP
	sim.tick(STEP)
	if absf(near.haste_amount - GameSimulation.BANSHEE_HASTE) > 0.001:
		return "a second shriek stacked haste to %.2f" % near.haste_amount
	if near.haste_left < GameSimulation.BANSHEE_HASTE_TIME - 0.05:
		return "a second shriek did not refresh haste (left %.2f)" % near.haste_left
	return ""


func _check_porch_dim(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var banshee := _plant("banshee", 1, 980.0, db.config.attack_line_y + 240.0, 44.0)
	banshee.shriek_gap = 0.0
	banshee.shriek_windup = STEP
	banshee.phase_gap = 8.0
	sim.enemies = [banshee]
	sim.tick(STEP)
	var dim_event := false
	for event in sim.events:
		if str(event.get("kind", "")) == "shriek" and float(event.get("porch_dim", 0.0)) > 1.0:
			dim_event = true
	if not dim_event:
		return "shriek did not ask the porch lights to dim"
	if sim.porch_dim_left < 1.2:
		return "porch dim timer was %.2f" % sim.porch_dim_left
	var env = EnvironmentScript.new()
	root.add_child(env)
	env.build(db.config)
	var lit: float = env.porch_light_level()
	env.dim_porch(sim.porch_dim_left)
	if not env.porch_dimmed():
		env.queue_free()
		return "porch lights did not take the shriek dim"
	if env.porch_light_level() >= lit - 0.05:
		env.queue_free()
		return "porch lantern stayed bright through the shriek (%.2f vs %.2f)" % [env.porch_light_level(), lit]
	env.queue_free()
	return ""


func _check_coffin_early_kill(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	var player := sim.players[0]
	var bearer := _plant("coffin_bearer", 6, 900.0, db.config.spawn_y - 80.0, 30.0)
	sim.enemies = [bearer]
	if sim.coffin_in_gate_zone(bearer):
		return "a coffin at the spawn line counted as the gate zone"
	sim.hurt_enemy(bearer, 40.0, player.id, Vector2(bearer.x, bearer.y))
	sim.tick(STEP)
	var spilled := 0
	for enemy in sim.enemies:
		if enemy.hp > 0.0:
			spilled += 1
	if spilled != 0:
		return "an early coffin kill spilled %d bodies" % spilled
	var shattered := false
	var burst := false
	for event in sim.events:
		var kind := str(event.get("kind", ""))
		if kind == "coffin_shatter":
			shattered = true
		if kind == "coffin_burst":
			burst = true
	if not shattered:
		return "an early coffin kill did not shatter"
	if burst:
		return "an early coffin kill still played the gate burst"
	return ""


func _own_gate(sim: GameSimulation) -> void:
	if not sim.defense_state.has("gate"):
		sim.defense_state["gate"] = {"owned": true, "hp": 160.0}
	else:
		sim.defense_state["gate"]["owned"] = true
		sim.defense_state["gate"]["hp"] = 160.0


func _check_coffin_gate_spill(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	_own_gate(sim)
	var player := sim.players[0]
	var gate_y := DefenseLayout.gate_feet_y(db.config)
	var bearer := _plant("coffin_bearer", 7, 980.0, gate_y + 8.0, 30.0)
	sim.enemies = [bearer]
	if not sim.coffin_in_gate_zone(bearer):
		return "a coffin at the wrought-iron gate was still downrange"
	var before := sim.wave_size
	sim.hurt_enemy(bearer, 40.0, player.id, Vector2(bearer.x, bearer.y))
	sim.tick(STEP)
	return _assert_spill(sim, before, "gate kill")


func _check_coffin_slam_spill(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	_own_gate(sim)
	var data: EnemyData = db.enemies["coffin_bearer"]
	var goal := DefenseLayout.gate_goal(db.config, 980.0, data.attack_range)
	var bearer := _plant("coffin_bearer", 8, goal.x, goal.y, 155.0)
	bearer.attacking = true
	bearer.attack_timer = STEP * 0.5
	bearer.swing = 0.2
	sim.enemies = [bearer]
	var before := sim.wave_size
	sim.tick(STEP)
	if bearer.hp > 0.0:
		return "a coffin that slammed the gate stayed standing"
	return _assert_spill(sim, before, "gate slam")


func _assert_spill(sim: GameSimulation, before_size: int, label: String) -> String:
	var crawlers := 0
	var skeletons := 0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if enemy.type_id == "crawler":
			crawlers += 1
			var cap: float = sim._spawn_hp(sim.enemy_defs["crawler"], "crawler")
			if enemy.hp > cap * GameSimulation.COFFIN_FRAGILE + 0.05:
				return "%s crawler was not fragile (%.1f)" % [label, enemy.hp]
		elif enemy.type_id == "fast_skeleton":
			skeletons += 1
			var bone_cap: float = sim._spawn_hp(sim.enemy_defs["fast_skeleton"], "fast_skeleton")
			if enemy.hp > bone_cap * GameSimulation.COFFIN_FRAGILE + 0.05:
				return "%s skeleton was not fragile (%.1f)" % [label, enemy.hp]
	var spilled := crawlers + skeletons
	if spilled != GameSimulation.COFFIN_SPILL:
		return "%s spilled %d bodies, wanted %d" % [label, spilled, GameSimulation.COFFIN_SPILL]
	if crawlers < 1 or skeletons < 1:
		return "%s spill was %d crawlers and %d skeletons" % [label, crawlers, skeletons]
	if sim.wave_size != before_size + GameSimulation.COFFIN_SPILL:
		return "%s spill was not added to the wave" % label
	var burst := false
	for event in sim.events:
		if str(event.get("kind", "")) == "coffin_burst":
			burst = true
	if not burst:
		return "%s did not burst the coffin" % label
	return ""


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 8)
	var banshee := _plant("banshee", 1, 980.0, db.config.attack_line_y + 220.0, 44.0)
	banshee.shriek_gap = 1.4
	banshee.shriek_windup = 0.35
	var zombie := _plant("regular_zombie", 2, 960.0, db.config.attack_line_y + 240.0, 50.0)
	zombie.haste_left = 2.2
	zombie.haste_amount = GameSimulation.BANSHEE_HASTE
	sim.enemies = [banshee, zombie]
	sim.porch_dim_left = 0.9
	sim.uncredited_kills = 2
	var snap := sim.snapshot()
	var restored := GameSimulation.new()
	restored.setup(db.config, db.enemies, db.weapons, db.waves, 8, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	restored.apply_snapshot(snap)
	if restored.enemies.size() != 2:
		return "snapshot lost a disruption body"
	var back_banshee: EnemyState = restored.enemies[0]
	var back_zombie: EnemyState = restored.enemies[1]
	if absf(back_banshee.shriek_gap - 1.4) > 0.001 or absf(back_banshee.shriek_windup - 0.35) > 0.001:
		return "snapshot dropped the shriek timers"
	if absf(back_zombie.haste_left - 2.2) > 0.001:
		return "snapshot dropped haste"
	if absf(restored.porch_dim_left - 0.9) > 0.001:
		return "snapshot dropped the porch dim"
	if restored.uncredited_kills != 2:
		return "snapshot dropped uncredited coffin bursts"
	return ""


func _check_shriek_audio() -> String:
	var sfx = SfxScript.new()
	root.add_child(sfx)
	sfx.setup()
	if not sfx._streams.has("shriek"):
		if sfx.has_method("stop_all"):
			sfx.stop_all()
		sfx.free()
		return "synthesized shriek cue was missing"
	var stream: AudioStreamWAV = sfx._streams["shriek"]
	if stream == null or stream.data.size() < 1000:
		if sfx.has_method("stop_all"):
			sfx.stop_all()
		sfx.free()
		return "synthesized shriek cue was empty"
	if sfx.has_method("stop_all"):
		sfx.stop_all()
	sfx.free()
	return ""
