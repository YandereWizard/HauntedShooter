extends Node

## QA sheet and rooftop stills for the three wacky guns.
##   godot --path . --resolution 1920x1080 res://tools/capture_wacky_weapons.tscn

const STEP := 1.0 / 60.0
const ARTIFACTS := "/opt/cursor/artifacts"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	await _qa_sheet()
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
	field.sim.command_pick(field.sim.players[0].id, "flask")
	field.sim.command_pick_ready(field.sim.players[0].id)
	for _i in 20:
		await get_tree().process_frame
	_hold(field)
	await _shot_gun(field, "chandelier", 1, "wacky_weapons_in_game_chandelier")
	await _shot_gun(field, "phonograph", 0, "wacky_weapons_in_game_phonograph")
	await _shot_gun(field, "toaster", 1, "wacky_weapons_in_game_toaster")
	print("WACKY_CAPTURE_DONE")
	get_tree().quit(0)


func _qa_sheet() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("1A1420")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var hold := load("res://assets/art/characters/holds/smg.png") as Texture2D
	var overlay := load("res://assets/art/characters/holds/smg_hands.png") as Texture2D
	if overlay == null:
		overlay = load(str(HoldBank.doc().get("types", {}).get("smg", {}).get("overlay", ""))) as Texture2D
	var guns := load("res://assets/art/characters/holds/guns.png") as Texture2D
	var poses := load("res://assets/art/characters/holds/wacky_poses.png") as Texture2D
	var kinds := ["chandelier", "phonograph", "toaster"]
	var labels := ["Cursed Chandelier", "Graveyard Phonograph", "Gargoyle Toaster-Cannon"]
	var poses_kind := ["idle", "fire", "reload"]
	var pose_names := ["idle", "recoil", "reload"]
	_label(root, "Wacky weapon QA  ·  defender scale, grip, recoil, reload, flash, projectile", Vector2(36.0, 12.0), 22)
	for i in 3:
		var row_y := 48.0 + float(i) * 320.0
		_label(root, labels[i], Vector2(28.0, row_y), 20)
		for p in 3:
			var origin := Vector2(28.0 + float(p) * 430.0, row_y + 28.0)
			_draw_hold(root, hold, overlay, guns, poses, kinds[i], poses_kind[p], origin, 168.0)
			_label(root, pose_names[p], origin + Vector2(8.0, 268.0), 16)
		var flash := load("res://assets/art/fx/flash_%s.png" % kinds[i]) as Texture2D
		var fx := load("res://assets/art/fx/fx_%s.png" % kinds[i]) as Texture2D
		var icon := load("res://assets/art/weapons/%s.png" % kinds[i]) as Texture2D
		_tex(root, flash, Rect2(1340.0, row_y + 36.0, 120.0, 120.0), Rect2())
		if fx != null:
			_tex(root, fx, Rect2(1472.0, row_y + 44.0, 96.0, 96.0), Rect2(0, 0, 256, 256))
			_tex(root, fx, Rect2(1576.0, row_y + 44.0, 96.0, 96.0), Rect2(256, 0, 256, 256))
			_tex(root, fx, Rect2(1680.0, row_y + 44.0, 96.0, 96.0), Rect2(512, 0, 256, 256))
		_tex(root, icon, Rect2(1340.0, row_y + 164.0, 200.0, 130.0), Rect2())
		_label(root, "flash / projectile / impact / shop icon", Vector2(1340.0, row_y + 292.0), 14)
	_label(root, "Defender 112px in match. SMG two-hand grip. Amber rim #F5B951. Guns drawn at the rooftop readable scale.", Vector2(36.0, 1036.0), 18)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png("%s/wacky_weapons_qa_sheet.png" % ARTIFACTS)
	print("shot wacky_weapons_qa_sheet ", image.get_width(), "x", image.get_height(), " err=", err, " hold=", hold != null, " guns=", guns != null)
	layer.queue_free()
	await get_tree().process_frame


func _draw_puddle_swatch(root: Control, at: Vector2, radius: float) -> void:
	var blot := ColorRect.new()
	blot.color = Color(0.94, 0.90, 0.82, 0.85)
	blot.position = at - Vector2(radius, radius * 0.55)
	blot.size = Vector2(radius * 2.0, radius * 1.1)
	root.add_child(blot)


