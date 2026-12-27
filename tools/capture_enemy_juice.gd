extends Node

## QA stills for combat juice, the two mid-game enemies, and boss telegraphs.
##   godot --path . --resolution 1920x1080 res://tools/capture_enemy_juice.tscn

const ARTIFACTS := "/opt/cursor/artifacts"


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
	for _i in 8:
		await get_tree().process_frame
	_hold(field)
	await _juice_lineup(field)
	await _save(field, "enemy_juice_and_new_mobs_qa")
	await _boss_telegraphs(field)
	await _save(field, "boss_telegraphs_qa")
	print("ENEMY_JUICE_CAPTURE_DONE")
	get_tree().quit(0)


func _hold(field: Node) -> void:
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.house_hp = field.sim.house_max()
	field.sim.wave_index = 12
	if field.sim.players.size() > 0:
		field.sim.players[0].cooldown = 100.0
		field.sim.players[0].weapon_id = ""
	if field.has_method("_stage_now"):
		field._stage_now()
	if field._fx != null:
		field._fx.pin_muzzles = true
		field._fx.clear()


func _add(field: Node, id: int, type_id: String, x: float, y: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	var data: EnemyData = field.sim.enemy_defs.get(type_id)
	foe.hp = field.sim._spawn_hp(data, type_id) if data != null else 40.0
	if type_id == Rindwalker.ID:
		Rindwalker.arm(field.sim, foe)
	if type_id == ChoirlessBishop.ID:
		ChoirlessBishop.arm(field.sim, foe)
	if type_id == LanternWisp.ID:
		LanternWisp.arm(foe)
	field.sim.enemies.append(foe)
	field.sim.next_enemy_id = maxi(field.sim.next_enemy_id, id + 1)
	return foe


func _juice_lineup(field: Node) -> void:
	_hold(field)
	var y: float = field.sim.config.attack_line_y + 168.0
	var roster: Array[String] = [
		"regular_zombie", "fast_skeleton", "banshee", "rindwalker", "lantern_wisp", "gargoyle_brute",
	]
	var xs: Array[float] = [400.0, 620.0, 840.0, 1060.0, 1280.0, 1500.0]
	for i in roster.size():
		_add(field, i + 1, roster[i], xs[i], y + float(i % 2) * 8.0)
	var flashed: EnemyState = field.sim.enemies[0]
	field.sim.hurt_enemy(flashed, 18.0, field.sim.players[0].id, Vector2(flashed.x, flashed.y - 30.0), "rifle", "", true)
	var rind: EnemyState = field.sim.enemies[3]
	field.sim.hurt_enemy(rind, 36.0, field.sim.players[0].id, Vector2(rind.x, rind.y), "rifle", "", false)
	var events: Array = field.sim.consume_events()
	field._apply_events(events, false, true)
	field._sync_views()
	var flash_view: EnemyView = field._enemy_views.get(1)
	if flash_view != null:
		flash_view.punch(true, true)
		flash_view.flash = flash_view.flash_span
		flash_view.sync(flashed, field.sim, false, true)
	field._fx.gib("fast_skeleton", Vector2(620.0, y + 18.0), 118.0)
	field._fx.gib("regular_zombie", Vector2(400.0, y + 22.0), 108.0)
	field._fx.gib("banshee", Vector2(840.0, y + 12.0), 100.0)
	field._fx.gib("rindwalker", Vector2(1060.0, y + 20.0), 136.0)
	field._fx.gib("lantern_wisp", Vector2(1280.0, y + 10.0), 108.0)
	field._fx.gib("gargoyle_brute", Vector2(1500.0, y + 20.0), 146.0)
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame


func _boss_telegraphs(field: Node) -> void:
	_hold(field)
	field.sim.bishop_notes.clear()
	var y: float = field.sim.config.attack_line_y + 188.0
	var bishop := _add(field, 11, "choirless_bishop", 720.0, y)
	bishop.bishop_windup = 0.85
	bishop.swing = 0.85
	bishop.attacking = true
	bishop.bishop_summon = 0.6
	var rind := _add(field, 12, "rindwalker", 1180.0, y + 22.0)
	rind.attacking = true
	rind.swing = 0.72
	rind.attack_timer = 0.72
	var lit := _add(field, 13, "rindwalker", 1460.0, y + 10.0)
	Rindwalker.crack(field.sim, lit, 1, "rifle")
	lit.lit_left = 1.1
	_add(field, 14, "regular_zombie", 980.0, y + 86.0)
	field.sim.consume_events()
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame


func _save(field: Node, shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var docs := "res://docs/screenshots/%s.png" % shot_name
	var save_err := image.save_png(ProjectSettings.globalize_path(docs))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	image.save_png("%s/%s.png" % [ARTIFACTS, shot_name])
	print("shot ", shot_name, " ", image.get_width(), "x", image.get_height(), " err=", save_err)
	if field:
		pass
