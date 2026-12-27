extends Node

## Clocktower Graveyard and the new Potting Shed yard traps.
##   godot --path . --resolution 1920x1080 res://tools/capture_clocktower_traps.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"
const DOC_DIR := "res://docs/screenshots"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var net := get_tree().root.get_node_or_null("Net")
	if net != null:
		net.call("set_stage", "clocktower")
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
	await _shot_clocktower(field)
	await _shot_traps(field)
	print("CLOCKTOWER_TRAPS_CAPTURE_DONE")
	get_tree().quit(0)


func _shot_clocktower(field: Node) -> void:
	var stage := StageCatalog.by_id("clocktower")
	var db: ContentDB = field._db
	field.sim.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(stage), 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	field.sim.configure_run([], "clocktower")
	for player in field.sim.players:
		field.sim.command_pick(player.id, "flask")
		field.sim.command_pick_ready(player.id)
	field.sim.set_menu_hold(false)
	field.sim.pending_level_ups = 0
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()
	_spawn_prop(field, "regular_zombie", 780.0, 900.0)
	_spawn_prop(field, "fast_skeleton", 1040.0, 940.0)
	_spawn_prop(field, "ghoul", 1180.0, 980.0)
	_spawn_prop(field, "heavy_zombie", 700.0, 1000.0)
	field.set_process(false)
	field.sim.set_menu_hold(true)
	_sync(field)
	await _settle()
	await _save("map4_clocktower_graveyard_qa")


func _shot_traps(field: Node) -> void:
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	Traps.reset(field.sim)
	var player: PlayerState = field.sim.players[0]
	player.trap_place_cd = 0.0
	player.trap_rank = 1
	player.trap_id = Traps.BRIAR
	player.trap_charges = 2
	field.sim.command_place_trap(player.id, 640.0, 900.0)
	player.trap_place_cd = 0.0
	player.trap_id = Traps.KEG
	player.trap_charges = 2
	field.sim.command_place_trap(player.id, 860.0, 940.0)
	player.trap_place_cd = 0.0
	player.trap_id = Traps.SPRINKLER
	player.trap_charges = 2
	field.sim.command_place_trap(player.id, 1080.0, 880.0)
	player.trap_place_cd = 0.0
	player.trap_id = Traps.TESLA
	player.trap_charges = 2
	field.sim.command_place_trap(player.id, 1320.0, 920.0)
	player.trap_charges = 0
	player.trap_id = ""
	_spawn_prop(field, "regular_zombie", 1188.0, 1030.0)
	_spawn_prop(field, "heavy_zombie", 1520.0, 1034.0)
	_spawn_prop(field, "fast_skeleton", 740.0, 1036.0)
	print("placed traps ", Traps.placed_rows(field.sim).size())
	var rows := Traps.placed_rows(field.sim)
	for row in rows:
		var kind := str(row.get("kind", ""))
		if kind == Traps.BRIAR:
			row["triggered"] = true
			row["armed"] = false
			row["life"] = Traps.BRIAR_SNAP
		elif kind == Traps.SPRINKLER:
			row["flash"] = 0.18
			row["cd"] = 0.2
		elif kind == Traps.TESLA:
			row["flash"] = Traps.TESLA_FLASH
			row["cd"] = 0.4
	if field._traps != null:
		field._traps.placing = false
		field._traps.place_kind = ""
	_sync(field)
	await _settle()
	await _save("potting_shed_traps_qa")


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
	field.sim.enemies.append(enemy)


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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC_DIR))
	var artifact := "%s/%s.png" % [ARTIFACT_DIR, shot_name]
	var doc := "%s/%s.png" % [ProjectSettings.globalize_path(DOC_DIR), shot_name]
	var err := image.save_png(artifact)
	image.save_png(doc)
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", err, " path=", artifact)
