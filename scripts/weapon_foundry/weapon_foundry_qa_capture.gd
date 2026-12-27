extends Control
class_name WeaponFoundryQaCapture

## QA stills for the Weapon Foundry at 1280x720.
##   godot --path . --resolution 1280x720 res://scenes/weapon_foundry/weapon_foundry_qa_capture.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const PanelScene := preload("res://scenes/weapon_foundry/weapon_foundry_scene.tscn")
const StoreScript := preload("res://scripts/weapon_foundry/weapon_foundry_store.gd")
const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")
const Wave := preload("res://scripts/weapon_foundry/weapon_foundry_wave.gd")
const PreviewScript := preload("res://scripts/weapon_foundry/weapon_foundry_preview.gd")
const STORE := "user://weapon_foundry_capture.json"

var _panel: WeaponFoundryPanel
var _store: WeaponFoundryStore


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().content_scale_size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	_store = StoreScript.new(STORE)
	_store.wipe_file()
	_store.reset_defaults()
	_store.grant_souls(90)
	for weapon_id in Catalog.WEAPON_IDS:
		_store.own_weapon(weapon_id)
	Wave.open_after_wave(_store, 4)
	_store.equip_weapon(Catalog.RIFLE)
	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_BAYONET)
	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SALT)
	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SCOPE)
	_store.save()

	var backdrop := ColorRect.new()
	backdrop.color = Color("241433")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_panel = PanelScene.instantiate()
	add_child(_panel)
	_panel.open_store(_store)
	_panel.select_weapon(Catalog.RIFLE)
	_panel.select_slot(Catalog.SLOT_DRUM)
	await _settle()
	await _save("weapon_foundry_ui_qa_final")

	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_DRUM)
	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_BAYONET)
	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SALT)
	_store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SCOPE)
	_panel.open_store(_store)
	_panel.select_slot(Catalog.SLOT_SALT)
	_panel.preview_sizzle()
	var preview: WeaponFoundryPreview = _panel.get("_preview")
	if preview != null:
		preview.pop_shout("SIZZLE!")
	print("upgraded ranks ", _store.mods_of(Catalog.RIFLE), " souls ", _store.souls)
	await _settle()
	await _save("weapon_foundry_upgraded_preview_qa_final")

	# Close-up of the upgraded rifle so attachment scale can be inspected.
	for child in get_children():
		if child != backdrop:
			child.visible = false
	var close := PreviewScript.new()
	close.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(close)
	close.hero = true
	close.shout_hold = true
	close.show_loadout(Catalog.RIFLE, _store.mods_of(Catalog.RIFLE))
	close.pop_shout("SIZZLE!")
	await _settle()
	await _save("weapon_foundry_rifle_closeup_qa_final")
	print("WEAPON FOUNDRY CAPTURE DONE")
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
