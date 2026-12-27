extends Control

## QA stills for the comic intro strip and lore Codex.
##   godot --path . --resolution 1920x1080 res://scenes/comic_codex/comic_codex_capture.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const IntroScene := preload("res://scenes/comic_codex/comic_intro_strip.tscn")
const CodexScene := preload("res://scenes/comic_codex/lore_codex_page.tscn")
const ProgressScript := preload("res://scripts/comic_codex/lore_progress.gd")
const STORE := "user://comic_lore_codex_capture.json"

var _intro: Control
var _codex: Control
var _progress: LoreProgress


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	ProgressScript.store_path = STORE
	_progress = ProgressScript.new()
	_progress.wipe_disk()
	_progress.seed_demo()
	_progress.save_to_disk()

	var backdrop := ColorRect.new()
	backdrop.color = Color("1B1430")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_intro = IntroScene.instantiate()
	add_child(_intro)
	_intro.call("start")
	_intro.call("reveal_all")
	await _settle()
	await _save("comic_intro_strip_qa")

	_intro.visible = false
	_codex = CodexScene.instantiate()
	add_child(_codex)
	_codex.call("open", _progress)
	_codex.call("set_tab", "monsters")
	_codex.call("select_entry", "rindwalker")
	await _settle()
	await _save("comic_lore_codex_qa")

	_codex.call("set_tab", "hunters")
	_codex.call("select_entry", "p5_agnes")
	await _settle()
	await _save("comic_lore_codex_hunters_qa")

	_codex.call("set_tab", "maps")
	_codex.call("select_entry", "northgate")
	await _settle()
	await _save("comic_lore_codex_maps_qa")
	print("COMIC CODEX CAPTURE DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % shot_name)
		return
	var path := ARTIFACTS.path_join("%s.png" % shot_name)
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())
