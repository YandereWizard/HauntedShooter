extends Node

## Stages the new enemies beside the existing zombies and saves 1920x1080 shots.
##   godot --path . --resolution 1920x1080 res://tools/capture_new_enemies.tscn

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
	if field.sim.players.size() > 0:
		field.sim.players[0].cooldown = 100.0
		field.sim.players[0].weapon_id = ""
	field._sync_views()
	field._hud.refresh(field.sim)

	await _lineup(field, false)
	await _save("new_enemies_lineup")
	await _lineup(field, true)
	await _save("new_enemies_attack")
	await _walk_pair(field)
	await _save("new_enemies_walk")
	await _boss_death(field)
	await _save("grave_colossus_death")
	print("NEW_ENEMY_CAPTURE_DONE")
	get_tree().quit(0)

func _clear(field: Node) -> void:
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field._sync_views()

func _add(field: Node, id: int, type_id: String, x: float, y: float, attacking: bool) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = 80.0
	foe.slot_x = x
	foe.attacking = attacking
	foe.swing = 0.42 if attacking else 0.0
	field.sim.enemies.append(foe)
	return foe

func _lineup(field: Node, attacking: bool) -> void:
	_clear(field)
	var y: float = field.sim.config.attack_line_y + 210.0
	var roster: Array[String] = [
		"regular_zombie", "heavy_zombie", "crawler", "ghoul", "grave_brute", "troll", "grave_colossus",
	]
	var xs: Array[float] = [430.0, 620.0, 820.0, 1000.0, 1180.0, 1380.0, 1600.0]
	for i in roster.size():
		_add(field, i + 1, roster[i], xs[i], y + float(i % 2) * 8.0, attacking)
	field._sync_views()
	await get_tree().process_frame
	await get_tree().process_frame

func _walk_pair(field: Node) -> void:
	_clear(field)
	var y: float = field.sim.config.attack_line_y + 250.0
	var roster: Array[String] = ["regular_zombie", "heavy_zombie", "troll", "crawler", "ghoul", "grave_brute", "grave_colossus"]
	var xs: Array[float] = [400.0, 600.0, 820.0, 1040.0, 1220.0, 1400.0, 1600.0]
	for i in roster.size():
		_add(field, i + 1, roster[i], xs[i], y, false)
	field._sync_views()
	# Advance each view far enough to show the second walk frame.
	for id in field._enemy_views.keys():
		var view: EnemyView = field._enemy_views[id]
		view._travel = view._step_pixels() + 1.0
		view.sync(field.sim.enemies[int(id) - 1], field.sim, false, false)
	await get_tree().process_frame
	await get_tree().process_frame

func _boss_death(field: Node) -> void:
	_clear(field)
	var y: float = field.sim.config.attack_line_y + 230.0
	_add(field, 1, "regular_zombie", 620.0, y, false)
	_add(field, 2, "heavy_zombie", 820.0, y, false)
	var boss := _add(field, 3, "grave_colossus", 1180.0, y, false)
	boss.hp = 12.0
	field._sync_views()
	await get_tree().process_frame
	field.sim.hurt_enemy(boss, 40.0, field.sim.players[0].id, Vector2(boss.x, boss.y))
	var events: Array = field.sim.consume_events()
	field._apply_events(events, false, true)
	# Dead bodies stay in the sim until the next tick. Drop the standing boss
	# so the still shows the death frame beside the two zombies.
	var kept: Array[EnemyState] = []
	for enemy in field.sim.enemies:
		if enemy.hp > 0.0:
			kept.append(enemy)
	field.sim.enemies = kept
	field._sync_views()
	field._hud.refresh(field.sim)
	# Keep the corpse on screen for the still. The live body is already gone.
	var art: Dictionary = field._art.get_frames("grave_colossus")
	var death_frames: Array = art.get("death", [])
	if not death_frames.is_empty():
		var tex: Texture2D = death_frames[0]
		var shown: float = field.sim.body_height_of_id("grave_colossus", y)
		var walk: Array = art.get("walk", [])
		var fitted: float = shown / float(walk[0].get_height()) if not walk.is_empty() else 0.3
		field._fx.hold_death(tex, Vector2(boss.x, boss.y), fitted)
	field._sync_views()
	await get_tree().process_frame
	await get_tree().process_frame

func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://docs/screenshots/%s.png" % shot_name
	var save_err := image.save_png(ProjectSettings.globalize_path(path))
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", save_err)
