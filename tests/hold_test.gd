extends SceneTree
## The hold sheets, the projectile strips, and the weapon mapping stay in step.


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var doc: Dictionary = HoldBank.doc()
	if doc.is_empty():
		push_error("hold_types.json did not load")
		quit(1)
		return
	var holds: Dictionary = doc.get("types", {})
	for hold_id in ["pistol", "smg", "shoulder", "censer"]:
		var hold: Dictionary = holds.get(hold_id, {})
		var pose := load(str(hold.get("sheet", ""))) as Texture2D
		var hands := load(str(hold.get("overlay", ""))) as Texture2D
		if pose == null or hands == null or pose.get_width() != 3200 or pose.get_height() != 1000:
			push_error("hold sheet %s is missing or the wrong size" % hold_id)
			quit(1)
			return
		var poses: Array = hold.get("frames", [])
		if poses.size() != 4:
			push_error("hold %s is missing a frame pose" % hold_id)
			quit(1)
			return
	var guns := load(str(doc.get("gun_sheet", ""))) as Texture2D
	if guns == null or guns.get_width() != 2048 or guns.get_height() != 1024:
		push_error("gun sheet is missing or the wrong size")
		quit(1)
		return
	var flash := HoldBank.flash_texture()
	if flash == null or flash.get_width() != 768 or flash.get_height() != 256:
		push_error("muzzle flash strip is missing or the wrong size")
		quit(1)
		return
	var fx_map: Dictionary = doc.get("fx", {})
	for fx_id in fx_map.keys():
		var spec: Dictionary = HoldBank.fx_spec(fx_id)
		var tex := HoldBank.fx_texture(fx_id)
		var cell := int(spec.get("cell", 0))
		var frames := int(spec.get("frames", 0))
		if tex == null or cell <= 0 or tex.get_width() != cell * frames or tex.get_height() != cell:
			push_error("fx strip %s is missing or the wrong size" % fx_id)
			quit(1)
			return
	var weapons: Dictionary = doc.get("weapons", {})
	var dir := DirAccess.open("res://assets/data/weapons")
	if dir == null:
		push_error("weapon folder missing")
		quit(1)
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	var seen := 0
	while file_name != "":
		if file_name.ends_with(".tres"):
			var data := load("res://assets/data/weapons/%s" % file_name) as WeaponData
			if data == null:
				push_error("could not load %s" % file_name)
				quit(1)
				return
			var row: Dictionary = weapons.get(data.id, {})
			if str(row.get("hold", "")) != data.hold_type:
				push_error("%s hold_type %s does not match the sheet map" % [data.id, data.hold_type])
				quit(1)
				return
			seen += 1
		file_name = dir.get_next()
	if seen != weapons.size():
		push_error("weapon count %s does not match the sheet map" % seen)
		quit(1)
		return
	# Parse the pose and the projectile drawers. A script error fails the load.
	load("res://scripts/view/player_view.gd")
	load("res://scripts/view/projectile_layer.gd")
	load("res://scripts/view/fx_layer.gd")
	load("res://scripts/view/horde_fx.gd")
	print("HOLD_TEST_OK %s weapons" % seen)
	quit(0)
