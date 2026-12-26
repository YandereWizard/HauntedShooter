extends Node

## Shop Obituaries, Potting Shed, and in-yard trap shots.
##   godot --path . --resolution 1920x1080 res://tools/capture_shop_additions.tscn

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

	await _shot_shop(field, 5, "guns", "shop_obituaries_wave5_qa")
	await _shot_shop(field, 5, "shed", "shop_potting_shed_wave5_qa")
	await _shot_shop(field, 10, "shed", "shop_potting_shed_wave10_qa")
	await _shot_shop(field, 10, "house", "shop_house_wave10_qa")
	await _shot_traps(field, false, "yard_traps_northgate_qa2")
	await _shot_chapel(field)
	await _shot_orchard(field)
	print("SHOP_ADDITIONS_CAPTURE_DONE")
	get_tree().quit(0)


func _ready_match(field: Node) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)


func _shot_shop(field: Node, cleared: int, page: String, shot_name: String) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 180
	player.coin_cents = 18000
	player.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = cleared - 1
	field.sim.shop_time = 6.0
	Traps.roll_offers(field.sim, player)
	if field.sim.weapons.has("rifle"):
		player.gun_offers = ["rifle", "shotgun", "smg"]
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = page
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	await _save(shot_name)


func _shot_traps(field: Node, _chapel: bool, shot_name: String) -> void:
	field.sim.set_menu_hold(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.enemies.clear()
	var player: PlayerState = field.sim.players[0]
	player.trap_id = Traps.GOURD
	player.trap_charges = 2
	player.trap_place_cd = 0.0
	Traps.reset(field.sim)
	player.trap_id = Traps.SNARE
	player.trap_charges = 3
	field.sim.command_place_trap(player.id, 760.0, 780.0)
	player.trap_place_cd = 0.0
	player.trap_id = Traps.SALT
	player.trap_charges = 3
	field.sim.command_place_trap(player.id, 1080.0, 740.0)
	player.trap_place_cd = 0.0
	player.trap_id = Traps.SCARECROW
	player.trap_charges = 2
	field.sim.command_place_trap(player.id, 1280.0, 790.0)
	player.trap_place_cd = 0.0
	player.trap_id = Traps.GOURD
	player.trap_charges = 3
	field.sim.command_place_trap(player.id, 900.0, 920.0)
	_spawn_prop(field, "regular_zombie", 820.0, 860.0)
	_spawn_prop(field, "heavy_zombie", 1180.0, 900.0)
	_spawn_prop(field, "rindwalker", 1000.0, 980.0)
	_sync(field)
	await _settle()
	await _save(shot_name)


func _shot_orchard(field: Node) -> void:
	var orchard := StageCatalog.by_id("orchard")
	var db: ContentDB = field._db
	if field._environment != null and orchard != null:
		field._environment.build(db.config, orchard)
	if field._defenses != null and orchard != null:
		field._defenses.build(db.config, orchard)
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(orchard), 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	field.sim.configure_run([], "orchard")
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)
	field.sim.set_menu_hold(true)
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()
	var player: PlayerState = field.sim.players[0]
	player.coins = 54
	player.coin_cents = 5400
	player.owned_weapons = ["starter_pistol"]
	player.loadout = ["starter_pistol", ""]
	player.trap_id = Traps.SNARE
	player.trap_charges = 2
	player.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 4
	field.sim.shop_time = 6.0
	Traps.roll_offers(field.sim, player)
	if field.sim.weapons.has("rifle"):
		player.gun_offers = ["rifle", "shotgun", "smg"]
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "shed"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	await _save("orchard_wave5_shop_obituaries_shed_qa")
	field.sim.phase = GameSimulation.Phase.LOST
	field.sim.house_hp = 0.0
	field.sim.wave_index = 11
	player.stat_kills = 86
	player.stat_crits = 14
	player.stat_shots = 210
	player.stat_hits = 148
	player.stat_coins_earned = 122
	player.stat_abilities = 7
	if field._hud != null:
		field._hud._end_key = ""
		field._hud.refresh(field.sim)
	_sync(field)
	await _settle()
	await _save("orchard_postrun_mill_fell_score_qa")


func _shot_chapel(field: Node) -> void:
	var cemetery := StageCatalog.by_id("cemetery")
	if field._environment != null and cemetery != null:
		field._environment.build(field._db.config, cemetery)
	if field._defenses != null and cemetery != null:
		field._defenses.build(field._db.config, cemetery)
	await _shot_traps(field, true, "yard_traps_chapel_qa")
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 9
	field.sim.shop_time = 5.0
	var player: PlayerState = field.sim.players[0]
	player.coins = 160
	player.coin_cents = 16000
	Traps.roll_offers(field.sim, player)
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "shed"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	await _save("shop_obituaries_chapel_qa")


func _spawn_prop(field: Node, type_id: String, x: float, y: float) -> void:
	var data: EnemyData = field.sim.enemy_defs.get(type_id)
	var enemy := EnemyState.new()
	enemy.id = field.sim.next_enemy_id
	field.sim.next_enemy_id += 1
	enemy.type_id = type_id
	enemy.x = x
	enemy.y = y
	enemy.slot_x = x
	enemy.hp = data.max_health if data != null else 40.0
	if type_id == "rindwalker":
		Rindwalker.arm(field.sim, enemy)
	field.sim.enemies.append(enemy)


func _sync(field: Node) -> void:
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _settle() -> void:
	for _i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	var artifact := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var err := image.save_png(artifact)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", err, " path=", artifact)
