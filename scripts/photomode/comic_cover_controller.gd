extends Node
class_name ComicCoverController

## Comic Cover Studio controller. Frames any HauntedShooter moment as a
## printed issue: masthead, price box, Ghost Council stamp, SFX stickers,
## ink filters, and a PNG + metadata snapshot under user://comic_covers/.

signal masthead_changed(title: String)
signal filter_changed(filter_name: String)
signal stickers_changed
signal cover_exported(png_path: String, meta_path: String)

const Ink := preload("res://scripts/photomode/comic_cover_ink.gd")
const Raster := preload("res://scripts/photomode/comic_cover_raster.gd")

const MASTHEADS: Array[String] = [
	"HAUNTED SHOOTER",
	"TALES OF THE DEAD YARD",
	"NIGHT OF THE PUMPKIN KING",
	"CURSED NEIGHBORHOOD",
]
const FILTERS: Array[String] = ["CLASSIC PULP", "NEON HORROR", "MIDNIGHT INK", "CLEAN"]
const STICKER_WORDS: Array[String] = ["KRAK!", "BLAM!", "CHOMP!", "ZAP!", "BOO!"]
const STAMP := "APPROVED BY THE GHOST COUNCIL"
const EXPORT_DIR := "user://comic_covers/"
const DEFAULT_ISSUE := 13
const DEFAULT_PRICE := "15¢"
const DEFAULT_MONTH := "OCT"
const MIN_SCALE := 0.45
const MAX_SCALE := 2.4

var issue_number: int = DEFAULT_ISSUE
var price: String = DEFAULT_PRICE
var month: String = DEFAULT_MONTH
var masthead_index: int = 0
var filter_index: int = 0
var stickers: Array[Dictionary] = []
var selected_sticker: int = -1
var pending_sticker: String = "KRAK!"
var last_png_path: String = ""
var last_meta_path: String = ""

var _raster: ComicCoverRaster


func _ready() -> void:
	if stickers.is_empty():
		seed_demo_cover()


func seed_demo_cover() -> void:
	masthead_index = 0
	filter_index = 0
	issue_number = DEFAULT_ISSUE
	price = DEFAULT_PRICE
	month = DEFAULT_MONTH
	stickers.clear()
	place_sticker("KRAK!", Vector2(300, 640), -0.28, 0.92)
	place_sticker("BLAM!", Vector2(610, 500), 0.22, 0.96)
	place_sticker("BOO!", Vector2(210, 400), -0.12, 0.84)
	place_sticker("CHOMP!", Vector2(360, 930), 0.18, 0.86)
	place_sticker("ZAP!", Vector2(640, 760), -0.34, 0.86)
	selected_sticker = 0
	pending_sticker = "KRAK!"


func masthead() -> String:
	return MASTHEADS[Ink.wrap_index(masthead_index, MASTHEADS.size())]


func filter_name() -> String:
	return FILTERS[Ink.wrap_index(filter_index, FILTERS.size())]


func corner_box_text() -> String:
	return "ISSUE #%d · %s · %s" % [issue_number, price, month]


func stamp_text() -> String:
	return STAMP


func cycle_masthead(step: int = 1) -> String:
	masthead_index = Ink.wrap_index(masthead_index + step, MASTHEADS.size())
	masthead_changed.emit(masthead())
	return masthead()


func set_masthead(title: String) -> bool:
	var idx := MASTHEADS.find(title)
	if idx < 0:
		return false
	masthead_index = idx
	masthead_changed.emit(masthead())
	return true


func cycle_filter(step: int = 1) -> String:
	filter_index = Ink.wrap_index(filter_index + step, FILTERS.size())
	filter_changed.emit(filter_name())
	return filter_name()


func set_filter(name: String) -> bool:
	var idx := FILTERS.find(name)
	if idx < 0:
		return false
	filter_index = idx
	filter_changed.emit(filter_name())
	return true


func set_pending_sticker(word: String) -> bool:
	if STICKER_WORDS.find(word) < 0:
		return false
	pending_sticker = word
	return true


func place_sticker(word: String, pos: Vector2, rotation: float = 0.0, scale: float = 1.0) -> int:
	if STICKER_WORDS.find(word) < 0:
		return -1
	var sticker := {
		"text": word,
		"x": pos.x,
		"y": pos.y,
		"rotation": rotation,
		"scale": clampf(scale, MIN_SCALE, MAX_SCALE),
	}
	stickers.append(sticker)
	selected_sticker = stickers.size() - 1
	stickers_changed.emit()
	return selected_sticker


