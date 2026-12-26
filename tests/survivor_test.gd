extends SceneTree
## Survivor pivots, the shared gun grip, and the walk step stay in range.


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var points = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/survivor_points.json"))
	var walk = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/survivor_walk.json"))
	if not (points is Dictionary) or not (walk is Dictionary):
		push_error("survivor json did not parse")
		quit(1)
		return
	var stand: Dictionary = points.get("poses", {}).get("standing", {})
	var front: Array = stand.get("arm_front", {}).get("shoulder_pivot", [])
	if front.size() < 2 or Vector2(front[0], front[1]) != SurvivorRig.SHOULDER_STAND:
		push_error("standing shoulder drifted from the rig")
		quit(1)
		return
	var frames: Array = walk.get("frames", [])
	if frames.size() != SurvivorRig.WALK_FRAMES or int(walk.get("ground_y", 0)) != 246:
		push_error("walk cycle is not six frames on the standing ground line")
		quit(1)
		return
	var torso := load("res://assets/art/characters/survivor/walk_torso.png") as Texture2D
	var head := load("res://assets/art/characters/survivor/walk_head.png") as Texture2D
	if torso == null or head == null or torso.get_width() != 1536 or torso.get_height() != 256 or head.get_width() != 1536:
		push_error("walk strips are missing or the wrong size")
		quit(1)
		return
	for part in ["standing_torso", "standing_head", "crouched_torso", "crouched_head", "standing_arm_front_upper", "standing_arm_front_lower", "standing_arm_back_upper", "standing_arm_back_lower", "crouched_arm_front_upper", "crouched_arm_front_lower", "crouched_arm_back_upper", "crouched_arm_back_lower"]:
		var tex := load("res://assets/art/characters/survivor/%s.png" % part) as Texture2D
		if tex == null or tex.get_width() != 256 or tex.get_height() != 256:
			push_error("survivor layer %s is missing or the wrong size" % part)
			quit(1)
			return
	var config := load("res://assets/data/match_config.tres") as MatchConfig
	if config == null or not is_equal_approx(config.player_move_speed, 304.0):
		push_error("base move speed is not 304")
		quit(1)
		return
	var anim = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/defender_anims.json"))
	var stride := float(anim.get("clips", {}).get("walk", {}).get("stride", 0))
	if not is_equal_approx(stride, 34.0):
		push_error("goth stride changed; the slower walk depends on 34px per frame")
		quit(1)
		return
	# 38px is one frame of the 10 fps preview at the old 380. At 304 that is 8 fps.
	if not is_equal_approx(SurvivorRig.STRIDE, 38.0) or not is_equal_approx(304.0 / SurvivorRig.STRIDE, 8.0):
		push_error("survivor stride is not the slowed preview")
		quit(1)
		return
	var host := Node2D.new()
	root.add_child(host)
	var rig := SurvivorRig.new()
	host.add_child(rig)
	var guns := ["starter_pistol", "revolver", "smg", "rifle", "shotgun", "blunderbuss", "crossbow", "tesla", "pumpkin", "organ", "censer"]
	var aims := [SurvivorRig.AIM_MIN, 0.0, deg_to_rad(60.0), SurvivorRig.AIM_MAX]
	for weapon_id in guns:
		for crouched in [false, true]:
			for aim in aims:
				rig.pose(crouched, -1, aim, false, weapon_id, false, 1.0, 112.0)
				if rig.hand_error > 0.35:
					push_error("back hand missed %s crouched=%s aim=%s by %s" % [weapon_id, crouched, aim, rig.hand_error])
					quit(1)
					return
				if not is_equal_approx(absf(rig.scale.x), 112.0 / SurvivorRig.FIT_HEIGHT):
					push_error("survivor scale changed with the pose")
					quit(1)
					return
	rig.pose(false, -1, 0.0, true, "smg", false, 1.0, 112.0)
	if rig.hand_error > 0.2:
		push_error("neutral smg back hand left the foregrip by %s" % rig.hand_error)
		quit(1)
		return
	var planted: float = rig._front_upper.position.y
	rig.pose(false, 0, 0.0, true, "smg", false, 1.0, 112.0)
	# Frame 0 drops both shoulders 2.2px below the standing pivot.
	if rig._front_upper.position.y < planted + 2.0 or rig.hand_error > 0.2:
		push_error("walk frame did not drop the shoulders onto the torso")
		quit(1)
		return
	if rig._torso.region_rect.size != Vector2(256, 256) or rig._torso.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		push_error("walk frame is not a nearest-filtered 256 cell")
		quit(1)
		return
	for frame in SurvivorRig.WALK_FRAMES:
		for aim in [SurvivorRig.AIM_MIN, 0.0, SurvivorRig.AIM_MAX]:
			rig.pose(false, frame, aim, false, "starter_pistol", false, 1.0, 112.0)
			if rig.hand_error > 0.35 or rig.shown_walk != frame or rig.shown_crouched or rig.shown_neutral:
				push_error("walk aim frame %s failed hand=%s walk=%s" % [frame, rig.hand_error, rig.shown_walk])
				quit(1)
				return
	# A steep downhill shot used to rotate the whole rest pose and park the gun on the hip.
	rig.pose(true, -1, deg_to_rad(80.0), false, "starter_pistol", false, 1.0, 112.0)
	if rig._front_lower.position.x < rig._front_upper.position.x - 8.0:
		push_error("crouch aim folded the elbow behind the shoulder")
		quit(1)
		return
	var forearm := rig._front_lower.rotation + deg_to_rad(-15.5)
	if absf(wrapf(forearm - deg_to_rad(80.0), -PI, PI)) > deg_to_rad(2.0):
		push_error("crouch forearm left the barrel, at %s" % rad_to_deg(forearm))
		quit(1)
		return
	var db := ContentDB.load_default()
	var motion := _check_survivor_motion(db)
	if motion != "":
		push_error(motion)
		quit(1)
		return
	var plant := _check_plant(db)
	if plant != "":
		push_error(plant)
		quit(1)
		return
	var net := root.get_node_or_null("Net")
	if net != null and bool(net.get("play_survivor")):
		push_error("survivor must stay off unless the setting says so")
		quit(1)
		return
	print("SURVIVOR_TEST_OK")
	quit(0)


