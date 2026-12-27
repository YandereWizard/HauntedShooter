extends Control
class_name ComicPerkQaCapture

## QA still of the 3-card Comic Perk Draft at 1920x1080.
##   godot --path . --resolution 1920x1080 res://scenes/comic_perks/comic_perk_qa_capture.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const DemoScene := preload("res://scenes/comic_perks/comic_perk_demo.tscn")

var _demo: ComicPerkDemo


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	_demo = DemoScene.instantiate()
	add_child(_demo)
	await _settle()
	_demo.open_showcase()
	await _settle()
	await _save("comic_perk_draft_qa")
	print("COMIC PERK DRAFT CAPTURE DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 16:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % shot_name)
		get_tree().quit(1)
		return
	var path := ARTIFACTS.path_join("%s.png" % shot_name)
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())
