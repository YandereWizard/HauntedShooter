extends Control
class_name ComicTitleQaCapture

## QA stills for the ISSUE #1 comic cover and the closing credits strip.
##   godot --path . --resolution 1920x1080 res://scenes/comic_title_screen/comic_title_qa_capture.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const TitleScene := preload("res://scenes/comic_title_screen/comic_title_screen.tscn")

var _screen: ComicTitleScreen


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	_screen = TitleScene.instantiate()
	add_child(_screen)
	_screen.cover.auto_strike = false
	_screen.cover.set_process(false)
	_screen.cue_lightning(1.0)
	_screen.cover.flash = 1.0
	_screen.cover.queue_redraw()
	await _settle()
	await _save("comic_title_cover_qa")
	_screen.open_credits()
	await _settle()
	await _save("comic_title_credits_qa")
	print("COMIC TITLE CAPTURE DONE")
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
		return
	if image.get_width() != 1920 or image.get_height() != 1080:
		image.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var path := ARTIFACTS.path_join("%s.png" % shot_name)
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())
