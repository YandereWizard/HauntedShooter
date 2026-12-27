extends Node
## Frame-by-frame Barnaby walk, aim, recoil, and reload stills.
##   godot --path . --resolution 1920x1080 res://tools/capture_barnaby_polish.tscn

const TMP := "/tmp/barnaby_polish"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(TMP)
	var stage := _stage()
	var rig := _make_rig(stage)
	rig.use_attachment("starter_pistol")
	var aim := rig.global_position + Vector2(620, 40)
	for frame in 8:
		rig.present(true, aim, true, 1.0, "aim", 0, frame)
		await _save_pose("%s/walk_%d.png" % [TMP, frame])
	var aims := [
		["aim_right", Vector2(620, 20)],
		["aim_down", Vector2(280, 420)],
		["aim_up", Vector2(240, -360)],
		["aim_left", Vector2(-620, 20)],
	]
	for row in aims:
		rig.present(false, rig.global_position + (row[1] as Vector2), true, 1.0, "aim", 0, -1)
		await _save_pose("%s/%s.png" % [TMP, str(row[0])])
	var shoot_last := maxi(rig.gun_frame_count("shoot") - 1, 0)
	for frame in [0, 1, 2, 4, shoot_last]:
		rig.present(false, aim, true, 1.0, "shoot", int(frame), -1)
		await _save_pose("%s/shoot_%d.png" % [TMP, int(frame)])
	rig.use_attachment("rifle")
	var drop_frame := 3
	for frame in [0, 3, 6, 8, 12, 16]:
		var held := mini(frame, maxi(rig.gun_frame_count("reload") - 1, 0))
		for step in held + 1:
			rig.present(false, rig.global_position + Vector2(0, 400), true, 1.0, "reload", step, 0)
		for _wait in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await _save_pose("%s/reload_%d.png" % [TMP, held])
		if held == drop_frame:
			await _save_pose("%s/reload_drop.png" % TMP)
		rig.clear_debris()
	rig.queue_free()
	stage.queue_free()
	print("BARNABY_POLISH_CAPTURE_DONE")
	get_tree().quit(0)


func _make_rig(stage: Node2D) -> GothRig:
	var rig := (load("res://assets/art/characters/barnaby/barnaby_rig.tscn") as PackedScene).instantiate() as GothRig
	rig.player_controlled = false
	stage.add_child(rig)
	rig.fit(280.0)
	rig.position += Vector2(960, 780)
	return rig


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
