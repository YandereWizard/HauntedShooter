extends Node

## Blood Moon atmosphere and the four House HP scar tiers.
##   godot --path . --resolution 1920x1080 res://tools/capture_blood_moon_fx.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"
const DOC_DIR := "res://docs/screenshots"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC_DIR))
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
	_ready_match(field)
	for _i in 10:
		await get_tree().process_frame
	field.set_process(false)
	if field._environment != null:
		field._environment.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	_disarm(field)

	await _shot_blood_moon(field)
	await _shot_house_states(field)
	print("BLOOD_MOON_FX_CAPTURE_DONE")
	get_tree().quit(0)


func _ready_match(field: Node) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	field.sim.configure_run([BloodMoon.CRIMSON_TIDE, BloodMoon.ENDLESS_FOG], "northgate")
	if field.sim.players.size() > 0:
		field.sim.command_pick(field.sim.players[0].id, "flask")
		field.sim.command_pick_ready(field.sim.players[0].id)


func _disarm(field: Node) -> void:
	for player in field.sim.players:
		player.cooldown = 100.0


func _clear(field: Node) -> void:
	field.sim.defense_state["gate"] = {"owned": false, "hp": 0.0}
	field.sim.defense_state["boards"] = {"owned": false, "hp": 0.0}
	for survivor in field.sim.survivors:
		survivor.owned = false
	field.sim.enemies.clear()
	field.sim.projectiles.clear()


func _add(field: Node, id: int, type_id: String, x: float, y: float) -> void:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = 80.0
	foe.slot_x = x
	foe.attacking = false
	field.sim.enemies.append(foe)


func _sync(field: Node) -> void:
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _settle(frames: int = 8) -> void:
	for _i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _shot_blood_moon(field: Node) -> void:
	_clear(field)
	field.sim.house_hp = field.sim.house_max()
	field.sim.wave_index = 29
	field.sim.configure_run([BloodMoon.CRIMSON_TIDE], "northgate")
	var y: float = field.sim.config.attack_line_y + 210.0
	_add(field, 1, "regular_zombie", 560.0, y + 18.0)
	_add(field, 2, "heavy_zombie", 760.0, y + 6.0)
	_add(field, 3, "fast_skeleton", 980.0, y + 28.0)
	_add(field, 4, "ghoul", 1180.0, y + 10.0)
	_add(field, 5, "grave_brute", 1380.0, y)
	if field._environment != null:
		field._environment.sync_blood_moon(field.sim)
		field._environment.snap_blood_moon()
		field._environment.sync_moon(field.sim)
		field._environment.snap_moon()
		field._environment.seek_sky(4.2)
		field._environment.flash = 0.0
		if field._environment.mansion != null:
			field._environment.mansion.modulate = Color.WHITE
	_sync(field)
	if field._environment != null:
		field._environment.cue_lightning()
		field._environment._advance_sky(0.05)
		field._environment.queue_redraw()
	await _settle(3)
	await _save_viewport("blood_moon_atmosphere_qa")


func _shot_house_states(field: Node) -> void:
	_clear(field)
	field.sim.configure_run([], "northgate")
	field.sim.wave_index = 0
	field.sim.wave_killed = 0
	field.sim.wave_size = 5
	if field._environment != null:
		field._environment.sync_blood_moon(field.sim)
		field._environment.snap_blood_moon()
		field._environment.sync_moon(field.sim)
		field._environment.snap_moon()
		field._environment.seek_sky(1.1)
	var ratios: Array[float] = [1.0, 0.68, 0.42, 0.18]
	var panels: Array[Image] = []
	for ratio in ratios:
		field.sim.house_hp = field.sim.house_max() * ratio
		if field._environment != null:
			field._environment.sync_house(field.sim.house_hp, field.sim.house_max())
			field._environment.snap_house_scars()
			field._environment.flash = 0.0
			if field._environment.mansion != null:
				field._environment.mansion.modulate = Color.WHITE
		_sync(field)
		await _settle(8)
		var image := get_viewport().get_texture().get_image()
		panels.append(image)
	var sheet := _compose_states(panels)
	_write_png(sheet, "house_damage_states_qa")


