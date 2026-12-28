extends Node

## Standalone host for the Comic Armory Trophy Wall. Seeds mixed mastery
## tiers, exposes the +25 Kills QA button, and can write a QA screenshot.

const TrackerScript := preload("res://scripts/mastery/weapon_mastery_tracker.gd")
const WallScene := preload("res://scenes/mastery/weapon_mastery_wall.tscn")
const ARTIFACT := "/opt/cursor/artifacts/weapon_mastery_wall_qa.png"
const DEMO_STORE := "user://weapon_mastery_demo.json"

var tracker: WeaponMasteryTracker
var wall: WeaponMasteryWall


func _ready() -> void:
	TrackerScript.store_path = DEMO_STORE
	tracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.seed_demo()
	var layer := CanvasLayer.new()
	add_child(layer)
	var host := Control.new()
	host.name = "MasteryHost"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(host)
	wall = WallScene.instantiate()
	host.add_child(wall)
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.set_qa_visible(true)
	wall.bind(tracker)
	wall.select_weapon("starter_pistol")
	wall.preview_skin("starter_pistol", 4)
	if _wants_capture():
		call_deferred("_capture_qa")


func _wants_capture() -> bool:
	if OS.get_environment("MASTERY_QA_CAPTURE") == "1":
		return true
	for arg in OS.get_cmdline_user_args():
		if str(arg) == "--capture-qa":
			return true
	return false


func _capture_qa() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	for _i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(ARTIFACT)
	print("MASTERY_QA_SHOT ", image.get_width(), "x", image.get_height(), " err=", err)
	get_tree().quit(0 if err == OK else 1)
