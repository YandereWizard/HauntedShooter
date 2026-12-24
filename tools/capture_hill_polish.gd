extends Node

## Live-wave stills for the hill tone, contact shadows, and enemy rim light.
##   godot --path . --resolution 1920x1080 res://tools/capture_hill_polish.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"

func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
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
	for _i in 12:
		await get_tree().process_frame
	await _live_wave(field)
	await _save("hill_polish_live_wave")
	await _stage_mixed(field)
	await _save("hill_polish_mixed_hill")
	await _stage_porch(field)
	await _save("hill_polish_porch_bounce")
	print("HILL_POLISH_CAPTURE_DONE")
	get_tree().quit(0)

func _live_wave(field: Node) -> void:
	field.sim.wave_index = 19
	field.sim.pending_level_ups = 0
	field.sim._begin_combat()
	if field.sim.players.size() > 0:
		# Hold fire so the live wave stays populated for the still.
		field.sim.players[0].weapon_id = ""
		field.sim.players[0].cooldown = 100.0
	var guard := 0
	while field.sim.enemies.size() < 10 and guard < 2400:
		field.sim.tick(1.0 / 60.0)
		guard += 1
	# Climb far enough that regulars, heavies, elites, and the boss share the slope.
	for _i in 540:
		field.sim.tick(1.0 / 60.0)
	field.set_process(false)
	field.sim.set_menu_hold(true)
	# Hold the house still so the still is not caught on a hurt flash.
	if field._environment != null:
		field._environment.flash = 0.0
		if field._environment.mansion != null:
			field._environment.mansion.modulate = Color.WHITE
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame

func _clear(field: Node) -> void:
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.house_hp = field.sim.house_max()
	if field._fx != null:
		field._fx.clear()
	if field._wisps != null:
		field._wisps.clear_flight()
	if field._coins != null and field._coins.has_method("clear"):
		field._coins.clear()
	if field.sim.players.size() > 0:
		field.sim.players[0].cooldown = 100.0
		field.sim.players[0].weapon_id = ""
	field._sync_views()
	field._hud.refresh(field.sim)

func _add(field: Node, id: int, type_id: String, x: float, y: float, attacking: bool) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = 80.0
	foe.slot_x = x
	foe.attacking = attacking
	foe.swing = 0.42 if attacking else 0.0
	if type_id == "banshee":
		foe.phase_gap = 3.0
	field.sim.enemies.append(foe)
	return foe

func _stage_mixed(field: Node) -> void:
	_clear(field)
	var y: float = field.sim.config.attack_line_y + 230.0
	_add(field, 1, "regular_zombie", 520.0, y + 20.0, false)
	_add(field, 2, "heavy_zombie", 700.0, y + 8.0, false)
	_add(field, 3, "crawler", 860.0, y + 36.0, false)
	_add(field, 4, "ghoul", 1020.0, y + 14.0, false)
	_add(field, 5, "grave_brute", 1200.0, y, true)
	_add(field, 6, "troll", 1400.0, y + 10.0, false)
	_add(field, 7, "grave_colossus", 1620.0, y - 6.0, false)
	var spirit := _add(field, 8, "banshee", 430.0, y - 40.0, false)
	spirit.phase_left = 0.0
	field._sync_views()
	await get_tree().process_frame
	await get_tree().process_frame

func _stage_porch(field: Node) -> void:
	_clear(field)
	var porch: float = field.sim.config.attack_line_y + 70.0
	_add(field, 1, "regular_zombie", 760.0, porch + 18.0, true)
	_add(field, 2, "heavy_zombie", 900.0, porch, true)
	_add(field, 3, "grave_brute", 1080.0, porch + 10.0, false)
	_add(field, 4, "grave_colossus", 1240.0, porch + 24.0, false)
	_add(field, 5, "regular_zombie", 620.0, porch + 160.0, false)
	_add(field, 6, "heavy_zombie", 1380.0, porch + 150.0, false)
	var spirit := _add(field, 7, "banshee", 980.0, porch + 120.0, false)
	spirit.phase_left = 0.7
	field._sync_views()
	await get_tree().process_frame
	await get_tree().process_frame

func _save(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var save_err := image.save_png(path)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", save_err, " path=", path)
