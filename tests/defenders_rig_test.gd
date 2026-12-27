extends SceneTree
## Every modular defender keeps shoulder sockets, downward elbows, and reload drops.
##   godot --headless --path . -s res://tests/defenders_rig_test.gd

const GUNS: Array[String] = [
	"starter_pistol", "rifle", "smg", "shotgun", "revolver", "blunderbuss",
	"crossbow", "censer", "pumpkin", "tesla", "organ",
	"chandelier", "phonograph", "toaster",
]
const GOTH_GUNS: Array[String] = [
	"starter_pistol", "revolver", "shotgun", "smg", "crossbow",
]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var host := Node2D.new()
	root.add_child(host)
	var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
	if catalog == null or catalog.slots.size() != 6:
		push_error("defender catalog did not load six skins")
		quit(1)
		return
	for skin in catalog.slots:
		if skin == null:
			push_error("catalog slot is empty")
			quit(1)
			return
		if skin.id == "p6_barnaby" and (skin.sheet_body or not bool(skin.get("modular_rig"))):
			push_error("Barnaby Wick is still on the static sheet")
			quit(1)
			return
		if skin.id == "p5_agnes" and not bool(skin.get("modular_rig")):
			push_error("Sister Agnes lost the modular IK rig")
			quit(1)
			return
	var barnaby_error := _check_full_rig(host, "res://assets/art/characters/barnaby/barnaby_rig.tscn", "barnaby")
	if barnaby_error != "":
		push_error(barnaby_error)
		quit(1)
		return
	var agnes_error := _check_full_rig(host, "res://assets/art/characters/agnes/agnes_rig.tscn", "agnes")
	if agnes_error != "":
		push_error(agnes_error)
		quit(1)
		return
	var goth_error := _check_goth(host)
	if goth_error != "":
		push_error(goth_error)
		quit(1)
		return
	var view_error := _check_view()
	if view_error != "":
		push_error(view_error)
		quit(1)
		return
	print("DEFENDERS_RIG_TEST_OK")
	quit(0)


