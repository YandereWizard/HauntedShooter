extends SceneTree
## Sister Agnes uses the modular IK rig for every catalog gun.
##   godot --headless --path . -s res://tests/agnes_rig_test.gd

const GUNS: Array[String] = [
	"starter_pistol", "rifle", "smg", "shotgun", "revolver", "blunderbuss",
	"crossbow", "censer", "pumpkin", "tesla", "organ",
	"chandelier", "phonograph", "toaster",
	"cuckoo", "vacuum",
]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var rig := (load("res://assets/art/characters/agnes/agnes_rig.tscn") as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	var host := Node2D.new()
	root.add_child(host)
	host.add_child(rig)
	if String(rig.rig_skin) != "agnes":
		push_error("agnes scene did not set rig_skin")
		quit(1)
		return
	for anim in ["front_idle", "front_walk", "back_idle", "back_walk", "side_idle", "side_walk"]:
		if rig.body.sprite_frames.get_frame_count(anim) != 8:
			push_error("%s is not 8 frames" % anim)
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
	var down := host.position + Vector2(0, 400)
	rig.present(false, down, true, 1.0, "aim", -1, -1)
	if rig.facing != "front" or String(rig.body.animation) != "front_idle":
		push_error("a target below her did not face front")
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
	if rig.facing != "side" or not rig.is_facing_left() or not rig.body.flip_h:
		push_error("walking left failed")
		quit(1)
		return
	if rig.hand_gap > 1.5 or rig.fore_ratio > 1.65:
		push_error("left walk arms left the gun (gap %s reach %s)" % [rig.hand_gap, rig.fore_ratio])
		quit(1)
		return
	var arsenal := _check_guns(rig, host)
	if arsenal != "":
		push_error(arsenal)
		quit(1)
		return
	rig.free()
	var db := ContentDB.load_default()
	var view_error := _check_view(db)
	if view_error != "":
		push_error(view_error)
		quit(1)
		return
	print("AGNES_RIG_TEST_OK")
	quit(0)


func _check_guns(rig: GothRig, host: Node2D) -> String:
	var down := host.position + Vector2(0, 400)
	var right := host.position + Vector2(500, 40)
	for id in GUNS:
		if not GothRig.agnes_supports(id) or not rig.covers(id):
			return "%s is missing an Agnes attachment" % id
		if not rig.use_attachment(id):
			return "%s did not attach" % id
		if rig.gun_frame_count("aim") < 4 or rig.gun_frame_count("shoot") < 4 or rig.gun_frame_count("reload") < 8:
			return "%s clips are %s/%s/%s" % [id, rig.gun_frame_count("aim"), rig.gun_frame_count("shoot"), rig.gun_frame_count("reload")]
		rig.present(false, host.position + Vector2(2000, 0), true, 1.0, "aim", 0, -1)
		rig.present(false, down, true, 1.0, "aim", 0, -1)
		if rig.facing != "front":
			return "%s down aim faced %s" % [id, rig.facing]
		var down_angle := rig.aim_angle
		rig.present(false, right, true, 1.0, "aim", 0, -1)
		if rig.facing != "side" or rig.is_facing_left():
			return "%s right aim faced %s" % [id, rig.facing]
		if absf(wrapf(rig.aim_angle - down_angle, -PI, PI)) < 0.4:
			return "%s did not rotate toward the right-hand target" % id
		if rig.hand_gap > 6.0 or rig.fore_ratio > 1.65 or rig.fore_ratio < 0.45:
			return "%s aim gap %s reach %s" % [id, rig.hand_gap, rig.fore_ratio]
		var elbow_error := _elbows_hang(rig, id, "side aim")
		if elbow_error != "":
			return elbow_error
		rig.present(false, down, true, 1.0, "aim", 0, -1)
		elbow_error = _elbows_hang(rig, id, "front aim")
		if elbow_error != "":
			return elbow_error
		rig.present(false, right, true, 1.0, "aim", 0, -1)
		var muzzle := rig.muzzle.global_position
		var pivot := rig.gun_pivot.global_position
		if muzzle.distance_to(pivot) < 16.0:
			return "%s muzzle is not out on the barrel" % id
		var reload_holds := {}
		var saw_belt := false
		for frame in rig.gun_frame_count("shoot"):
			rig.present(false, down, true, 1.0, "shoot", frame, -1)
			if String(rig.gun.animation) != "shoot" or rig.gun.frame != frame:
				return "%s shoot frame %s did not hold" % [id, frame]
			if rig.hand_gap > 6.0 or rig.fore_ratio > 1.65:
				return "%s shoot frame %s gap %s reach %s" % [id, frame, rig.hand_gap, rig.fore_ratio]
		var support_rest := rig.sup_hand.position
		for frame in rig.gun_frame_count("reload"):
			rig.present(false, down, true, 1.0, "reload", frame, 0)
			if String(rig.gun.animation) != "reload" or rig.gun.frame != frame:
				return "%s reload frame %s did not hold" % [id, frame]
			if rig.hand_gap > 8.0 or rig.fore_ratio > 1.75:
				return "%s reload frame %s gap %s reach %s" % [id, frame, rig.hand_gap, rig.fore_ratio]
			elbow_error = _elbows_hang(rig, id, "front reload %s" % frame)
			if elbow_error != "":
				return elbow_error
			rig.present(false, right, true, 1.0, "reload", frame, -1)
			elbow_error = _elbows_hang(rig, id, "side reload %s" % frame)
			if elbow_error != "":
				return elbow_error
			rig.present(false, down, true, 1.0, "reload", frame, 0)
			reload_holds[rig.sup_hand.position] = true
			if rig.sup_hand.position.distance_to(support_rest) > 6.0:
				saw_belt = true
		if reload_holds.size() < 3 or not saw_belt:
			return "%s reload did not move the support hand" % id
		rig.clear_debris()
	if GothRig.supports("rifle"):
		return "the goth girl should still keep the rifle on her hold sheet"
	return ""


func _elbows_hang(rig: GothRig, gun: String, pose: String) -> String:
	var grip_drop := rig.grip_fore.position.y - rig.grip_upper.position.y
	var support_drop := rig.sup_fore.position.y - rig.sup_upper.position.y
	if grip_drop < 1.0 or support_drop < 1.0:
		return "%s %s elbow rose above the shoulder (grip %.1f support %.1f)" % [gun, pose, grip_drop, support_drop]
	return ""


func _check_view(db: ContentDB) -> String:
	var idle := load("res://assets/art/characters/player_idle.png") as Texture2D
	var shoot := load("res://assets/art/characters/player_shoot.png") as Texture2D
	if idle == null or shoot == null:
		return "agnes view check is missing the defender sprites"
	var view := PlayerView.new()
	view.setup(0, {"idle": [idle], "walk": [idle], "attack": [shoot]})
	root.add_child(view)
	var sim := _combat_sim(db)
	var player := sim.players[0]
	player.skin = 4
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	var down := _foe(sim, 1, player.x + 6.0, sim.config.attack_line_y + 20.0)
	sim.enemies = [down]
	for id in GUNS:
		player.weapon_id = id
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		view.sync(player, sim)
		if view._goth == null or not view._goth.visible or view._rig.visible:
			return "%s did not show the Agnes rig" % id
		if String(view._goth.rig_skin) != "agnes":
			return "%s drew the goth skin" % id
		if view._goth.facing != "front":
			return "%s porch target did not face front (%s)" % [id, view._goth.facing]
		if not view.uses_goth_muzzle() or not view.uses_full_ik_arsenal():
			return "%s did not publish a full-arsenal muzzle" % id
		var muzzle: Vector2 = view.goth_bullet_anchor()["muzzle"]
		if muzzle.distance_to(Vector2(player.x, sim.config.player_feet_y)) > 120.0:
			return "%s muzzle left her body %s" % [id, muzzle]
		player.cooldown = 10.0
		view.sync(player, sim)
		if String(view._goth.gun.animation) != "shoot":
			return "%s shot did not play the shoot clip" % id
		player.cooldown = 0.0
		player.reload_duration = 2.2
		player.reload_left = 1.1
		view.sync(player, sim)
		if String(view._goth.gun.animation) != "reload":
			return "%s reload did not scrub the reload clip" % id
		player.reload_left = 0.0
		player.reload_duration = 0.0
	player.weapon_id = "starter_pistol"
	player.goal_x = player.x + 200.0
	view._last_x = player.x - 12.0
	view.sync(player, sim)
	if String(view._goth.body.animation) != "front_walk":
		return "walking at a porch target dropped the walk (%s)" % view._goth.body.animation
	# Goth girl stays on her original attachment set.
	player.skin = 0
	player.weapon_id = "rifle"
	player.goal_x = player.x
	view._last_x = player.x
	view.sync(player, sim)
	if view._goth != null and view._goth.visible:
		return "the goth girl used an Agnes rifle attachment"
	if view._goth != null:
		view._goth.clear_debris()
	view.free()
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
