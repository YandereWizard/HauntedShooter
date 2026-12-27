extends Control

## QA still of the Comic Audio Mixer at 1920x1080.
##   godot --path . --resolution 1920x1080 res://scenes/comic_audio/comic_audio_qa_capture.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const OverlayScene := preload("res://scenes/comic_audio/comic_mixer_overlay.tscn")
const STORE := "user://comic_audio_mixer_capture.json"

var overlay: ComicMixerOverlay


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().content_scale_size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	set_anchors_preset(Control.PRESET_FULL_RECT)

	overlay = OverlayScene.instantiate()
	overlay.settings_path = STORE
	add_child(overlay)
	overlay.open()
	if overlay.score != null:
		overlay.score.settings_path = STORE
		overlay.score.set_master(0.86)
		overlay.score.set_music(0.74)
		overlay.score.set_sfx_volume(0.82)
		overlay.score.set_muted(false)
		overlay.score.set_state("high_intensity")
		overlay.score.set_wave_intensity(0.88)
		overlay.score.play_sfx("pow_crit")
	overlay.call("_sync_from_score")
	await _settle()
	if overlay.score != null:
		overlay.score.play_sfx("pow_crit")
		overlay.pose_vu(0.86, 0.92)
	await _settle()
	await _save("comic_audio_mixer_qa")
	if overlay != null and overlay.score != null:
		overlay.score.halt()
	print("COMIC AUDIO CAPTURE DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 18:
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
