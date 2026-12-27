extends Node

## QA still of comic haunted weather FX plus the slide-in alert banner.
##   godot --path . --resolution 1920x1080 res://scenes/haunted_weather/haunted_weather_qa.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"
const DOC_DIR := "res://docs/screenshots"
const PreviewScene := preload("res://scenes/haunted_weather/haunted_weather_preview.tscn")
const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC_DIR))
	var preview = PreviewScene.instantiate()
	add_child(preview)
	await get_tree().process_frame
	await get_tree().process_frame
	if preview.runtime == null:
		push_error("preview runtime missing")
		get_tree().quit(1)
		return
	preview.set_process(false)
	preview.runtime.set_process(false)
	preview._start_wave()
	preview._force(Catalog.BLOOD_MOON)
	for _i in 18:
		preview.runtime.director.tick(1.0 / 30.0, preview.sim)
		preview.runtime.fx.tick(1.0 / 30.0)
		preview.runtime.banner.sync_from(preview.runtime.director)
		preview.runtime.banner.advance(1.0 / 30.0)
		preview._refresh()
		preview.queue_redraw()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("could not grab viewport")
		get_tree().quit(1)
		return
	var artifact := ARTIFACT_DIR.path_join("haunted_weather_qa.png")
	var doc := ProjectSettings.globalize_path(DOC_DIR.path_join("haunted_weather_qa.png"))
	image.save_png(artifact)
	image.save_png(doc)
	print("HAUNTED WEATHER QA CAPTURE DONE ", artifact)
	get_tree().quit(0)
