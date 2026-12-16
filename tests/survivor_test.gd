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
	var aims := [deg_to_rad(-45.0), 0.0, deg_to_rad(60.0)]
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
	var net := root.get_node_or_null("Net")
	if net != null and bool(net.get("play_survivor")):
		push_error("survivor must stay off unless the setting says so")
		quit(1)
		return
	print("SURVIVOR_TEST_OK")
	quit(0)
