extends Node

## Stages Rindwalkers on the hill beside the existing roster and saves stills.
##   godot --path . --resolution 1920x1080 res://tools/capture_rindwalker.tscn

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
	field.sim.house_hp = field.sim.house_max()
	field.sim.wave_index = 7
	if field.sim.players.size() > 0:
		field.sim.players[0].cooldown = 100.0
		field.sim.players[0].weapon_id = ""
	await _lineup(field, false)
	await _save("rindwalker_lineup")
	await _save("rindwalker_shelter")
	await _crack(field)
	await _save("rindwalker_shield_drop")
	await _lineup(field, true)
	await _save("rindwalker_lit")
	await _urgent(field)
	await _save("rindwalker_lit_urgent")
	await _combo(field)
	await _save("rindwalker_combo")
	print("RINDWALKER_CAPTURE_DONE")
	get_tree().quit(0)

func _add(field: Node, id: int, type_id: String, x: float, y: float, attacking: bool) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	foe.attacking = attacking
	foe.swing = 0.55 if attacking else 0.0
	var data: EnemyData = field.sim.enemy_defs.get(type_id)
	foe.hp = field.sim._spawn_hp(data, type_id) if data != null else 40.0
	if type_id == Rindwalker.ID:
		Rindwalker.arm(field.sim, foe)
	field.sim.enemies.append(foe)
	return foe

func _lineup(field: Node, lit: bool) -> void:
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.events.clear()
	if field._fx != null:
		field._fx.clear()
	var y: float = field.sim.config.attack_line_y + 220.0
	_add(field, 1, "regular_zombie", 520.0, y + 10.0, false)
	_add(field, 2, "heavy_zombie", 700.0, y, false)
	var pumpkin := _add(field, 3, "rindwalker", 920.0, y - 6.0, lit)
	_add(field, 4, "regular_zombie", 1040.0, y + 8.0, false)
	_add(field, 5, "grave_colossus", 1380.0, y - 4.0, false)
	if field._fx != null:
		field._fx.pin_muzzles = false
		field._fx.clear()
	if lit:
		field.sim.hurt_enemy(pumpkin, 80.0, field.sim.players[0].id, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
		pumpkin.lit_left = 3.4
		pumpkin.stun_left = 0.0
		field.sim.consume_events()
		if field._fx != null:
			field._fx.clear()
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame

func _crack(field: Node) -> void:
	var pumpkin: EnemyState = null
	for enemy in field.sim.enemies:
		if enemy.type_id == Rindwalker.ID:
			pumpkin = enemy
			break
	if pumpkin == null:
		return
	field.sim.hurt_enemy(pumpkin, 80.0, field.sim.players[0].id, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	pumpkin.stun_left = 0.0
	field._apply_events(field.sim.consume_events(), false)
	field._sync_views()
	field._hud.refresh(field.sim)
	if field._fx != null:
		field._fx.pin_muzzles = true
	await get_tree().process_frame
	await get_tree().process_frame

func _urgent(field: Node) -> void:
	for enemy in field.sim.enemies:
		if enemy.type_id == Rindwalker.ID:
			enemy.lit_left = 0.7
			enemy.stun_left = 0.0
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame

func _combo(field: Node) -> void:
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.events.clear()
	if field._fx != null:
		field._fx.clear()
	var y: float = field.sim.config.attack_line_y + 220.0
	var first := _add(field, 1, "rindwalker", 900.0, y - 4.0, false)
	var second := _add(field, 2, "rindwalker", 980.0, y - 2.0, false)
	_add(field, 3, "regular_zombie", 1080.0, y + 8.0, false)
	field.sim.hurt_enemy(first, 120.0, field.sim.players[0].id, Vector2(first.x, first.y), "starter_pistol")
	field.sim.hurt_enemy(second, 120.0, field.sim.players[0].id, Vector2(second.x, second.y), "starter_pistol")
	field.sim.consume_events()
	field.sim.hurt_enemy(second, 20.0, field.sim.players[0].id, Vector2(second.x, second.y), "rifle")
	field.sim.hurt_enemy(first, 80.0, field.sim.players[0].id, Vector2(first.x, first.y), "rifle")
	var burst_events: Array = []
	for event in field.sim.consume_events():
		if str(event.get("kind", "")) == "rind_burst" or str(event.get("kind", "")) == "died":
			burst_events.append(event)
	field._apply_events(burst_events, false)
	field._sync_views()
	field._hud.refresh(field.sim)
	if field._fx != null:
		field._fx.pin_muzzles = true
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
