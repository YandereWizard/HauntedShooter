extends SceneTree

## Comic Cover Studio: masthead cycling, sticker transforms, filters, PNG export.
##   godot --headless --path . -s res://tests/photo_mode_test.gd

const ControllerScript := preload("res://scripts/photomode/comic_cover_controller.gd")
const DemoScene := preload("res://scenes/photomode/comic_cover_demo.tscn")
const EXPORT_DIR := "user://comic_covers/"
const TEST_SLUG := "photo_mode_test_cover"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe_exports()
	var message := _check_masthead_cycling()
	if message == "":
		message = _check_sticker_placement_and_transform()
	if message == "":
		message = _check_filter_switching()
	if message == "":
		message = _check_png_export()
	if message == "":
		message = await _check_demo_scene()
	_wipe_exports()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("PHOTO MODE PASS")
	quit(0)


func _wipe_exports() -> void:
	var abs_dir := ProjectSettings.globalize_path(EXPORT_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	var dir := DirAccess.open(EXPORT_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir():
			dir.remove(name)
		name = dir.get_next()
	dir.list_dir_end()


func _check_masthead_cycling() -> String:
	var cover: ComicCoverController = ControllerScript.new()
	cover.seed_demo_cover()
	if cover.masthead() != "HAUNTED SHOOTER":
		cover.free()
		return "default masthead should be HAUNTED SHOOTER"
	if cover.corner_box_text() != "ISSUE #13 · 15¢ · OCT":
		cover.free()
		return "corner box should read ISSUE #13 · 15¢ · OCT, got %s" % cover.corner_box_text()
	if cover.stamp_text() != "APPROVED BY THE GHOST COUNCIL":
		cover.free()
		return "stamp should read APPROVED BY THE GHOST COUNCIL"
	var seen: Array[String] = [cover.masthead()]
	for _i in 3:
		seen.append(cover.cycle_masthead(1))
	if seen != ["HAUNTED SHOOTER", "TALES OF THE DEAD YARD", "NIGHT OF THE PUMPKIN KING", "CURSED NEIGHBORHOOD"]:
		cover.free()
		return "masthead cycle order mismatch: %s" % str(seen)
	if cover.cycle_masthead(1) != "HAUNTED SHOOTER":
		cover.free()
		return "masthead cycle should wrap to HAUNTED SHOOTER"
	if cover.cycle_masthead(-1) != "CURSED NEIGHBORHOOD":
		cover.free()
		return "masthead reverse cycle should wrap to CURSED NEIGHBORHOOD"
	if not cover.set_masthead("NIGHT OF THE PUMPKIN KING"):
		cover.free()
		return "set_masthead should accept NIGHT OF THE PUMPKIN KING"
	if cover.set_masthead("NOT A REAL TITLE"):
		cover.free()
		return "unknown masthead should be rejected"
	cover.free()
	return ""


func _check_sticker_placement_and_transform() -> String:
	var cover: ComicCoverController = ControllerScript.new()
	cover.seed_demo_cover()
	cover.stickers.clear()
	var idx := cover.place_sticker("KRAK!", Vector2(320, 540), -0.25, 1.0)
	if idx != 0 or cover.sticker_count() != 1:
		cover.free()
		return "placing KRAK! should create sticker 0"
	if cover.place_sticker("NOPE!", Vector2(10, 10)) != -1:
		cover.free()
		return "unknown sticker words should be rejected"
	cover.place_sticker("BLAM!", Vector2(600, 500), 0.1, 1.2)
	cover.place_sticker("CHOMP!", Vector2(280, 820), 0.0, 0.9)
	cover.place_sticker("ZAP!", Vector2(700, 740), -0.4, 1.1)
	cover.place_sticker("BOO!", Vector2(190, 380), 0.2, 0.8)
	if cover.sticker_count() != 5:
		cover.free()
		return "five comic SFX stickers should be placeable"
	if not cover.move_sticker(0, Vector2(333, 555)):
		cover.free()
		return "move_sticker should accept a live index"
	var moved: Dictionary = cover.sticker_at(0)
	if absf(float(moved["x"]) - 333.0) > 0.01 or absf(float(moved["y"]) - 555.0) > 0.01:
		cover.free()
		return "moved sticker should keep the new cover position"
	if not cover.rotate_sticker(1, 0.75):
		cover.free()
		return "rotate_sticker should accept a live index"
	if absf(float(cover.sticker_at(1)["rotation"]) - 0.75) > 0.0001:
		cover.free()
		return "rotated sticker should store the new angle"
	if not cover.scale_sticker(2, 1.6):
		cover.free()
		return "scale_sticker should accept a live index"
	if absf(float(cover.sticker_at(2)["scale"]) - 1.6) > 0.0001:
		cover.free()
		return "scaled sticker should store the new scale"
	cover.scale_sticker(2, 9.0)
	if absf(float(cover.sticker_at(2)["scale"]) - cover.MAX_SCALE) > 0.0001:
		cover.free()
		return "sticker scale should clamp to MAX_SCALE"
	cover.nudge_rotation(1, 0.25)
	if absf(float(cover.sticker_at(1)["rotation"]) - 1.0) > 0.0001:
		cover.free()
		return "nudge_rotation should add to the stored angle"
	var hit := cover.hit_sticker(Vector2(333, 555))
	if hit != 0:
		cover.free()
		return "hit_sticker should find the moved KRAK! burst"
	if not cover.remove_sticker(4) or cover.sticker_count() != 4:
		cover.free()
		return "remove_sticker should drop the last burst"
	cover.free()
	return ""


func _check_filter_switching() -> String:
	var cover: ComicCoverController = ControllerScript.new()
	cover.seed_demo_cover()
	if cover.filter_name() != "CLASSIC PULP":
		cover.free()
		return "default filter should be CLASSIC PULP"
	var seen: Array[String] = [cover.filter_name()]
	for _i in 3:
		seen.append(cover.cycle_filter(1))
	if seen != ["CLASSIC PULP", "NEON HORROR", "MIDNIGHT INK", "CLEAN"]:
		cover.free()
		return "filter cycle order mismatch: %s" % str(seen)
	if cover.cycle_filter(1) != "CLASSIC PULP":
		cover.free()
		return "filter cycle should wrap to CLASSIC PULP"
	if not cover.set_filter("MIDNIGHT INK"):
		cover.free()
		return "set_filter should accept MIDNIGHT INK"
	if cover.filter_name() != "MIDNIGHT INK":
		cover.free()
		return "filter_name should report MIDNIGHT INK"
	if cover.set_filter("SEPIA"):
		cover.free()
		return "unknown filters should be rejected"
	cover.free()
	return ""


func _check_png_export() -> String:
	var cover: ComicCoverController = ControllerScript.new()
	cover.seed_demo_cover()
	cover.set_masthead("HAUNTED SHOOTER")
	cover.set_filter("CLASSIC PULP")
	var result: Dictionary = cover.export_cover(TEST_SLUG)
	if not bool(result.get("ok", false)):
		cover.free()
		return "export_cover should write PNG and metadata"
	var png_path := str(result.get("png_path", ""))
	var meta_path := str(result.get("meta_path", ""))
	if not png_path.begins_with("user://comic_covers/"):
		cover.free()
		return "PNG should land under user://comic_covers/"
	if not FileAccess.file_exists(png_path):
		cover.free()
		return "exported PNG is missing"
	if not FileAccess.file_exists(meta_path):
		cover.free()
		return "exported metadata is missing"
	var png := FileAccess.open(png_path, FileAccess.READ)
	if png == null:
		cover.free()
		return "exported PNG could not be opened"
	var magic := png.get_buffer(8)
	png.close()
	var expected := PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
	if magic != expected:
		cover.free()
		return "exported file is not a PNG"
	var image := Image.new()
	if image.load(png_path) != OK:
		cover.free()
		return "exported PNG did not load as an Image"
	if image.get_width() != 900 or image.get_height() != 1200:
		cover.free()
		return "exported cover should be 900x1200, got %dx%d" % [image.get_width(), image.get_height()]
	var sample := image.get_pixel(450, 80)
	if sample.a < 0.9:
		cover.free()
		return "exported cover masthead should be opaque"
	var cream := 0
	var ink := 0
	for y in range(50, 110):
		for x in range(240, 680):
			var px := image.get_pixel(x, y)
			if px.r > 0.85 and px.g > 0.80 and px.b > 0.65:
				cream += 1
			if px.r < 0.25 and px.g < 0.18 and px.b < 0.14:
				ink += 1
	if cream < 800 or ink < 400:
		cover.free()
		return "exported masthead should print cream title ink on the banner"
	var meta_file := FileAccess.open(meta_path, FileAccess.READ)
	if meta_file == null:
		cover.free()
		return "metadata file could not be opened"
	var parsed: Variant = JSON.parse_string(meta_file.get_as_text())
	meta_file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		cover.free()
		return "metadata should parse as a dictionary"
	var meta: Dictionary = parsed
	if str(meta.get("masthead", "")) != "HAUNTED SHOOTER":
		cover.free()
		return "metadata masthead mismatch"
	if str(meta.get("corner_box", "")) != "ISSUE #13 · 15¢ · OCT":
		cover.free()
		return "metadata corner box mismatch"
	if str(meta.get("stamp", "")) != "APPROVED BY THE GHOST COUNCIL":
		cover.free()
		return "metadata stamp mismatch"
	if str(meta.get("filter", "")) != "CLASSIC PULP":
		cover.free()
		return "metadata filter mismatch"
	if meta.get("stickers", []).size() < 3:
		cover.free()
		return "metadata should list the placed stickers"
	cover.free()
	return ""


func _check_demo_scene() -> String:
	root.size = Vector2i(1920, 1080)
	var packed := DemoScene.instantiate()
	if packed == null:
		return "comic cover demo scene did not instantiate"
	root.add_child(packed)
	await process_frame
	await process_frame
	var cover: ComicCoverController = packed.get("controller")
	if cover == null:
		packed.queue_free()
		return "demo should own a ComicCoverController"
	if cover.masthead() != "HAUNTED SHOOTER":
		packed.queue_free()
		return "demo should open on the HAUNTED SHOOTER masthead"
	if cover.sticker_count() < 3:
		packed.queue_free()
		return "demo cover should open with placed SFX stickers"
	cover.cycle_masthead(1)
	if cover.masthead() != "TALES OF THE DEAD YARD":
		packed.queue_free()
		return "demo controller should cycle mastheads"
	cover.cycle_filter(1)
	if cover.filter_name() != "NEON HORROR":
		packed.queue_free()
		return "demo controller should cycle filters"
	var frame: Control = packed.get("frame")
	if frame == null:
		packed.queue_free()
		return "demo should show a live comic cover frame"
	packed.queue_free()
	return ""
