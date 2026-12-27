extends Node

## QA still of the Daily Challenge corkboard at 1280x720.
##   godot --path . --resolution 1280x720 res://scenes/daily_challenge/daily_challenge_capture.tscn

const ARTIFACT := "/opt/cursor/artifacts/daily_challenge_board_qa.png"
const DemoScene := preload("res://scenes/daily_challenge/daily_challenge_demo.tscn")

var _viewport: SubViewport


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_tree().root.content_scale_size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.transparent_bg = false
	_viewport.handle_input_locally = false
	add_child(_viewport)

	var demo := DemoScene.instantiate()
	_viewport.add_child(demo)
	await _settle()
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	if image == null:
		push_error("viewport image missing for daily challenge board")
		get_tree().quit(1)
		return
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	image.save_png(ARTIFACT)
	print("saved ", ARTIFACT, " ", image.get_width(), "x", image.get_height())
	get_tree().quit(0)


func _settle() -> void:
	for _i in 18:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
