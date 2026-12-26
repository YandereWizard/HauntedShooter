extends Node

## Chapel stills for The Choirless Bishop: phase 1 aura/notes and phase 2 core.
##   godot --path . --resolution 1920x1080 res://tools/capture_choirless_bishop.tscn


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var net := get_tree().root.get_node_or_null("Net")
	if net != null and net.has_method("set_stage"):
		net.set_stage("cemetery")
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	if packed == null:
		push_error("could not open the battlefield")
		get_tree().quit(1)
		return
	var field := packed.instantiate()
	add_child(field)
	await get_tree().process_frame
	await get_tree().process_frame
	if field == null or field.sim == null:
		push_error("battlefield did not start")
		get_tree().quit(1)
		return
	if field.sim.players.size() > 0:
		field.sim.command_pick(field.sim.players[0].id, "flask")
		field.sim.command_pick_ready(field.sim.players[0].id)
	for _i in 8:
		await get_tree().process_frame
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.bishop_notes.clear()
	field.sim.house_hp = field.sim.house_max()
	field.sim.wave_index = 19
	field.sim.configure_run([], "cemetery")
	if field._environment != null:
		var cemetery := StageCatalog.by_id("cemetery")
		field._environment.build(field._db.config, cemetery)
	if field._defenses != null:
		field._defenses.build(field._db.config, StageCatalog.by_id("cemetery"))
	if field.sim.players.size() > 0:
		field.sim.players[0].cooldown = 100.0
		field.sim.players[0].weapon_id = ""
	await _phase1(field)
	await _save("choirless_bishop_phase1")
	await _phase2(field)
	await _save("choirless_bishop_phase2")
	print("CHOIRLESS_BISHOP_CAPTURE_DONE")
	get_tree().quit(0)


func _add(field: Node, id: int, type_id: String, x: float, y: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	var data: EnemyData = field.sim.enemy_defs.get(type_id)
	foe.hp = field.sim._spawn_hp(data, type_id) if data != null else 40.0
	if type_id == Rindwalker.ID:
		Rindwalker.arm(field.sim, foe)
	if type_id == ChoirlessBishop.ID:
		ChoirlessBishop.arm(field.sim, foe)
	field.sim.enemies.append(foe)
	return foe


func _phase1(field: Node) -> void:
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.bishop_notes.clear()
	field.sim.events.clear()
	var y: float = field.sim.config.attack_line_y + 330.0
	var bishop := _add(field, 1, "choirless_bishop", 980.0, y)
	_add(field, 2, "fast_skeleton", 860.0, y + 16.0)
	_add(field, 3, "fast_skeleton", 1100.0, y + 18.0)
	_add(field, 4, "regular_zombie", 980.0, y + 70.0)
	bishop.bishop_windup = 0.9
	bishop.swing = 0.9
	bishop.attacking = true
	for i in 3:
		field.sim.bishop_notes.append({
			"id": i + 1,
			"x": 900.0 + float(i) * 80.0,
			"y": y - 150.0 - float(i) * 12.0,
			"vx": -10.0 + float(i) * 10.0,
			"vy": -148.0,
			"hp": 18.0,
			"damage": 11.0,
			"owner_id": bishop.id,
		})
	ChoirlessBishop.tick(field.sim, 0.016)
	field.sim.consume_events()
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame


func _phase2(field: Node) -> void:
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.bishop_notes.clear()
	field.sim.events.clear()
	var y: float = field.sim.config.attack_line_y + 220.0
	var bishop := _add(field, 1, "choirless_bishop", 980.0, y)
	bishop.hp = field.sim._enemy_health_cap(bishop) * 0.42
	bishop.bishop_phase = 2
	_add(field, 2, "rindwalker", 860.0, y + 20.0)
	_add(field, 3, "fast_skeleton", 1104.0, y + 14.0)
	for i in 5:
		field.sim.bishop_notes.append({
			"id": 10 + i,
			"x": 860.0 + float(i) * 60.0,
			"y": y - 130.0 - absf(float(i) - 2.0) * 10.0,
			"vx": -40.0 + float(i) * 20.0,
			"vy": -148.0,
			"hp": 18.0,
			"damage": 11.0,
			"owner_id": bishop.id,
		})
	ChoirlessBishop.tick(field.sim, 0.016)
	field.sim.consume_events()
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var path := "/opt/cursor/artifacts/%s.png" % shot_name
	var save_err := image.save_png(path)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", save_err, " path=", path)
