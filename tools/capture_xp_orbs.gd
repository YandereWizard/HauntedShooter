extends Node

## Stages small-mob and boss XP orb drops on the hill and saves 1920x1080 shots.
##   godot --path . --resolution 1920x1080 res://tools/capture_xp_orbs.tscn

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
	field._wisps.set_process(false)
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
		field.sim.players[0].x = 1100.0
	field._sync_views()
	field._hud.refresh(field.sim)

	await _drop_shot(field, "regular_zombie", 720.0, "xp_orbs_small")
	await _drop_shot(field, "grave_colossus", 1180.0, "xp_orbs_boss")
	print("XP_ORB_CAPTURE_DONE")
	get_tree().quit(0)


func _drop_shot(field: Node, type_id: String, x: float, shot_name: String) -> void:
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field._wisps.clear_flight()
	field._fx.clear()
	var y: float = field.sim.config.attack_line_y + 240.0
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = 8.0
	foe.slot_x = x
	field.sim.enemies.append(foe)
	if type_id == "grave_colossus":
		var small := EnemyState.new()
		small.id = 2
		small.type_id = "regular_zombie"
		small.x = 620.0
		small.y = y
		small.hp = 8.0
		small.slot_x = small.x
		field.sim.enemies.append(small)
	field._sync_views()
	await get_tree().process_frame
	field.sim.hurt_enemy(foe, 40.0, field.sim.players[0].id, Vector2(foe.x, foe.y))
	if type_id == "grave_colossus":
		var buddy: EnemyState = field.sim.enemies[1]
		field.sim.hurt_enemy(buddy, 40.0, field.sim.players[0].id, Vector2(buddy.x, buddy.y))
	var events: Array = field.sim.consume_events()
	field._apply_events(events, false, true)
	var kept: Array[EnemyState] = []
	for enemy in field.sim.enemies:
		if enemy.hp > 0.0:
			kept.append(enemy)
	field.sim.enemies = kept
	field._sync_views()
	field._hud.refresh(field.sim)
	print("orbs live=", field._wisps.count(), " tiers=", field._wisps.orb_tiers())
	# Step a fixed scatter window so the still shows orb size on the grass
	# before the magnet pull starts.
	for _i in 28:
		field._wisps._process(1.0 / 60.0)
		await get_tree().process_frame
	print("orbs after scatter=", field._wisps.count())
	await _save(shot_name)


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "/opt/cursor/artifacts/%s.png" % shot_name
	var save_err := image.save_png(path)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", save_err)
