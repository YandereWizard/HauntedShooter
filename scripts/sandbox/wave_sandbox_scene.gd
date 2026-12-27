extends Control
class_name WaveSandboxScene

## Standalone host for the Custom Wave Builder. Does not touch the title
## screen, HUD, or match loop. Launch Custom Wave re-emits the panel signal.

signal custom_wave_requested(wave_dict: Dictionary)

const PanelScript := preload("res://scripts/sandbox/wave_sandbox_panel.gd")
const Ink := preload("res://scripts/sandbox/wave_sandbox_ink.gd")

var panel: WaveSandboxPanel
var last_wave: Dictionary = {}


func _ready() -> void:
	Ink.fill_rect(self)
	panel = PanelScript.new()
	Ink.fill_rect(panel)
	add_child(panel)
	panel.custom_wave_requested.connect(_on_custom_wave_requested)
	if _wants_qa_capture():
		call_deferred("_capture_qa")


func current_wave_dict() -> Dictionary:
	if panel == null:
		return {}
	return panel.current_wave_dict()


func request_launch() -> Dictionary:
	if panel == null:
		return {}
	return panel.request_launch()


func _on_custom_wave_requested(wave_dict: Dictionary) -> void:
	last_wave = wave_dict.duplicate(true)
	custom_wave_requested.emit(wave_dict)


func _wants_qa_capture() -> bool:
	for arg in OS.get_cmdline_user_args():
		if str(arg) == "--qa-capture":
			return true
	for arg in OS.get_cmdline_args():
		if str(arg) == "--qa-capture":
			return true
	return false


func _capture_qa() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_window().size = Vector2i(1280, 720)
	if panel != null:
		panel.apply_preset("pumpkin_panic")
	for _i in 16:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "/opt/cursor/artifacts/wave_sandbox_qa.png"
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	if image != null:
		image.save_png(path)
		print("saved ", path, " ", image.get_width(), "x", image.get_height())
	else:
		push_error("viewport image missing for wave sandbox QA")
	get_tree().quit(0)