func _check_survivor_motion(db: ContentDB) -> String:
	var goth := PlayerView.new()
	var anim = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/defender_anims.json"))
	if not (anim is Dictionary):
		goth.free()
		return "defender anims did not parse"
	goth._anim = anim
	goth._reloading = false
	var body := PlayerState.new()
	body.active = true
	if goth._hold_kind(body, true, true, 0.0) != "aim":
		goth.free()
		return "goth hold sheet no longer plants the crouch while she is stepping"
	if goth._hold_kind(body, true, true, 0.9) != "fire":
		goth.free()
		return "goth fire pose dropped while she is stepping"
	if goth._hold_kind(body, true, false, 0.0) != "walk":
		goth.free()
		return "goth walk cycle dropped when she has no target"
	goth._reloading = true
	if goth._hold_kind(body, true, true, 0.0) != "reload":
		goth.free()
		return "goth reload dropped"
	goth.free()
	var idle := load("res://assets/art/characters/player_idle.png") as Texture2D
	var shoot := load("res://assets/art/characters/player_shoot.png") as Texture2D
	if idle == null or shoot == null:
		return "survivor motion check is missing the defender sprites"
	var view := PlayerView.new()
	view.setup(0, {"idle": [idle], "walk": [idle], "attack": [shoot]})
	view.play_survivor = true
	root.add_child(view)
	var sim := _combat_sim(db)
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	var down := _foe(sim, 1, player.x + 70.0, sim.config.attack_line_y)
	sim.enemies = [down]
	player.goal_x = player.x + 240.0
	view.sync(player, sim)
	var rig: SurvivorRig = view._survivor
	if rig == null or rig.shown_walk < 0 or rig.shown_crouched or rig.shown_neutral:
		return "traveling with a target slid the crouch (walk=%s crouched=%s neutral=%s)" % [rig.shown_walk if rig != null else -2, rig.shown_crouched if rig != null else false, rig.shown_neutral if rig != null else true]
	var walked := rig.shown_aim
	if walked < deg_to_rad(20.0):
		return "walk aim did not drop toward the porch (%.1f°)" % rad_to_deg(walked)
	var miss := _barrel_miss(view, sim._body_center(down))
	if miss > 2.5:
		return "walk barrel missed a down-right target by %.1f°" % miss
	var frame_a := rig.shown_walk
	player.x += SurvivorRig.STRIDE
	player.goal_x = player.x + 240.0
	view.sync(player, sim)
	if rig.shown_walk == frame_a or rig.shown_crouched:
		return "the walk cycle did not advance while aiming"
	# Last steps inside the 8px band still count as moving, or the kneel slides.
	view._last_x = player.x - 3.0
	player.goal_x = player.x + 5.0
	view.sync(player, sim)
	if rig.shown_walk < 0 or rig.shown_crouched:
		return "the last steps inside the arrival band froze the crouch"
	player.goal_x = player.x
	view._last_x = player.x
	view.sync(player, sim)
	if not rig.shown_crouched or rig.shown_walk >= 0 or rig.shown_neutral:
		return "a planted defender did not kneel and aim"
	miss = _barrel_miss(view, sim._body_center(down))
	if miss > 2.5:
		return "crouched barrel missed a close target by %.1f° (aim %.1f°)" % [miss, rad_to_deg(rig.shown_aim)]
	var steep := rig.shown_aim
	var level_foe := _foe(sim, 2, player.x + 640.0, sim.config.attack_line_y + 80.0)
	sim.enemies = [level_foe]
	view.sync(player, sim)
	if not rig.shown_crouched or rig.shown_aim > steep - deg_to_rad(12.0):
		return "a wide target did not lift the barrel (close %.1f° wide %.1f°)" % [rad_to_deg(steep), rad_to_deg(rig.shown_aim)]
	miss = _barrel_miss(view, sim._body_center(level_foe))
	if miss > 2.5:
		return "barrel missed a lateral target by %.1f°" % miss
	var above := _foe(sim, 3, player.x + 180.0, 36.0)
	sim.enemies = [above]
	view.sync(player, sim)
	if rig.shown_aim > deg_to_rad(-8.0):
		return "a body above the shoulder did not raise the gun (%.1f°)" % rad_to_deg(rig.shown_aim)
	miss = _barrel_miss(view, sim._body_center(above))
	if miss > 2.5:
		return "barrel missed an upward target by %.1f°" % miss
	var left := _foe(sim, 4, player.x - 160.0, sim.config.attack_line_y + 40.0)
	sim.enemies = [left]
	view.sync(player, sim)
	if view._face > 0.0 or not rig.shown_crouched:
		return "a target on the left did not turn the survivor"
	miss = _barrel_miss(view, sim._body_center(left))
	if miss > 2.5:
		return "barrel missed a left target by %.1f°" % miss
	player.reload_duration = 2.0
	player.reload_left = 1.0
	player.goal_x = player.x + 200.0
	view.sync(player, sim)
	if rig.shown_walk < 0 or rig.shown_crouched:
		return "a reload while walking dropped him into the crouch"
	player.goal_x = player.x
	view._last_x = player.x
	view.sync(player, sim)
	if not rig.shown_crouched:
		return "a reload while planted did not kneel"
	view.free()
	return ""


