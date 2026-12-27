extends Control
class_name ComicEmoteQa

## QA still of the open radial wheel plus live comic speech bubbles.
##   godot --path . --resolution 1920x1080 res://scenes/comic_emotes/comic_emote_qa.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const StageScene := preload("res://scenes/comic_emotes/comic_emote_demo.tscn")

var _stage: ComicEmoteStage


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().content_scale_size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	_stage = StageScene.instantiate()
	add_child(_stage)
	await _settle()
	_stage.prepare_qa_shot()
	await _settle()
	await _save("comic_emotes_qa")
	print("COMIC EMOTES CAPTURE DONE")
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
	if image.get_width() != 1920 or image.get_height() != 1080:
		image.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var path := ARTIFACTS.path_join("%s.png" % shot_name)
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())
