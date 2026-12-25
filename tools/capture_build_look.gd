extends Node

## Pre-wave special badges and a Keystone / Masterwork shot on the hill.
##   godot --path . --resolution 1920x1080 res://tools/capture_build_look.tscn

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
	for _i in 10:
		await get_tree().process_frame
	await _stage_prep(field)
	await _save("pre_wave_enemy_badges_rindwalker")
	await _stage_quiet(field)
	await _save("pre_boss_quiet_badges_wave20")
	await _stage_keystone_shot(field)
	await _save("keystone_masterwork_trail")
	print("BUILD_LOOK_CAPTURE_DONE")
	get_tree().quit(0)


func _stage_prep(field: Node) -> void:
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.PREP
	field.sim.wave_index = 11
	# Wave 12 lists the Banshee lead plus the Rindwalker, so the strip shows both.
	field.sim.phase_time = 1.2
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()
	if field._fx != null:
		field._fx.clear()
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame


func _stage_quiet(field: Node) -> void:
	field.set_process(false)
	field.sim.set_menu_hold(true)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.wave_index = 19
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	var quiet_queue: Array[String] = ["grave_colossus", "heavy_zombie", "fast_skeleton"]
	field.sim.spawn_queue = quiet_queue
	field.sim.boss_quiet_done = false
	field.sim.spawn_timer = 4.2
	if field._fx != null:
		field._fx.clear()
	field._sync_views()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame


func _stage_keystone_shot(field: Node) -> void:
	field.set_process(false)
	# Menu hold freezes tick(), so the gun would never fire. Hold only after
	# the round is in the air.
	field.sim.set_menu_hold(false)
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.wave_index = 14
	field.sim.pending_level_ups = 0
	field.sim.enemies.clear()
	field.sim.projectiles.clear()
	field.sim.spawn_queue.clear()
	field.sim.boss_quiet_done = true
	var player: PlayerState = field.sim.players[0]
	player.owned_weapons.append("starter_pistol")
	player.weapon_id = "starter_pistol"
	player.loadout = ["starter_pistol", ""]
	player.active_slot = 0
	# Heavy Caliber Keystone plus The Reaper, so the still shows a tinted tracer
	# instead of High Noon's hitscan locks.
	player.gun_ranks["pistol_b1_heavy"] = 1
	player.gun_ranks["pistol_b2_wounds"] = 1
	player.gun_ranks["pistol_b3_magnum"] = 1
	player.gun_ranks["pistol_b4_ap"] = 1
	player.gun_ranks["pistol_b5_reaper"] = 1
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	player.ammo = 4
	player.x = field.sim.config.walk_center()
	player.goal_x = player.x
	var foe := EnemyState.new()
	foe.id = 4401
	foe.type_id = "heavy_zombie"
	foe.x = field.sim.config.walk_center()
	# Far enough down the hill that the round is still flying when we freeze.
	foe.y = 980.0
	foe.hp = 4000.0
	foe.slot_x = foe.x
	foe.attack_timer = 30.0
	var staged: Array[EnemyState] = [foe]
	field.sim.enemies = staged
	if field._fx != null:
		field._fx.clear()
		field._fx.pin_muzzles = true
	var muzzle_y: float = field.sim.muzzle_position(player).y
	var guard := 0
	while guard < 90:
		field.sim.tick(1.0 / 60.0)
		var ev: Array = field.sim.consume_events()
		field._apply_events(ev, false, false)
		guard += 1
		if field.sim.projectiles.is_empty():
			continue
		var shot: ProjectileState = field.sim.projectiles[0]
		if shot.y > 640.0:
			break
	field.sim.set_menu_hold(true)
	player.cooldown = 30.0
	var shot_y := -1.0
	if not field.sim.projectiles.is_empty():
		shot_y = float(field.sim.projectiles[0].y)
	print("KEYSTONE_STAGE shots=", field.sim.projectiles.size(), " ammo=", player.ammo, " ticks=", guard, " y=", snapped(shot_y, 0.1), " muzzle=", snapped(muzzle_y, 0.1))
	field._sync_views()
	if field._shots != null:
		field._shots.queue_redraw()
	field._hud.refresh(field.sim)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame



func _save(name: String) -> void:
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image was empty")
		return
	var path := "%s/%s.png" % [ARTIFACT_DIR, name]
	image.save_png(path)
	print("saved ", path)