func _check_plant(db: ContentDB) -> String:
	var sim := _combat_sim(db)
	var player := sim.players[0]
	player.cooldown = 30.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x + 220.0
	player.planted = false
	var porch := _foe(sim, 11, player.x + 40.0, sim.config.attack_line_y)
	sim.enemies = [porch]
	var start := player.x
	for _i in 40:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	if absf(player.x - start) > 1.0 or absf(player.goal_x - player.x) > 1.0 or not player.planted:
		return "a porch zombie in front did not plant the defender (x %.1f goal %.1f planted %s)" % [player.x, player.goal_x, player.planted]
	# A porch body on the other side of the roof is a shot worth walking to.
	# He closes, then plants short of the body's x instead of pacing onto it.
	porch.x = start + 180.0
	player.x = start
	player.goal_x = start + 220.0
	player.planted = false
	for _i in 50:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	var closed := player.x - start
	if not player.planted or closed < 60.0 or closed > 160.0 or absf(player.x - porch.x) < 20.0:
		return "a side porch zombie did not stop him short (moved %.1f gap %.1f planted %s)" % [closed, absf(player.x - porch.x), player.planted]
	player.x = start
	porch.x = start + 40.0
	player.planted = false
	player.goal_x = start
	for _i in 8:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	var far := _foe(sim, 12, sim.config.walk_x_max - 10.0, sim.config.spawn_y - 20.0)
	sim.enemies = [porch, far]
	sim.command_priority(player.id, far.id)
	var held := player.x
	for _i in 20:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	if absf(player.x - held) > 1.0:
		return "a focus click walked him off a close threat"
	if sim.current_target(player) != far:
		return "a focus click did not keep the far target"
	player.priority_time = 0.0
	player.priority_enemy_id = -1
	var muzzle := sim.muzzle_position(player)
	var y := sim.config.attack_line_y
	var band := false
	while y < sim.config.spawn_y:
		porch.y = y
		var dist := muzzle.distance_to(sim._body_center(porch))
		if dist > GameSimulation.PLANT_RANGE + 15.0 and dist < GameSimulation.PLANT_RANGE + GameSimulation.PLANT_HOLD - 10.0:
			band = true
			break
		y += 6.0
	if not band:
		return "could not place a body in the plant hold band"
	sim.enemies = [porch]
	for _i in 8:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	if absf(player.x - held) > 1.5 or not player.planted:
		return "the hold band let a planted defender step"
	porch.y = sim.config.spawn_y
	porch.x = sim.config.walk_x_max - 20.0
	var before := player.x
	for _i in 30:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	if player.planted or player.x < before + 20.0:
		return "a far threat did not start the walk again (moved %.1f planted %s)" % [player.x - before, player.planted]
	# Off the bottom of the frame, so the hill is empty of threats without
	# clearing the wave and opening the next prep.
	porch.y = sim.config.spawn_y + 420.0
	porch.x = sim.config.walk_center()
	sim.enemies = [porch]
	player.x = sim.config.walk_x_min
	player.goal_x = player.x
	player.planted = true
	var left := player.x
	for _i in 20:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	if player.planted or player.x < left + 20.0:
		return "an empty hill left him planted"
	player.planted = true
	var snap := sim.snapshot()
	var again := GameSimulation.new()
	again.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	again.apply_snapshot(snap)
	if again.players.is_empty() or not again.players[0].planted:
		return "snapshot dropped the plant"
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


func _barrel_miss(view: PlayerView, target: Vector2) -> float:
	var gun: Sprite2D = view._survivor._gun
	gun.force_update_transform()
	var spec: Dictionary = HoldBank.gun_spec(view._weapon_id)
	var along := Vector2(float(spec["muzzle"][0]) - float(spec["grip"][0]), float(spec["muzzle"][1]) - float(spec["grip"][1]))
	var barrel: Vector2 = gun.global_transform.basis_xform(along)
	var want := target - gun.global_position
	return absf(rad_to_deg(wrapf(want.angle() - barrel.angle(), -PI, PI)))