func _compose_states(panels: Array[Image]) -> Image:
	var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.06, 0.05, 0.07, 1.0))
	var labels_y := 18
	for i in panels.size():
		var src: Image = panels[i]
		if src.get_format() != Image.FORMAT_RGBA8:
			src.convert(Image.FORMAT_RGBA8)
		var crop := src.get_region(Rect2i(640, 0, 680, 560))
		crop.resize(456, 376, Image.INTERPOLATE_NEAREST)
		var dest := Vector2i(18 + i * 476, 78)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), dest)
		# Front rail sits lower than the facade crop, so stamp that strip too.
		var rail := src.get_region(Rect2i(800, 90, 360, 70))
		rail.resize(456, 88, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(rail, Rect2i(Vector2i.ZERO, rail.get_size()), Vector2i(dest.x, dest.y + 384))
		_stamp_bar(sheet, dest.x, 48, 456, _tier_color(i))
		_stamp_label(sheet, dest.x + 12, labels_y, i)
	return sheet


func _tier_color(index: int) -> Color:
	match index:
		0:
			return Color(0.86, 0.74, 0.38, 1.0)
		1:
			return Color(0.90, 0.62, 0.28, 1.0)
		2:
			return Color(0.86, 0.42, 0.22, 1.0)
		_:
			return Color(0.82, 0.24, 0.20, 1.0)


func _stamp_bar(sheet: Image, x: int, y: int, w: int, color: Color) -> void:
	for py in range(y, y + 10):
		for px in range(x, x + w):
			if px >= 0 and py >= 0 and px < sheet.get_width() and py < sheet.get_height():
				sheet.set_pixel(px, py, color)


func _stamp_label(sheet: Image, x: int, y: int, index: int) -> void:
	# Block digits so the four HP tiers stay readable without a HUD font pass.
	var marks: PackedStringArray = PackedStringArray(["100", "68", "42", "18"])
	var text := marks[index]
	var cursor := x
	for ch in text:
		_stamp_digit(sheet, cursor, y, ch)
		cursor += 12
	_stamp_digit(sheet, cursor, y, "%")


func _stamp_digit(sheet: Image, x: int, y: int, glyph: String) -> void:
	var rows: Array = _glyph(glyph)
	for gy in rows.size():
		var row := str(rows[gy])
		for gx in row.length():
			if row[gx] != "#":
				continue
			for oy in 2:
				for ox in 2:
					var px := x + gx * 2 + ox
					var py := y + gy * 2 + oy
					if px >= 0 and py >= 0 and px < sheet.get_width() and py < sheet.get_height():
						sheet.set_pixel(px, py, Color(0.96, 0.90, 0.72, 1.0))


func _glyph(glyph: String) -> Array:
	match glyph:
		"0":
			return [".##.", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."]
		"1":
			return ["..#.", ".##.", "..#.", "..#.", "..#.", "..#.", ".###"]
		"2":
			return [".##.", "#..#", "...#", "..#.", ".#..", "#...", "####"]
		"4":
			return ["#..#", "#..#", "#..#", "####", "...#", "...#", "...#"]
		"6":
			return [".##.", "#...", "#...", "###.", "#..#", "#..#", ".##."]
		"8":
			return [".##.", "#..#", "#..#", ".##.", "#..#", "#..#", ".##."]
		"%":
			return ["#..#", "...#", "..#.", ".#..", "#...", "#..#", "...."]
		_:
			return ["....", "....", "....", "....", "....", "....", "...."]


func _save_viewport(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_write_png(image, shot_name)


func _write_png(image: Image, shot_name: String) -> void:
	var artifact := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var docs := "%s/%s.png" % [ProjectSettings.globalize_path(DOC_DIR), shot_name]
	var err_a := image.save_png(artifact)
	var err_d := image.save_png(docs)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " artifact=", err_a, " docs=", err_d)
