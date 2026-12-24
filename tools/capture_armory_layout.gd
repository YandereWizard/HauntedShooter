extends Node

## Stages the Armory overlay and saves viewport shots.
##   godot --path . --resolution 1920x1080 res://tools/capture_armory_layout.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	if packed == null:
		push_error("could not open the battlefield")
		get_tree().quit(1)
		return
	var field := packed.instantiate()
	add_child(field)
	await get_tree().process_frame
	await get_tree().process_frame
	if field == null or field.sim == null:
		push_error("battlefield did not start")
		get_tree().quit(1)
		return
	_ready_match(field)
	for _i in 8:
		await get_tree().process_frame
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()

	await _shot_wave5(field)
	await _save(field, "armory_wave5_modal")
	await _shot_wave15(field)
	await _save(field, "armory_wave15_modal")
	await _shot_chapel(field)
	await _save(field, "armory_chapel_modal")
	await _shot_level_up(field)
	await _save(field, "level_up_modal")
	print("ARMORY_CAPTURE_DONE")
	get_tree().quit(0)


func _ready_match(field: Node) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)


func _shot_wave5(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 120
	player.owned_weapons = ["starter_pistol"]
	player.loadout = ["starter_pistol", ""]
	player.weapon_id = "starter_pistol"
	player.active_slot = 0
	player.gun_offers = ["rifle", "shotgun", "smg"]
	player.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 4
	field.sim.shop_time = 6.0
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "guns"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	_print_sheet(field, "wave5")


func _shot_wave15(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 420
	player.owned_weapons = ["starter_pistol", "rifle", "shotgun"]
	player.loadout = ["rifle", "shotgun"]
	player.weapon_id = "rifle"
	player.active_slot = 0
	player.focus_gun = "rifle"
	player.gun_offers = ["smg", "crossbow", "tesla"]
	player.gun_ranks = {
		"rifle_a1_sights": 1,
		"rifle_a2_acquire": 1,
		"rifle_a3_precision": 1,
		"rifle_a4_ap": 1,
		"shotgun_a1_buck": 1,
		"shotgun_a2_choke": 1,
	}
	player.shop_ready = false
	player.ability_ranks = {"flask_brew": 1}
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 14
	field.sim.shop_time = 8.0
	field.sim.house_works = {"foundations": 1, "drill": 0, "lantern": 1}
	field.sim.defense_state["boards"] = {"owned": true, "hp": 90.0}
	field.sim.defense_state["gate"] = {"owned": true, "hp": 110.0}
	if field.sim.survivors.size() > 0:
		field.sim.survivors[0].owned = true
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "guns"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	_print_sheet(field, "wave15")


func _shot_chapel(field: Node) -> void:
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "ability"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	_print_sheet(field, "chapel")


func _shot_level_up(field: Node) -> void:
	field.sim.phase = GameSimulation.Phase.LEVEL_UP
	field.sim.level = 8
	var player: PlayerState = field.sim.players[0]
	player.choosing = true
	player.reroll_available = true
	player.offer_ids = ["damage", "rifle_a2_acquire", "fire_rate"]
	if field._hud != null:
		field._hud.flourish = field._hud.FLOURISH_CARDS
		field._hud._offer_key = ""
	_sync(field)
	await _settle()


func _sync(field: Node) -> void:
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _settle() -> void:
	for _i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _print_sheet(field: Node, tag: String) -> void:
	var shop = field._hud.shop_panel if field._hud != null else null
	if shop == null:
		print("SHEET ", tag, " missing")
		return
	var view: Vector2 = field.get_viewport().get_visible_rect().size
	var rect: Rect2 = shop.sheet_rect()
	print("SHEET ", tag, " view=", view, " shop=", shop.size, " root=", shop._root.size if shop._root != null else Vector2.ZERO, " sheet=", rect, " w%=", snappedf(rect.size.x / maxf(view.x, 1.0), 0.001), " h%=", snappedf(rect.size.y / maxf(view.y, 1.0), 0.001))


func _save(field: Node, shot_name: String) -> void:
	_sync(field)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	var artifact := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var err := image.save_png(artifact)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", err, " path=", artifact)
