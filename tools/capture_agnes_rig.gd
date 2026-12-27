extends Node
## QA stills of Sister Agnes's modular IK rig.
##   godot --path . --resolution 1920x1080 res://tools/capture_agnes_rig.tscn

const OUT := "res://docs/screenshots"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute("/tmp/agnes_qa")
	var sheet_err := await _capture_sheet_poses()
	if sheet_err != "":
		push_error(sheet_err)
		get_tree().quit(1)
		return
	var compare_err := await _capture_compare_poses()
	if compare_err != "":
		push_error(compare_err)
		get_tree().quit(1)
		return
	var guns_err := await _capture_weapon_poses()
	if guns_err != "":
		push_error(guns_err)
		get_tree().quit(1)
		return
	var live_err := await _capture_rooftop()
	if live_err != "":
		push_error(live_err)
		get_tree().quit(1)
		return
	print("AGNES_RIG_CAPTURE_DONE")
	get_tree().quit(0)


func _capture_sheet_poses() -> String:
	var stage := _stage()
	var rig := _make_rig(stage, 280.0)
	var poses := [
		["front_idle", false, Vector2(250, 270), -1, "aim", 0],
		["front_walk", true, Vector2(250, 270), 3, "aim", 0],
		["side_idle", false, Vector2(520, 40), -1, "aim", 0],
		["side_walk", true, Vector2(520, 40), 4, "aim", 0],
		["back_idle", false, Vector2(0, -420), -1, "aim", 0],
		["back_walk", true, Vector2(0, -420), 2, "aim", 0],
		["aim_down_right", false, Vector2(360, 420), -1, "aim", 0],
		["aim_right", false, Vector2(620, 20), -1, "aim", 0],
		["aim_down_left", false, Vector2(-360, 420), -1, "aim", 0],
		["aim_up_back", false, Vector2(0, -520), -1, "aim", 0],
	]
	for row in poses:
		rig.present(bool(row[1]), rig.global_position + (row[2] as Vector2), true, 1.0, str(row[4]), int(row[5]), int(row[3]))
		await _save_pose("/tmp/agnes_qa/%s.png" % str(row[0]))
	stage.queue_free()
	await get_tree().process_frame
	return ""


func _capture_weapon_poses() -> String:
	var stage := _stage()
	var rig := _make_rig(stage, 260.0)
	var guns := [
		"starter_pistol", "revolver", "shotgun", "smg", "crossbow", "rifle", "blunderbuss",
		"tesla", "censer", "pumpkin", "organ", "chandelier", "phonograph", "toaster",
	]
	for id in guns:
		if not rig.use_attachment(id):
			stage.queue_free()
			return "%s did not attach for the weapon sheet" % id
		rig.present(false, rig.global_position + Vector2(620, 40), true, 1.0, "aim", 0, -1)
		await _save_pose("/tmp/agnes_qa/gun_%s_aim.png" % id)
		var reload_frame := mini(10, maxi(rig.gun_frame_count("reload") - 1, 0))
		rig.present(false, rig.global_position + Vector2(620, 40), true, 1.0, "reload", reload_frame, -1)
		await _save_pose("/tmp/agnes_qa/gun_%s_reload.png" % id)
		rig.clear_debris()
	stage.queue_free()
	await get_tree().process_frame
	return ""


func _capture_rooftop() -> String:
	Net.solo_skin = 4
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	if packed == null:
		return "could not open the battlefield"
	var field := packed.instantiate()
	add_child(field)
	await get_tree().process_frame
	await get_tree().process_frame
	if field == null or field.sim == null:
		return "battlefield did not start"
	field.set_process(false)
	field._capturing = true
	field.sim.set_menu_hold(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.players[0].skin = 4
	field.sim.command_pick(field.sim.players[0].id, "belfry_toll")
	field.sim.command_pick_ready(field.sim.players[0].id)
	for _i in 8:
		await get_tree().process_frame
	var player: PlayerState = field.sim.players[0]
	player.skin = 4
	player.weapon_id = "starter_pistol"
	player.cooldown = 0.0
	player.x = field.sim.config.walk_center()
	player.goal_x = player.x
	field.sim.enemies.clear()
	var y: float = field.sim.config.attack_line_y + 160.0
	for i in 5:
		var foe := EnemyState.new()
		foe.id = i + 1
		foe.type_id = "regular_zombie" if i < 3 else "banshee"
		foe.x = player.x - 80.0 + float(i) * 40.0
		foe.y = y + float(i % 2) * 12.0
		foe.hp = 400.0
		foe.slot_x = foe.x
		foe.attack_timer = 30.0
		field.sim.enemies.append(foe)
	# Down-right of the balcony so the front hold stays readable above the rail.
	player.priority_enemy_id = 5
	player.priority_time = 4.0
	var focus: EnemyState = field.sim.enemies[4]
	focus.x = player.x + 360.0
	focus.y = field.sim.config.attack_line_y + 40.0
	focus.slot_x = focus.x
	if field.has_method("_sync_views"):
		field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	await get_tree().process_frame
	if field.has_method("_sync_views"):
		field._sync_views()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.get_width() != 1920 or image.get_height() != 1080:
		image.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	image.save_png(ProjectSettings.globalize_path(OUT + "/agnes_rooftop_ingame.png"))
	print("shot agnes_rooftop_ingame ", image.get_width(), "x", image.get_height())
	field.queue_free()
	return ""


func _make_rig(stage: Node2D, height: float, scene_path: String = "res://assets/art/characters/agnes/agnes_rig.tscn") -> GothRig:
	var rig := (load(scene_path) as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	stage.add_child(rig)
	rig.fit(height)
	rig.position += Vector2(960, 780)
	rig.use_attachment("starter_pistol")
	return rig


func _capture_compare_poses() -> String:
	var stage := _stage()
	var poses := [
		["front_idle", false, Vector2(250, 270), -1],
		["side_idle", false, Vector2(520, 40), -1],
		["aim_right", false, Vector2(620, 20), -1],
	]
	for skin in [["goth", "res://assets/art/characters/goth/goth_rig.tscn"], ["agnes", "res://assets/art/characters/agnes/agnes_rig.tscn"]]:
		var rig := _make_rig(stage, 280.0, str(skin[1]))
		for row in poses:
			rig.present(bool(row[1]), rig.global_position + (row[2] as Vector2), true, 1.0, "aim", 0, int(row[3]))
			await _save_pose("/tmp/agnes_qa/%s_%s.png" % [str(skin[0]), str(row[0])])
		rig.queue_free()
		await get_tree().process_frame
	stage.queue_free()
	await get_tree().process_frame
	return ""


func _stage() -> Node2D:
	var stage := Node2D.new()
	add_child(stage)
	var layer := CanvasLayer.new()
	layer.layer = -1
	stage.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("1B2430")
	bg.size = Vector2(1920, 1080)
	layer.add_child(bg)
	return stage


func _save_pose(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
