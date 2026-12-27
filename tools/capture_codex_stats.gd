extends Node

## QA stills for the Field Guide and Post-Run Summary.
##   godot --path . --resolution 1920x1080 res://tools/capture_codex_stats.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const TrackerScript := preload("res://scripts/codex/run_stats_tracker.gd")
const BestiaryScene := preload("res://scenes/codex/comic_bestiary_panel.tscn")
const SummaryScene := preload("res://scenes/codex/post_run_summary_card.tscn")

var _host: Control


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	TrackerScript.store_path = "user://codex_stats_capture.json"
	var db := ContentDB.load_default()
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.seed_demo()

	_host = Control.new()
	_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_host)

	var backdrop := ColorRect.new()
	backdrop.color = Color("1B2430")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host.add_child(backdrop)

	var bestiary: Control = BestiaryScene.instantiate()
	_host.add_child(bestiary)
	bestiary.call("open", db, tracker)
	bestiary.call("set_filter", "all")
	await _settle()
	await _save("codex_bestiary_qa")
	bestiary.call("next_page")
	await _settle()
	await _save("codex_bestiary_page2_qa")

	bestiary.visible = false
	var summary := tracker.finish_run(true)
	var card: Control = SummaryScene.instantiate()
	_host.add_child(card)
	card.call("show_summary", summary, db)
	await _settle()
	await _save("codex_postrun_qa")
	print("CODEX CAPTURE DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % name)
		return
	var path := ARTIFACTS.path_join("%s.png" % name)
	image.save_png(path)
	print("saved ", path)
