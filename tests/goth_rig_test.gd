extends SceneTree
## The pistol rig faces, walks, fires, and reloads from the simulation.
## Other guns stay on the hold sheets, and the survivor toggle still wins.


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var rig := (load("res://assets/art/characters/goth/goth_rig.tscn") as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	var host := Node2D.new()
	root.add_child(host)
	host.add_child(rig)
	if not GothRig.supports("starter_pistol") or GothRig.supports("smg") or GothRig.supports("revolver"):
		push_error("pistol is the only goth attachment")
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
	# Front draw order: hands over the gun, gun over the arms.
	if rig.grip_hand.z_index <= rig.gun_pivot.z_index or rig.gun_pivot.z_index <= rig.grip_upper.z_index:
		push_error("front draw order put the gun in the wrong layer")
		quit(1)
		return
	rig.queue_free()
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
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.weapon_id = "smg"
	view.sync(player, sim)
	if view._goth.visible or not view._rig.visible:
		return "the SMG still used the pistol rig"
	if view._sprite.texture == null or not view._sprite.region_enabled:
		return "the SMG hold sheet did not draw"
	player.weapon_id = "revolver"
	view.sync(player, sim)
	if view._goth.visible:
		return "the revolver used the pistol attachment"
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
	view.queue_free()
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
	shot.weapon_id = "smg"
	shot.x = 100.0
	shot.y = 200.0
	if layer.visual_point(shot).distance_to(Vector2(100, 200)) > 0.01:
		return "an SMG round was pulled onto the pistol muzzle"
	layer.clear_muzzle_visual(0)
	shot.weapon_id = "starter_pistol"
	if layer.visual_point(shot).distance_to(Vector2(shot.x, shot.y)) > 0.01:
		return "clearing the rig left the pistol round offset"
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
