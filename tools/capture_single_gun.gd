extends Node

## Stages the in-match HUD and the Gunsmith for the single-gun loadout.
##   godot --path . --resolution 1920x1080 res://tools/capture_single_gun.tscn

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

	await _shot_hud(field)
	await _save("single_gun_hud")
	await _shot_shop(field)
	await _save("single_gun_shop")
	print("SINGLE_GUN_CAPTURE_DONE")
	get_tree().quit(0)


func _ready_match(field: Node) -> void:
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)


func _shot_hud(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 86
	player.owned_weapons = ["starter_pistol", "rifle"]
	player.take_gun("rifle")
	player.ammo = 5
	player.ammo_by_gun["rifle"] = 5
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.4
	player.x = field.sim.config.walk_center()
	player.goal_x = player.x
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.wave_index = 6
	field.sim.house_hp = field.sim.house_max() * 0.78
	field.sim.kills = 42
	var crowd: Array[EnemyState] = []
	for i in 4:
		var foe := EnemyState.new()
		foe.id = 30 + i
		foe.type_id = "heavy_zombie" if i == 2 else "regular_zombie"
		foe.x = player.x - 180.0 + float(i) * 120.0
		foe.y = field.sim.config.attack_line_y + 160.0 + float(i % 2) * 70.0
		foe.hp = 400.0
		foe.attacking = false
		foe.slot_x = foe.x
		crowd.append(foe)
	field.sim.enemies = crowd
	_sync(field)
	await _settle()


func _shot_shop(field: Node) -> void:
	var player: PlayerState = field.sim.players[0]
	player.coins = 220
	player.owned_weapons = ["starter_pistol", "rifle"]
	player.take_gun("rifle")
	player.focus_gun = "rifle"
	player.gun_offers = ["smg", "shotgun", "tesla"]
	player.shop_ready = false
	player.gun_ranks = {"rifle_a1_sights": 1}
	field.sim.phase = GameSimulation.Phase.SHOP
	field.sim.wave_index = 4
	field.sim.shop_time = 8.0
	field.sim.enemies.clear()
	if field._hud != null and field._hud.shop_panel != null:
		field._hud.shop_panel.page = "guns"
		field._hud.shop_panel._key = ""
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


func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	var artifact := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var err := image.save_png(artifact)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", err, " path=", artifact)
