extends Node

## QA still of the comic controls and accessibility panel.
##   godot --path . --resolution 1280x720 res://scenes/input/capture_controls_panel.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const SHOT_NAME := "controls_accessibility_panel_qa"


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	InputConfigStore.path = "user://controls_config_capture.json"
	InputConfigStore.erase_file()
	var packed := load("res://scenes/input/controls_accessibility_panel.tscn") as PackedScene
	if packed == null:
		push_error("controls panel scene missing")
		get_tree().quit(1)
		return
	var panel := packed.instantiate()
	add_child(panel)
	await _settle()
	if panel.has_method("refresh"):
		panel.call("refresh")
	await _settle()
	await _save()
	InputConfigStore.erase_file()
	InputConfigStore.reset_path()
	print("CONTROLS_PANEL_CAPTURE_DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("viewport ", image.get_width(), "x", image.get_height())
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var artifact := "%s/%s.png" % [ARTIFACTS, SHOT_NAME]
	var err := image.save_png(artifact)
	print("shot ", SHOT_NAME, " ", image.get_width(), "x", image.get_height(), " err=", err)
