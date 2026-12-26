extends Node

## Armory shots for The Attic Contraption and The Devil's Bargain.
##   godot --path . --resolution 1280x720 res://tools/capture_late_shop.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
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

	await _shot_attic(field)
	await _shot_bargain(field)
	print("LATE_SHOP_CAPTURE_DONE")
	get_tree().quit(0)


func _ready_match(field: Node) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)


func _shot_attic(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 180
	player.coin_cents = 18000
	player.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 14
	field.sim.shop_time = 6.0
	Traps.roll_offers(field.sim, player)
	if field.sim.weapons.has("rifle"):
		player.gun_offers = ["rifle", "shotgun", "smg"]
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "house"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	await _save("shop_attic_contraption")


func _shot_bargain(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 160
	player.coin_cents = 16000
	player.shop_ready = false
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 9
	field.sim.shop_time = 6.0
	Traps.roll_offers(field.sim, player)
	DevilsBargain.reset(field.sim)
	if field.sim.weapons.has("rifle"):
		player.gun_offers = ["rifle", "shotgun", "smg"]
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "guns"
		field._hud.shop_panel._key = ""
	_sync(field)
	await _settle()
	await _save("shop_devils_bargain")


func _sync(field: Node) -> void:
	field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)


func _settle() -> void:
	for _i in 12:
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
