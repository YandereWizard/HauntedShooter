extends SceneTree
## The goth rig faces, walks, fires, and reloads from the simulation.
## Pistol, revolver, sawed-off, SMG, pump, and crossbow each have a sheet.
## Guns without one stay on the hold sheets, and the survivor toggle still wins.


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var rig := (load("res://assets/art/characters/goth/goth_rig.tscn") as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	var host := Node2D.new()
	root.add_child(host)
	host.add_child(rig)
	var bound := _check_arsenal(rig, host)
	if bound != "":
		push_error(bound)
		quit(1)
		return
	if not rig.use_attachment("starter_pistol"):
		push_error("pistol attachment did not bind")
		quit(1)
		return
	for anim in ["front_idle", "front_walk", "back_idle", "back_walk", "side_idle", "side_walk"]:
		if rig.body.sprite_frames.get_frame_count(anim) != 8:
			push_error("%s is not 8 frames" % anim)
			quit(1)
			return
	if rig.gun_frame_count("aim") != 8 or rig.gun_frame_count("shoot") != 10 or rig.gun_frame_count("reload") != 23:
		push_error("gun clips are not aim 8 / shoot 10 / reload 23")
		quit(1)
		return
	rig.fit(112.0)
	if not is_equal_approx(rig.scale.y, 112.0 / GothRig.ART_HEIGHT):
		push_error("scale is not the balcony height")
		quit(1)
		return
	var sole := rig.position.y + GothRig.SOLE_FROM_CENTER * rig.scale.y
	if absf(sole) > 0.05:
		push_error("sole left the deck by %s" % sole)
		quit(1)
		return
	# Straight down the hill, hard right, hard left.
	var down := host.position + Vector2(0, 400)
	rig.present(false, down, true, 1.0, "aim", -1, -1)
	if rig.facing != "front" or String(rig.body.animation) != "front_idle":
		push_error("a target below her did not face front (%s %s)" % [rig.facing, rig.body.animation])
		quit(1)
		return
	var right := host.position + Vector2(500, 40)
	rig.present(false, right, true, 1.0, "aim", -1, -1)
	if rig.facing != "side" or rig.is_facing_left() or rig.body.flip_h:
		push_error("a target to the right did not show her right side")
		quit(1)
		return
	var left := host.position + Vector2(-500, 40)
	rig.present(true, left, true, -1.0, "aim", -1, 3)
	if rig.facing != "side" or not rig.is_facing_left() or not rig.body.flip_h or String(rig.body.animation) != "side_walk" or rig.body.frame != 3:
		push_error("walking left failed facing=%s left=%s flip=%s anim=%s frame=%s" % [rig.facing, rig.is_facing_left(), rig.body.flip_h, rig.body.animation, rig.body.frame])
		quit(1)
		return
	if rig.hand_gap > 0.75 or rig.fore_ratio > 1.32 or rig.fore_ratio < 0.8:
		push_error("left walk arms left the gun (gap %s reach %s)" % [rig.hand_gap, rig.fore_ratio])
		quit(1)
		return
	# Hands stay on the pistol through the flash and the reload.
	for frame in rig.gun_frame_count("shoot"):
		rig.present(false, down, true, 1.0, "shoot", frame, -1)
		if String(rig.gun.animation) != "shoot" or rig.gun.frame != frame:
			push_error("shoot frame %s did not hold" % frame)
			quit(1)
			return
		if rig.hand_gap > 0.75 or rig.fore_ratio > 1.32:
			push_error("shoot frame %s gap %s reach %s" % [frame, rig.hand_gap, rig.fore_ratio])
			quit(1)
			return
		if frame == GothRig.FLASH_FRAME:
			var muzzle := rig.muzzle.global_position
			var pivot := rig.gun_pivot.global_position
			var along := (muzzle - pivot).length()
			if along < 20.0:
				push_error("flash muzzle is not out on the barrel (%s)" % along)
				quit(1)
				return
	for frame in rig.gun_frame_count("reload"):
		rig.present(false, down, true, 1.0, "reload", frame, 0)
		if rig.facing != "front" or String(rig.gun.animation) != "reload" or rig.gun.frame != frame:
			push_error("reload frame %s did not hold" % frame)
			quit(1)
			return
		if rig.hand_gap > 1.5 or rig.fore_ratio > 1.32:
			push_error("reload frame %s gap %s reach %s" % [frame, rig.hand_gap, rig.fore_ratio])
			quit(1)
			return
		if frame >= 8 and frame <= 11 and (rig.held_item() != "pmag" or not rig.sup_held.visible):
			push_error("pistol reload frame %s lost the magazine (%s)" % [frame, rig.held_item()])
			quit(1)
			return
	# Front draw order: hands over the gun, gun over the arms.
	if rig.grip_hand.z_index <= rig.gun_pivot.z_index or rig.gun_pivot.z_index <= rig.grip_upper.z_index:
		push_error("front draw order put the gun in the wrong layer")
		quit(1)
		return
	rig.clear_debris()
	if rig.debris_count() != 0 or _debris_nodes(host) != 0:
		push_error("clearing the rig left %s debris nodes" % _debris_nodes(host))
		quit(1)
		return
	rig.free()
	var db := ContentDB.load_default()
	var view_error := _check_view(db)
	if view_error != "":
		push_error(view_error)
		quit(1)
		return
	var bullet_error := _check_bullet_origin()
	if bullet_error != "":
		push_error(bullet_error)
		quit(1)
		return
	print("GOTH_RIG_TEST_OK")
	quit(0)


func _check_arsenal(rig: GothRig, host: Node2D) -> String:
	var data = load("res://assets/art/characters/goth/goth_rig_data.gd")
	var constants: Dictionary = data.get_script_constant_map()
	if constants.has("STATS"):
		return "goth rig data still carries the example STATS"
	if int(constants.get("SHOT_FRAME", -1)) != GothRig.FLASH_FRAME:
		return "flash frame drifted from the art"
	for id in ["starter_pistol", "pistol", "revolver", "shotgun", "sawed_off", "smg", "pump", "crossbow"]:
		if not GothRig.supports(id) or GothRig.sheet_for(id) == "":
			return "%s is missing an attachment" % id
	for id in ["rifle", "blunderbuss", "tesla", "censer", "pumpkin", "organ"]:
		if GothRig.supports(id):
			return "%s should keep its hold sheet" % id
	var db := ContentDB.load_default()
	var balance := {
		"starter_pistol": [8, 2.3, 24.0],
		"revolver": [6, 2.2, 54.0],
		"shotgun": [2, 2.6, 20.0],
		"smg": [28, 1.8, 10.0],
		"crossbow": [1, 1.6, 150.0],
	}
	for id in balance.keys():
		var weapon: WeaponData = db.weapons[id]
		var want: Array = balance[id]
		if weapon.magazine_size != int(want[0]) or not is_equal_approx(weapon.reload_seconds, float(want[1])) or not is_equal_approx(weapon.damage, float(want[2])):
			return "%s stats changed (mag %s reload %s damage %s)" % [id, weapon.magazine_size, weapon.reload_seconds, weapon.damage]
	var muzzles: Dictionary = constants["MUZZLES"]
	var held_book: Dictionary = constants["HELD"]
	var guns := [
		["pistol", 8, 10, 23, "pmag", 1],
		["revolver", 8, 10, 21, "speedloader", 3],
		["sawed_off", 8, 10, 19, "shells2", 2],
		["smg", 8, 4, 23, "smgmag", 1],
		["pump", 8, 14, 21, "shell", 0],
		["crossbow", 8, 5, 17, "stake", 0],
	]
	var down := host.position + Vector2(0, 400)
	var right := host.position + Vector2(500, 40)
	var left := host.position + Vector2(-500, 40)
	for spec in guns:
		var sheet := str(spec[0])
		if not rig.use_attachment(sheet):
			return "%s did not attach" % sheet
		if rig.sheet_id() != sheet:
			return "%s switched onto %s" % [sheet, rig.sheet_id()]
		if rig.gun_frame_count("aim") != int(spec[1]) or rig.gun_frame_count("shoot") != int(spec[2]) or rig.gun_frame_count("reload") != int(spec[3]):
			return "%s clips are %s/%s/%s" % [sheet, rig.gun_frame_count("aim"), rig.gun_frame_count("shoot"), rig.gun_frame_count("reload")]
		var muzzle: Vector2 = muzzles[sheet]
		if rig.muzzle.position.distance_to(muzzle) > 0.05:
			return "%s muzzle is %s, art says %s" % [sheet, rig.muzzle.position, muzzle]
		# A straight-down aim does not clear the left latch. Park her on the right first.
		rig.present(false, host.position + Vector2(2000, 0), true, 1.0, "aim", 0, -1)
		var faces := [[down, "front", false], [right, "side", false], [left, "side", true]]
		for face in faces:
			var aim: Vector2 = face[0]
			var want_facing := str(face[1])
			var want_left: bool = face[2]
			rig.present(false, aim, true, 1.0, "aim", 0, -1)
			if rig.facing != want_facing or rig.is_facing_left() != want_left:
				return "%s aim facing %s left %s, wanted %s left %s" % [sheet, rig.facing, rig.is_facing_left(), want_facing, want_left]
			if rig.held_item() != "":
				return "%s aim was holding %s" % [sheet, rig.held_item()]
			var reach := _arm_reach(rig, aim, "shoot", int(spec[2]), held_book, sheet, "")
			if reach != "":
				return reach
			reach = _arm_reach(rig, aim, "reload", int(spec[3]), held_book, sheet, str(spec[4]))
			if reach != "":
				return reach
		var aligned := _muzzle_aligned(rig, host.position + Vector2(2000, 0), muzzle)
		if aligned != "":
			return "%s right %s" % [sheet, aligned]
		aligned = _muzzle_aligned(rig, host.position + Vector2(0, 2000), muzzle)
		if aligned != "":
			return "%s down %s" % [sheet, aligned]
		aligned = _muzzle_aligned(rig, host.position + Vector2(-2000, 0), muzzle)
		if aligned != "":
			return "%s left %s" % [sheet, aligned]
		if rig.sup_held.z_index <= rig.gun_pivot.z_index or rig.grip_hand.z_index <= rig.sup_held.z_index:
			return "%s held item is not between the gun and the grip hand" % sheet
		rig.clear_debris()
		for frame in rig.gun_frame_count("reload"):
			rig.present(false, down, true, 1.0, "reload", frame, -1)
		if rig.debris_count() != int(spec[5]):
			return "%s dropped %s shells, wanted %s" % [sheet, rig.debris_count(), spec[5]]
		rig.clear_debris()
		if rig.debris_count() != 0 or _debris_nodes(host) != 0:
			return "%s debris leaked (%s still in the tree)" % [sheet, _debris_nodes(host)]
	if rig.use_attachment("rifle"):
		return "rifle attached to the rig"
	if rig.sheet_id() != "crossbow":
		return "a rejected rifle swap changed the sheet to %s" % rig.sheet_id()
	if not rig.use_attachment("shotgun") or rig.sheet_id() != "sawed_off":
		return "shotgun did not select the sawed-off sheet"
	if not rig.use_attachment("starter_pistol") or rig.sheet_id() != "pistol":
		return "starter pistol did not return to the pistol sheet"
	rig.clear_debris()
	return ""


func _muzzle_aligned(rig: GothRig, aim: Vector2, local_muzzle: Vector2) -> String:
	rig.present(false, aim, true, 1.0, "aim", 0, -1)
	rig.present(false, aim, true, 1.0, "aim", 0, -1)
	var aim_dir := Vector2.from_angle(rig.aim_angle)
	var delta := rig.muzzle.global_position - rig.gun_pivot.global_position
	var ahead := delta.dot(aim_dir)
	var side := absf(delta.dot(Vector2(-aim_dir.y, aim_dir.x)))
	var barrel := local_muzzle.x * rig.scale.x
	if ahead < barrel * 0.9:
		return "muzzle is not out on the aim (ahead %s barrel %s)" % [ahead, barrel]
	var side_art := absf(local_muzzle.y) * rig.scale.x
	if absf(side - side_art) > 1.5:
		return "muzzle left the barrel line (side %s art %s aim %.1f)" % [side, side_art, rad_to_deg(rig.aim_angle)]
	return ""


func _arm_reach(rig: GothRig, aim: Vector2, anim_name: String, count: int, held_book: Dictionary, sheet: String, reload_item: String) -> String:
	var rows: Array = held_book[sheet][anim_name]
	# The hand sprite is placed on the grip. The forearm clamp (1.3) leaves at most
	# ~5 art pixels on the sawed-off's longest reach; a broken solve is much larger.
	var gap_limit := 6.0
	for frame in count:
		rig.present(false, aim, true, 1.0, anim_name, frame, -1)
		if String(rig.gun.animation) != anim_name or rig.gun.frame != frame:
			return "%s %s frame %s did not hold" % [sheet, anim_name, frame]
		if rig.hand_gap > gap_limit or rig.fore_ratio > 1.65 or rig.fore_ratio < 0.45:
			return "%s %s frame %s gap %s reach %s facing %s" % [sheet, anim_name, frame, rig.hand_gap, rig.fore_ratio, rig.facing]
		var carried = rows[frame]
		if anim_name != "reload":
			if rig.held_item() != "" or rig.sup_held.visible:
				return "%s %s frame %s held %s" % [sheet, anim_name, frame, rig.held_item()]
		elif carried is Array:
			if rig.held_item() != str(carried[0]) or not rig.sup_held.visible or rig.sup_held.texture == null:
				return "%s reload frame %s wanted %s, held %s" % [sheet, frame, carried[0], rig.held_item()]
		elif rig.held_item() != "" or rig.sup_held.visible:
			return "%s reload frame %s held %s with an empty hand" % [sheet, frame, rig.held_item()]
		if reload_item != "" and anim_name == "reload" and carried is Array and str(carried[0]) != reload_item:
			return "%s reload used %s" % [sheet, carried[0]]
	return ""


func _debris_nodes(host: Node) -> int:
	var n := 0
	for child in host.get_children():
		if str(child.name) == "GothDebris":
			n += 1
		n += _debris_nodes(child)
	return n


func _check_view(db: ContentDB) -> String:
	var idle := load("res://assets/art/characters/player_idle.png") as Texture2D
	var shoot := load("res://assets/art/characters/player_shoot.png") as Texture2D
	if idle == null or shoot == null:
		return "goth view check is missing the defender sprites"
	var view := PlayerView.new()
	view.setup(0, {"idle": [idle], "walk": [idle], "attack": [shoot]})
	root.add_child(view)
	var sim := _combat_sim(db)
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.weapon_id = "starter_pistol"
	var down := _foe(sim, 1, player.x + 6.0, sim.config.attack_line_y + 20.0)
	sim.enemies = [down]
	view.sync(player, sim)
	if view._goth == null or not view._goth.visible or view._rig.visible:
		return "pistol did not show the rig"
	if view._goth.facing != "front" or String(view._goth.body.animation) != "front_idle":
		return "porch target did not face her front (%s %s)" % [view._goth.facing, view._goth.body.animation]
	var sole := view._goth.position.y + GothRig.SOLE_FROM_CENTER * view._goth.scale.y
	if absf(sole) > 0.05 or not is_equal_approx(view._goth.scale.y, sim.config.player_height / GothRig.ART_HEIGHT):
		return "she is not standing on the deck at defender height (sole %s scale %s)" % [sole, view._goth.scale]
	# Hold the flash the way a just-fired cooldown does.
	player.cooldown = 10.0
	view.sync(player, sim)
	if String(view._goth.gun.animation) != "shoot" or view._goth.gun.frame != GothRig.FLASH_FRAME:
		return "the shot did not hold the muzzle flash (%s / %s)" % [view._goth.gun.animation, view._goth.gun.frame]
	var anchor: Dictionary = view.goth_bullet_anchor()
	var muzzle: Vector2 = anchor["muzzle"]
	var sim_muzzle := sim.muzzle_position(player)
	if muzzle.distance_to(Vector2(player.x, sim.config.player_feet_y)) > 90.0:
		return "visual muzzle left her body %s" % muzzle
	if muzzle.distance_to(sim_muzzle) < 4.0:
		return "visual muzzle collapsed onto the shared sim point"
	player.cooldown = 0.0
	player.goal_x = player.x + 200.0
	view._last_x = player.x - 12.0
	view.sync(player, sim)
	if String(view._goth.body.animation) != "front_walk" or not view._goth.visible:
		return "walking at a porch target dropped the walk (%s)" % view._goth.body.animation
	var stepped := view._goth.body.frame
	player.x += GothRig.WALK_STRIDE
	player.goal_x = player.x + 200.0
	view.sync(player, sim)
	if view._goth.body.frame == stepped or String(view._goth.body.animation) != "front_walk":
		return "the walk frame did not advance with her feet"
	player.x = sim.config.walk_x_min + 30.0
	player.goal_x = player.x
	view._last_x = player.x
	var right := _foe(sim, 2, sim.config.spawn_x_max - 30.0, sim.config.attack_line_y + 8.0)
	sim.enemies = [right]
	view.sync(player, sim)
	if view._goth.facing != "side" or view._goth.is_facing_left():
		return "a target on the right did not turn her right (facing %s left %s)" % [view._goth.facing, view._goth.is_facing_left()]
	player.x = sim.config.walk_x_max - 30.0
	player.goal_x = player.x
	view._last_x = player.x
	var left := _foe(sim, 3, sim.config.spawn_x_min + 30.0, sim.config.attack_line_y + 8.0)
	sim.enemies = [left]
	view.sync(player, sim)
	if view._goth.facing != "side" or not view._goth.is_facing_left() or not view._goth.body.flip_h:
		return "a target on the left did not flip her"
	player.goal_x = player.x
	view._last_x = player.x
	player.reload_duration = 2.3
	player.reload_left = 2.3 * 0.5
	player.cooldown = 0.0
	view.sync(player, sim)
	var reload_frame := view._goth.gun.frame
	if String(view._goth.gun.animation) != "reload" or reload_frame < 8 or reload_frame > 14:
		return "reload ratio 0.5 was frame %s of %s" % [reload_frame, view._goth.gun.animation]
	if view._goth.held_item() != "pmag" or not view._goth.sup_held.visible:
		return "the pistol reload did not keep the magazine in her hand"
	player.reload_left = 0.0
	player.reload_duration = 0.0
	for row in [["smg", "smg"], ["revolver", "revolver"], ["shotgun", "sawed_off"], ["crossbow", "crossbow"]]:
		player.weapon_id = row[0]
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		view.sync(player, sim)
		if view._goth == null or not view._goth.visible or view._rig.visible:
			return "%s did not show the rig" % row[0]
		if view._goth.sheet_id() != row[1]:
			return "%s drew sheet %s" % [row[0], view._goth.sheet_id()]
		var muzzle_at: Vector2 = view.goth_bullet_anchor()["muzzle"]
		if muzzle_at.distance_to(Vector2(player.x, sim.config.player_feet_y)) > 110.0:
			return "%s muzzle left her body %s" % [row[0], muzzle_at]
		if muzzle_at.distance_to(sim.muzzle_position(player)) < 4.0:
			return "%s visual muzzle collapsed onto the shared sim point" % row[0]
	player.weapon_id = "pump"
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	view.sync(player, sim)
	if view._goth == null or not view._goth.visible or view._goth.sheet_id() != "pump":
		return "the pump sheet did not attach"
	var pump_frames := view._goth.gun_frame_count("reload")
	player.reload_duration = 2.0
	player.reload_left = 2.0 * (1.0 - 4.5 / float(maxi(pump_frames, 1)))
	view.sync(player, sim)
	if view._goth.held_item() != "shell" or not view._goth.sup_held.visible:
		return "the pump reload did not show a shell (%s frame %s)" % [view._goth.held_item(), view._goth.gun.frame]
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.weapon_id = "rifle"
	view.sync(player, sim)
	if view._goth.visible or not view._rig.visible:
		return "the rifle used a goth attachment"
	if view._sprite.texture == null or not view._sprite.region_enabled:
		return "the rifle hold sheet did not draw"
	player.weapon_id = "blunderbuss"
	view.sync(player, sim)
	if view._goth.visible:
		return "the blunderbuss used a goth attachment"
	player.weapon_id = "starter_pistol"
	view.play_survivor = true
	player.goal_x = player.x
	player.cooldown = 0.0
	view._last_x = player.x
	sim.enemies = [down]
	view.sync(player, sim)
	if view._survivor == null or not view._survivor.visible or view._goth.visible:
		return "the survivor toggle lost to the pistol rig"
	if not view._survivor.shown_crouched:
		return "the survivor did not keep his crouch on the pistol"
	player.weapon_id = "shotgun"
	view.sync(player, sim)
	if view._survivor == null or not view._survivor.visible or view._goth.visible:
		return "the survivor toggle lost to the sawed-off rig"
	if view._goth != null:
		view._goth.clear_debris()
	if _debris_nodes(view) != 0:
		return "the view leaked %s debris nodes" % _debris_nodes(view)
	view.free()
	return ""


func _check_bullet_origin() -> String:
	var layer = preload("res://scripts/view/projectile_layer.gd").new()
	var shot := ProjectileState.new()
	shot.owner_id = 0
	shot.weapon_id = "starter_pistol"
	shot.origin_x = 100.0
	shot.origin_y = 80.0
	shot.x = 100.0
	shot.y = 80.0
	shot.vx = 0.0
	shot.vy = 720.0
	var muzzle := Vector2(70.0, 40.0)
	var aim := Vector2(100.0, 480.0)
	layer.set_muzzle_visual(0, muzzle, aim)
	var at_gun: Vector2 = layer.visual_point(shot)
	if at_gun.distance_to(muzzle) > 0.01:
		return "a fresh round did not start at the pistol muzzle (%s)" % at_gun
	shot.x = 100.0
	shot.y = 480.0
	var at_aim: Vector2 = layer.visual_point(shot)
	if at_aim.distance_to(aim) > 0.5:
		return "the round did not reach the aim point (%s)" % at_aim
	for id in ["revolver", "shotgun", "smg", "crossbow"]:
		shot.weapon_id = id
		shot.x = 100.0
		shot.y = 80.0
		if layer.visual_point(shot).distance_to(muzzle) > 0.01:
			return "%s round did not start at the rig muzzle" % id
	for id in ["rifle", "blunderbuss", "tesla", "censer", "pumpkin", "organ"]:
		shot.weapon_id = id
		shot.x = 100.0
		shot.y = 200.0
		if layer.visual_point(shot).distance_to(Vector2(100, 200)) > 0.01:
			return "%s round was pulled onto the rig muzzle" % id
	layer.clear_muzzle_visual(0)
	shot.weapon_id = "starter_pistol"
	if layer.visual_point(shot).distance_to(Vector2(shot.x, shot.y)) > 0.01:
		return "clearing the rig left the pistol round offset"
	layer.free()
	return ""


func _combat_sim(db: ContentDB) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.projectiles.clear()
	return sim


func _foe(sim: GameSimulation, id: int, x: float, y: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = "regular_zombie"
	foe.x = x
	foe.y = y
	foe.hp = 9000.0
	foe.slot_x = clampf(x, sim.config.house_front_x_min, sim.config.house_front_x_max)
	foe.attacking = true
	foe.attack_timer = 30.0
	return foe
