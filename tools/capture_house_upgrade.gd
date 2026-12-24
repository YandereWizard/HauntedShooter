extends Node

## Stages the upgraded house and saves 1920x1080 shots.
##   godot --path . --resolution 1920x1080 res://tools/capture_house_upgrade.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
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
	_ready_match(field, 2)
	for _i in 10:
		await get_tree().process_frame
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	_disarm(field)

	await _shot_intact(field)
	await _save(field, "house_intact_balcony")
	await _shot_low_hp_steps(field)
	await _save(field, "house_low_hp_porch_climb")
	await _shot_gate_boards(field)
	await _save(field, "house_fence_intact")
	await _shot_fence_damaged(field)
	await _save(field, "house_fence_damaged")
	await _shot_fence_broken(field)
	await _save(field, "house_fence_broken_climb")
	print("HOUSE_CAPTURE_DONE")
	get_tree().quit(0)


func _ready_match(field: Node, player_count: int) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, player_count, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)


func _disarm(field: Node) -> void:
	for player in field.sim.players:
		player.cooldown = 100.0
		player.weapon_id = ""


func _clear_defs(field: Node) -> void:
	field.sim.defense_state["gate"] = {"owned": false, "hp": 0.0}
	field.sim.defense_state["boards"] = {"owned": false, "hp": 0.0}
	for survivor in field.sim.survivors:
		survivor.owned = false
	field.sim.enemies.clear()
	field.sim.projectiles.clear()


func _shot_intact(field: Node) -> void:
	_clear_defs(field)
	field.sim.house_hp = field.sim.house_max()
	field.sim.wave_index = 0
	_sync(field)
	await _settle()


func _shot_low_hp_steps(field: Node) -> void:
	_clear_defs(field)
	field.sim.house_hp = field.sim.house_max() * 0.22
	var door: float = field.sim.config.house_door_y
	_add(field, 1, "regular_zombie", 930.0, door, true)
	_add(field, 2, "heavy_zombie", 1000.0, door + 2.0, true)
	_add(field, 3, "regular_zombie", 960.0, 478.0, false)
	_add(field, 4, "fast_skeleton", 1048.0, 492.0, false)
	_add(field, 5, "regular_zombie", 780.0, field.sim.config.house_contact_y(780.0), true)
	_add(field, 6, "ghoul", 1160.0, field.sim.config.house_contact_y(1160.0), true)
	_sync(field)
	await _settle()


func _shot_gate_boards(field: Node) -> void:
	_clear_defs(field)
	field.sim.house_hp = field.sim.house_max()
	field.sim.defense_state["gate"] = {"owned": true, "hp": 160.0}
	field.sim.defense_state["boards"] = {"owned": true, "hp": 140.0}
	for survivor in field.sim.survivors:
		survivor.owned = true
		survivor.buyer_id = 1
	var gate_y := DefenseLayout.gate_feet_y(field.sim.config)
	_add(field, 1, "regular_zombie", 900.0, gate_y, true)
	_add(field, 2, "heavy_zombie", 980.0, gate_y, true)
	_add(field, 3, "regular_zombie", 1050.0, gate_y + 4.0, true)
	_add(field, 4, "fast_skeleton", 940.0, gate_y + 36.0, false)
	_add(field, 5, "regular_zombie", 760.0, gate_y, true)
	_add(field, 6, "ghoul", 1188.0, gate_y, true)
	_add(field, 7, "heavy_zombie", 700.0, gate_y + 6.0, true)
	_sync(field)
	await _settle()


func _shot_fence_damaged(field: Node) -> void:
	_clear_defs(field)
	field.sim.house_hp = field.sim.house_max()
	field.sim.defense_state["gate"] = {"owned": true, "hp": 48.0}
	field.sim.defense_state["boards"] = {"owned": true, "hp": 140.0}
	for survivor in field.sim.survivors:
		survivor.owned = true
		survivor.buyer_id = 1
	var gate_y := DefenseLayout.gate_feet_y(field.sim.config)
	_add(field, 1, "regular_zombie", 930.0, gate_y, true)
	_add(field, 2, "heavy_zombie", 1000.0, gate_y, true)
	_add(field, 3, "regular_zombie", 760.0, gate_y, true)
	_add(field, 4, "ghoul", 1188.0, gate_y, true)
	_sync(field)
	await _settle()


func _shot_fence_broken(field: Node) -> void:
	_clear_defs(field)
	field.sim.house_hp = field.sim.house_max() * 0.22
	field.sim.defense_state["gate"] = {"owned": true, "hp": 0.0}
	var door: float = field.sim.config.house_door_y
	_add(field, 1, "regular_zombie", 930.0, door, true)
	_add(field, 2, "heavy_zombie", 1000.0, door + 2.0, true)
	_add(field, 3, "regular_zombie", 960.0, 478.0, false)
	_add(field, 4, "regular_zombie", 780.0, field.sim.config.house_contact_y(780.0), true)
	_add(field, 5, "ghoul", 1160.0, field.sim.config.house_contact_y(1160.0), true)
	_sync(field)
	await _settle()


func _add(field: Node, id: int, type_id: String, x: float, y: float, attacking: bool) -> void:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = 80.0
	foe.slot_x = x
	foe.attacking = attacking
	foe.swing = 0.42 if attacking else 0.0
	foe.attack_timer = 8.0
	field.sim.enemies.append(foe)


func _sync(field: Node) -> void:
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _settle() -> void:
	for _i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(field: Node, shot_name: String) -> void:
	_sync(field)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	var artifact := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var err := image.save_png(artifact)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", err, " path=", artifact)