func _check_full_rig(host: Node2D, scene_path: String, skin: String) -> String:
	var rig := (load(scene_path) as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	host.add_child(rig)
	if String(rig.rig_skin) != skin:
		rig.free()
		return "%s scene did not set rig_skin" % skin
	rig.fit(112.0)
	var down := host.position + Vector2(0, 400)
	var right := host.position + Vector2(500, 40)
	for id in GUNS:
		if not rig.covers(id) or not rig.use_attachment(id):
			rig.free()
			return "%s is missing a %s attachment" % [id, skin]
		rig.present(false, down, true, 1.0, "aim", 0, -1)
		var socket_error := _sockets_planted(rig, id, "front aim")
		if socket_error != "":
			rig.free()
			return socket_error
		var elbow_error := _elbows_hang(rig, id, "front aim")
		if elbow_error != "":
			rig.free()
			return elbow_error
		rig.present(false, right, true, 1.0, "aim", 0, -1)
		socket_error = _sockets_planted(rig, id, "side aim")
		if socket_error != "":
			rig.free()
			return socket_error
		elbow_error = _elbows_hang(rig, id, "side aim")
		if elbow_error != "":
			rig.free()
			return elbow_error
		if rig.hand_gap > 6.0 or rig.fore_ratio > 1.65 or rig.fore_ratio < 0.45:
			rig.free()
			return "%s %s aim gap %s reach %s" % [skin, id, rig.hand_gap, rig.fore_ratio]
		rig.clear_debris()
		for frame in rig.gun_frame_count("reload"):
			rig.present(false, down, true, 1.0, "reload", frame, 0)
			elbow_error = _elbows_hang(rig, id, "front reload %s" % frame)
			if elbow_error != "":
				rig.free()
				return elbow_error
			rig.present(false, right, true, 1.0, "reload", frame, -1)
			elbow_error = _elbows_hang(rig, id, "side reload %s" % frame)
			if elbow_error != "":
				rig.free()
				return elbow_error
		if rig.debris_count() < 1:
			rig.free()
			return "%s %s reload spawned no drop" % [skin, id]
		rig.clear_debris()
	rig.free()
	return ""


func _check_goth(host: Node2D) -> String:
	var rig := (load("res://assets/art/characters/goth/goth_rig.tscn") as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	host.add_child(rig)
	rig.fit(112.0)
	var down := host.position + Vector2(0, 400)
	var right := host.position + Vector2(500, 40)
	for id in GOTH_GUNS:
		if not GothRig.supports(id) or not rig.use_attachment(id):
			rig.free()
			return "%s is missing a goth attachment" % id
		rig.present(false, down, true, 1.0, "aim", 0, -1)
		var socket_error := _sockets_planted(rig, id, "goth front aim")
		if socket_error != "":
			rig.free()
			return socket_error
		rig.present(false, right, true, 1.0, "aim", 0, -1)
		socket_error = _sockets_planted(rig, id, "goth side aim")
		if socket_error != "":
			rig.free()
			return socket_error
		var grip_drop := rig.grip_fore.position.y - rig.grip_upper.position.y
		if grip_drop < 1.0:
			rig.free()
			return "goth %s side elbow rose above the shoulder (%.1f)" % [id, grip_drop]
	if GothRig.supports("rifle"):
		rig.free()
		return "the goth girl should still keep the rifle on her hold sheet"
	rig.clear_debris()
	rig.use_attachment("starter_pistol")
	for frame in rig.gun_frame_count("reload"):
		rig.present(false, down, true, 1.0, "reload", frame, -1)
	if rig.debris_count() < 1:
		rig.free()
		return "goth pistol reload spawned no magazine drop"
	rig.clear_debris()
	rig.free()
	return ""


func _sockets_planted(rig: GothRig, gun: String, pose: String) -> String:
	var anim := "%s_%s" % [rig.facing, "idle"]
	var book: Dictionary = rig._data().SHOULDERS
	if not book.has(anim):
		return "%s %s missing shoulder table %s" % [gun, pose, anim]
	var sh: Array = book[anim][rig.body.frame]
	var mx := -1.0 if rig.is_facing_left() else 1.0
	var grip := Vector2(float(sh[0]) * mx, float(sh[1]))
	var support := Vector2(float(sh[2]) * mx, float(sh[3]))
	if rig.grip_upper.position.distance_to(grip) > 0.6:
		return "%s %s grip socket drifted (%s vs %s)" % [gun, pose, rig.grip_upper.position, grip]
	if rig.sup_upper.position.distance_to(support) > 0.6:
		return "%s %s support socket drifted (%s vs %s)" % [gun, pose, rig.sup_upper.position, support]
	return ""


func _elbows_hang(rig: GothRig, gun: String, pose: String) -> String:
	var grip_drop := rig.grip_fore.position.y - rig.grip_upper.position.y
	var support_drop := rig.sup_fore.position.y - rig.sup_upper.position.y
	if grip_drop < 1.0 or support_drop < 1.0:
		return "%s %s elbow rose above the shoulder (grip %.1f support %.1f)" % [gun, pose, grip_drop, support_drop]
	return ""


func _check_view() -> String:
	var idle := load("res://assets/art/characters/player_idle.png") as Texture2D
	var shoot := load("res://assets/art/characters/player_shoot.png") as Texture2D
	if idle == null or shoot == null:
		return "defender view check is missing the defender sprites"
	var view := PlayerView.new()
	view.setup(0, {"idle": [idle], "walk": [idle], "attack": [shoot]})
	root.add_child(view)
	var db := ContentDB.load_default()
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	var player := sim.players[0]
	player.skin = 5
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	var down := EnemyState.new()
	down.id = 1
	down.type_id = "regular_zombie"
	down.x = player.x + 6.0
	down.y = sim.config.attack_line_y + 20.0
	down.hp = 9000.0
	down.slot_x = clampf(down.x, sim.config.house_front_x_min, sim.config.house_front_x_max)
	down.attacking = true
	down.attack_timer = 30.0
	sim.enemies = [down]
	for id in GUNS:
		player.weapon_id = id
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		view.sync(player, sim)
		if view._goth == null or not view._goth.visible or view._rig.visible:
			view.free()
			return "%s did not show the Barnaby rig" % id
		if String(view._goth.rig_skin) != "barnaby":
			view.free()
			return "%s drew %s instead of Barnaby" % [id, view._goth.rig_skin]
		if not view.uses_goth_muzzle() or not view.uses_full_ik_arsenal():
			view.free()
			return "%s did not publish a full-arsenal muzzle" % id
		player.reload_duration = 2.2
		player.reload_left = 1.1
		view.sync(player, sim)
		if String(view._goth.gun.animation) != "reload":
			view.free()
			return "%s reload did not scrub the reload clip" % id
		player.reload_left = 0.0
		player.reload_duration = 0.0
	player.skin = 4
	player.weapon_id = "rifle"
	view.sync(player, sim)
	if view._goth == null or String(view._goth.rig_skin) != "agnes":
		view.free()
		return "Sister Agnes lost her modular rifle rig"
	player.skin = 0
	player.weapon_id = "rifle"
	view.sync(player, sim)
	if view._goth != null and view._goth.visible:
		view.free()
		return "the goth girl used a rifle attachment"
	if view._goth != null:
		view._goth.clear_debris()
	view.free()
	return ""
