extends Control
class_name WardrobeQaCapture

## QA stills for the wardrobe bench at 1280x720.
##   godot --path . --resolution 1280x720 res://scenes/wardrobe/wardrobe_qa_capture.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const BenchScene := preload("res://scenes/wardrobe/wardrobe_bench.tscn")
const StoreScript := preload("res://scripts/wardrobe/wardrobe_store.gd")
const Catalog := preload("res://scripts/wardrobe/wardrobe_catalog.gd")
const STORE := "user://wardrobe_loadout_capture.json"

var _bench: WardrobeBench
var _store: WardrobeStore


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().content_scale_size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	StoreScript.store_path = STORE
	_store = StoreScript.new()
	_store.wipe_disk()
	_store.set_progress(8, 1, 0)
	_store.equip_loadout(Catalog.DEFENDER_BARNABY, {
		"hat": "pumpkin_crown",
		"cloak": "pumpkin_punch",
		"charm": "candy_corn",
	})
	_store.equip_loadout(Catalog.DEFENDER_AGNES, {
		"hat": "tinfoil_witch_cone",
		"cloak": "parchment_ink",
		"charm": "lucky_skull",
	})
	_store.equip_loadout(Catalog.DEFENDER_GOTH, {
		"hat": "classic_brim",
		"cloak": "parchment_ink",
		"charm": "candy_corn",
	})
	_store.save_to_disk()

	var backdrop := ColorRect.new()
	backdrop.color = Color("241433")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_bench = BenchScene.instantiate()
	add_child(_bench)
	_bench.open(_store)
	_bench.select_defender(Catalog.DEFENDER_BARNABY)
	await _settle()
	await _save("wardrobe_bench_barnaby_qa")

	_store.set_preview_unlock_all(true)
	_store.equip_loadout(Catalog.DEFENDER_BARNABY, {
		"hat": "pumpkin_crown",
		"cloak": "pumpkin_punch",
		"charm": "candy_corn",
	})
	_store.equip_loadout(Catalog.DEFENDER_AGNES, {
		"hat": "tinfoil_witch_cone",
		"cloak": "violet_chapel",
		"charm": "silver_bell",
	})
	_store.equip_loadout(Catalog.DEFENDER_GOTH, {
		"hat": "brass_goggles",
		"cloak": "teal_moon",
		"charm": "tiny_ghost",
	})
	_bench.open(_store)
	_bench.select_defender(Catalog.DEFENDER_GOTH)
	await _settle()
	await _save("wardrobe_bench_cast_qa")
	print("WARDROBE CAPTURE DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % shot_name)
		return
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var path := ARTIFACTS.path_join("%s.png" % shot_name)
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())