func select_sticker(index: int) -> bool:
	if index < 0 or index >= stickers.size():
		selected_sticker = -1
		return false
	selected_sticker = index
	return true


func sticker_at(index: int) -> Dictionary:
	if index < 0 or index >= stickers.size():
		return {}
	return stickers[index].duplicate()


func sticker_count() -> int:
	return stickers.size()


func move_sticker(index: int, pos: Vector2) -> bool:
	if index < 0 or index >= stickers.size():
		return false
	stickers[index]["x"] = pos.x
	stickers[index]["y"] = pos.y
	stickers_changed.emit()
	return true


func rotate_sticker(index: int, radians: float) -> bool:
	if index < 0 or index >= stickers.size():
		return false
	stickers[index]["rotation"] = radians
	stickers_changed.emit()
	return true


func nudge_rotation(index: int, delta: float) -> bool:
	if index < 0 or index >= stickers.size():
		return false
	return rotate_sticker(index, float(stickers[index]["rotation"]) + delta)


func scale_sticker(index: int, scale: float) -> bool:
	if index < 0 or index >= stickers.size():
		return false
	stickers[index]["scale"] = clampf(scale, MIN_SCALE, MAX_SCALE)
	stickers_changed.emit()
	return true


func nudge_scale(index: int, delta: float) -> bool:
	if index < 0 or index >= stickers.size():
		return false
	return scale_sticker(index, float(stickers[index]["scale"]) + delta)


func remove_sticker(index: int) -> bool:
	if index < 0 or index >= stickers.size():
		return false
	stickers.remove_at(index)
	if selected_sticker >= stickers.size():
		selected_sticker = stickers.size() - 1
	stickers_changed.emit()
	return true


func hit_sticker(pos: Vector2) -> int:
	for i in range(stickers.size() - 1, -1, -1):
		var sticker: Dictionary = stickers[i]
		var center := Vector2(float(sticker["x"]), float(sticker["y"]))
		var radius := 78.0 * float(sticker["scale"])
		if center.distance_to(pos) <= radius:
			return i
	return -1


func cover_metadata() -> Dictionary:
	var packed: Array = []
	for sticker in stickers:
		packed.append({
			"text": str(sticker.get("text", "")),
			"x": float(sticker.get("x", 0.0)),
			"y": float(sticker.get("y", 0.0)),
			"rotation": float(sticker.get("rotation", 0.0)),
			"scale": float(sticker.get("scale", 1.0)),
		})
	return {
		"masthead": masthead(),
		"issue": issue_number,
		"price": price,
		"month": month,
		"corner_box": corner_box_text(),
		"stamp": stamp_text(),
		"filter": filter_name(),
		"stickers": packed,
		"cover_size": [Raster.COVER_SIZE.x, Raster.COVER_SIZE.y],
	}


func render_image() -> Image:
	if _raster == null:
		_raster = Raster.new()
	return _raster.render(cover_metadata())


func export_cover(basename: String = "") -> Dictionary:
	_ensure_export_dir()
	var slug := basename
	if slug.is_empty():
		slug = "%s_issue_%d" % [_slug(masthead()), issue_number]
	var png_path := EXPORT_DIR.path_join("%s.png" % slug)
	var meta_path := EXPORT_DIR.path_join("%s.json" % slug)
	var image := render_image()
	var png_err := image.save_png(png_path)
	var meta := cover_metadata()
	meta["png"] = png_path
	meta["metadata"] = meta_path
	var file := FileAccess.open(meta_path, FileAccess.WRITE)
	var meta_ok := file != null
	if file != null:
		file.store_string(JSON.stringify(meta, "\t"))
		file.close()
	last_png_path = png_path
	last_meta_path = meta_path
	var ok := png_err == OK and meta_ok and FileAccess.file_exists(png_path) and FileAccess.file_exists(meta_path)
	if ok:
		cover_exported.emit(png_path, meta_path)
	return {
		"ok": ok,
		"png_path": png_path,
		"meta_path": meta_path,
		"metadata": meta,
		"png_error": png_err,
	}


func _ensure_export_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(EXPORT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _slug(title: String) -> String:
	var out := title.to_lower().replace(" ", "_")
	var cleaned := ""
	for i in out.length():
		var ch := out.substr(i, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_":
			cleaned += ch
	return cleaned if not cleaned.is_empty() else "haunted_shooter"
