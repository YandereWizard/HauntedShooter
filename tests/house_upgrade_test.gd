extends SceneTree

## House damage stages and porch-step climbing.
##   godot --headless --path . -s res://tests/house_upgrade_test.gd

const STEP := 1.0 / 60.0
const EnvironmentScript := preload("res://scripts/view/environment_view.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_damage_stages(db)
	if message == "":
		message = _check_step_climbing(db)
	if message == "":
		message = _check_house_view(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("HOUSE UPGRADE PASS")
	quit(0)


func _check_damage_stages(db: ContentDB) -> String:
	var max_hp := db.config.house_max_hp
	if MatchConfig.house_damage_stage(max_hp, max_hp) != 0:
		return "full HP should be damage stage 0"
	if MatchConfig.house_damage_stage(max_hp * 0.751, max_hp) != 0:
		return "HP just above 75% should stay stage 0"
	if MatchConfig.house_damage_stage(max_hp * 0.75, max_hp) != 1:
		return "HP at 75% should be stage 1"
	if MatchConfig.house_damage_stage(max_hp * 0.50, max_hp) != 2:
		return "HP at 50% should be stage 2"
	if MatchConfig.house_damage_stage(max_hp * 0.25, max_hp) != 3:
		return "HP at 25% should be stage 3"
	if MatchConfig.house_damage_stage(0.0, max_hp) != 3:
		return "empty HP should be stage 3"
	var env = EnvironmentScript.new()
	env.build(db.config)
	root.add_child(env)
	env.sync_house(max_hp, max_hp)
	if env.damage_stage() != 0:
		env.queue_free()
		return "intact house view is not stage 0"
	env.sync_house(max_hp * 0.24, max_hp)
	if env.damage_stage() != 3:
		env.queue_free()
		return "low-HP house view is not stage 3"
	env.queue_free()
	return ""


func _check_step_climbing(db: ContentDB) -> String:
	var config := db.config
	if absf(config.house_door_y - 456.0) > 0.01:
		return "door threshold drifted from 456 (%.1f)" % config.house_door_y
	if absf(config.house_contact_y(980.0) - config.house_door_y) > 0.01:
		return "steps contact is not the door threshold"
	if absf(config.house_contact_y(780.0) - config.house_wall_y) > 1.5 and config.house_contact_y(780.0) > config.house_shoulder_y + 0.1:
		return "wall contact left the shoulder/wall band (%.1f)" % config.house_contact_y(780.0)
	var wall_y := config.house_contact_y(780.0)
	if wall_y < config.house_wall_y - 0.1 or wall_y > config.attack_line_y + 0.1:
		return "flank contact %.1f is not on the wall/shoulder" % wall_y
	if absf(config.depth_scale(config.house_door_y) - config.depth_scale_far) > 0.001:
		return "door depth scale is not the far house scale"

	var gated := _fresh(db, 3)
	gated.defense_state["gate"] = {"owned": true, "hp": 160.0}
	var gate_walker := _walker(1, 980.0, config.spawn_y, 980.0)
	gated.enemies = [gate_walker]
	if not _await_attack(gated, gate_walker, 2400):
		return "gated walker never reached the gate"
	var gate_goal := DefenseLayout.gate_goal(config, 980.0, 0.0)
	if absf(gate_walker.y - gate_goal.y) > 1.5:
		return "gate up stopped at y=%.1f, wanted %.1f" % [gate_walker.y, gate_goal.y]
	if gate_walker.y < config.attack_line_y + 20.0:
		return "gate up let a walker onto the steps (y=%.1f)" % gate_walker.y

	var fenced := _fresh(db, 7)
	fenced.defense_state["gate"] = {"owned": true, "hp": 160.0}
	var flanker := _walker(8, 780.0, config.spawn_y, 780.0)
	fenced.enemies = [flanker]
	if not _await_attack(fenced, flanker, 2400):
		return "fenced flanker never reached the side fence"
	var flank_goal := DefenseLayout.gate_goal(config, 780.0, 0.0)
	if absf(flanker.x - 780.0) > 1.5 or absf(flanker.y - flank_goal.y) > 1.5:
		return "fenced flanker stopped at (%.1f, %.1f), fence is (%.1f, %.1f)" % [flanker.x, flanker.y, 780.0, flank_goal.y]
	if flanker.y < config.house_wall_y + 20.0:
		return "fenced flanker walked through the side fence (y=%.1f)" % flanker.y

	var open := _fresh(db, 4)
	var climber := _walker(2, 980.0, config.spawn_y, 980.0)
	open.enemies = [climber]
	if not _await_attack(open, climber, 2400):
		return "open-gate climber never reached the door"
	if absf(climber.y - config.house_door_y) > 1.5:
		return "no-gate climber stopped at y=%.1f, door is %.1f" % [climber.y, config.house_door_y]
	if climber.y > config.attack_line_y - 20.0:
		return "no-gate climber stayed at the bottom of the steps (y=%.1f)" % climber.y
	if int(climber.y) >= int(config.attack_line_y):
		return "climber z-sort y %.1f did not rise above the step front" % climber.y

	var flank := _fresh(db, 5)
	var wall := _walker(3, 780.0, config.spawn_y, 780.0)
	flank.enemies = [wall]
	if not _await_attack(flank, wall, 2400):
		return "wall walker never reached the house"
	var want_wall := config.house_contact_y(780.0)
	if absf(wall.y - want_wall) > 1.5:
		return "wall walker stopped at y=%.1f, wanted %.1f" % [wall.y, want_wall]
	if wall.y < config.house_wall_y - 1.0:
		return "wall walker clipped through the house wall (y=%.1f)" % wall.y

	var ranged := _fresh(db, 6)
	var banshee_data: EnemyData = db.enemies["banshee"]
	var banshee := _walker(4, 980.0, config.spawn_y, 980.0)
	banshee.type_id = "banshee"
	ranged.enemies = [banshee]
	if not _await_attack(ranged, banshee, 2400):
		return "banshee never reached attack range"
	var want_range := config.house_door_y + banshee_data.attack_range
	if absf(banshee.y - want_range) > 1.5:
		return "banshee stopped at y=%.1f, wanted door+range %.1f" % [banshee.y, want_range]
	return ""


func _check_house_view(db: ContentDB) -> String:
	var mansion := load("res://assets/art/mansion_v2.png") as Texture2D
	if mansion == null or mansion.get_width() != 980 or mansion.get_height() != 963:
		return "mansion_v2.png is missing or the wrong size"
	var env = EnvironmentScript.new()
	env.build(db.config)
	root.add_child(env)
	if env.mansion == null or env.mansion.texture == null:
		env.queue_free()
		return "environment did not load the mansion sprite"
	if str(env.mansion.texture.resource_path).find("mansion_v2.png") < 0:
		env.queue_free()
		return "environment is not using mansion_v2.png"
	var fitted := db.config.mansion_display_height / 963.0
	if absf(env.mansion.scale.x - fitted) > 0.0001:
		env.queue_free()
		return "mansion scale drifted from %.6f" % fitted
	if absf(env.mansion.position.x - db.config.mansion_center_x) > 0.01 or absf(env.mansion.position.y - db.config.mansion_bottom_y) > 0.01:
		env.queue_free()
		return "mansion origin drifted"
	if env.mansion.get_child_count() < 7:
		env.queue_free()
		return "house overlays were not parented to the mansion"
	var lights := 0
	var damage := 0
	for child in env.mansion.get_children():
		if child is Sprite2D:
			var sprite := child as Sprite2D
			if sprite.z_index == 1:
				lights += 1
			elif sprite.z_index == 2:
				damage += 1
	if lights < 4:
		env.queue_free()
		return "expected 4 light overlays, found %d" % lights
	if damage < 3:
		env.queue_free()
		return "expected 3 damage overlays, found %d" % damage
	env.hurt()
	env._process(0.016)
	if env.mansion.modulate.is_equal_approx(Color.WHITE):
		env.queue_free()
		return "house hit flash did not tint the mansion"
	env.queue_free()
	return ""


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.players[0].weapon_id = ""
	sim.house_hp = db.config.house_max_hp
	return sim


func _walker(id: int, x: float, y: float, slot_x: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = "regular_zombie"
	foe.x = x
	foe.y = y
	foe.hp = 5000.0
	foe.slot_x = slot_x
	foe.attacking = false
	return foe


func _await_attack(sim: GameSimulation, foe: EnemyState, limit: int) -> bool:
	var guard := 0
	while not foe.attacking and guard < limit:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	return foe.attacking
