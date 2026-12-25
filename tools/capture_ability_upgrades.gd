extends Node

## Stages the four upgraded abilities and saves stills.
##   godot --path . --resolution 1920x1080 res://tools/capture_ability_upgrades.tscn

const STEP := 1.0 / 60.0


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
	if field.sim.players.size() > 0:
		field.sim.command_pick(field.sim.players[0].id, "flask")
		field.sim.command_pick_ready(field.sim.players[0].id)
	for _i in 10:
		await get_tree().process_frame
	field.set_process(false)
	field._capturing = true
	if field._fx != null:
		field._fx.pin_muzzles = true
	field.sim.set_menu_hold(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.house_hp = field.sim.house_max()
	await _flask_flight(field)
	await _save("flask_flight_glint")
	await _flask_puddle(field)
	await _save("flask_holy_puddle")
	await _salt(field)
	await _save("salt_line_embers")
	await _spectral(field)
	await _save("spectral_rounds_vfx")
	await _prayer(field)
	await _save("prayer_gold_ward")
	await _picker(field)
	await _save("ability_picker_blurbs")
	print("ABILITY_UPGRADE_CAPTURE_DONE")
	get_tree().quit(0)


func _reset(field: Node) -> void:
	field.sim.flasks.clear()
	field.sim.salts.clear()
	field.sim.splashes.clear()
	field.sim.projectiles.clear()
	field.sim.clear_house_shield()
	field.sim.enemies.clear()
	field.sim.events.clear()
	field.sim.porch_dim_left = 0.0
	if field._fx != null:
		field._fx.clear()
		field._fx.pin_muzzles = true
	var player: PlayerState = field.sim.players[0]
	player.ability_left = 0.0
	player.spectral_extra = 0.0
	player.ability_charge = 99
	player.cooldown = 100.0
	player.weapon_id = "starter_pistol"
	player.ammo = 8
	player.reload_left = 0.0


func _add(field: Node, id: int, type_id: String, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	if type_id == Rindwalker.ID:
		Rindwalker.arm(field.sim, foe)
		foe.hp = hp
	field.sim.enemies.append(foe)
	return foe


func _flask_flight(field: Node) -> void:
	_reset(field)
	var player: PlayerState = field.sim.players[0]
	player.ability_id = "flask"
	player.ability_charge = AbilityRules.charge_cost(field.sim, player)
	_add(field, 11, "regular_zombie", player.x + 40.0, field.sim.config.attack_line_y + 190.0, 120.0)
	_add(field, 12, "heavy_zombie", player.x - 30.0, field.sim.config.attack_line_y + 210.0, 160.0)
	field.sim.command_cast(player.id)
	for _i in 16:
		field.sim.tick(STEP)
	field.sim.consume_events()
	await _present(field)


func _flask_puddle(field: Node) -> void:
	var flew := 0
	while not field.sim.flasks.is_empty() and flew < 90:
		field.sim.tick(STEP)
		flew += 1
	for _i in 10:
		field.sim.tick(STEP)
	if field._fx != null and not field.sim.splashes.is_empty():
		var splash: Dictionary = field.sim.splashes[0]
		field._fx.flask_shatter(Vector2(float(splash["x"]), float(splash["y"])))
	field.sim.consume_events()
	await _present(field)


func _salt(field: Node) -> void:
	_reset(field)
	var player: PlayerState = field.sim.players[0]
	player.ability_id = "salt"
	player.ability_charge = AbilityRules.charge_cost(field.sim, player)
	field.sim.command_cast(player.id)
	var line_y: float = field.sim.config.attack_line_y + AbilityRules.SALT_AHEAD + 12.0
	_add(field, 21, "regular_zombie", player.x - 70.0, line_y + 2.0, 90.0)
	_add(field, 22, "banshee", player.x + 10.0, line_y + 2.0, 80.0)
	_add(field, 23, "rindwalker", player.x + 70.0, line_y + 2.0, 70.0)
	for _i in 18:
		field.sim.tick(STEP)
	if field._fx != null:
		field._fx.salt_pour(Vector2(player.x, field.sim.config.player_feet_y))
	field.sim.consume_events()
	await _present(field)


func _spectral(field: Node) -> void:
	_reset(field)
	var player: PlayerState = field.sim.players[0]
	player.ability_id = "spectral"
	player.ability_charge = AbilityRules.charge_cost(field.sim, player)
	player.cooldown = 0.0
	field.sim.command_cast(player.id)
	_add(field, 31, "heavy_zombie", player.x + 8.0, field.sim.config.attack_line_y + 340.0, 900.0)
	_add(field, 32, "rindwalker", player.x + 50.0, field.sim.config.attack_line_y + 370.0, 70.0)
	player.cooldown = 0.0
	field.sim.tick(STEP)
	if field.has_method("_apply_events"):
		field._apply_events(field.sim.events, false)
	field.sim.consume_events()
	player.cooldown = 4.0
	# Let the round clear the porch so the teal/violet tracer reads on the hill.
	for _i in 16:
		field.sim.tick(STEP)
	await _present(field)


func _prayer(field: Node) -> void:
	_reset(field)
	var player: PlayerState = field.sim.players[0]
	player.ability_id = "prayer"
	player.ability_charge = AbilityRules.charge_cost(field.sim, player)
	for i in 3:
		var foe := _add(field, 41 + i, "regular_zombie", field.sim.config.mansion_center_x - 80.0 + float(i) * 70.0, field.sim.config.attack_line_y + 18.0, 90.0)
		foe.attacking = true
		foe.attack_timer = 2.0
		foe.haste_left = 2.0
		foe.haste_amount = 0.22
	field.sim.porch_dim_left = 1.2
	field.sim.house_hp = field.sim.house_max() * 0.8
	field.sim.command_cast(player.id)
	if field._ability_air != null:
		field._ability_air.pulse_ward()
	if field._fx != null:
		field._fx.prayer_pulse(Vector2(field.sim.config.mansion_center_x, field.sim.config.attack_line_y + 12.0), 260.0)
	field.sim.consume_events()
	await _present(field)


func _picker(field: Node) -> void:
	_reset(field)
	field.sim.phase = GameSimulation.Phase.PICK
	field.sim.pick_time = 0.0
	var player: PlayerState = field.sim.players[0]
	player.ability_id = "flask"
	player.pick_ready = false
	await _present(field)


func _present(field: Node) -> void:
	if field.has_method("_sync_views"):
		field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	await get_tree().process_frame
	if field.has_method("_sync_views"):
		field._sync_views()
	if field._hud != null:
		field._hud.refresh(field.sim)
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var artifact := "/opt/cursor/artifacts/%s.png" % name
	var err := image.save_png(artifact)
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err)
