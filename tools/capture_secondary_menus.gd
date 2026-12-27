extends Node

## Secondary menu and overlay stills at 1280×720.
##   godot --path . --resolution 1280x720 res://tools/capture_secondary_menus.tscn
## Optional: HAUNTED_SHOT_PREFIX=before_ writes before_* names.

const ARTIFACTS := "/opt/cursor/artifacts"
const DOCS := "res://docs/screenshots"
const STORE := "user://meta_profile_secondary_capture.json"
const SANDBOX := "user://sandbox_secondary_capture.cfg"
const RECORDS := "user://records_secondary_capture.cfg"

var _prefix := ""


func _ready() -> void:
	_prefix = OS.get_environment("HAUNTED_SHOT_PREFIX")
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOCS))
	MetaProgression.store_path = STORE
	MetaProgression.sandbox_path = SANDBOX
	MatchRecords.store_path = RECORDS
	MatchRecords.clear()
	MatchRecords.force(12, 180)
	var profile := MetaProgression.default_profile()
	profile["account_xp"] = 210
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
	MetaProgression.set_sandbox(false)
	await _shot_menu_screens()
	await _shot_match_screens()
	print("SECONDARY_MENUS_CAPTURE_DONE")
	get_tree().quit(0)


func _shot_menu_screens() -> void:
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
	if ledger != null:
		ledger.call("select_weapon", "rifle")
	await _settle()
	await _save("secondary_menus_ledger_qa")
	if menu.has_method("_show_title"):
		menu.call("_show_title")
	await _settle()
	if menu.has_method("_show_settings"):
		menu.call("_show_settings")
	await _settle()
	await _save("secondary_menus_settings_qa")
	if menu.has_method("_show_title"):
		menu.call("_show_title")
	await _settle()
	Net.player_name = "Host"
	if menu.has_method("_open_host"):
		menu.call("_open_host")
	await _settle()
	if menu.has_method("_place_panel"):
		menu.call("_place_panel")
	await _settle()
	await _save("secondary_menus_lobby_qa")
	if menu.has_method("_leave_lobby"):
		menu.call("_leave_lobby")
	menu.queue_free()
	await get_tree().process_frame
	if Net.session != null:
		Net.session.leave()
		Net.session = null


func _shot_match_screens() -> void:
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
	_ready_pick(field)
	await _settle()
	await _save("secondary_menus_ability_qa")
	_open_shop(field)
	await _settle()
	await _save("secondary_menus_shop_qa")
	_open_pause_settings(field)
	await _settle()
	await _save("secondary_menus_overlays_qa")
	_close_pause(field)
	_stage_end(field, true)
	await _settle()
	await _save("secondary_menus_postrun_qa")
	field.queue_free()
	await get_tree().process_frame


func _ready_pick(field: Node) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	field.sim.configure_run([], "northgate")
	field.sim.apply_meta_loadouts([MetaProgression.run_loadout()])
	field.sim.command_pick(field.sim.players[0].id, "flask")
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _open_shop(field: Node) -> void:
	for player in field.sim.players:
		if player.ability_id == "":
			field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()
	var buyer: PlayerState = field.sim.players[0]
	buyer.coins = 220
	buyer.coin_cents = 22000
	buyer.owned_weapons = ["starter_pistol"]
	buyer.take_gun("starter_pistol")
	buyer.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 4
	field.sim.shop_time = 8.0
	field.sim._roll_gun_offers(buyer)
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "guns"
		field._hud.shop_panel._key = ""
		field._hud.shop_panel.refresh(field.sim, buyer.id)
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _open_pause_settings(field: Node) -> void:
	if field._hud == null:
		return
	field._hud.set_match_chrome(true, "", 1)
	field._hud.show_settings_page(false, 1)
	if field._hud.has_method("_fit_pause_panel"):
		field._hud._fit_pause_panel()


func _close_pause(field: Node) -> void:
	if field._hud == null:
		return
	field._hud.set_match_chrome(false, "", 1)
	field._hud.show_pause_page()


func _stage_end(field: Node, won: bool) -> void:
	field.sim.phase = GameSimulation.Phase.WON if won else GameSimulation.Phase.LOST
	field.sim.wave_index = 29 if won else 11
	var player: PlayerState = field.sim.players[0]
	player.stat_kills = 360 if won else 140
	player.stat_crits = 86 if won else 31
	player.stat_rind_chains = 7 if won else 2
	player.stat_kills_banshee = 22 if won else 8
	player.stat_kills_coffin = 11 if won else 4
	player.stat_shots = 980
	player.stat_hits = 740
	player.stat_damage = 18420.0
	player.stat_coins_earned = 420
	player.stat_coins_spent = 310
	player.stat_abilities = 9
	player.stat_best_streak = 27
	field._sync_views()
	if field._hud != null:
		field._hud._meta_award_key = ""
		field._hud.refresh(field.sim)


func _settle() -> void:
	for _i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var file_name := "%s%s" % [_prefix, name]
	var artifact := "%s/%s.png" % [ARTIFACTS, file_name]
	var err := image.save_png(artifact)
	print("shot ", file_name, " ", image.get_width(), "x", image.get_height(), " err=", err)
	if _prefix == "":
		image.save_png("%s/%s.png" % [ProjectSettings.globalize_path(DOCS), name])
