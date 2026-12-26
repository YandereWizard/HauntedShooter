extends Node

## Estate Ledger preview and sandbox Armory stills.
##   godot --path . --resolution 1920x1080 res://tools/capture_wacky_ui.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const STORE := "user://meta_profile_capture.json"
const SANDBOX := "user://sandbox_capture.cfg"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	MetaProgression.store_path = STORE
	MetaProgression.sandbox_path = SANDBOX
	var profile := MetaProgression.default_profile()
	profile["account_xp"] = 180
	profile["gold"] = 186
	profile["upgrades"] = {
		"foundations": 2,
		"powder": 1,
		"loader": 1,
		"tithe": 0,
		"lantern": 1,
		"coffers": 2,
	}
	MetaProgression.save_profile(profile)
	MetaProgression.set_sandbox(true)
	await _shot_ledger()
	await _shot_armory()
	print("WACKY_UI_CAPTURE_DONE")
	get_tree().quit(0)


func _shot_ledger() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	if packed == null:
		push_error("could not open the main menu")
		get_tree().quit(1)
		return
	var menu := packed.instantiate()
	add_child(menu)
	await _settle()
	if menu.has_method("_show_ledger"):
		menu.call("_show_ledger")
	await _settle()
	var ledger: Control = menu.get("_ledger")
	if ledger == null:
		push_error("estate ledger did not open")
		get_tree().quit(1)
		return
	ledger.call("select_weapon", "chandelier")
	await _settle()
	var scroll := _find_unlock_scroll(ledger)
	if scroll != null:
		scroll.scroll_horizontal = 0
	await _settle()
	await _save("estate_ledger_wacky_preview")
	menu.queue_free()
	await get_tree().process_frame


func _shot_armory() -> void:
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	if packed == null:
		push_error("could not open the battlefield")
		get_tree().quit(1)
		return
	var field := packed.instantiate()
	add_child(field)
	await _settle()
	if field == null or field.sim == null:
		push_error("battlefield did not start")
		get_tree().quit(1)
		return
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	field.sim.configure_run([], "northgate")
	field.sim.apply_meta_loadouts([MetaProgression.run_loadout()])
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)
	await _settle()
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()
	var buyer: PlayerState = field.sim.players[0]
	buyer.coins = 420
	buyer.coin_cents = 42000
	buyer.owned_weapons = ["starter_pistol"]
	buyer.take_gun("starter_pistol")
	buyer.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 4
	field.sim.shop_time = 6.0
	field.sim._roll_gun_offers(buyer)
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "guns"
		field._hud.shop_panel._key = ""
		field._hud.shop_panel.refresh(field.sim, buyer.id)
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	await _settle()
	await _settle()
	_scroll_to_sandbox(field)
	await _settle()
	await _save("armory_wacky_sandbox_icons")
	field.queue_free()


func _scroll_to_sandbox(field: Node) -> void:
	var panel: Node = field._hud.shop_panel if field._hud != null else null
	if panel == null:
		return
	var target := _find_label(panel, "Sandbox Mode")
	if target == null:
		target = _find_label(panel, "Cursed Chandelier")
	if target == null:
		return
	var scroll := _ancestor_scroll(target)
	if scroll == null:
		return
	var local := target.get_global_rect().position.y - scroll.get_global_rect().position.y
	scroll.scroll_vertical = maxi(int(scroll.scroll_vertical + local - 8.0), 0)
	var rifle := _find_label(panel, "Rifle")
	if rifle != null:
		var peek := rifle.get_global_rect().position.y - (scroll.get_global_rect().position.y + scroll.get_global_rect().size.y)
		if peek < 0.0:
			scroll.scroll_vertical = maxi(int(scroll.scroll_vertical - peek + 4.0), 0)


func _ancestor_scroll(node: Node) -> ScrollContainer:
	var walk := node.get_parent()
	while walk != null:
		if walk is ScrollContainer:
			return walk
		walk = walk.get_parent()
	return null


func _find_label(node: Node, text: String) -> Label:
	if node is Label and (node as Label).text.find(text) >= 0:
		return node
	for child in node.get_children():
		var found := _find_label(child, text)
		if found != null:
			return found
	return null


func _find_unlock_scroll(ledger: Node) -> ScrollContainer:
	for child in ledger.find_children("*", "ScrollContainer", true, false):
		var scroll := child as ScrollContainer
		if scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return scroll
	return null


func _settle() -> void:
	for _i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png("%s/%s.png" % [ARTIFACTS, name])
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err)