func _draw_hold(root: Control, hold: Texture2D, overlay: Texture2D, guns: Texture2D, poses: Texture2D, weapon_id: String, kind: String, origin: Vector2, body_px: float) -> void:
	var index := HoldBank.clip_index(kind)
	var cell := HoldBank.cell()
	var feet_y := float(HoldBank.doc().get("feet_y", 944))
	var stand_top := float(HoldBank.doc().get("stand_top", 88))
	var scale := body_px / maxf(feet_y - stand_top, 1.0)
	var body_size := cell * scale
	var body_pos := origin + Vector2(8.0, 4.0)
	_tex(root, hold, Rect2(body_pos, body_size), Rect2(index * cell.x, 0.0, cell.x, cell.y))
	var spec := HoldBank.gun_spec(weapon_id)
	var pose := HoldBank.frame_pose("smg", index)
	if spec.is_empty() or pose.is_empty():
		return
	var grip := Vector2(float(spec["grip"][0]), float(spec["grip"][1]))
	var aim: Array = pose.get("grip", [0, 0])
	var angle := deg_to_rad(float(pose.get("angle", 0.0)))
	var gun_tex := guns
	var gun_origin: Array = spec.get("origin", [0, 0])
	if poses != null and (kind == "fire" or kind == "reload"):
		gun_tex = poses
		var col := 0 if weapon_id == "chandelier" else (1 if weapon_id == "phonograph" else 2)
		gun_origin = [col * 512, 0 if kind == "fire" else 256]
	var gun_cell := HoldBank.gun_cell()
	var gun_scale := float(spec.get("scale", 1.0))
	var anchor := HoldBank.anchor_x("smg", index)
	var at := Vector2(float(aim[0]) - anchor, float(aim[1]) - feet_y)
	var feet := body_pos + Vector2(cell.x * scale * 0.5, feet_y * scale)
	var gun_pos := feet + at * scale
	var gun := TextureRect.new()
	gun.texture = gun_tex
	gun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gun.stretch_mode = TextureRect.STRETCH_SCALE
	gun.size = gun_cell * scale * gun_scale
	gun.pivot_offset = grip * scale * gun_scale
	gun.position = gun_pos - grip * scale * gun_scale
	gun.rotation = angle
	if gun_tex != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = gun_tex
		atlas.region = Rect2(float(gun_origin[0]), float(gun_origin[1]), gun_cell.x, gun_cell.y)
		gun.texture = atlas
	root.add_child(gun)
	if kind == "fire":
		var flash := load("res://assets/art/fx/flash_%s.png" % weapon_id) as Texture2D
		var muzzle := Vector2(float(spec["muzzle"][0]), float(spec["muzzle"][1]))
		var barrel := (muzzle - grip).rotated(angle)
		var flash_size := Vector2(256.0, 256.0) * scale * gun_scale
		_tex(root, flash, Rect2(gun_pos + barrel * scale * gun_scale - Vector2(40.0, 128.0) * scale * gun_scale, flash_size), Rect2())
	_tex(root, overlay, Rect2(body_pos, body_size), Rect2(index * cell.x, 0.0, cell.x, cell.y))


func _tex(root: Control, tex: Texture2D, dest: Rect2, region: Rect2) -> void:
	if tex == null:
		return
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.position = dest.position
	node.size = dest.size
	if region.size.x > 0.0:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = region
		node.texture = atlas
	else:
		node.texture = tex
	root.add_child(node)


func _label(root: Control, text: String, at: Vector2, size: int) -> void:
	var lab := Label.new()
	lab.text = text
	lab.position = at
	lab.add_theme_font_size_override("font_size", size)
	lab.add_theme_color_override("font_color", Color("F5B951"))
	root.add_child(lab)


