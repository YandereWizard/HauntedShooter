extends Node

## In-match HUD, comic damage numbers, a crit popup, and a kill-streak banner.
##   godot --path . --resolution 1920x1080 res://tools/capture_hud_popups.tscn

const ARTIFACT := "/opt/cursor/artifacts/hud_and_popups_qa.png"
const DOC_SHOT := "res://docs/screenshots/hud_and_popups_qa.png"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	Net.show_damage = true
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
	if field._wisps != null:
		field._wisps.set_process(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.spawn_timer = 100.0
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.wave_index = 2
	field.sim.wave_size = 12
	field.sim.wave_killed = 7
	field.sim.kills = 7
	field.sim.house_hp = field.sim.house_max() * 0.28
	if field.sim.players.size() > 0:
		var player: PlayerState = field.sim.players[0]
		player.cooldown = 100.0
		player.weapon_id = "shotgun" if field.sim.weapons.has("shotgun") else player.weapon_id
		player.ammo = 2
		player.reload_left = 1.1
		player.reload_duration = 2.2
		player.coins = 48
		player.x = 1100.0
		player.stat_streak = 8
	var y: float = field.sim.config.attack_line_y + 210.0
	_plant(field, 1, "regular_zombie", 760.0, y, 40.0)
	_plant(field, 2, "heavy_zombie", 980.0, y + 20.0, 80.0)
	_plant(field, 3, "fast_skeleton", 1180.0, y - 10.0, 30.0)
	_plant(field, 4, "ghoul", 860.0, y + 70.0, 36.0)
	field._sync_views()
	field._hud.refresh(field.sim)
	if field._popups != null:
		field._popups.clear()
		field._popups.spawn_damage(Vector2(760.0, y - 70.0), 24.0, false)
		field._popups.spawn_damage(Vector2(792.0, y - 62.0), 18.0, false)
		field._popups.spawn_damage(Vector2(980.0, y - 90.0), 54.0, true)
		field._popups.spawn_damage(Vector2(1180.0, y - 64.0), 24.0, false)
		field._popups.set_process(false)
		field._popups.tick(0.10)
	if field._hud != null and field._hud.has_method("note_kill_streak"):
		field._hud.note_kill_streak(8)
		field._hud.tick_streak(0.08)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err_a := image.save_png(ARTIFACT)
	var err_b := image.save_png(ProjectSettings.globalize_path(DOC_SHOT))
	print("HUD_POPUPS_CAPTURE ", image.get_width(), "x", image.get_height(), " art=", err_a, " docs=", err_b)
	get_tree().quit(0 if err_a == OK and err_b == OK else 1)


func _plant(field: Node, id: int, type_id: String, x: float, y: float, hp: float) -> void:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	field.sim.enemies.append(foe)
