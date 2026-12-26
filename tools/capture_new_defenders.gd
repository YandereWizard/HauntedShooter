extends Node

## Stills of Sister Agnes, Barnaby Wick, the selector, and both hero abilities.
##   godot --path . --resolution 1920x1080 res://tools/capture_new_defenders.tscn

const STEP := 1.0 / 60.0


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _menu()
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	if packed == null:
		push_error("could not open the battlefield")
		get_tree().quit(1)
		return
	Net.solo_skin = 4
	var field := packed.instantiate()
	add_child(field)
	await get_tree().process_frame
	await get_tree().process_frame
	if field == null or field.sim == null:
		push_error("battlefield did not start")
		get_tree().quit(1)
		return
	field.sim.players[0].skin = 4
	field.sim.command_pick(field.sim.players[0].id, "belfry_toll")
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _present(field)
	await _save("ability_picker_belfry_briar")
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	field.sim.command_pick_ready(field.sim.players[0].id)
	for _i in 12:
		await get_tree().process_frame
	_hold(field)
	field.sim.players[0].skin = 4
	field.sim.players[0].ability_id = "belfry_toll"
	field.sim.players[0].ability_charge = AbilityRules.charge_cost(field.sim, field.sim.players[0])
	_crowd(field)
	await _present(field)
	await _save("sister_agnes_in_match")
	await _save_roof("sister_agnes_roof_close", field)
	if not field.sim.command_cast(field.sim.players[0].id):
		push_error("belfry toll did not cast")
		get_tree().quit(1)
		return
	for _i in 22:
		field.sim.tick(STEP)
		await get_tree().process_frame
	await _present(field)
	await _save("belfry_toll_shockwave")
	field.sim.players[0].skin = 5
	field.sim.players[0].ability_id = "grave_briar"
	field.sim.players[0].ability_charge = AbilityRules.charge_cost(field.sim, field.sim.players[0])
	field.sim.bells.clear()
	_crowd(field)
	await _present(field)
	await _save("barnaby_wick_in_match")
	await _save_roof("barnaby_wick_roof_close", field)
	if not field.sim.command_cast(field.sim.players[0].id):
		push_error("grave briar did not cast")
		get_tree().quit(1)
		return
	var flew := 0
	while field.sim.briars.is_empty() and flew < 90:
		field.sim.tick(STEP)
		flew += 1
		await get_tree().process_frame
	for _i in 8:
		field.sim.tick(STEP)
		await get_tree().process_frame
	await _present(field)
	await _save("grave_briar_snare")
	print("NEW_DEFENDER_CAPTURE_DONE bells=", field.sim.bells.size(), " briars=", field.sim.briars.size(), " enemies=", field.sim.enemies.size())
	get_tree().quit(0)


func _menu() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := packed.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	Net.solo_skin = 4
	if menu.has_method("_show_title"):
		menu._show_title()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _save("menu_sister_agnes_selected")
	Net.solo_skin = 5
	if menu.has_method("_show_title"):
		menu._show_title()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _save("menu_barnaby_wick_selected")
	menu.queue_free()
	await get_tree().process_frame


func _hold(field: Node) -> void:
	field.set_process(false)
	field._capturing = true
	field.sim.set_menu_hold(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.house_hp = field.sim.house_max()


func _crowd(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	field.sim.enemies.clear()
	var y: float = field.sim.config.attack_line_y + 180.0
	for i in 6:
		var foe := EnemyState.new()
		foe.id = i + 1
		foe.type_id = "regular_zombie" if i < 4 else ("banshee" if i == 4 else "rindwalker")
		foe.x = player.x - 90.0 + float(i) * 36.0
		foe.y = y + float(i % 2) * 10.0
		foe.hp = 400.0
		foe.slot_x = foe.x
		foe.attack_timer = 30.0
		if foe.type_id == "rindwalker":
			Rindwalker.arm(field.sim, foe)
		if foe.type_id == "banshee":
			foe.shriek_windup = 0.7
		field.sim.enemies.append(foe)
	player.priority_enemy_id = 1
	player.priority_time = 4.0
	player.cooldown = 100.0
	player.x = (field.sim.config.walk_x_min + field.sim.config.walk_x_max) * 0.5


func _present(field: Node) -> void:
	if field.has_method("_sync_views"):
		field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	if field._ability_ground != null:
		field._ability_ground.queue_redraw()
	if field._ability_air != null:
		field._ability_air.queue_redraw()
	await get_tree().process_frame
	if field.has_method("_sync_views"):
		field._sync_views()
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var artifact := "/opt/cursor/artifacts/%s.png" % name
	var err := image.save_png(artifact)
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err)


func _save_roof(name: String, field: Node) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var player: PlayerState = field.sim.players[0]
	var feet := int(field.sim.config.player_feet_y)
	var height := int(field.sim.config.player_height)
	var left := clampi(int(player.x) - 90, 0, image.get_width() - 1)
	var top := clampi(feet - height - 36, 0, image.get_height() - 1)
	var width := mini(180, image.get_width() - left)
	var crop_h := mini(height + 56, image.get_height() - top)
	var crop := image.get_region(Rect2i(left, top, width, crop_h))
	crop.resize(width * 4, crop_h * 4, Image.INTERPOLATE_NEAREST)
	var artifact := "/opt/cursor/artifacts/%s.png" % name
	var err := crop.save_png(artifact)
	print("shot ", name, " ", crop.get_width(), "x", crop.get_height(), " err=", err)