func _hold(field: Node) -> void:
	field.set_process(false)
	field._capturing = true
	field.sim.set_menu_hold(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.house_hp = field.sim.house_max()
	field.sim.wave_index = 12


func _crowd(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	field.sim.enemies.clear()
	var y: float = field.sim.config.attack_line_y + 150.0
	for i in 6:
		var foe := EnemyState.new()
		foe.id = i + 1
		foe.type_id = "regular_zombie"
		foe.x = player.x - 80.0 + float(i) * 34.0
		foe.y = y + float(i % 2) * 16.0
		foe.hp = 400.0
		foe.slot_x = foe.x
		foe.attack_timer = 30.0
		field.sim.enemies.append(foe)
	field.sim.next_enemy_id = 7
	player.priority_enemy_id = 1
	player.priority_time = 6.0
	player.x = (field.sim.config.walk_x_min + field.sim.config.walk_x_max) * 0.5


func _arm(field: Node, weapon_id: String, ranks: int) -> void:
	var player: PlayerState = field.sim.players[0]
	player.owned_weapons = ["starter_pistol", weapon_id]
	player.loadout = [weapon_id, "starter_pistol"]
	player.weapon_id = weapon_id
	player.active_slot = 0
	player.gun_ranks.clear()
	for rank in range(1, ranks + 1):
		player.gun_ranks["%s_r%d" % [weapon_id, rank]] = 1
	player.ammo = 8
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.swap_left = 0.0


func _present(field: Node) -> void:
	if field.has_method("_sync_views"):
		field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	if field._wacky != null:
		field._wacky.queue_redraw()
	await get_tree().process_frame
	if field.has_method("_sync_views"):
		field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	if field._wacky != null:
		field._wacky.queue_redraw()
	await RenderingServer.frame_post_draw


func _frame_roof(field: Node, player: PlayerState) -> void:
	if field._world == null:
		return
	# Keep the balcony at the top of the frame so the defender and gun stay visible.
	var zoom := 1.42
	field._world.scale = Vector2(zoom, zoom)
	field._world.position = Vector2(960.0 - player.x * zoom, 0.0)


func _shot_gun(field: Node, weapon_id: String, ranks: int, name: String) -> void:
	_hold(field)
	_arm(field, weapon_id, ranks)
	_crowd(field)
	WackyGuns.reset(field.sim)
	var player: PlayerState = field.sim.players[0]
	player.cooldown = 0.0
	var waited := 0
	while waited < 160:
		field.sim.tick(STEP)
		waited += 1
		var ready := false
		if weapon_id == "chandelier":
			ready = not field.sim.wacky_state.get("orbs", []).is_empty() and not field.sim.wacky_state.get("puddles", []).is_empty()
		elif weapon_id == "phonograph":
			for disc in field.sim.wacky_state.get("discs", []):
				var y := float(disc.get("y", 0.0))
				if y >= field.sim.config.attack_line_y + 20.0:
					ready = true
		else:
			var ding := false
			for flash in field.sim.wacky_state.get("flashes", []):
				if str(flash.get("kind", "")) == "ding":
					ding = true
			var stuck_low := false
			for slug in field.sim.wacky_state.get("slugs", []):
				if bool(slug.get("stuck", false)) and float(slug.get("y", 0.0)) >= field.sim.config.attack_line_y:
					stuck_low = true
			ready = ding or stuck_low
		if ready:
			break
		await get_tree().process_frame
	# Hold the fire pose and muzzle flash for the still.
	var weapon: WeaponData = field.sim.weapons.get(weapon_id)
	var interval := 1.0 / maxf(weapon.shots_per_second if weapon != null else 1.0, 0.01)
	player.cooldown = interval * 0.92
	_frame_roof(field, player)
	await _present(field)
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png("%s/%s.png" % [ARTIFACTS, name])
	print("shot ", name, " weapon=", player.weapon_id, " orbs=", field.sim.wacky_state.get("orbs", []).size(), " puddles=", field.sim.wacky_state.get("puddles", []).size(), " discs=", field.sim.wacky_state.get("discs", []).size(), " slugs=", field.sim.wacky_state.get("slugs", []).size(), " flashes=", field.sim.wacky_state.get("flashes", []).size(), " err=", err)
	if field._world != null:
		field._world.scale = Vector2.ONE
		field._world.position = Vector2.ZERO
