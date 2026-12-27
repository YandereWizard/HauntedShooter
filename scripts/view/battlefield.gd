extends Node2D

## Presentation root. Owns one GameSimulation and mirrors it into sprites.
## Input for the local defender is applied as a command; the sim itself never
## reads the mouse. [member local_player_id] is the only "which player am I" fact.

const STEP := 1.0 / 60.0
const STEP_CAP := 8

@export var local_player_id: int = 1

var sim: GameSimulation
var _db: ContentDB
var _art: ArtBank
var _world: Node2D
var _environment
var _enemies_root: Node2D
var _players_root: Node2D
var _shots
var _tesla
var _horde
var _wacky
var _batch
var _fx
var _wisps
var _coins
var _defenses
var _survivors
var _ability_ground
var _ability_air
var _traps
var _contraption
var _trap_placing := false
var _popups
var _hud
var _callouts
var _sfx
var _music
var _enemy_views: Dictionary = {}
var _player_views: Dictionary = {}
var _accum := 0.0
var _shake := 0.0
var _kick := Vector2.ZERO
var _pending_shot_fx: Array = []
var _defer_shot_fx := false
var _hitstop := 0.0
var _capturing := false
var _hold_level_up := false
var _online := false
var _menu_open := false
var _session: CoopSession
var _progress_toast = null
var _progress_saved := false
var _progress_live_key := ""
var _palette_mats: Dictionary = {}

func _ready() -> void:
	_db = ContentDB.load_default()
	_art = ArtBank.new()
	_art.load_all()
	_build_tree()
	var session: CoopSession = Net.session if Net.session != null and Net.session.phase == CoopSession.PHASE_PLAYING else null
	if session != null:
		_online = true
		_session = session
		local_player_id = session.local_slot
		_hud.local_player_id = local_player_id
		if session.is_host:
			sim = session.sim
		else:
			sim = session.replica
		session.restarted.connect(_on_match_restarted)
	else:
		sim = GameSimulation.new()
		var seed_value := int(Time.get_unix_time_from_system() * 1000.0) % 100000
		var env_seed := OS.get_environment("HAUNTED_SEED")
		if env_seed.is_valid_int():
			seed_value = env_seed.to_int()
		sim.setup(_db.config, _db.enemies, _db.weapons, _db.waves_for_stage(Net.current_stage()), seed_value, 1, _db.upgrades, _db.progression, _db.weapon_upgrades, _db.defenses, _db.abilities, _db.ability_upgrades)
		sim.configure_run(Net.current_mutators(), Net.stage_id)
		sim.apply_meta_loadouts([MetaProgression.run_loadout()])
		sim.configure_mode(Net.run_mode, Net.challenge_card)
		if sim.players.size() > 0:
			sim.players[0].skin = Net.solo_skin
	_shots.sim = sim
	if _tesla != null:
		_tesla.sim = sim
	if _horde != null:
		_horde.sim = sim
	if _wacky != null:
		_wacky.sim = sim
	if _batch != null:
		_batch.sim = sim
	if _fx != null:
		_fx.sim = sim
	if _survivors != null:
		_survivors.sim = sim
	if _ability_ground != null:
		_ability_ground.sim = sim
	if _ability_air != null:
		_ability_air.sim = sim
	if _traps != null:
		_traps.sim = sim
	if _contraption != null:
		_contraption.sim = sim
	_wire_hud()
	_progress_toast = preload("res://scripts/view/achievement_toast.gd").new()
	_progress_toast.name = "AchievementToast"
	add_child(_progress_toast)
	if _music != null:
		_music.start_gameplay()
		_music.sync_match(sim, _db, _menu_open or _menu_paused())
	if OS.get_environment("HAUNTED_CAPTURE") == "1" and not _online:
		_capturing = true
		_frame_window()
		_run_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "late" and not _online:
		_capturing = true
		_frame_window()
		_run_late_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "pace" and not _online:
		_capturing = true
		_frame_window()
		_run_pace_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "ui" and not _online:
		_capturing = true
		_frame_window()
		_run_ui_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "abilities" and not _online:
		_capturing = true
		_frame_window()
		_run_ability_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "armory" and not _online:
		_capturing = true
		_frame_window()
		_run_armory_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "lane" and not _online:
		_capturing = true
		_frame_window()
		_run_lane_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "accuracy" and not _online:
		_capturing = true
		_frame_window()
		_run_accuracy_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "survivors" and not _online:
		_capturing = true
		_frame_window()
		_run_survivor_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "boards" and not _online:
		_capturing = true
		_frame_window()
		_run_boards_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "stats" and not _online:
		_capturing = true
		_frame_window()
		_run_stats_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "meta_postrun" and not _online:
		_capturing = true
		_frame_window()
		_run_meta_postrun_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "postrun" and not _online:
		_capturing = true
		_frame_window()
		_run_postrun_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "loadout" and not _online:
		_capturing = true
		_frame_window()
		_run_loadout_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "cards" and not _online:
		_capturing = true
		_frame_window()
		_run_card_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "tesla" and not _online:
		_capturing = true
		_frame_window()
		_run_tesla_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "offers" and not _online:
		_capturing = true
		_frame_window()
		_run_offers_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "smg" and not _online:
		_capturing = true
		_frame_window()
		_run_smg_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "finale" and not _online:
		_capturing = true
		_frame_window()
		_run_finale_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "testing" and not _online:
		_capturing = true
		_frame_window()
		_run_testing_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "batch2" and not _online:
		_capturing = true
		_frame_window()
		_run_batch2_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "batch1" and not _online:
		_capturing = true
		_frame_window()
		_run_batch1_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "survivor" and not _online:
		_capturing = true
		_frame_window()
		_run_groundskeeper_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "survivor_motion" and not _online:
		_capturing = true
		_frame_window()
		_run_survivor_motion_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "holds" and not _online:
		_capturing = true
		_frame_window()
		_run_holds_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "goth" and not _online:
		_capturing = true
		_frame_window()
		_run_goth_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "combined" and not _online:
		_capturing = true
		_frame_window()
		_run_combined_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "warden" and not _online:
		_capturing = true
		_frame_window()
		_run_warden_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "sky" and not _online:
		_capturing = true
		_frame_window()
		_run_sky_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "cemetery" and not _online:
		_capturing = true
		_frame_window()
		_run_cemetery_capture()
	elif OS.get_environment("HAUNTED_CAPTURE") == "orchard" and not _online:
		_capturing = true
		_frame_window()
		_run_orchard_capture()
	elif Net.capture_coop and _online:
		_capturing = true
		_frame_window()
		_run_coop_capture()

func _process(delta: float) -> void:
	if sim == null:
		return
	_sync_music()
	if _capturing:
		return
	if _online and (_session == null or _session.phase != CoopSession.PHASE_PLAYING):
		return
	var speed := _match_speed()
	var menu_paused := _menu_open or _menu_paused()
	# The shop countdown is a sim timer. Holding it here keeps a menu pause
	# from burning the ready timeout while level-up and the shop stay paused.
	sim.set_menu_hold(menu_paused)
	if _hitstop > 0.0:
		_hitstop = maxf(_hitstop - delta, 0.0)
	var frozen := menu_paused or _hitstop > 0.0
	Net.presentation_scale = 0.0 if frozen else speed
	if not frozen:
		_accum += delta * speed
		var guard := 0
		_defer_shot_fx = true
		while _accum >= STEP and guard < STEP_CAP:
			if _online and _session.is_host:
				_apply_events(_session.tick_host(STEP), true)
			elif _online:
				_accum = 0.0
				break
			else:
				sim.tick(STEP)
				_apply_events(sim.consume_events(), true)
			_accum -= STEP
			guard += 1
		_defer_shot_fx = false
		if _online and not _session.is_host:
			var snap := _session.presentation_snapshot()
			if not snap.is_empty():
				sim.apply_snapshot(snap)
			_apply_events(_session.take_events(), true)
	else:
		_accum = 0.0
		if _online and not _session.is_host:
			_apply_events(_session.take_events(), false)
	_shake = maxf(_shake - delta * Net.presentation_scale, 0.0)
	_kick = _kick.move_toward(Vector2.ZERO, 48.0 * delta * Net.presentation_scale)
	if Net.screen_shake and (_shake > 0.0 or _kick.length() > 0.05):
		_world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 10.0 + _kick
	else:
		_world.position = Vector2.ZERO
	_sync_views()
	_flush_shot_fx()
	_sync_rind_fuse()
	_hud.refresh(sim)
	_hud.set_match_chrome(_menu_open, _pause_banner(), int(speed))
	_tick_progression()

func _unhandled_input(event: InputEvent) -> void:
	if sim == null or _capturing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_F2 or key.keycode == KEY_TAB:
			_toggle_speed()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_F3:
			_toggle_testing()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_F4:
			get_tree().change_scene_to_file("res://scenes/firing_gallery.tscn")
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		if sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST:
			return
		_toggle_menu()
		get_viewport().set_input_as_handled()
		return
	if sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST:
		if event.is_action_pressed("ui_accept"):
			_retry_match()
		return
	if _menu_open or _menu_paused():
		return
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		return
	if sim.phase == GameSimulation.Phase.SHOP or sim.phase == GameSimulation.Phase.PICK:
		_trap_placing = false
		return
	var echoed := event is InputEventKey and (event as InputEventKey).echo
	if not echoed and event.is_action_pressed("ability") and sim.phase == GameSimulation.Phase.COMBAT:
		_ability_action("cast", "")
		get_viewport().set_input_as_handled()
		return
	if not echoed and event.is_action_pressed("place_trap") and (sim.phase == GameSimulation.Phase.COMBAT or sim.phase == GameSimulation.Phase.PREP):
		_toggle_trap_place()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_RIGHT and _trap_placing:
			_trap_placing = false
			get_viewport().set_input_as_handled()
			return
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			if _trap_placing:
				_place_trap_at(get_global_mouse_position())
				get_viewport().set_input_as_handled()
				return
			var gourd_id := Traps.gourd_at(sim, get_global_mouse_position())
			if gourd_id >= 0:
				_aim_gourd(gourd_id)
				return
			var enemy_id := _enemy_at(get_global_mouse_position())
			if enemy_id >= 0:
				_focus_enemy(enemy_id)

func _build_tree() -> void:
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_environment = preload("res://scripts/view/environment_view.gd").new()
	_environment.name = "Environment"
	_environment.build(_db.config, Net.current_stage())
	_world.add_child(_environment)
	_defenses = preload("res://scripts/view/defense_view.gd").new()
	_defenses.name = "Defenses"
	_defenses.build(_db.config, Net.current_stage())
	_world.add_child(_defenses)
	_traps = preload("res://scripts/view/trap_layer.gd").new()
	_traps.name = "Traps"
	_world.add_child(_traps)
	_contraption = preload("res://scripts/view/contraption_layer.gd").new()
	_contraption.name = "Contraption"
	_world.add_child(_contraption)
	_survivors = preload("res://scripts/view/survivor_view.gd").new()
	_survivors.name = "Survivors"
	_survivors.setup(_art.get_frames("player"))
	_world.add_child(_survivors)
	var ground := preload("res://scripts/view/ability_layer.gd").new()
	ground.name = "AbilityGround"
	ground.ground = true
	_world.add_child(ground)
	_enemies_root = Node2D.new()
	_enemies_root.name = "Enemies"
	_world.add_child(_enemies_root)
	_players_root = Node2D.new()
	_players_root.name = "Players"
	_world.add_child(_players_root)
	_callouts = preload("res://scenes/ai/comic_callout_layer.tscn").instantiate()
	_callouts.name = "Callouts"
	_callouts.z_as_relative = false
	_callouts.z_index = 3600
	_world.add_child(_callouts)
	var air := preload("res://scripts/view/ability_layer.gd").new()
	air.name = "AbilityAir"
	air.ground = false
	air.z_index = 2500
	_world.add_child(air)
	_shots = preload("res://scripts/view/projectile_layer.gd").new()
	_shots.name = "Projectiles"
	_shots.z_index = _shots.LAYER_Z
	_world.add_child(_shots)
	_tesla = preload("res://scripts/view/tesla_fx.gd").new()
	_tesla.name = "Tesla"
	_tesla.setup(_art.get_frames("regular_zombie").get("walk", []))
	_world.add_child(_tesla)
	_horde = preload("res://scripts/view/horde_fx.gd").new()
	_horde.name = "Horde"
	_horde.z_index = 3200
	_world.add_child(_horde)
	_wacky = preload("res://scripts/view/wacky_fx.gd").new()
	_wacky.name = "Wacky"
	_wacky.z_index = 3210
	_world.add_child(_wacky)
	_batch = preload("res://scripts/view/batch_fx.gd").new()
	_batch.name = "BatchFX"
	_world.add_child(_batch)
	ground.sim = null
	air.sim = null
	_ability_ground = ground
	_ability_air = air
	_fx = preload("res://scripts/view/fx_layer.gd").new()
	_fx.name = "FX"
	_fx.z_index = _fx.LAYER_Z
	_world.add_child(_fx)
	_popups = preload("res://scripts/view/combat_popups.gd").new()
	_popups.name = "CombatPopups"
	add_child(_popups)
	_wisps = preload("res://scripts/view/wisp_layer.gd").new()
	_wisps.name = "Wisps"
	_wisps.z_as_relative = false
	_wisps.z_index = 4096
	add_child(_wisps)
	_hud = preload("res://scripts/view/hud.gd").new()
	_hud.name = "HUD"
	_hud.build()
	add_child(_hud)
	_sfx = preload("res://scripts/view/sfx_player.gd").new()
	_sfx.name = "SFX"
	add_child(_sfx)
	_sfx.setup()
	_music = preload("res://scripts/view/music_player.gd").new()
	_music.name = "Music"
	add_child(_music)
	_music.setup()
	_wisps.bind(_hud, _sfx)
	_hud.bind_wisps(_wisps)
	_hud.bind_art(_art)
	_coins = preload("res://scripts/view/coin_layer.gd").new()
	_coins.name = "Coins"
	_coins.z_as_relative = false
	_coins.z_index = 4090
	add_child(_coins)
	_coins.bind(_hud, _sfx)

func _wire_hud() -> void:
	_hud.on_choose = _choose_card
	_hud.on_reroll = _reroll_card
	_hud.on_retry = _retry_match
	_hud.on_menu = _leave_to_menu
	_hud.on_ledger = _leave_to_ledger
	_hud.on_continue_endless = _continue_endless
	_hud.sfx = _sfx
	_hud.on_resume = _close_menu
	_hud.on_gear = _open_menu
	_hud.on_settings = _open_settings
	if _hud.shop_panel != null:
		_hud.shop_panel.on_action = _shop_action
	if _hud.ability_picker != null:
		_hud.ability_picker.on_action = _ability_action

func _choose_card(index: int) -> void:
	if _menu_open or _menu_paused():
		return
	if _online and _session != null:
		_session.send_choose(index)
	elif sim != null:
		sim.command_choose(local_player_id, index)

func _reroll_card() -> void:
	if _menu_open or _menu_paused():
		return
	if _online and _session != null:
		_session.send_reroll()
	elif sim != null:
		sim.command_reroll(local_player_id)

func _ability_action(action: String, id: String) -> void:
	if _menu_open or _menu_paused():
		return
	if _online and _session != null:
		_session.send_ability(action, id)
	elif sim != null:
		sim.command_ability(local_player_id, action, id)


func _shop_action(action: String, id: String, full: bool, slot: int = -1) -> void:
	if sim == null:
		return
	if _online and _session != null:
		_session.send_shop(action, id, full, slot)
	else:
		sim.command_shop(local_player_id, action, id, full, slot)


func _weapon_slot(_slot: int) -> void:
	return


## Capture fixtures still need to put a gun in hand. Combat itself cannot swap.
func _draw_capture_gun(who: PlayerState, weapon_id: String, _slot: int = -1) -> bool:
	if who == null or sim == null:
		return false
	if not who.owned_weapons.has(weapon_id):
		who.owned_weapons.append(weapon_id)
	var was := sim.phase
	sim.phase = GameSimulation.Phase.SHOP
	var ok := sim.command_equip(who.id, weapon_id)
	sim.phase = was
	if not ok:
		who.take_gun(weapon_id)
	return who.weapon_id == weapon_id


func _toggle_trap_place() -> void:
	if sim == null:
		return
	var local := sim.player_by_id(local_player_id)
	if local == null or local.trap_charges <= 0 or local.trap_id == "":
		_trap_placing = false
		return
	_trap_placing = not _trap_placing


func _place_trap_at(point: Vector2) -> void:
	if sim == null:
		return
	if _online and _session != null:
		_session.send_place_trap(point.x, point.y)
	else:
		sim.command_place_trap(local_player_id, point.x, point.y)
	_trap_placing = false


func _aim_gourd(trap_uid: int) -> void:
	if _menu_open or _menu_paused():
		return
	if _online and _session != null:
		_session.send_aim_gourd(trap_uid)
	elif sim != null:
		sim.command_aim_gourd(local_player_id, trap_uid)


func _focus_enemy(enemy_id: int) -> void:
	if _menu_open or _menu_paused():
		return
	if _online and _session != null:
		_session.send_focus(enemy_id)
	elif sim != null:
		sim.command_priority(local_player_id, enemy_id)

func _retry_match() -> void:
	if _online and _session != null:
		_session.restart_match()
		return
	get_tree().reload_current_scene()


func _continue_endless() -> void:
	if sim == null:
		return
	if sim.continue_endless():
		_progress_saved = false
		_end_key_reset()


func _end_key_reset() -> void:
	if _hud != null:
		_hud._end_key = ""


func _apply_defender_palette(avatar: PlayerView, player: PlayerState) -> void:
	if avatar == null or player == null or not player.active:
		return
	var slot := player.skin if player.skin >= 0 else player.coat
	var defender_id := DefenderPalettes.defender_id_for_slot(slot)
	var palette_id := DefenderPalettes.equipped_for(defender_id)
	var mat: ShaderMaterial = null
	if palette_id != DefenderPalettes.DEFAULT_ID:
		if not _palette_mats.has(palette_id):
			_palette_mats[palette_id] = DefenderPalettes.make_material(palette_id)
		mat = _palette_mats[palette_id]
	DefenderPalettes.paint_with(avatar, mat)


func _tick_progression() -> void:
	if sim == null:
		return
	var live_key := "%d:%d:%d:%d" % [sim.kills, sim.wave_index, sim.feat_trap_kills, sim.feat_bosses_this_wave]
	if live_key != _progress_live_key:
		_progress_live_key = live_key
		_toast_unlocks(_consider_progress(sim))
	if sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		_progress_saved = false
		return
	if _progress_saved:
		return
	_progress_saved = true
	var summary := {}
	if _hud != null and _hud.has_method("_run_summary"):
		summary = _hud._run_summary(sim, sim.player_by_id(local_player_id))
	_toast_unlocks(_consider_progress(sim, summary))
	_record_progression(summary)


func _consider_progress(sim_ref: GameSimulation, summary: Dictionary = {}) -> Array:
	var newly: Array = Achievements.consider_run(sim_ref, summary)
	if DefenderPalettes.sync_unlocks_from_achievements() and Achievements.unlock("palette_debut"):
		newly.append("palette_debut")
	return newly


func _toast_unlocks(ids: Array) -> void:
	if _progress_toast == null:
		return
	for id in ids:
		_progress_toast.push_unlock(str(id))


func _record_progression(summary: Dictionary) -> void:
	if sim == null:
		return
	var me := sim.player_by_id(local_player_id)
	var defender := "Defender"
	var weapon := "starter_pistol"
	if me != null:
		defender = me.display_name if me.display_name != "" else defender
		weapon = me.weapon_id if me.weapon_id != "" else weapon
	var wave := int(summary.get("wave", sim.wave_reached()))
	var score := int(summary.get("score", 0))
	var kills := int(summary.get("kills", sim.kills))
	if EndlessMode.is_active(sim):
		EndlessMode.record_run({
			"wave": wave,
			"score": score if score > 0 else EndlessMode.run_score(wave, kills, int(summary.get("crits", 0)), sim.house_hp),
			"kills": kills,
			"defender": defender,
			"weapon": weapon,
			"stage": sim.stage_id,
		})
	if ChallengeRuns.is_mode(sim.run_mode):
		ChallengeRuns.record_run(sim.run_mode, sim.challenge_key, {
			"score": score,
			"wave": wave,
			"kills": kills,
			"won": sim.phase == GameSimulation.Phase.WON,
			"seed": sim.challenge_seed,
			"date": sim.challenge_key,
		})

func _close_menu() -> void:
	_set_menu(false)
	_hud.show_pause_page()

func _open_menu() -> void:
	if sim == null:
		return
	if sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST:
		return
	_set_menu(true)
	_hud.show_pause_page()

func _toggle_menu() -> void:
	if _menu_open:
		_close_menu()
	else:
		_open_menu()

func _open_settings() -> void:
	var locked := _online and _session != null and not _session.is_host
	_hud.show_settings_page(locked, int(_match_speed()))

func _set_menu(open: bool) -> void:
	_menu_open = open
	if _online and _session != null:
		_session.set_local_pause(open)
	Net.presentation_scale = 0.0 if _menu_paused() else _match_speed()
	_sync_music()

func _toggle_testing() -> void:
	Net.set_testing(not Net.testing)
	if _hud != null:
		_hud.flash_testing(Net.testing)
		_hud.sync_testing_switch()


func _toggle_speed() -> void:
	if _online and _session != null and not _session.is_host:
		return
	Net.set_test_speed(1 if _match_speed() >= 1.5 else 2)

func _match_speed() -> float:
	if _online and _session != null:
		return 2.0 if _session.sim_speed >= 2 else 1.0
	return 2.0 if Net.test_speed >= 2 else 1.0

func _sync_music() -> void:
	if _music == null or sim == null:
		return
	_music.sync_match(sim, _db, _menu_open or _menu_paused())


func _menu_paused() -> bool:
	if _online and _session != null:
		return _session.paused()
	return _menu_open

func _pause_banner() -> String:
	if _menu_open or not _menu_paused():
		return ""
	if _online and _session != null:
		return _session.pause_label()
	return ""

func _leave_to_menu() -> void:
	_menu_open = false
	Net.presentation_scale = 1.0
	if _session != null:
		_session.leave()
	if Net.session == _session:
		Net.session = null
	Net.extras.clear()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _leave_to_ledger() -> void:
	Net.open_ledger = true
	_leave_to_menu()

func _on_match_restarted() -> void:
	if _session == null:
		return
	if _session.is_host:
		sim = _session.sim
	else:
		sim = _session.replica
	_shots.sim = sim
	if _tesla != null:
		_tesla.sim = sim
	if _horde != null:
		_horde.sim = sim
	if _wacky != null:
		_wacky.sim = sim
	if _batch != null:
		_batch.sim = sim
	if _fx != null:
		_fx.sim = sim
	if _survivors != null:
		_survivors.sim = sim
	if _ability_ground != null:
		_ability_ground.sim = sim
	if _ability_air != null:
		_ability_air.sim = sim
	_clear_actors()
	if _music != null:
		_music.reset_run()
		_music.sync_match(sim, _db, _menu_open or _menu_paused())
	if sim != null:
		_hud.settle_xp(sim.xp)
		_sync_views()
		_hud.refresh(sim)

func _clear_fx() -> void:
	if _fx != null:
		_fx.clear()
	if _popups != null:
		_popups.clear()


func _clear_actors() -> void:
	for id in _enemy_views.keys():
		(_enemy_views[id] as Node).queue_free()
	_enemy_views.clear()
	for id in _player_views.keys():
		(_player_views[id] as Node).queue_free()
	_player_views.clear()
	_clear_fx()
	if _tesla != null:
		_tesla.clear()
	_wisps.clear_flight()

func _frame_window() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i(0, 0)

func _run_sky_capture() -> void:
	# Hold the clock so each shot is the seek time, not a hitch later.
	Net.presentation_scale = 0.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies.clear()
	sim.spawn_queue.clear()
	sim.projectiles.clear()
	var times: PackedFloat32Array = _environment.sky_shot_times()
	for i in times.size():
		_environment.seek_sky(times[i])
		print("sky time ", snappedf(float(times[i]), 0.01), " meteors ", _environment.sky_meteor_count(), " bats ", _environment.sky_bat_count(), " glow ", snappedf(_environment.sky_glow(), 0.001))
		await _shot("night_sky_%d" % (i + 1))
	print("SKY_CAPTURE_DONE")
	get_tree().quit(0)

func _sync_views() -> void:
	var local := sim.player_by_id(local_player_id)
	var target: EnemyState = sim.current_target(local) if local != null and sim.phase == GameSimulation.Phase.COMBAT else null
	var target_id := target.id if target != null else -1
	var priority_id := local.priority_enemy_id if local != null and local.priority_time > 0.0 else -1
	var alive := {}
	for enemy in sim.enemies:
		alive[enemy.id] = true
		var view: EnemyView = _enemy_views.get(enemy.id)
		if view != null and view.type_id != enemy.type_id:
			view.free()
			_enemy_views.erase(enemy.id)
			view = null
		if view == null:
			view = EnemyView.new()
			view.setup(enemy.type_id, _art.get_frames(enemy.type_id))
			_enemies_root.add_child(view)
			_enemy_views[enemy.id] = view
		view.sync(enemy, sim, enemy.id == priority_id, enemy.id == target_id and enemy.id != priority_id)
	var stale: Array = []
	for id in _enemy_views.keys():
		if not alive.has(id):
			stale.append(id)
	for id in stale:
		var gone: EnemyView = _enemy_views[id]
		gone.queue_free()
		_enemy_views.erase(id)
	for player in sim.players:
		var avatar: PlayerView = _player_views.get(player.id)
		if avatar == null:
			avatar = PlayerView.new()
			avatar.mag_seated.connect(_on_defender_mag_in)
			avatar.setup(player.id, _art.get_frames("player"))
			avatar.bind_weapons({
				"starter_pistol": _art.get_frames("player"),
				"rifle": _art.get_frames("rifle"),
				"smg": _art.get_frames("smg"),
				"tesla": _art.get_frames("tesla"),
				"censer": _art.get_frames("censer"),
				"pumpkin": _art.get_frames("pumpkin"),
				"organ": _art.get_frames("organ"),
				"shotgun": _art.get_frames("shotgun"),
				"revolver": _art.get_frames("revolver"),
				"blunderbuss": _art.get_frames("blunderbuss"),
				"crossbow": _art.get_frames("crossbow"),
			})
			_players_root.add_child(avatar)
			_player_views[player.id] = avatar
		avatar.play_survivor = player.id == local_player_id and Net.play_survivor
		avatar.sync(player, sim)
		_apply_defender_palette(avatar, player)
		if _shots != null:
			if avatar.uses_goth_muzzle():
				var anchor: Dictionary = avatar.goth_bullet_anchor()
				_shots.set_muzzle_visual(player.id, anchor["muzzle"], anchor["aim"], avatar.uses_full_ik_arsenal())
			else:
				_shots.clear_muzzle_visual(player.id)
		if _defenses != null:
			_defenses.sync(sim)
		if player.id == local_player_id:
			_wisps.defender_pos = Vector2(player.x, sim.config.player_feet_y - sim.config.player_height * 0.68)
	if _contraption != null:
		_contraption.sim = sim
		_contraption.queue_redraw()
	if _traps != null:
		_traps.sim = sim
		var local_trap := sim.player_by_id(local_player_id)
		_traps.placing = _trap_placing and local_trap != null and local_trap.trap_charges > 0
		_traps.place_kind = local_trap.trap_id if local_trap != null else ""
		_traps.ghost = get_global_mouse_position()
		_traps.ghost_ok = local_trap != null and Traps.hill_ok(sim, _traps.ghost.x, _traps.ghost.y)
		_traps.queue_redraw()
	if _environment != null:
		_environment.sync_house(sim.house_hp, sim.house_max())
		_environment.sync_moon(sim)
		_environment.sync_blood_moon(sim)
		if sim.porch_dim_left > _environment.porch_dim_left:
			_environment.dim_porch(sim.porch_dim_left)
		_environment.set_blood_fog(BloodMoon.fog_on(sim.mutators) or ChallengeRuns.fog_on(sim))
	if _horde != null:
		_horde.queue_redraw()
	if _batch != null:
		_batch.queue_redraw()
	if _callouts != null:
		_callouts.sync(sim, get_process_delta_time())


func _sync_rind_fuse() -> void:
	if _sfx == null or sim == null:
		return
	var hottest: EnemyState = null
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or not Rindwalker.is_cracked(enemy):
			continue
		if hottest == null or enemy.lit_left < hottest.lit_left:
			hottest = enemy
	if hottest == null:
		_sfx.stop_fuse()
		return
	_sfx.set_fuse_pitch(Rindwalker.fuse_pitch(hottest))


func _flush_shot_fx() -> void:
	if _fx == null:
		_pending_shot_fx.clear()
		return
	for event in _pending_shot_fx:
		var shooter := int(event.get("player_id", -1))
		var look := _build_look(shooter, str(event.get("weapon_id", "")))
		var muzzle_at: Vector2 = event.get("pos", Vector2.ZERO)
		var shot_dir: Vector2 = event.get("dir", Vector2.DOWN)
		var avatar = _player_views.get(shooter)
		if avatar != null and avatar.has_method("uses_goth_muzzle") and avatar.uses_goth_muzzle():
			var anchor: Dictionary = avatar.goth_bullet_anchor()
			muzzle_at = anchor["muzzle"]
			if anchor.has("dir"):
				shot_dir = anchor["dir"]
		elif avatar != null and avatar.has_method("hold_bullet_anchor"):
			var held: Dictionary = avatar.hold_bullet_anchor()
			if not held.is_empty():
				muzzle_at = held["muzzle"]
				if held.has("dir"):
					shot_dir = held["dir"]
		_fx.muzzle(muzzle_at, shot_dir, str(event.get("flash", "pistol")), shooter, look)
		_fx.eject_shell(muzzle_at, shot_dir, str(event.get("weapon_id", "")))
		if shooter == local_player_id:
			var kick_dir := shot_dir.normalized() if shot_dir.length_squared() > 0.01 else Vector2.DOWN
			_kick += -kick_dir * WeaponJuice.camera_kick(str(event.get("weapon_id", ""))) * 10.0
			_kick = _kick.limit_length(2.4)
		if bool(event.get("spectral", false)):
			_fx.spirit_puff(muzzle_at, shot_dir)
	_pending_shot_fx.clear()


func _apply_events(ev: Array, audio: bool, wisps: bool = true) -> void:
	for event in ev:
		var kind := str(event.get("kind", ""))
		match kind:
			"shot":
				# Flash and shells wait until the gun pose is on screen, so the
				# comic burst sits on the barrel instead of last frame's muzzle.
				var shooter := int(event.get("player_id", -1))
				var look := _build_look(shooter, str(event.get("weapon_id", "")))
				_pending_shot_fx.append(event)
				if not _defer_shot_fx:
					_sync_views()
					_flush_shot_fx()
				if audio:
					var sound := str(event.get("sound", "shot"))
					_sfx.play_varied(sound if sound != "" else "shot")
					if bool(look.get("active", false)):
						_sfx.play_harmonic(float(look.get("pitch", 1.0)), -15.0 if str(look.get("tier", "")) == "masterwork" else -17.5)
			"horde":
				if audio:
					var horde_sound := str(event.get("sound", ""))
					if horde_sound != "":
						_sfx.play_varied(horde_sound)
			"wacky":
				if audio:
					var wacky_sound := str(event.get("sound", ""))
					if wacky_sound != "":
						var pitch := 1.0
						if wacky_sound == "phonograph_ping":
							pitch = 1.0 + 0.0595 * float(event.get("bounce", 0))
						_sfx.play_varied(wacky_sound, pitch)
			"tesla_arc", "tesla_sky":
				var tesla_look := _build_look(int(event.get("player_id", -1)), "tesla")
				if _tesla != null:
					if kind == "tesla_sky":
						_tesla.sky(event)
					else:
						event["look"] = tesla_look
						_tesla.arc(event)
				if audio:
					var zap := str(event.get("sound", "zap"))
					_sfx.play_varied(zap if zap != "" else "zap")
					if bool(tesla_look.get("active", false)):
						_sfx.play_harmonic(float(tesla_look.get("pitch", 1.0)), -15.5)
			"reload_started":
				# Survivors click as the reload starts. Defenders click when the
				# view crosses the mag-in mark, so the sound matches the sheet.
				if audio and int(event.get("player_id", -1)) < 0:
					_play_reload_click(int(event.get("player_id", -1)))
			"reload_finished":
				if audio:
					_play_reload_clack(int(event.get("player_id", -1)))
			"batch_fx":
				if _batch != null:
					_batch.burst(event)
			"hit":
				var hit_look := _build_look(int(event.get("owner_id", -1)), str(event.get("weapon_id", "")))
				_fx.hit(event["pos"], str(event.get("style", "")), str(event.get("weapon_id", "")), hit_look)
				var crit_hit := bool(event.get("crit", false)) or bool(event.get("headshot", false))
				var heavy_hit := bool(event.get("heavy", false)) or crit_hit
				if _popups != null:
					_popups.spawn_damage(event["pos"], float(event.get("amount", 0.0)), crit_hit)
				else:
					_fx.number(event["pos"], float(event.get("amount", 0.0)))
				var view: EnemyView = _enemy_views.get(event["enemy_id"])
				if view != null:
					view.punch(crit_hit, heavy_hit)
				if crit_hit or heavy_hit:
					_hitstop = maxf(_hitstop, 0.055 if crit_hit else 0.034)
					_shake = maxf(_shake, 0.22 if crit_hit else 0.12)
				if audio:
					var hit_type := ""
					if view != null:
						hit_type = view.type_id
					if _sfx.has_method("play_hit"):
						_sfx.play_hit(crit_hit, hit_type)
					else:
						_sfx.play_varied("hit")
					if bool(hit_look.get("active", false)):
						_sfx.play_harmonic(float(hit_look.get("pitch", 1.0)) + 0.08, -18.0)
			"bishop_spawn":
				if audio:
					_sfx.play("bishop_spawn", 1.0, -3.5)
					if _sfx.has_method("duck_stinger"):
						_sfx.duck_stinger(0.8, -5.0)
			"bishop_telegraph":
				if audio:
					_sfx.play("bishop_blast", 0.86, -10.0)
			"bishop_blast":
				_fx.spec_burst(event["pos"], 70.0, Color("C89B54"))
				if audio:
					_sfx.play("bishop_blast", 1.0, -4.5)
			"bishop_shatter":
				_fx.spec_burst(event["pos"], 96.0, Color("F27D52"))
				_shake = maxf(_shake, 0.48)
				if audio:
					_sfx.play("bishop_shatter", 1.0, -3.5)
			"bishop_toll":
				_fx.spec_burst(event["pos"], float(event.get("radius", 220.0)), Color("F27D52"))
				_shake = maxf(_shake, 0.36)
				if audio:
					_sfx.play("bishop_shatter", 0.92, -6.0)
			"bishop_note_shot", "bishop_note_hit":
				_fx.spec_burst(event["pos"], 28.0, Color("C89B54"))
			"died":
				var dying: EnemyView = _enemy_views.get(event["enemy_id"])
				var tex: Texture2D = null
				var fitted := 0.2
				if dying != null:
					tex = dying.death_texture()
					if dying._sprite != null:
						fitted = dying._sprite.scale.y
				_fx.death(tex, event["pos"], fitted, float(event.get("height", 80.0)))
				_fx.gib(str(event.get("type_id", "")), event["pos"], float(event.get("height", 80.0)))
				if wisps:
					var feet: Vector2 = event["pos"]
					var height := float(event.get("height", 90.0))
					var origin := feet + Vector2(0.0, -height * 0.18)
					var orbs: Array = event.get("orbs", [])
					if orbs is Array and not orbs.is_empty():
						_wisps.spawn_orbs(origin, orbs, audio)
					else:
						_wisps.spawn_xp(origin, float(event.get("xp", 0.0)), audio)
					var coins := int(event.get("coins", 0))
					if coins > 0 and _coins != null:
						var killer := int(event.get("owner_id", -1))
						var mine := killer == local_player_id or sim.players.size() <= 1
						_coins.spawn(feet + Vector2(0.0, -height * 0.35), coins, mine, audio and mine)
				var streak_owner := int(event.get("owner_id", -1))
				if streak_owner == local_player_id or sim.players.size() <= 1:
					var killer := sim.player_by_id(streak_owner)
					if killer == null and not sim.players.is_empty():
						killer = sim.players[0]
					if killer != null and _hud != null and _hud.has_method("note_kill_streak"):
						_hud.note_kill_streak(killer.stat_streak)
				if audio:
					if _sfx.has_method("play_death"):
						_sfx.play_death(str(event.get("type_id", "")))
					else:
						_sfx.play_varied("death")
			"scream":
				_fx.scream(event["pos"], float(event.get("radius", 220.0)))
			"shriek_telegraph":
				_fx.shriek_telegraph(event["pos"], float(event.get("radius", 280.0)))
			"wisp_telegraph":
				_fx.shriek_telegraph(event["pos"], float(event.get("radius", 150.0)))
			"wisp_buff":
				_fx.spec_burst(event["pos"], float(event.get("radius", 150.0)), Color("F5B951"))
			"shriek":
				_fx.shriek(event["pos"], float(event.get("radius", 280.0)))
				if _environment != null:
					_environment.dim_porch(float(event.get("porch_dim", 1.35)))
				if audio:
					_sfx.play_varied("shriek", 1.0)
			"spec_fx":
				var fx_color := _spec_color(str(event.get("fx", "")))
				_fx.spec_burst(event["pos"], float(event.get("radius", 80.0)), fx_color)
				if audio:
					var spec_sound := str(event.get("sound", ""))
					if spec_sound != "":
						_sfx.play_varied(spec_sound)
			"coffin_burst":
				_fx.coffin_burst(event["pos"])
			"coffin_shatter":
				_fx.coffin_shatter(event["pos"])
			"rind_crack":
				_fx.rind_crack(event["pos"], float(event.get("radius", 150.0)))
				for drop in event.get("drops", []):
					if typeof(drop) == TYPE_DICTIONARY:
						_fx.shield_drop(drop.get("pos", event["pos"]))
				if audio:
					_sfx.play("rind_crack", 1.04, -4.0)
					_sfx.start_fuse(0.82)
			"rind_burst":
				var duet := bool(event.get("duet", false))
				var chain := int(event.get("chain", 0))
				_fx.rind_burst(event["pos"], float(event.get("radius", 110.0)), duet, chain)
				_sfx.stop_fuse()
				if duet:
					_hitstop = maxf(_hitstop, Rindwalker.HITSTOP)
					_shake = maxf(_shake, 0.55)
					if audio:
						_sfx.play("rind_combo", 1.0 + 0.06 * float(chain), -3.0)
				elif chain > 0:
					_shake = maxf(_shake, 0.38 + 0.08 * float(chain))
					if audio:
						_sfx.play("rind_chain", 1.0 + 0.12 * float(chain), -4.0)
				elif audio:
					_sfx.play("rind_burst", 1.0, -4.5)
				if audio and _sfx.has_method("duck_stinger"):
					_sfx.duck_stinger(0.65)
			"rind_relight":
				_fx.rind_crack(event["pos"], float(event.get("radius", 150.0)))
				if audio:
					_sfx.play("rind_crack", 1.18, -5.0)
					_sfx.start_fuse(1.05)
			"rind_burnout":
				_sfx.stop_fuse()
			"trap_placed":
				_fx.spec_burst(event["pos"], 36.0, Color("E7D3A1"))
				if audio:
					_sfx.play_varied("trap_place")
			"trap_snare":
				_fx.spec_burst(event["pos"], 42.0, Color("C4453A"))
				if audio:
					_sfx.play("trap_snare", 1.0, -5.0)
			"trap_briar":
				_fx.spec_burst(event["pos"], 46.0, Color("6B9A3A"))
				if audio:
					_sfx.play("trap_snare", 0.92, -5.0)
			"sprinkler_pulse":
				_fx.spec_burst(event["pos"], 54.0, Color("7EC8E8"))
			"trap_tesla":
				_fx.spec_burst(event["pos"], 48.0, Color("8AD4FF"))
				if audio:
					_sfx.play_varied("zap")
			"keg_burst":
				_fx.rind_burst(event["pos"], float(event.get("radius", 140.0)), false, 0)
				_shake = maxf(_shake, 0.36)
				if audio:
					_sfx.play("gourd_burst", 0.88, -3.5)
			"trap_expired":
				if audio:
					_sfx.play_varied("trap_place", 0.82)
			"trap_bought":
				if audio:
					_sfx.play_varied("coin")
			"contraption_pledge":
				if audio:
					_sfx.play_varied("coin")
			"contraption_built":
				if audio:
					_sfx.play("contraption_built", 1.0, -4.0)
			"chandelier_crash":
				_fx.spec_burst(event["pos"], float(event.get("radius", 120.0)), Color("F5B951"))
				_shake = maxf(_shake, 0.62)
				if audio:
					_sfx.play("chandelier_crash", 1.0, -3.5)
			"greenhouse_grow":
				_fx.spec_burst(event["pos"], 40.0, Color("7CB342"))
				if audio:
					_sfx.play("greenhouse_grow", 1.0, -6.0)
			"moon_mirror":
				if audio:
					_sfx.play_varied("moon_mirror", 0.96)
			"bargain_vote":
				if audio:
					_sfx.play_varied("coin", 0.9)
			"bargain_accepted":
				if audio:
					_sfx.play("bargain_accept", 1.0, -4.5)
			"bargain_paid":
				if audio:
					_sfx.play("bargain_payout", 1.0, -4.0)
			"bargain_elite":
				if audio:
					_sfx.play_varied("house", 0.86)
			"gourd_burst":
				var carved := bool(event.get("carved", false))
				_fx.rind_burst(event["pos"], float(event.get("radius", 100.0)), carved, 0)
				_shake = maxf(_shake, 0.42 if carved else 0.28)
				if audio:
					_sfx.play("gourd_burst" if not carved else "gourd_carved", 1.0, -4.0)
			"house_hit":
				_environment.hurt()
				_shake = 1.0
				_fx.splinters(event["pos"])
				if audio:
					_sfx.play_varied("house")
			"prayer_pulse":
				if _ability_air != null:
					_ability_air.pulse_ward()
				_fx.prayer_pulse(event["pos"], float(event.get("radius", 260.0)))
				_shake = maxf(_shake, 0.42)
			"prayer_stagger":
				_fx.prayer_stagger(event["pos"], float(event.get("radius", 240.0)))
				if audio:
					_sfx.play("prayer_stagger", 1.0, -6.5)
			"salt_snag":
				_fx.salt_snag(event["pos"])
				if audio:
					_sfx.play_varied("salt_snag", 1.05)
			"salt_flash":
				_fx.salt_flash(event["pos"], float(event.get("radius", 140.0)))
				_shake = maxf(_shake, 0.48)
				if audio:
					_sfx.play("salt_flash", 1.0, -4.5)
			"house_shield":
				if _ability_air != null:
					_ability_air.pulse_ward()
			"house_shield_hit":
				if _ability_air != null:
					_ability_air.pulse_ward()
				_shake = maxf(_shake, 0.35)
				if audio:
					_sfx.play_varied("chime", 1.18)
			"house_shield_break":
				if _ability_air != null:
					_ability_air.break_ward()
				if audio:
					_sfx.play_varied("chime", 0.82)
			"house_shield_held":
				if _ability_air != null:
					_ability_air.break_ward()
				if audio:
					_sfx.play_varied("chime", 1.05)
			"defense_hit":
				_fx.splinters(event["pos"])
				_shake = 0.45
				if audio:
					_sfx.play_varied("house", 1.2)
			"ability":
				var ability_id := str(event.get("id", ""))
				if ability_id == "flask_splash":
					_fx.flask_shatter(event["pos"])
					if audio:
						_sfx.play("flask_shatter", 1.0, -4.5)
						_sfx.play("flask_hiss", 1.0, -8.0)
				elif ability_id == "salt":
					_fx.salt_pour(event["pos"])
				elif ability_id == "belfry_toll" or ability_id == "belfry_echo" or ability_id == "requiem_toll":
					_shake = maxf(_shake, 0.42)
				elif ability_id == "grave_briar" or ability_id == "briar_shrapnel" or ability_id == "overgrown_reckoning":
					_shake = maxf(_shake, 0.22)
				if audio:
					var sound := str(event.get("sound", ""))
					if sound != "":
						_sfx.play_varied(sound)
					if _sfx.has_method("duck_stinger"):
						_sfx.duck_stinger(0.55)
			"wave_started":
				if audio:
					_sfx.play("wave", 1.0)
			"won":
				if audio:
					_sfx.play("win", 1.0)
			"lost":
				if audio:
					_sfx.play("lose", 1.0)

func _enemy_at(point: Vector2) -> int:
	var best := -1
	var best_d := 96.0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var center := sim._body_center(enemy)
		var reach := maxf(42.0, sim.body_radius_of(enemy) * 1.6)
		var distance := point.distance_to(center)
		if distance <= reach and distance < best_d:
			best_d = distance
			best = enemy.id
	return best

func _run_cemetery_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_sync_views()
	_hud.refresh(sim)
	_fast_forward(func() -> bool:
		if sim.phase != GameSimulation.Phase.COMBAT or sim.enemies.size() < 4:
			return false
		var climbed := 0
		for foe in sim.enemies:
			if foe.y < 860.0:
				climbed += 1
		return climbed >= 3
	)
	await _shot_artifact("level2_gameplay")
	print("CEMETERY_CAPTURE_DONE enemies=", sim.enemies.size(), " stage=", Net.current_stage().id)
	get_tree().quit(0)


func _run_orchard_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_sync_views()
	_hud.refresh(sim)
	_fast_forward(func() -> bool:
		if sim.phase != GameSimulation.Phase.COMBAT or sim.enemies.size() < 4:
			return false
		var climbed := 0
		for foe in sim.enemies:
			if foe.y < 860.0:
				climbed += 1
		return climbed >= 3
	)
	await _shot_artifact("level3_gameplay")
	print("ORCHARD_CAPTURE_DONE enemies=", sim.enemies.size(), " stage=", Net.current_stage().id, " waves=", sim.waves.size())
	get_tree().quit(0)


func _shot_artifact(name: String) -> void:
	_sync_views()
	_hud.refresh(sim)
	await get_tree().process_frame
	_hud.refresh(sim)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "/opt/cursor/artifacts/%s.png" % name
	var err := image.save_png(path)
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err)


func _run_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_sync_views()
	_hud.refresh(sim)
	await _shot("01_prep")
	_fast_forward(func() -> bool:
		return sim.phase == GameSimulation.Phase.COMBAT and sim.wave_index == 0 and sim.enemies.size() >= 1
	)
	await _shot("02_wave1")
	_fast_forward_shot()
	await _shot("03_firing")
	_forward_until_death()
	var seen_flight := await _wait_until(func() -> bool:
		var progress: float = _wisps.mean_progress()
		return _wisps.count() > 0 and progress >= 0.52 and progress <= 0.66
	, 2.0)
	if not seen_flight:
		print("wisp flight window missed count=", _wisps.count(), " progress=", _wisps.mean_progress())
	await _shot("10_wisps")
	var seen_pulse := await _wait_until(func() -> bool:
		return _hud.pulse > 0.08
	, 1.4)
	if not seen_pulse:
		print("xp pulse window missed pulse=", _hud.pulse)
	await _shot("11_xp_pulse")
	_settle_wisps()
	_hold_level_up = true
	_fast_forward(func() -> bool:
		return sim.phase == GameSimulation.Phase.LEVEL_UP
	, 14000, true)
	var seen_swirl := await _wait_until(func() -> bool:
		return _hud.flourish == _hud.FLOURISH_SWIRL and _hud.swirl_left > 0.18 and _hud.swirl_left < 0.30 and _hud.flash > 0.08
	, 2.5)
	if not seen_swirl:
		print("swirl window missed flourish=", _hud.flourish, " left=", _hud.swirl_left)
	await _shot("12_level_swirl")
	await _wait_until(func() -> bool:
		return _hud.flourish == _hud.FLOURISH_CARDS
	, 1.2)
	await _shot("08_level_up")
	_hold_level_up = false
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		_auto_pick()
	_fast_forward(func() -> bool:
		return _reload_ratio_between(0.12, 0.28)
	, 4000)
	await _shot("09_reload_early")
	_fast_forward(func() -> bool:
		return _reload_ratio_between(0.42, 0.62)
	, 4000)
	await _shot("09_reload")
	_fast_forward(func() -> bool:
		return _reload_ratio_between(0.78, 0.92)
	, 4000)
	await _shot("09_reload_late")
	_fast_forward(func() -> bool:
		return sim.wave_index >= 2 and sim.enemies.size() >= 2
	)
	await _shot("04_mixed")
	_fast_forward(func() -> bool:
		return sim.wave_index >= 4 and _someone_attacking()
	)
	await _shot("05_at_the_house")
	_fast_forward(func() -> bool:
		return sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST
	, 20000)
	_sync_views()
	_hud.refresh(sim)
	await _shot("06_result")
	_force_loss_scene()
	await _shot("07_defeat")
	print("CAPTURE_DONE phase=", sim.phase)
	get_tree().quit(0)

func _run_ui_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_fast_forward(func() -> bool:
		if sim.wave_index < 2 or sim.phase != GameSimulation.Phase.COMBAT:
			return false
		var far := 0
		for enemy in sim.enemies:
			if enemy.hp > 0.0 and enemy.y > sim.config.attack_line_y + 180.0:
				far += 1
		return far >= 1
	, 40000)
	Net.set_test_speed(2)
	_hud.set_match_chrome(false, "", 2)
	await _shot("speed_2x")
	_stage_far_aim()
	Net.set_test_speed(1)
	_hud.set_match_chrome(false, "", 1)
	await _shot("aim_far")
	Net.set_test_speed(2)
	_hud.set_match_chrome(false, "", 2)
	_set_menu(true)
	_hud.show_pause_page()
	_hud.set_match_chrome(true, "", 2)
	await get_tree().process_frame
	_hud._fit_pause_panel()
	await _shot("pause_menu")
	_hud.show_settings_page(false, 2)
	await get_tree().process_frame
	_hud._fit_pause_panel()
	await _shot("pause_settings")
	_set_menu(false)
	_hud.set_match_chrome(false, "Ada paused the game", 2)
	await get_tree().process_frame
	_hud._fit_remote()
	await _shot("pause_banner")
	Net.set_test_speed(1)
	print("UI_CAPTURE_DONE")
	get_tree().quit(0)

func _stage_far_aim() -> void:
	var local := sim.player_by_id(local_player_id)
	if local == null:
		return
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies.clear()
	sim.spawn_queue.clear()
	sim.projectiles.clear()
	var foe := EnemyState.new()
	foe.id = 9001
	foe.type_id = "regular_zombie"
	foe.x = local.x
	foe.y = sim.config.spawn_y
	foe.hp = 80.0
	sim.enemies.append(foe)
	local.cooldown = 0.02
	local.ammo = 8
	local.reload_left = 0.0
	local.reload_duration = 0.0

func _run_pace_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_fast_forward(func() -> bool:
		if sim.wave_index < 7 or sim.phase != GameSimulation.Phase.COMBAT:
			return false
		var climbing := 0
		for enemy in sim.enemies:
			if enemy.hp > 0.0 and not enemy.attacking and enemy.y < sim.config.spawn_y - 80.0:
				climbing += 1
		return climbing >= 3
	, 40000)
	print("pace fight wave=", sim.wave_index + 1, " enemies=", sim.enemies.size())
	await _shot("pace_fight")
	var walker: EnemyState = null
	for enemy in sim.enemies:
		if enemy.type_id == "regular_zombie" and enemy.hp > 0.0 and not enemy.attacking:
			walker = enemy
			break
	if walker == null:
		print("PACE_WALK_MISS")
		get_tree().quit(1)
		return
	for player in sim.players:
		player.weapon_id = ""
	sim.projectiles.clear()
	sim.enemies = [walker]
	walker.hp = 5000.0
	walker.attacking = false
	walker.y = sim.config.spawn_y - 30.0
	walker.x = 980.0
	var view: EnemyView = _enemy_views.get(walker.id)
	if view != null:
		view._travel = 0.0
		view._has_last = false
	# One frame per half-step, so the contact foot can be checked against the ground.
	var step := 8.0
	for i in 8:
		var start_y := walker.y
		var guard := 0
		while walker.y > start_y - step and not walker.attacking and guard < 180:
			sim.tick(STEP)
			sim.consume_events()
			guard += 1
		_sync_views()
		_hud.refresh(sim)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var name := "pace_step_%02d" % (i + 1)
		image.save_png(ProjectSettings.globalize_path("res://docs/screenshots/%s.png" % name))
		print("step ", i + 1, " x=", snapped(walker.x, 0.1), " y=", snapped(walker.y, 0.1), " travel_dy=", snapped(start_y - walker.y, 0.1))
	print("PACE_CAPTURE_DONE")
	get_tree().quit(0)

func _run_late_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_fast_forward(func() -> bool:
		if sim.wave_index < 14 or sim.phase != GameSimulation.Phase.COMBAT:
			return false
		var climbing := 0
		var attacking := 0
		var alive := 0
		for enemy in sim.enemies:
			if enemy.hp <= 0.0:
				continue
			alive += 1
			if enemy.attacking:
				attacking += 1
			elif enemy.y < sim.config.spawn_y - 120.0:
				climbing += 1
		# Late waves rarely hold more than about ten at once. Six, with a few
		# still on the slope, is the crowd the player actually sees.
		return alive >= 6 and climbing >= 3 and attacking < alive
	, 50000)
	if sim.wave_index < 14 or sim.phase != GameSimulation.Phase.COMBAT:
		print("LATE_CAPTURE_MISS wave=", sim.wave_index + 1, " phase=", sim.phase, " enemies=", sim.enemies.size())
		get_tree().quit(1)
		return
	print("late wave=", sim.wave_index + 1, " enemies=", sim.enemies.size(), " phase=", sim.phase)
	await _shot("wave_15")
	print("LATE_CAPTURE_DONE")
	get_tree().quit(0)

func _settle_wisps() -> void:
	_wisps.clear_flight()
	_hud.settle_xp(sim.xp)

func _forward_until_death() -> void:
	_settle_wisps()
	var steps := 0
	while steps < 6000:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if not _auto_pick():
				break
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.SHOP:
			ShopAI.settle(sim, local_player_id)
			sim.consume_events()
			continue
		sim.tick(STEP)
		var ev := sim.consume_events()
		steps += 1
		var died := false
		for event in ev:
			if str(event.get("kind", "")) == "died" and sim.phase == GameSimulation.Phase.COMBAT:
				died = true
				break
		if died:
			_clear_fx()
			_apply_events(ev, false, true)
			_sync_views()
			_hud.refresh(sim)
			return
	_sync_views()
	_hud.refresh(sim)

func _wait_until(pred: Callable, timeout: float) -> bool:
	var elapsed := 0.0
	while elapsed < timeout:
		if pred.call():
			return true
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	return false

func _fast_forward(pred: Callable, max_steps: int = 8000, spawn_last: bool = false) -> void:
	_settle_wisps()
	var steps := 0
	var last_events: Array = []
	while not pred.call() and steps < max_steps:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if _hold_level_up:
				break
			if not _auto_pick():
				break
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.SHOP:
			ShopAI.settle(sim, local_player_id)
			sim.consume_events()
			continue
		sim.tick(STEP)
		last_events = sim.consume_events()
		steps += 1
	# Juice from the skipped ticks would all draw at once. Keep the last tick.
	# When that tick's wisps are shown, the bar keeps every earlier kill and
	# only waits on the XP still in the air.
	_clear_fx()
	if spawn_last:
		var flying: float = 0.0
		for event in last_events:
			if str(event.get("kind", "")) == "died":
				flying += float(event.get("xp", 0.0))
		_hud.banked_xp = maxf(sim.xp - flying, 0.0)
		_apply_events(last_events, false, true)
	else:
		_apply_events(last_events, false, false)
		_hud.settle_xp(sim.xp)
	_sync_views()
	_hud.refresh(sim)

func _auto_pick() -> bool:
	var order: Array[String] = [
		"damage", "fire_rate", "reload_speed", "pierce",
		"pistol_b1_heavy", "pistol_a1_quick", "pistol_b2_wounds",
		"smg_a2_cycle", "smg_a1_mag", "rifle_a4_ap", "rifle_b4_hollow", "rifle_a1_sights",
		"shotgun_a1_buck", "crossbow_a1_reinforced", "crossbow_a2_tips",
		"repair", "max_hp",
		"crit_chance", "projectile_speed", "crit_damage", "xp_gain", "move_speed",
	]
	var player: PlayerState = null
	for candidate in sim.players:
		if candidate.choosing:
			player = candidate
			break
	if player == null:
		return false
	var best := 0
	var best_rank := 99
	for i in player.offer_ids.size():
		var rank := order.find(player.offer_ids[i])
		if rank < 0:
			rank = 50
		if rank < best_rank:
			best_rank = rank
			best = i
	return sim.command_choose(player.id, best)

func _reload_ratio_between(low: float, high: float) -> bool:
	for player in sim.players:
		if player.reload_duration <= 0.0 or player.reload_left <= 0.0:
			continue
		var ratio := 1.0 - player.reload_left / player.reload_duration
		if ratio >= low and ratio <= high:
			return true
	return false

func _someone_attacking() -> bool:
	for enemy in sim.enemies:
		if enemy.attacking:
			return true
	return false

func _fast_forward_shot() -> void:
	var steps := 0
	while steps < 8000:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if not _auto_pick():
				break
			sim.consume_events()
			steps += 1
			continue
		if sim.phase == GameSimulation.Phase.SHOP:
			ShopAI.settle(sim, local_player_id)
			sim.consume_events()
			continue
		sim.tick(STEP)
		var ev := sim.consume_events()
		steps += 1
		var fired := false
		for event in ev:
			if str(event.get("kind", "")) == "shot":
				fired = true
				break
		if fired:
			_clear_fx()
			_apply_events(ev, false, false)
			break
	_sync_views()
	_hud.refresh(sim)

func _force_loss_scene() -> void:
	_clear_fx()
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.house_hp = 12.0
	var foe := EnemyState.new()
	foe.id = 9001
	foe.type_id = "heavy_zombie"
	foe.x = sim.config.walk_center()
	foe.y = sim.config.attack_line_y
	foe.hp = 500.0
	foe.attacking = true
	foe.attack_timer = 0.05
	sim.enemies.append(foe)
	for _i in 40:
		sim.tick(STEP)
		_apply_events(sim.consume_events(), false, false)
		if sim.phase == GameSimulation.Phase.LOST:
			break
	_sync_views()
	_hud.refresh(sim)


func _run_coop_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Net.hold_net = true
	sim.phase_time = sim.config.prep_seconds
	var steps := 0
	while steps < 900 and not _deck_ready():
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	Net.hold_net = false
	_clear_fx()
	_wisps.clear_flight()
	_sync_views()
	_hud.refresh(sim)
	await _shot("coop_defenders")
	for player in sim.players:
		player.cooldown = 30.0
	sim.level = 2
	sim.pending_level_ups = 1
	sim.tick(STEP)
	sim.consume_events()
	_hud.flourish = _hud.FLOURISH_CARDS
	_hud.refresh(sim)
	await _shot("coop_level_up")
	if not Net.extras.is_empty():
		(Net.extras[0] as CoopSession).leave()
	var waits := 0
	while waits < 40:
		await get_tree().process_frame
		waits += 1
		var dropped := sim.player_by_id(2)
		if dropped != null and not dropped.active:
			break
	for player in sim.players:
		if player.active and player.choosing:
			sim.command_choose(player.id, 0)
	var settle := 0
	while settle < 180 and not _deck_ready():
		sim.tick(STEP)
		sim.consume_events()
		settle += 1
	_hud.flourish = _hud.FLOURISH_IDLE
	_clear_fx()
	_sync_views()
	_hud.refresh(sim)
	await _shot("coop_inactive")
	print("CAPTURE_COOP_DONE active=", _active_count(), " phase=", sim.phase)
	get_tree().quit(0)

func _deck_ready() -> bool:
	if sim == null or sim.phase != GameSimulation.Phase.COMBAT or sim.enemies.is_empty():
		return false
	var braced := 0
	for player in sim.players:
		if not player.active:
			continue
		if sim.current_target(player) == null:
			return false
		if absf(player.x - player.goal_x) > 8.0:
			return false
		braced += 1
	return braced >= 2

func _active_count() -> int:
	var count := 0
	for player in sim.players:
		if player.active:
			count += 1
	return count

func _run_accuracy_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var player := sim.players[0]
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.pending_level_ups = 0
	player.ability_id = "flask"
	player.weapon_id = "starter_pistol"
	player.ammo = 8
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.04
	player.bloom = 0.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	var foe := EnemyState.new()
	foe.id = 41
	foe.type_id = "regular_zombie"
	foe.x = player.x + 10.0
	foe.y = sim.config.attack_line_y + 220.0
	foe.hp = 9000.0
	foe.attacking = true
	foe.attack_timer = 30.0
	foe.slot_x = foe.x
	sim.enemies = [foe]
	await _shot("reticle_tight")
	var pistol: WeaponData = sim.weapons["starter_pistol"]
	player.bloom = pistol.bloom_max
	player.cooldown = 0.02
	await _shot("reticle_bloomed")
	player.bloom = 0.0
	player.coins = 80
	player.weapon_id = "starter_pistol"
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 6.0
	sim.wave_index = 4
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
	await _shot("shop_accuracy")
	print("ACCURACY_CAPTURE_DONE")
	get_tree().quit(0)


func _run_card_capture() -> void:
	await get_tree().process_frame
	var player := sim.players[0]
	player.owned_weapons = ["starter_pistol", "rifle"]
	player.take_gun("rifle")
	player.gun_ranks = {"rifle_reload": 2, "rifle_accuracy": 3}
	player.coins = 46
	player.shop_ready = false
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 4.0
	sim.wave_index = 4
	var shop = _hud.shop_panel
	shop.page = "guns"
	shop.pinned_title = ""
	shop.preview_lock("rifle_magazine", "Unlocks after rank 2")
	await _shot("cards_shop")
	_print_card_layout("shop")
	shop.pin_stats("Heavy Grain")
	await _shot("cards_tooltip")
	_print_card_layout("tooltip")
	shop.pinned_title = ""
	shop._key = ""
	_hud.refresh(sim)
	await get_tree().process_frame
	var capstone = shop.find_card("Match Sights")
	if capstone != null:
		capstone.set_preview_hover(true)
		capstone.reveal_stats()
	await _shot("cards_capstone")
	_print_card_layout("capstone")
	var grain = shop.find_card("Heavy Grain")
	print("CARD_TOOLTIP ", grain.stats_text() if grain != null else "missing")
	print("CARD_CAPTURE_DONE")
	get_tree().quit(0)


func _print_card_layout(tag: String) -> void:
	var shop = _hud.shop_panel
	var ready: Control = shop._ready_button
	var ready_rect := ready.get_global_rect()
	print("CARD_LAYOUT ", tag, " ready=", ready_rect, " viewport=", get_viewport().get_visible_rect().size)
	var cards: Array = []
	shop._collect_cards(shop, cards)
	for card in cards:
		var own: Rect2 = card.get_global_rect()
		var tip: Rect2 = card.tip_rect()
		var hit := tip.size.x > 1.0 and tip.intersects(own.grow(-2.0))
		print("  card ", card.title_text, " ", card.state, " ", own, " capstone=", card._capstone, " tip=", tip, " covers_self=", hit)


func _run_armory_capture() -> void:
	await get_tree().process_frame
	var player := sim.players[0]
	player.coins = 400
	player.gun_offers = ["rifle", "smg", "tesla"]
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 4.0
	sim.wave_index = 4
	await _shot("shop")
	sim.command_buy_weapon(player.id, "rifle")
	sim.command_buy_weapon(player.id, "smg", 0)
	sim.command_buy_defense(player.id, "boards")
	sim.command_buy_defense(player.id, "gate")
	player.shop_ready = false
	await _shot("shop_owned")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = "regular_zombie"
	foe.x = player.x + 20.0
	foe.y = sim.config.attack_line_y + 30.0
	foe.hp = 9000.0
	foe.attacking = true
	foe.attack_timer = 30.0
	foe.slot_x = foe.x
	sim.enemies = [foe]
	player.cooldown = 10.0
	player.reload_left = 0.0
	for gun in ["starter_pistol", "rifle", "smg"]:
		_draw_capture_gun(player, gun)
		player.x = sim.config.walk_center()
		player.goal_x = player.x
		await _shot("gun_" + gun)
	sim.enemies.clear()
	for id in ["boards", "gate"]:
		var max_hp := sim.defense_max(id)
		sim.defense_state[id]["hp"] = max_hp
		await _shot(id + "_intact")
		sim.defense_state[id]["hp"] = max_hp * 0.4
		await _shot(id + "_cracked")
		sim.defense_state[id]["hp"] = 0.0
		await _shot(id + "_broken")
		sim.defense_state[id]["hp"] = max_hp
	var left := EnemyState.new()
	left.id = 2
	left.type_id = "regular_zombie"
	left.x = 40.0
	left.y = 1040.0
	left.hp = 500.0
	left.slot_x = 900.0
	var right := EnemyState.new()
	right.id = 3
	right.type_id = "fast_skeleton"
	right.x = 1880.0
	right.y = 1040.0
	right.hp = 500.0
	right.slot_x = 1100.0
	var mid := EnemyState.new()
	mid.id = 4
	mid.type_id = "heavy_zombie"
	mid.x = 960.0
	mid.y = 1120.0
	mid.hp = 500.0
	mid.slot_x = 980.0
	sim.enemies = [left, right, mid]
	_draw_capture_gun(player, "starter_pistol")
	player.cooldown = 999.0
	for _i in 160:
		sim.tick(STEP)
	sim.consume_events()
	await _shot("side_spawns")
	print("ARMORY_CAPTURE_DONE")
	get_tree().quit(0)

func _run_lane_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_fast_forward(func() -> bool:
		return sim.phase == GameSimulation.Phase.COMBAT and sim.wave_index == 0 and sim.enemies.size() >= 2
	)
	await _shot("lane_view")
	_place_spawn_heavies()
	await _shot("lane_spawn_hidden")
	var entered := false
	for _i in 180:
		sim.tick(STEP)
		sim.consume_events()
		if _spawn_entered():
			entered = true
			break
	await _shot("lane_spawn_enter")
	for _i in 36:
		sim.tick(STEP)
		sim.consume_events()
	await _shot("lane_spawn_in")
	_open_menu()
	_hud.set_match_chrome(true, "", 1)
	await _shot("lane_pause")
	_close_menu()
	_hud.set_match_chrome(false, "", 1)
	sim.phase = GameSimulation.Phase.SHOP
	_hud.refresh(sim)
	await _shot("lane_shop")
	sim.phase = GameSimulation.Phase.COMBAT
	get_window().mode = Window.MODE_FULLSCREEN
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _shot("lane_fullscreen")
	print("LANE_CAPTURE_DONE entered=", entered, " feet=", SpawnLanes.FEET_Y, " left=", SpawnLanes.LEFT_X, " attack=", sim.config.attack_line_y, " window=", get_window().size, " mode=", get_window().mode)
	get_tree().quit(0)

func _place_spawn_heavies() -> void:
	sim.enemies.clear()
	sim.spawn_queue.clear()
	for player in sim.players:
		player.cooldown = 999.0
	var spots := [
		Vector2(SpawnLanes.LEFT_X, SpawnLanes.FEET_Y),
		Vector2((sim.config.spawn_x_min + sim.config.spawn_x_max) * 0.5, SpawnLanes.FEET_Y),
		Vector2(SpawnLanes.RIGHT_X, SpawnLanes.FEET_Y),
	]
	for i in spots.size():
		var foe := EnemyState.new()
		foe.id = 40 + i
		foe.type_id = "heavy_zombie"
		foe.x = spots[i].x
		foe.y = spots[i].y
		foe.hp = 500.0
		foe.slot_x = sim.config.mansion_center_x
		sim.enemies.append(foe)

func _spawn_entered() -> bool:
	for enemy in sim.enemies:
		var height := sim.body_height_of(enemy)
		var head := enemy.y - height
		if head < SpawnLanes.VIEW_H - 8.0 and enemy.x > 8.0 and enemy.x < SpawnLanes.VIEW_W - 8.0:
			return true
	return false

func _run_ability_capture() -> void:
	await get_tree().process_frame
	await _shot("ability_picker")
	var player := sim.players[0]
	sim.command_pick(player.id, "flask")
	await _shot("ability_picker_flask")
	sim.command_pick_ready(player.id)
	_fast_forward(func() -> bool:
		return sim.phase == GameSimulation.Phase.COMBAT and sim.enemies.size() >= 3
	)
	player = sim.players[0]
	player.ability_charge = 0
	player.ability_left = 0.0
	sim.flasks.clear()
	sim.salts.clear()
	sim.clear_house_shield()
	sim.splashes.clear()
	player.ammo = 8
	player.reload_left = 0.0
	await _shot("meter_empty")
	var cost := AbilityRules.charge_cost(sim, player)
	player.ability_charge = maxi(cost / 2, 1)
	await _shot("meter_partial")
	player.ability_charge = cost
	await _shot("meter_ready")
	var mark := EnemyState.new()
	mark.id = 9
	mark.type_id = "regular_zombie"
	mark.x = player.x + 340.0
	mark.y = sim.config.attack_line_y + 180.0
	mark.hp = 200.0
	mark.attacking = true
	mark.attack_timer = 9.0
	mark.slot_x = mark.x
	sim.enemies = [mark]
	sim.spawn_queue.clear()
	sim.command_cast(player.id)
	var flew := 0
	while not sim.flasks.is_empty() and flew < 90:
		sim.tick(STEP)
		flew += 1
	for _i in 8:
		sim.tick(STEP)
	sim.consume_events()
	await _shot("ability_flask")
	player = sim.players[0]
	sim.flasks.clear()
	sim.splashes.clear()
	player.ability_id = "salt"
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	player.ability_left = 0.0
	sim.command_cast(player.id)
	var line_y := sim.config.attack_line_y + AbilityRules.SALT_AHEAD
	var held: Array[EnemyState] = []
	for i in 4:
		var foe := EnemyState.new()
		foe.id = 40 + i
		foe.type_id = "regular_zombie"
		foe.x = player.x - 105.0 + float(i) * 70.0
		foe.y = line_y + 28.0
		foe.hp = 80.0
		foe.slot_x = foe.x
		held.append(foe)
	sim.enemies = held
	sim.spawn_queue.clear()
	player.ammo = 8
	player.reload_left = 0.0
	for _i in 20:
		sim.tick(STEP)
	sim.consume_events()
	await _shot("ability_salt")
	player = sim.players[0]
	sim.salts.clear()
	player.ability_id = "spectral"
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	player.ability_left = 0.0
	player.ammo = 2
	player.reload_left = 0.0
	player.cooldown = 0.0
	sim.command_cast(player.id)
	var bait := EnemyState.new()
	bait.id = 70
	bait.type_id = "heavy_zombie"
	bait.x = player.x + 10.0
	bait.y = sim.config.attack_line_y + 220.0
	bait.hp = 9000.0
	bait.slot_x = bait.x
	sim.enemies = [bait]
	player.cooldown = 0.0
	sim.tick(STEP)
	player.cooldown = 4.0
	for _i in 18:
		sim.tick(STEP)
	sim.consume_events()
	await _shot("ability_spectral")
	player = sim.players[0]
	sim.projectiles.clear()
	player.ability_id = "prayer"
	player.ability_left = 0.0
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var crowd: Array[EnemyState] = []
	for i in 3:
		var foe := EnemyState.new()
		foe.id = 80 + i
		foe.type_id = "regular_zombie"
		foe.x = sim.config.mansion_center_x - 80.0 + float(i) * 70.0
		foe.y = sim.config.attack_line_y + 18.0
		foe.hp = 80.0
		foe.attacking = true
		foe.attack_timer = 2.0
		foe.slot_x = foe.x
		crowd.append(foe)
	sim.enemies = crowd
	sim.spawn_queue.clear()
	player.ammo = 8
	player.reload_left = 0.0
	sim.house_hp = sim.house_max() * 0.78
	sim.command_cast(player.id)
	sim.consume_events()
	if _ability_air != null:
		_ability_air.pulse_ward()
	await _shot("ability_prayer")
	await _shot("holy_prayer_active")
	crowd[1].attack_timer = 0.0
	sim.tick(STEP)
	if _ability_air != null:
		_ability_air.pulse_ward()
	sim.consume_events()
	await _shot("holy_prayer_hit")
	player.coins = 400
	player.ability_id = "prayer"
	player.ability_ranks["prayer_vow"] = 1
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 6.0
	sim.wave_index = 9
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "ability"
	await _shot("armory_ability")
	await _shot("holy_prayer_upgrade")
	print("ABILITY_CAPTURE_DONE")
	get_tree().quit(0)


func _run_survivor_capture() -> void:
	await get_tree().process_frame
	var player := sim.players[0]
	player.coins = 400
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 8.0
	sim.wave_index = 9
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
	await _shot("shop_survivors")
	sim.command_buy_survivor(player.id)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.pending_level_ups = 0
	var watcher := sim.survivors[0]
	watcher.cooldown = 0.2
	watcher.reload_left = 0.0
	watcher.ammo = 8
	var foe := EnemyState.new()
	foe.id = 41
	foe.type_id = "regular_zombie"
	foe.x = SurvivorLayout.feet_position(sim.config, 0).x
	foe.y = sim.config.attack_line_y + 220.0
	foe.hp = 9000.0
	foe.attacking = false
	foe.slot_x = foe.x
	sim.enemies = [foe]
	player.cooldown = 30.0
	player.ammo = 8
	player.reload_left = 0.0
	await _shot("survivors_1")
	sim.phase = GameSimulation.Phase.SHOP
	sim.command_buy_survivor(player.id)
	sim.command_buy_survivor(player.id)
	sim.phase = GameSimulation.Phase.COMBAT
	for survivor in sim.survivors:
		survivor.cooldown = 0.0
		survivor.reload_left = 0.0
		survivor.ammo = 8
		survivor.bloom = 0.0
	sim.projectiles.clear()
	sim.enemies = [foe]
	for _i in 18:
		sim.tick(STEP)
		sim.consume_events()
	player.cooldown = 30.0
	await _shot("survivors_3")
	print("SURVIVOR_CAPTURE_DONE windows=", sim.survivor_count(), " shots=", sim.projectiles.size())
	get_tree().quit(0)


func _run_boards_capture() -> void:
	await get_tree().process_frame
	_stage_boards_fight()
	await _shot("boards_survivors")
	sim.defense_state["boards"]["hp"] = sim.defense_max("boards") * 0.5
	await _shot("boards_damaged")
	print("BOARDS_CAPTURE_DONE survivors=", sim.survivor_count(), " shots=", sim.projectiles.size(), " boards=", snapped(sim.defense_hp("boards"), 1))
	get_tree().quit(0)


func _stage_boards_fight() -> void:
	var player := sim.players[0]
	player.coins = 500
	sim.phase = GameSimulation.Phase.SHOP
	sim.wave_index = 9
	sim.command_buy_defense(player.id, "boards")
	for _i in SurvivorLayout.slot_count():
		sim.command_buy_survivor(player.id)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.pending_level_ups = 0
	sim.spawn_queue = ["regular_zombie", "regular_zombie", "heavy_zombie", "fast_skeleton"]
	sim.spawn_timer = 30.0
	sim.enemies.clear()
	sim.projectiles.clear()
	var row_y := 860.0
	for slot in SurvivorLayout.slot_count():
		var foe := EnemyState.new()
		foe.id = 50 + slot
		foe.type_id = "regular_zombie"
		foe.x = SurvivorLayout.feet_position(sim.config, slot).x
		foe.y = row_y
		foe.hp = 9000.0
		foe.slot_x = foe.x
		sim.enemies.append(foe)
	for extra in 2:
		var foe := EnemyState.new()
		foe.id = 60 + extra
		foe.type_id = "heavy_zombie" if extra == 0 else "fast_skeleton"
		foe.x = 760.0 + float(extra) * 380.0
		foe.y = 980.0
		foe.hp = 9000.0
		foe.slot_x = foe.x
		sim.enemies.append(foe)
	player.cooldown = 30.0
	player.ammo = 8
	player.reload_left = 0.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	for survivor in sim.survivors:
		survivor.cooldown = 0.0
		survivor.reload_left = 0.0
		survivor.ammo = 8
		survivor.bloom = 0.0
	sim.tick(STEP)
	var flashed := sim.consume_events()
	for _i in 14:
		sim.tick(STEP)
		sim.consume_events()
	player.cooldown = 30.0
	_apply_events(flashed, false, false)
	_fx.pin_muzzles = true


func _run_meta_postrun_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	MatchRecords.store_path = "user://records_capture.cfg"
	MatchRecords.clear()
	MetaProgression.store_path = "user://meta_profile_capture.json"
	var profile := MetaProgression.default_profile()
	profile["account_xp"] = 70
	profile["gold"] = 40
	MetaProgression.save_profile(profile)
	_hud._meta_award_key = ""
	_stage_solo_end(true)
	var player := sim.players[0]
	player.stat_crits = 86
	player.stat_rind_chains = 7
	player.stat_kills_banshee = 22
	player.stat_kills_coffin = 11
	player.stat_kills = 360
	player.stat_kills_colossus = 2
	player.stat_coins_earned = 420
	await _shot_artifact("meta_post_run_summary")
	print("META_POSTRUN_CAPTURE_DONE")
	get_tree().quit(0)


func _run_postrun_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	MatchRecords.store_path = "user://records_capture.cfg"
	MatchRecords.clear()
	MatchRecords.force(8, 40)
	MetaProgression.store_path = "user://meta_profile_capture.json"
	MetaProgression.reset()
	_hud._meta_award_key = ""
	sim.configure_run(["crimson_tide", "restless_dead"], "cemetery")
	_stage_solo_end(true)
	var player := sim.players[0]
	player.stat_crits = 86
	player.stat_rind_chains = 7
	player.stat_kills_banshee = 22
	player.stat_kills_coffin = 11
	player.stat_kills = 360
	await _shot_artifact("post_run_stats_win")
	_stage_solo_end(false)
	player = sim.players[0]
	player.stat_crits = 31
	player.stat_rind_chains = 2
	player.stat_kills_banshee = 8
	player.stat_kills_coffin = 4
	await _shot_artifact("post_run_stats_loss")
	print("POSTRUN_CAPTURE_DONE")
	get_tree().quit(0)


func _run_stats_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	MatchRecords.force(8, 40)
	_stage_solo_end(true)
	await _shot("stats_win")
	_stage_solo_end(false)
	await _shot("stats_loss")
	_stage_coop_end()
	await _shot("stats_coop")
	print("STATS_CAPTURE_DONE")
	get_tree().quit(0)


func _stage_solo_end(won: bool) -> void:
	var player := sim.players[0]
	player.display_name = "Defender"
	player.coat = 0
	player.stacks = {"max_hp": 2} if won else {}
	if won:
		_paint_stats(player, 220, 58, 60, 980, 740, 18420.0, 420, 310, 9, 27, {"starter_pistol": 80, "rifle": 200, "smg": 58})
		sim.phase = GameSimulation.Phase.WON
		sim.wave_index = sim.waves.size() - 1
		sim.house_hp = 223.0
		sim.damage_to_house = 413.0
		sim.survivor_kills = 18
		sim.match_time = 18.0 * 60.0 + 42.0
	else:
		_paint_stats(player, 130, 34, 35, 640, 410, 9800.0, 240, 180, 4, 16, {"starter_pistol": 110, "rifle": 54, "smg": 35})
		sim.phase = GameSimulation.Phase.LOST
		sim.wave_index = 13
		sim.house_hp = 0.0
		sim.damage_to_house = 580.0
		sim.survivor_kills = 0
		sim.match_time = 12.0 * 60.0 + 5.0
	sim.defenses_bought = 2
	sim.kills = player.stat_kills + sim.survivor_kills
	sim.enemies.clear()
	sim.projectiles.clear()


func _stage_coop_end() -> void:
	sim.setup(_db.config, _db.enemies, _db.weapons, _db.waves, 11, 2, _db.upgrades, _db.progression, _db.weapon_upgrades, _db.defenses, _db.abilities, _db.ability_upgrades)
	var ada := sim.players[0]
	var bo := sim.players[1]
	ada.display_name = "Ada"
	ada.coat = 0
	bo.display_name = "Bo"
	bo.coat = 1
	_paint_stats(ada, 120, 40, 30, 520, 400, 11200.0, 250, 190, 6, 22, {"starter_pistol": 40, "rifle": 120, "smg": 30})
	_paint_stats(bo, 90, 28, 30, 610, 390, 8600.0, 190, 160, 5, 15, {"starter_pistol": 40, "rifle": 28, "smg": 80})
	sim.phase = GameSimulation.Phase.WON
	sim.wave_index = sim.waves.size() - 1
	sim.house_hp = 180.0
	sim.damage_to_house = 400.0
	sim.survivor_kills = 12
	sim.defenses_bought = 2
	sim.match_time = 21.0 * 60.0 + 10.0
	sim.kills = ada.stat_kills + bo.stat_kills + sim.survivor_kills
	sim.enemies.clear()
	sim.projectiles.clear()


func _paint_stats(player: PlayerState, regular: int, heavy: int, skeleton: int, shots: int, hits: int, damage: float, earned: int, spent: int, abilities: int, streak: int, weapons: Dictionary) -> void:
	player.stat_kills_regular = regular
	player.stat_kills_heavy = heavy
	player.stat_kills_skeleton = skeleton
	player.stat_kills = regular + heavy + skeleton
	player.stat_shots = shots
	player.stat_hits = hits
	player.stat_damage = damage
	player.stat_coins_earned = earned
	player.stat_coins_spent = spent
	player.coins = maxi(earned - spent, 0)
	player.stat_abilities = abilities
	player.stat_best_streak = streak
	player.stat_weapon_kills = weapons.duplicate()
	player.stat_crits = int(round(float(hits) * 0.18))
	player.stat_rind_chains = 3 if regular >= 200 else 1


func _run_loadout_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var player := sim.players[0]
	player.ability_id = "flask"
	player.ability_charge = 8
	player.coins = 120
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 8.0
	sim.wave_index = 4
	player.gun_offers = ["rifle", "smg", "tesla"]
	sim.command_buy_weapon(player.id, "rifle")
	player.shop_ready = false
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
	await _shot("shop_loadout")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.wave_index = 6
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.projectiles.clear()
	sim.enemies.clear()
	sim.house_hp = sim.house_max() * 0.72
	sim.kills = 48
	player = sim.players[0]
	_draw_capture_gun(player, "rifle")
	player.ammo = 5
	player.ammo_by_gun["starter_pistol"] = 8
	player.ammo_by_gun["rifle"] = 5
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	player.cooldown = 0.45
	player.bloom = 0.35
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	var crowd: Array[EnemyState] = []
	for i in 4:
		var foe := EnemyState.new()
		foe.id = 30 + i
		foe.type_id = "heavy_zombie" if i == 2 else "regular_zombie"
		foe.x = player.x - 180.0 + float(i) * 120.0
		foe.y = sim.config.attack_line_y + 160.0 + float(i % 2) * 70.0
		foe.hp = 400.0
		foe.attacking = false
		foe.slot_x = foe.x
		crowd.append(foe)
	sim.enemies = crowd
	for _i in 12:
		player.cooldown = 0.45
		sim.tick(STEP)
		sim.consume_events()
	player.ammo = 8
	player.ammo_by_gun["starter_pistol"] = 8
	player.ammo_by_gun["rifle"] = 5
	player.swap_left = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	_hud._swap_flash = 0.0
	_hud._shown_weapon = player.weapon_id
	await _shot("loadout_hud")
	player.cooldown = 0.2
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	await _shot("loadout_swap")
	print("LOADOUT_CAPTURE_DONE gun=", player.weapon_id, " loadout=", ",".join(player.loadout))
	get_tree().quit(0)


func _run_offers_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var player := sim.players[0]
	player.coins = 180
	player.ability_id = "flask"
	player.ability_charge = 4
	player.shop_ready = false
	player.owned_weapons = ["starter_pistol"]
	player.take_gun("starter_pistol")
	player.gun_offers = ["rifle", "smg", "tesla"]
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 8.0
	sim.wave_index = 14
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
		_hud.shop_panel._key = ""
	await _shot("armory_offers")
	player.owned_weapons = ["starter_pistol", "rifle"]
	player.take_gun("rifle")
	player.ammo_by_gun["rifle"] = 5
	player.gun_offers = ["smg", "tesla", "starter_pistol"]
	player.coins = 180
	player.shop_ready = false
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
		_hud.shop_panel._key = ""
	await _shot("armory_replace_prompt")
	print("OFFERS_CAPTURE_DONE")
	get_tree().quit(0)


func _run_smg_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	if not player.owned_weapons.has("smg"):
		player.owned_weapons.append("smg")
	player.ammo_by_gun["smg"] = 28
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.wave_index = 8
	if not _draw_capture_gun(player, "smg"):
		print("SMG_CAPTURE_EQUIP_FAIL")
		get_tree().quit(1)
		return
	player.ammo = 28
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.0
	player.bloom = 0.0
	player.swap_left = 0.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	var spots := [Vector2(-90.0, 1008.0), Vector2(10.0, 1064.0), Vector2(160.0, 1032.0)]
	var foes: Array[EnemyState] = []
	for i in spots.size():
		var foe := EnemyState.new()
		foe.id = 40 + i
		foe.type_id = "regular_zombie"
		foe.x = player.x + spots[i].x
		foe.y = spots[i].y
		foe.hp = 9000.0
		foe.attacking = true
		foe.attack_timer = 30.0
		foe.slot_x = foe.x
		foes.append(foe)
	sim.enemies = foes
	var farthest := foes[1]
	player.priority_enemy_id = farthest.id
	player.priority_time = 8.0
	# Keep firing until bloomed rounds have reached the hill, and keep the
	# frame where those misses are spread widest across the lawn.
	var best_span := -1.0
	var best := {}
	for i in 150:
		player.priority_time = 8.0
		if player.ammo < 6:
			player.ammo = 20
			player.reload_left = 0.0
		sim.tick(STEP)
		_apply_events(sim.consume_events(), false)
		if i < 45:
			continue
		var span := _lawn_shot_span()
		if _lawn_shot_count() >= 3 and span > best_span:
			best_span = span
			best = sim.snapshot()
	if not best.is_empty():
		sim.apply_snapshot(best)
		_clear_fx()
		player = sim.players[0]
	player.priority_enemy_id = farthest.id
	player.priority_time = 8.0
	player.cooldown = 30.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	print("SMG_CAPTURE span=", snapped(maxf(best_span, 0.0), 1.0), " shots=", sim.projectiles.size(), " lawn=", _lawn_shot_count(), " bloom=", snapped(player.bloom, 0.01), " cone=", snapped(sim.cone_degrees(player, farthest), 0.01))
	await _shot("smg_far_spread")
	var image_size := "missing"
	var path := "res://docs/screenshots/smg_far_spread.png"
	if FileAccess.file_exists(path):
		var image := Image.new()
		image.load(ProjectSettings.globalize_path(path))
		image_size = "%dx%d" % [image.get_width(), image.get_height()]
	print("SMG_CAPTURE_DONE ", image_size)
	get_tree().quit(0)


func _run_batch1_capture() -> void:
	# Fire frames are the quiet coat look. set_testing persists, so force it
	# even when user://settings.cfg was left on.
	Net.set_testing(false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.coins = 400
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.pending_level_ups = 0
	var guns: Array[String] = ["shotgun", "revolver", "blunderbuss", "crossbow"]
	for id in guns:
		if not player.owned_weapons.has(id):
			player.owned_weapons.append(id)
	var cells: Array[Image] = []
	for id in guns:
		player.ammo_by_gun[id] = 6
		_draw_capture_gun(player, id)
		player.swap_left = 0.0
		player.cooldown = 30.0
		player.x = sim.config.walk_center()
		player.goal_x = player.x
		var image := await _grab()
		var bounds := Rect2i(0, 0, image.get_width(), image.get_height())
		var crop := image.get_region(_player_crop(player).intersection(bounds))
		crop.resize(960, 540, Image.INTERPOLATE_NEAREST)
		cells.append(crop)
	var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(cells[0], Rect2i(0, 0, 960, 540), Vector2i(0, 0))
	sheet.blit_rect(cells[1], Rect2i(0, 0, 960, 540), Vector2i(960, 0))
	sheet.blit_rect(cells[2], Rect2i(0, 0, 960, 540), Vector2i(0, 540))
	sheet.blit_rect(cells[3], Rect2i(0, 0, 960, 540), Vector2i(960, 540))
	var hold_path := ProjectSettings.globalize_path("res://docs/screenshots/guns_batch1_hold.png")
	print("shot guns_batch1_hold err=", sheet.save_png(hold_path))
	_fx.pin_muzzles = true
	var names := {
		"shotgun": "shotgun_fire",
		"revolver": "revolver_fire",
		"blunderbuss": "blunderbuss_fire",
		"crossbow": "crossbow_fire",
	}
	for id in guns:
		var weapon: WeaponData = sim.weapons[id]
		player.ammo_by_gun[id] = weapon.magazine_size
		if not _draw_capture_gun(player, id):
			push_error("capture could not equip %s" % id)
		player.swap_left = 0.0
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.ammo = weapon.magazine_size
		player.bloom = 0.0
		player.x = sim.config.walk_center()
		player.goal_x = player.x
		sim.projectiles.clear()
		if _batch != null:
			_batch.clear()
		var muzzle := sim.muzzle_position(player)
		if id == "crossbow":
			sim.enemies = _stake_line(muzzle)
		elif id == "revolver":
			sim.enemies = _revolver_mark(muzzle)
			# The sixth cylinder is the moonbeam, aimed at the banshee.
			player.gun_ranks["revolver_b2_moon"] = 1
			BatchGuns._state(sim)["shots"]["%d:revolver" % player.id] = 5
		elif id == "blunderbuss":
			sim.enemies = _batch_foes(muzzle, 4)
			for foe in sim.enemies:
				foe.attack_timer = 99.0
				foe.swing = 0.0
		else:
			sim.enemies = _batch_foes(muzzle, 3)
			for foe in sim.enemies:
				foe.attacking = true
				foe.attack_timer = 99.0
				foe.swing = 0.0
		sim.tick(STEP)
		if id == "crossbow":
			_hold_stake()
		elif id == "shotgun":
			_hold_pellets()
		elif id == "revolver":
			_hold_round()
		_apply_events(sim.consume_events(), false)
		if _batch != null:
			for ring in _batch._rings:
				ring["life"] = 4.0
				ring["t"] = 0.02
		# A spent shell starts a reload and drops the firing pose. Hold the pose.
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.ammo = 1
		player.cooldown = 0.05
		# The ticks above can nick the house. Drop that red flash before the grab.
		sim.house_hp = sim.house_max()
		_calm_house()
		print("shot ", id, " equipped=", player.weapon_id, " foes=", sim.enemies.size(), " shots=", sim.projectiles.size(), " testing=", ShotStyle.testing())
		await _shot(str(names[id]))
		player.gun_ranks.erase("revolver_b2_moon")
	# One loud frame so the salt cone can be compared with Testing on.
	Net.set_testing(true)
	var loud: WeaponData = sim.weapons["blunderbuss"]
	player.ammo_by_gun["blunderbuss"] = loud.magazine_size
	_draw_capture_gun(player, "blunderbuss")
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = loud.magazine_size
	player.bloom = 0.0
	sim.projectiles.clear()
	if _batch != null:
		_batch.clear()
	sim.enemies = _batch_foes(sim.muzzle_position(player), 4)
	for foe in sim.enemies:
		foe.attack_timer = 99.0
		foe.swing = 0.0
	sim.tick(STEP)
	_apply_events(sim.consume_events(), false)
	if _batch != null:
		for ring in _batch._rings:
			ring["life"] = 4.0
			ring["t"] = 0.02
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = 1
	player.cooldown = 0.05
	sim.house_hp = sim.house_max()
	_calm_house()
	print("shot guns_batch1_testing equipped=", player.weapon_id, " testing=", ShotStyle.testing())
	await _shot("guns_batch1_testing")
	Net.set_testing(false)
	player.owned_weapons = ["starter_pistol"]
	player.take_gun("starter_pistol")
	player.gun_offers = ["shotgun", "revolver", "blunderbuss", "crossbow"]
	player.shop_ready = false
	player.coins = 220
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 12.0
	sim.wave_index = 5
	sim.enemies.clear()
	sim.projectiles.clear()
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
		_hud.shop_panel.pin_stats("Coffin Shotgun")
	await _shot("armory_batch1")
	print("BATCH1_CAPTURE_DONE")
	get_tree().quit(0)


func _grab() -> Image:
	_sync_views()
	_hud.refresh(sim)
	await get_tree().process_frame
	_hud.refresh(sim)
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _batch_foes(muzzle: Vector2, count: int) -> Array[EnemyState]:
	var foes: Array[EnemyState] = []
	for i in count:
		var foe := EnemyState.new()
		foe.id = 40 + i
		foe.type_id = "regular_zombie"
		# A tight bunch on the steps, inside the salt cone, one rank deep.
		var col := i % 2
		var row := i / 2
		foe.x = muzzle.x + float(col * 2 - 1) * 28.0
		foe.y = sim.config.attack_line_y + 24.0 + float(row) * 70.0
		foe.hp = 200.0
		foe.slot_x = foe.x
		foe.attacking = true
		foes.append(foe)
	return foes


## Two bodies on the hill in front of the foundation, close enough that a
## 32px quiet stake still crosses both chests. Feet stay at or below the
## attack line. The sim never walks anyone up the wall.
func _stake_line(muzzle: Vector2) -> Array[EnemyState]:
	var foes: Array[EnemyState] = []
	for i in 2:
		var foe := EnemyState.new()
		foe.id = 50 + i
		foe.type_id = "regular_zombie"
		foe.x = muzzle.x + (-6.0 if i == 0 else 6.0)
		foe.y = sim.config.attack_line_y + 28.0 + float(i) * 16.0
		foe.hp = 800.0
		foe.slot_x = foe.x
		# Planted. A long swing timer keeps them from biting the house.
		foe.attacking = true
		foe.attack_timer = 99.0
		foes.append(foe)
	return foes


## A banshee on the grass, off the right of the wall, so the moonbeam crosses the sky.
func _revolver_mark(muzzle: Vector2) -> Array[EnemyState]:
	var foes: Array[EnemyState] = []
	var foe := EnemyState.new()
	foe.id = 70
	foe.type_id = "banshee"
	# Off the right of the wall, so the round crosses the night sky
	# instead of disappearing into a lit window.
	foe.x = muzzle.x + 220.0
	foe.y = sim.config.attack_line_y + 150.0
	foe.hp = 800.0
	foe.slot_x = foe.x
	foe.attacking = true
	foe.attack_timer = 99.0
	foes.append(foe)
	return foes


func _hold_stake() -> void:
	var guard := 0
	while guard < 60 and not sim.projectiles.is_empty():
		guard += 1
		var stake: ProjectileState = sim.projectiles[0]
		var second: EnemyState = sim.enemies[1]
		# Head in the lower chest. The quiet stake then reaches the upper one.
		var chest := second.y - sim.body_height_of(second) * 0.42
		if stake.y >= chest:
			print("stake y=", snapped(stake.y, 0.1), " x=", snapped(stake.x, 0.1), " foes=", snapped(sim.enemies[0].y, 0.1), ",", snapped(second.y, 0.1))
			break
		sim.tick(STEP)


func _hold_pellets() -> void:
	var guard := 0
	while guard < 25 and not sim.projectiles.is_empty():
		guard += 1
		var lead := 0.0
		for shot in sim.projectiles:
			lead = maxf(lead, shot.y)
		var chest := sim.enemies[0].y
		for foe in sim.enemies:
			chest = minf(chest, foe.y - sim.body_height_of(foe) * 0.55)
		if lead >= chest - 48.0:
			print("pellets=", sim.projectiles.size(), " lead=", snapped(lead, 0.1), " chest=", snapped(chest, 0.1))
			break
		sim.tick(STEP)


func _hold_round() -> void:
	var guard := 0
	var mark: EnemyState = sim.enemies[0]
	while guard < 40 and not sim.projectiles.is_empty():
		guard += 1
		var round: ProjectileState = sim.projectiles[0]
		var center := sim._body_center(mark)
		# Out over the open sky beside the house, still short of the banshee.
		if round.x >= mark.x - 120.0:
			print("round kind=", round.kind, " y=", snapped(round.y, 0.1), " center=", snapped(center.y, 0.1), " foe_y=", snapped(mark.y, 0.1))
			break
		sim.tick(STEP)


func _calm_house() -> void:
	_shake = 0.0
	_kick = Vector2.ZERO
	_hitstop = 0.0
	if _sfx != null:
		_sfx.stop_fuse()
	if _world != null:
		_world.position = Vector2.ZERO
	if _environment != null:
		_environment.flash = 0.0
		if _environment.mansion != null:
			_environment.mansion.modulate = Color.WHITE


func _lawn_shot_count() -> int:
	var count := 0
	for shot in sim.projectiles:
		if shot.y > 640.0:
			count += 1
	return count


func _lawn_shot_span() -> float:
	var left := INF
	var right := -INF
	for shot in sim.projectiles:
		if shot.y < 640.0:
			continue
		left = minf(left, shot.x)
		right = maxf(right, shot.x)
	if right < left:
		return 0.0
	return right - left


func _run_batch2_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	# The fire plates are the calm look. One extra plate shows Testing on.
	Net.set_testing(false)
	_clear_avatars()
	var spots := [sim.config.walk_x_min + 30.0, sim.config.walk_center(), sim.config.walk_x_max - 30.0]
	var guns: Array[String] = ["censer", "pumpkin", "organ"]
	sim.players = []
	for i in guns.size():
		sim.players.append(_batch_defender(i + 1, spots[i], guns[i]))
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.enemies = [_batch_foe(4, sim.config.walk_center(), sim.config.attack_line_y + 90.0, 800.0)]
	for defender in sim.players:
		defender.cooldown = 30.0
	await _shot("guns_batch2_hold")
	_clear_avatars()
	var solo := _batch_defender(1, sim.config.walk_center(), "censer")
	sim.players = [solo]
	var muzzle := sim.muzzle_position(solo)
	sim.enemies = [_batch_foe(8, muzzle.x, sim.config.attack_line_y + 30.0, 400.0)]
	for _i in 16:
		sim.tick(STEP)
	sim.consume_events()
	solo.cooldown = 30.0
	solo.goal_x = solo.x
	_hold_horde()
	await _shot("censer_fire")
	_clear_avatars()
	solo = _batch_defender(1, sim.config.walk_center(), "pumpkin")
	sim.players = [solo]
	muzzle = sim.muzzle_position(solo)
	sim.enemies = [_batch_foe(9, muzzle.x + 40.0, sim.config.attack_line_y + 280.0, 400.0)]
	HordeGuns.reset(sim)
	for _i in 90:
		sim.tick(STEP)
		var landed := false
		for row in sim.horde_state.get("flashes", []):
			if str(row.get("kind", "")) == "burst":
				landed = true
				break
		if landed and sim.horde_state.get("pumpkins", []).is_empty():
			break
	sim.consume_events()
	solo.cooldown = 30.0
	solo.goal_x = solo.x
	_hold_horde()
	await _shot("pumpkin_fire")
	_clear_avatars()
	solo = _batch_defender(1, sim.config.walk_center(), "organ")
	sim.players = [solo]
	muzzle = sim.muzzle_position(solo)
	sim.enemies = [_batch_foe(10, muzzle.x, sim.config.attack_line_y + 220.0, 400.0)]
	HordeGuns.reset(sim)
	sim.tick(STEP)
	sim.consume_events()
	solo.cooldown = 30.0
	solo.goal_x = solo.x
	_hold_horde()
	await _shot("organ_fire")
	_clear_avatars()
	Net.set_testing(true)
	var loud_spots := [sim.config.walk_x_min + 30.0, sim.config.walk_center(), sim.config.walk_x_max - 30.0]
	var loud_guns: Array[String] = ["censer", "pumpkin", "organ"]
	sim.players = []
	for i in loud_guns.size():
		sim.players.append(_batch_defender(i + 1, loud_spots[i], loud_guns[i]))
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies = []
	for defender in sim.players:
		var mouth := sim.muzzle_position(defender)
		sim.enemies.append(_batch_foe(20 + defender.id, mouth.x, sim.config.attack_line_y + 180.0, 800.0))
	HordeGuns.reset(sim)
	for _i in 26:
		sim.tick(STEP)
		for row in sim.horde_state.get("flashes", []):
			if str(row.get("kind", "")) == "wave" or str(row.get("kind", "")) == "chord":
				row["life"] = 0.6
	sim.consume_events()
	for defender in sim.players:
		defender.cooldown = 30.0
		defender.goal_x = defender.x
	_hold_horde()
	await _shot("batch2_testing_on")
	Net.set_testing(false)
	_clear_avatars()
	solo = _batch_defender(1, sim.config.walk_center(), "censer")
	solo.owned_weapons = ["censer", "pumpkin", "organ"]
	solo.take_gun("censer")
	solo.coins = 400
	solo.shop_ready = false
	solo.gun_offers = ["organ"]
	sim.players = [solo]
	sim.enemies.clear()
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 8.0
	sim.wave_index = 14
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
		_hud.shop_panel.pin_stats("Censer Flamer")
	await _shot("armory_batch2")
	print("BATCH2_CAPTURE_DONE")
	get_tree().quit(0)


func _batch_defender(id: int, x: float, weapon_id: String) -> PlayerState:
	var player := PlayerState.new()
	player.id = id
	player.x = x
	player.goal_x = x
	player.coat = id - 1
	player.display_name = "Defender %d" % id
	player.active = true
	player.owned_weapons = [weapon_id]
	player.take_gun(weapon_id)
	var weapon: WeaponData = sim.weapons.get(weapon_id)
	player.ammo = weapon.magazine_size if weapon != null else 10
	player.ammo_by_gun[weapon_id] = player.ammo
	player.cooldown = 0.0
	player.swap_left = 0.0
	return player


func _batch_foe(id: int, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = "regular_zombie"
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	foe.attacking = true
	foe.attack_timer = 30.0
	return foe


func _clear_avatars() -> void:
	for id in _player_views.keys():
		var node: Node = _player_views[id]
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	_player_views.clear()


func _hold_horde() -> void:
	if sim.horde_state.is_empty():
		return
	for row in sim.horde_state.get("flashes", []):
		row["life"] = 0.9
	var streams: Dictionary = sim.horde_state.get("stream", {})
	for id in streams.keys():
		streams[id]["life"] = 0.9


func _run_tesla_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var player := sim.players[0]
	player.coins = 500
	player.owned_weapons = ["starter_pistol", "tesla"]
	player.ammo_by_gun["tesla"] = 5
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	sim.phase = GameSimulation.Phase.COMBAT
	_draw_capture_gun(player, "tesla")
	player.ammo = 0
	player.cooldown = 0.0
	player.bloom = 0.0
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.wave_index = 12
	var weapon: WeaponData = sim.weapons["tesla"]
	player.reload_duration = weapon.reload_seconds
	player.reload_left = weapon.reload_seconds * 0.48
	sim.enemies = _tesla_line(sim.muzzle_position(player), 2, 120.0)
	await _shot("tesla_hud_reload")
	player.ammo = weapon.magazine_size
	player.reload_left = 0.0
	player.reload_duration = 0.0
	sim.enemies.clear()
	var saved_spread := weapon.spread_degrees
	var saved_far := weapon.spread_far_degrees
	weapon.spread_degrees = 0.05
	weapon.spread_far_degrees = 0.05
	var muzzle := sim.muzzle_position(player)
	sim.enemies = _tesla_line(muzzle, 3, 80.0)
	for foe in sim.enemies:
		foe.hp = 80.0
	sim.tick(STEP)
	_apply_events(sim.consume_events(), false)
	_pin_bolts()
	player.cooldown = 30.0
	player.goal_x = player.x
	await _shot("tesla_chain")
	player.gun_ranks["tesla_a2_capacitor"] = 1
	TeslaGun.set_charge(sim, player.id, 0.99)
	TeslaGun.set_arcs(sim, player.id, 3)
	player.cooldown = 0.0
	player.ammo = weapon.magazine_size
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	for foe in sim.enemies:
		foe.hp = 200.0
	sim.tick(STEP)
	_apply_events(sim.consume_events(), false)
	_pin_bolts()
	TeslaGun.set_charge(sim, player.id, 0.82)
	player.cooldown = 30.0
	await _shot("tesla_charge")
	player.gun_ranks.erase("tesla_a2_capacitor")
	TeslaGun.clear_charge(sim, player.id)
	_tesla.clear()
	sim.enemies = _tesla_line(muzzle, 1, 80.0)
	sim.enemies[0].x = muzzle.x + 210.0
	sim.enemies[0].y = 760.0
	var state := TeslaGun.snapshot(sim)
	state["balls"] = [{"x": muzzle.x + 40.0, "y": 900.0, "life": 2.6, "owner": player.id}]
	state["pals"] = [{"id": 1, "x": muzzle.x + 340.0, "y": 860.0, "life": 2.6, "punch": 0.4, "owner": player.id, "type": "regular_zombie"}]
	state["next_pal"] = 2
	TeslaGun.apply(sim, state)
	var sky_at := Vector2(sim.enemies[0].x, sim.enemies[0].y - 40.0)
	_tesla.sky({"pos": sky_at, "top": Vector2(sky_at.x - 30.0, 24.0), "fade": 0.7})
	_tesla._skies[_tesla._skies.size() - 1]["t"] = 0.02
	player.cooldown = 30.0
	await _shot("tesla_mad")
	weapon.spread_degrees = saved_spread
	weapon.spread_far_degrees = saved_far
	sim.enemies.clear()
	TeslaGun.apply(sim, {})
	_tesla.clear()
	var brace := EnemyState.new()
	brace.id = 9
	brace.type_id = "regular_zombie"
	brace.x = player.x + 380.0
	brace.y = sim.config.attack_line_y + 220.0
	brace.hp = 80.0
	brace.slot_x = brace.x
	sim.enemies = [brace]
	player.cooldown = 30.0
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.reload_left = 0.0
	await _shot_crop("tesla_hold", _player_crop(player))
	sim.phase = GameSimulation.Phase.SHOP
	_draw_capture_gun(player, "tesla")
	sim.shop_time = 8.0
	sim.wave_index = 14
	player.shop_ready = false
	player.coins = 400
	player.ammo = weapon.magazine_size
	player.ammo_by_gun["tesla"] = weapon.magazine_size
	player.gun_offers = ["rifle", "smg"]
	player.gun_ranks.clear()
	if _hud.shop_panel != null:
		_hud.shop_panel.page = "guns"
		_hud.shop_panel.pin_stats("Tesla Coil")
	await _shot("shop_tesla")
	_print_card_layout("tesla")
	print("TESLA_CAPTURE_DONE")
	get_tree().quit(0)


func _tesla_line(muzzle: Vector2, count: int, gap: float) -> Array[EnemyState]:
	var foes: Array[EnemyState] = []
	# Stagger across the right lawn so the hops read as a chain, not a line through the door.
	var side := [110.0, 190.0, 90.0, 200.0]
	for i in count:
		var foe := EnemyState.new()
		foe.id = 20 + i
		foe.type_id = "heavy_zombie" if i == 1 else "regular_zombie"
		foe.x = muzzle.x + side[mini(i, side.size() - 1)]
		foe.y = 700.0 + float(i) * gap
		foe.hp = 200.0
		foe.slot_x = foe.x
		foes.append(foe)
	return foes


func _player_crop(player: PlayerState) -> Rect2i:
	# Tight on the roof defender, the same kind of frame as the rifle hands shot.
	return Rect2i(int(player.x) - 200, 4, 560, 315)


func _pin_bolts() -> void:
	if _tesla == null:
		return
	for bolt in _tesla._arcs:
		bolt["t"] = 0.02
		bolt["life"] = 4.0


func _shot_crop(name: String, rect: Rect2i) -> void:
	_sync_views()
	_hud.refresh(sim)
	await get_tree().process_frame
	_hud.refresh(sim)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var bounds := Rect2i(0, 0, image.get_width(), image.get_height())
	var used := rect.intersection(bounds)
	if used.size.x < 8 or used.size.y < 8:
		used = bounds
	var crop := image.get_region(used)
	crop.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	var path := "res://docs/screenshots/%s.png" % name
	var err := crop.save_png(ProjectSettings.globalize_path(path))
	print("shot ", name, " ", crop.get_width(), "x", crop.get_height(), " err=", err)


func _on_defender_mag_in(_player_id: int) -> void:
	_play_reload_click(_player_id)


func _reload_weapon_id(player_id: int) -> String:
	if sim == null:
		return ""
	var player := sim.player_by_id(player_id)
	if player != null:
		return str(player.weapon_id)
	return ""


func _play_reload_click(player_id: int) -> void:
	if _sfx == null:
		return
	var weapon_id := _reload_weapon_id(player_id)
	if _sfx.has_method("play_reload_click"):
		_sfx.play_reload_click(weapon_id)
	else:
		_sfx.play_varied("reload_click")


func _play_reload_clack(player_id: int) -> void:
	if _sfx == null:
		return
	var weapon_id := _reload_weapon_id(player_id)
	if _sfx.has_method("play_reload_clack"):
		_sfx.play_reload_clack(weapon_id)
	else:
		_sfx.play_varied("reload_clack")


func _run_warden_capture() -> void:
	# Quiet roof, Testing off, so the defender reads without the aim cone.
	Net.set_testing(false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_stage_warden(1)
	_sync_views()
	_hud.refresh(sim)
	await _shot("warden_roof")
	_stage_warden(2)
	_sync_views()
	_hud.refresh(sim)
	await _shot("duo_roof")
	for player in sim.players:
		player.reload_duration = 2.0
		# Ratio 0.40 sits on the mag-out frame of the shared reload clip.
		player.reload_left = 1.2
	_sync_views()
	_hud.refresh(sim)
	await _shot("duo_reload")
	_stage_warden(4)
	_sync_views()
	_hud.refresh(sim)
	await _shot("warden_coats")
	print("WARDEN_CAPTURE_DONE")
	get_tree().quit(0)


func _stage_warden(count: int) -> void:
	sim.setup(_db.config, _db.enemies, _db.weapons, _db.waves, 3, count, _db.upgrades, _db.progression, _db.weapon_upgrades, _db.defenses, _db.abilities, _db.ability_upgrades)
	_shots.sim = sim
	if _tesla != null:
		_tesla.sim = sim
	if _batch != null:
		_batch.sim = sim
	if _fx != null:
		_fx.sim = sim
	if _survivors != null:
		_survivors.sim = sim
	sim.phase = GameSimulation.Phase.COMBAT
	sim.pending_level_ups = 0
	sim.spawn_queue.clear()
	sim.spawn_timer = 30.0
	sim.wave_index = 0
	sim.house_hp = sim.house_max()
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.kills = 0
	var names: Array[String] = ["Host", "Ada", "Bo", "Cy"]
	for i in sim.players.size():
		var player := sim.players[i]
		player.display_name = names[i]
		player.coat = i
		player.active = true
		player.choosing = false
		player.owned_weapons = ["starter_pistol"]
		player.take_gun("starter_pistol")
		player.ammo = 8
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.cooldown = 0.0
		player.swap_left = 0.0
		player.x = sim._spread_x(i, sim.players.size())
		player.goal_x = player.x


func _run_testing_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_stage_testing_fight()
	Net.set_testing(true)
	_pin_bolts()
	_fx.pin_muzzles = true
	_hud.set_match_chrome(false, "", 1)
	await _shot("testing_on")
	Net.set_testing(false)
	_pin_bolts()
	_hud.set_match_chrome(false, "", 1)
	await _shot("testing_off")
	Net.set_testing(true)
	_set_menu(true)
	_hud.show_settings_page(false, 1)
	_hud.set_match_chrome(true, "", 1)
	await get_tree().process_frame
	_hud._fit_pause_panel()
	await _shot("settings_testing")
	Net.set_testing(false)
	print("TESTING_CAPTURE_DONE shots=", sim.projectiles.size(), " arcs=", _tesla._arcs.size() if _tesla != null else 0)
	get_tree().quit(0)


func _stage_testing_fight() -> void:
	sim.setup(_db.config, _db.enemies, _db.weapons, _db.waves, 4, 4, _db.upgrades, _db.progression, _db.weapon_upgrades, _db.defenses, _db.abilities, _db.ability_upgrades)
	_shots.sim = sim
	if _tesla != null:
		_tesla.sim = sim
	if _batch != null:
		_batch.sim = sim
	if _fx != null:
		_fx.sim = sim
	if _survivors != null:
		_survivors.sim = sim
	if _ability_ground != null:
		_ability_ground.sim = sim
	if _ability_air != null:
		_ability_air.sim = sim
	sim.phase = GameSimulation.Phase.COMBAT
	sim.pending_level_ups = 0
	sim.spawn_queue.clear()
	sim.spawn_timer = 30.0
	sim.wave_index = 8
	sim.house_hp = sim.house_max() * 0.74
	sim.enemies.clear()
	sim.projectiles.clear()
	var guns: Array[String] = ["smg", "rifle", "starter_pistol", "tesla"]
	var names: Array[String] = ["Ada", "Bo", "Cy", "Dee"]
	for i in sim.players.size():
		var player := sim.players[i]
		player.display_name = names[i]
		player.coat = i
		player.ability_id = "flask"
		player.choosing = false
		player.active = true
		var gun := guns[i]
		if not player.owned_weapons.has(gun):
			player.owned_weapons.append(gun)
		var weapon: WeaponData = sim.weapons[gun]
		player.ammo_by_gun[gun] = weapon.magazine_size
		if not _draw_capture_gun(player, gun):
			push_error("testing capture could not equip %s" % gun)
		player.ammo = weapon.magazine_size
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.cooldown = 0.0
		player.swap_left = 0.0
		player.bloom = 0.0
		player.x = sim._spread_x(i, sim.players.size())
		player.goal_x = player.x
	var foes: Array[EnemyState] = []
	for i in 14:
		var foe := EnemyState.new()
		foe.id = 80 + i
		foe.type_id = "heavy_zombie" if i % 5 == 0 else "regular_zombie"
		# Far down the hill so the SMG cone opens and rounds stay in the air.
		foe.x = 620.0 + float(i % 7) * 120.0
		foe.y = 1008.0 + float(int(i / 7)) * 28.0
		foe.hp = 9000.0
		foe.slot_x = foe.x
		foe.attacking = false
		foes.append(foe)
	sim.enemies = foes
	var best_count := -1
	var best := {}
	for n in 140:
		for player in sim.players:
			player.priority_time = 4.0
			if player.ammo < 6:
				player.ammo = 20
				player.reload_left = 0.0
				player.reload_duration = 0.0
		sim.tick(STEP)
		sim.consume_events()
		var flying := 0
		for shot in sim.projectiles:
			if shot.y > 420.0:
				flying += 1
		if n > 24 and flying > best_count:
			best_count = flying
			best = sim.snapshot()
	if not best.is_empty():
		sim.apply_snapshot(best)
	for player in sim.players:
		player.goal_x = player.x
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.swap_left = 0.0
		player.cooldown = 0.0
		player.priority_time = 4.0
		var weapon: WeaponData = sim.weapons.get(player.weapon_id)
		if weapon != null:
			player.ammo = maxi(weapon.magazine_size, 6)
	_clear_fx()
	if _tesla != null:
		_tesla.clear()
	sim.tick(STEP)
	_apply_events(sim.consume_events(), false)
	for player in sim.players:
		player.cooldown = 30.0
		player.goal_x = player.x
	print("TESTING_STAGE shots=", sim.projectiles.size(), " best=", best_count)


func _run_finale_capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_stage_banshee_scream()
	await _shot("banshee")
	_stage_coffin()
	await _shot("coffin_bearer")
	_stage_wave30()
	await _shot("wave30")
	_stage_victory()
	await _shot("stats_wave30")
	print("FINALE_CAPTURE_DONE")
	get_tree().quit(0)


func _stage_clear() -> void:
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies.clear()
	sim.spawn_queue.clear()
	sim.projectiles.clear()
	sim.pending_level_ups = 0
	_clear_fx()
	for id in _enemy_views.keys():
		var gone: Node = _enemy_views[id]
		gone.queue_free()
	_enemy_views.clear()


func _stage_now() -> void:
	# free() so the next screenshot cannot still show the previous body.
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies.clear()
	sim.spawn_queue.clear()
	sim.projectiles.clear()
	sim.pending_level_ups = 0
	_clear_fx()
	for id in _enemy_views.keys():
		var gone: Node = _enemy_views[id]
		if is_instance_valid(gone):
			gone.free()
	_enemy_views.clear()


func _stage_enemy(id: int, type_id: String, x: float, y: float, attacking: bool) -> EnemyState:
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
	sim.enemies.append(foe)
	return foe


func _stage_banshee_scream() -> void:
	_stage_clear()
	sim.wave_index = 9
	var home := sim.config.attack_line_y + 150.0
	var screamer := _stage_enemy(1, "banshee", 980.0, home, true)
	screamer.swing = 0.55
	var phased := _stage_enemy(2, "banshee", 760.0, home + 180.0, false)
	phased.phase_left = 0.8
	_sync_views()
	var lift := sim.float_lift_of(screamer)
	var mouth := Vector2(screamer.x, screamer.y - lift - sim.body_height_of(screamer) * 0.62)
	_fx.hold_scream(mouth, 220.0)


func _stage_coffin() -> void:
	_stage_clear()
	sim.wave_index = 17
	var walker := _stage_enemy(3, "coffin_bearer", 860.0, sim.config.attack_line_y + 250.0, false)
	walker.hp = 200.0
	var burst_y := sim.config.attack_line_y + 90.0
	for i in 3:
		var skel := _stage_enemy(10 + i, "fast_skeleton", 1120.0 + float(i - 1) * 46.0, burst_y + float(i) * 14.0, false)
		skel.hp = 30.0
	_sync_views()
	var art := _art.get_frames("coffin_bearer")
	var death_frames: Array = art.get("death", [])
	if not death_frames.is_empty():
		var tex: Texture2D = death_frames[0]
		var shown := 156.0 * sim.config.depth_scale(burst_y)
		_fx.hold_death(tex, Vector2(1140.0, burst_y), shown / float(tex.get_height()))
		_fx.coffin_burst(Vector2(1140.0, burst_y - 80.0))


func _stage_wave30() -> void:
	_stage_clear()
	sim.wave_index = sim.waves.size() - 1
	sim.wave_size = 62
	sim.wave_killed = 18
	var roster: Array[String] = [
		"coffin_bearer", "heavy_zombie", "banshee", "fast_skeleton", "regular_zombie",
		"coffin_bearer", "banshee", "heavy_zombie", "fast_skeleton", "regular_zombie",
		"banshee", "coffin_bearer", "fast_skeleton", "regular_zombie", "heavy_zombie",
		"banshee", "fast_skeleton", "regular_zombie", "coffin_bearer", "fast_skeleton",
	]
	var left := sim.config.house_front_x_min - 40.0
	var right := sim.config.house_front_x_max + 80.0
	for i in roster.size():
		var x := lerpf(left, right, float(i % 10) / 9.0)
		var row := int(i / 10)
		var y := sim.config.attack_line_y + 70.0 + float(row) * 150.0 + float(i % 3) * 18.0
		var attacking := row == 0 and i % 2 == 0
		var foe := _stage_enemy(200 + i, roster[i], x, y, attacking)
		foe.hp = 140.0 if roster[i] == "coffin_bearer" else 60.0
		if roster[i] == "banshee" and i % 5 == 0:
			foe.phase_left = 0.6
			foe.attacking = false
	_sync_views()


func _stage_victory() -> void:
	_stage_clear()
	sim.phase = GameSimulation.Phase.WON
	sim.wave_index = sim.waves.size() - 1
	sim.house_hp = 96.0
	sim.kills = 812
	sim.damage_to_house = 484.0
	sim.match_time = 964.0
	var player := sim.players[0]
	player.stat_kills = 812
	player.stat_kills_regular = 248
	player.stat_kills_heavy = 166
	player.stat_kills_skeleton = 252
	player.stat_kills_banshee = 94
	player.stat_kills_coffin = 52
	player.stat_shots = 1460
	player.stat_hits = 980
	player.stat_damage = 24800.0
	player.stat_coins_earned = 1640
	player.stat_coins_spent = 1510
	player.coins = 130
	player.stat_abilities = 11
	player.stat_best_streak = 18
	player.stat_weapon_kills = {"smg": 420, "tesla": 260, "rifle": 132}
	player.stat_crits = 148
	player.stat_rind_chains = 9
	_sync_views()


func _run_survivor_motion_capture() -> void:
	# Real targets, not aim_override. The cone would hide the barrel.
	ShotStyle.enabled = false
	Net.play_survivor = true
	await get_tree().process_frame
	await get_tree().process_frame
	_stage_clear()
	var player := sim.players[0]
	player.x = sim.config.walk_center() - 40.0
	player.ammo = 30
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	player.weapon_id = "starter_pistol"
	var avatar: PlayerView = _player_views.get(player.id)
	if avatar == null:
		_sync_views()
		avatar = _player_views.get(player.id)
	var close_y := sim.config.attack_line_y + 24.0
	var mid_y := (sim.config.attack_line_y + sim.config.spawn_y) * 0.5
	# Walk frames aim at a porch zombie off to the right. goal_x stays ahead
	# so the view plays the cycle even though a live fight would have planted.
	for frame in 6:
		_stage_now()
		player.x = sim.config.walk_center() - 40.0
		player.goal_x = player.x + 280.0
		player.cooldown = 0.0
		var foe := _stage_enemy(1, "regular_zombie", player.x + 90.0, close_y, true)
		foe.hp = 400.0
		avatar = _player_views.get(player.id)
		avatar.pose_override = ""
		avatar.aim_override = NAN
		avatar.walk_frame = frame
		_sync_views()
		await RenderingServer.frame_post_draw
		var rig: SurvivorRig = avatar._survivor
		print("WALK_AIM frame=", frame, " shown=", rig.shown_walk if rig != null else -1, " crouch=", rig.shown_crouched if rig != null else false, " deg=", rad_to_deg(rig.shown_aim) if rig != null else 0.0, " face=", avatar._face)
		_crop_pair("survivor_walk_aim_%d" % frame, player.x, foe)
	_stage_now()
	player.x = sim.config.walk_center() + 80.0
	player.goal_x = player.x + 220.0
	var left := _stage_enemy(2, "regular_zombie", player.x - 170.0, close_y, true)
	left.hp = 400.0
	avatar = _player_views.get(player.id)
	avatar.pose_override = ""
	avatar.aim_override = NAN
	avatar.walk_frame = 2
	_sync_views()
	await RenderingServer.frame_post_draw
	print("WALK_AIM_LEFT deg=", rad_to_deg(avatar._survivor.shown_aim), " face=", avatar._face, " walk=", avatar._survivor.shown_walk)
	_crop_pair("survivor_walk_aim_left", player.x, left)
	# Stopped: goal matches the feet, so he kneels and the barrel tracks.
	var stops := [
		["close", player.x + 36.0, close_y],
		["mid", player.x + 210.0, mid_y],
		["far", player.x + 460.0, sim.config.spawn_y - 30.0],
		["left", player.x - 150.0, close_y + 16.0],
		["up", player.x + 110.0, 72.0],
		["level", player.x + 620.0, sim.config.attack_line_y + 70.0],
	]
	for row in stops:
		_stage_now()
		player.goal_x = player.x
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		var foe := _stage_enemy(3, "regular_zombie", float(row[1]), float(row[2]), true)
		foe.hp = 400.0
		avatar = _player_views.get(player.id)
		avatar.pose_override = ""
		avatar.aim_override = NAN
		avatar.walk_frame = -1
		_sync_views()
		await RenderingServer.frame_post_draw
		var rig: SurvivorRig = avatar._survivor
		print("CROUCH_", row[0], " deg=", rad_to_deg(rig.shown_aim), " crouch=", rig.shown_crouched, " walk=", rig.shown_walk, " face=", avatar._face, " neutral=", rig.shown_neutral)
		_crop_pair("survivor_crouch_%s" % row[0], player.x, foe)
	# A live tick: a porch zombie plants him, a spawn-line zombie does not.
	_stage_now()
	player.x = sim.config.walk_center() - 160.0
	player.goal_x = player.x + 300.0
	player.cooldown = 30.0
	player.planted = false
	var porch := _stage_enemy(4, "regular_zombie", player.x + 48.0, sim.config.attack_line_y, true)
	porch.hp = 4000.0
	porch.attack_timer = 30.0
	var before := player.x
	for _i in 30:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	_sync_views()
	await RenderingServer.frame_post_draw
	print("PLANT x ", before, " -> ", player.x, " goal=", player.goal_x, " planted=", player.planted, " crouch=", avatar._survivor.shown_crouched, " deg=", rad_to_deg(avatar._survivor.shown_aim))
	_crop_pair("survivor_plant_close", player.x, porch)
	_stage_now()
	player.x = sim.config.walk_x_min + 8.0
	player.goal_x = player.x
	player.cooldown = 30.0
	player.planted = false
	var distant := _stage_enemy(5, "regular_zombie", sim.config.walk_x_max - 16.0, sim.config.spawn_y - 16.0, true)
	distant.hp = 4000.0
	distant.attack_timer = 30.0
	before = player.x
	for _i in 36:
		sim.tick(1.0 / 60.0)
		sim.consume_events()
	_sync_views()
	await RenderingServer.frame_post_draw
	print("CHASE x ", before, " -> ", player.x, " goal=", player.goal_x, " planted=", player.planted, " walk=", avatar._survivor.shown_walk, " deg=", rad_to_deg(avatar._survivor.shown_aim))
	_crop_pair("survivor_chase_far", player.x, distant)
	avatar.pose_override = ""
	avatar.aim_override = NAN
	avatar.walk_frame = -1
	get_tree().quit()


func _crop_pair(name: String, player_x: float, enemy: EnemyState) -> void:
	var left := int(minf(player_x, enemy.x)) - 180
	var right := int(maxf(player_x, enemy.x)) + 180
	var bottom := int(maxf(sim.config.player_feet_y + 170.0, enemy.y + 56.0))
	_crop_player(name, Rect2i(left, 0, right - left, bottom))


func _run_groundskeeper_capture() -> void:
	# The aim cone would cover him. Don't write either flag back to disk.
	ShotStyle.enabled = false
	Net.play_survivor = true
	await get_tree().process_frame
	await get_tree().process_frame
	sim.phase = GameSimulation.Phase.COMBAT
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.ammo = 30
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.0
	player.swap_left = 0.0
	sim.enemies.clear()
	_sync_views()
	var avatar: PlayerView = _player_views.get(player.id)
	var guns := ["starter_pistol", "smg", "rifle"]
	var aims := [["up", -40.0], ["level", 0.0], ["down", 50.0]]
	for weapon_id in guns:
		if not player.owned_weapons.has(weapon_id):
			player.owned_weapons.append(weapon_id)
		player.swap_left = 0.0
		if not _draw_capture_gun(player, weapon_id):
			player.take_gun(weapon_id)
		player.swap_left = 0.0
		player.cooldown = 0.0
		var short := str(weapon_id).trim_prefix("starter_")
		for pose_name in ["stand", "crouch"]:
			for aim_row in aims:
				avatar.pose_override = pose_name
				avatar.aim_override = float(aim_row[1])
				avatar.walk_frame = -1
				_sync_views()
				await RenderingServer.frame_post_draw
				_crop_player("survivor_%s_%s_%s" % [short, pose_name, aim_row[0]], Rect2i(int(player.x) - 130, 0, 420, 280))
	avatar.pose_override = "walk"
	avatar.aim_override = NAN
	avatar.walk_frame = 0
	player.weapon_id = "smg"
	_sync_views()
	await RenderingServer.frame_post_draw
	_crop_player("survivor_walk", Rect2i(int(player.x) - 130, 0, 420, 280))
	avatar.pose_override = ""
	avatar.aim_override = NAN
	avatar.walk_frame = -1
	get_tree().quit()


func _run_holds_capture() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	sim.phase = GameSimulation.Phase.COMBAT
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.ammo = 30
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.0
	player.swap_left = 0.0
	sim.enemies.clear()
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = "regular_zombie"
	foe.x = player.x
	foe.y = sim.config.attack_line_y + 80.0
	foe.hp = 400.0
	foe.attacking = true
	foe.attack_timer = 30.0
	var guns := ["starter_pistol", "revolver", "smg", "rifle", "shotgun", "blunderbuss", "crossbow", "tesla", "pumpkin", "organ", "censer"]
	for weapon_id in guns:
		sim.enemies.clear()
		sim.projectiles.clear()
		sim.horde_state.clear()
		_clear_fx()
		if not player.owned_weapons.has(weapon_id):
			player.owned_weapons.append(weapon_id)
		player.swap_left = 0.0
		if not _draw_capture_gun(player, weapon_id):
			player.take_gun(weapon_id)
		# A live swap lock would eat the shot. The capture only needs the pose.
		player.swap_left = 0.0
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		var weapon: WeaponData = sim.weapons.get(weapon_id)
		player.ammo = weapon.magazine_size if weapon != null else 12
		_sync_views()
		await RenderingServer.frame_post_draw
		_crop_player("hold_" + weapon_id + "_stand", Rect2i(int(player.x) - 240, 0, 480, 300))
		sim.enemies = [foe]
		foe.hp = 400.0
		player.swap_left = 0.0
		player.cooldown = 0.0
		player.reload_left = 0.0
		sim.tick(1.0 / 60.0)
		_apply_events(sim.consume_events(), false, false)
		var pumpkins: Array = sim.horde_state.get("pumpkins", [])
		var stream: Dictionary = sim.horde_state.get("stream", {})
		print("HOLD_FIRE ", weapon_id, " equipped=", player.weapon_id, " shots=", sim.projectiles.size(), " pumpkins=", pumpkins.size(), " stream=", stream.size())
		player.cooldown = 10.0
		_place_hold_fx(player, foe, weapon_id)
		_sync_views()
		await RenderingServer.frame_post_draw
		_crop_player("hold_" + weapon_id + "_fire", Rect2i(int(player.x) - 280, 0, 720, 820))
	get_tree().quit()


func _place_hold_fx(player: PlayerState, foe: EnemyState, weapon_id: String) -> void:
	if weapon_id == "pumpkin":
		var row: Dictionary = sim_horde_pumpkin(player)
		if not row.is_empty():
			# The lob's middle is the top of the arc, up by the roof. Further along
			# it is coming down the hill, clear of the character.
			row["age"] = float(row.get("flight", 1.0)) * 0.78
		if not sim.horde_state.has("flashes"):
			sim.horde_state["flashes"] = []
		sim.horde_state["flashes"].append({
			"kind": "burst",
			"x": foe.x + 70.0,
			"y": foe.y,
			"r": 70.0,
			"life": 0.26,
			"giant": false,
		})
		return
	if weapon_id == "censer":
		_fx.hit(Vector2(foe.x, foe.y), "", weapon_id)
		if not _fx._grounds.is_empty():
			_fx._grounds[-1]["pin"] = true
			_fx._grounds[-1]["t"] = 0.42
		return
	var feet := sim.config.player_feet_y
	for shot in sim.projectiles:
		shot.x = player.x + 36.0
		shot.y = feet + 210.0
	_fx.hit(Vector2(player.x + 36.0, feet + 360.0), "", weapon_id)
	if not _fx._impacts.is_empty():
		_fx._impacts[-1]["pin"] = true
		_fx._impacts[-1]["t"] = float(_fx._impacts[-1]["life"]) * 0.4


func sim_horde_pumpkin(player: PlayerState) -> Dictionary:
	var rows: Array = sim.horde_state.get("pumpkins", [])
	for row in rows:
		if int(row.get("owner", -1)) == player.id:
			return row
	return {}


func _build_look(owner_id: int, weapon_id: String) -> Dictionary:
	if sim == null or owner_id < 0:
		return BuildLook.blank()
	var player := sim.player_by_id(owner_id)
	if player == null:
		return BuildLook.blank()
	return BuildLook.profile(sim, player, weapon_id)


func _spec_color(style: String) -> Color:
	match style:
		"execution", "arm":
			return Color("F0C14A")
		"fireball", "spread":
			return Color("FF6A1A")
		"volatile", "shell":
			return Color("E07A3A")
		"shock", "shove":
			return Color("F2E2A0")
		"barrage", "ricochet":
			return Color("8FD0FF")
		"deadeye", "robin":
			return Color("F6E2B8")
		"reaper":
			return Color("C9A0FF")
		_:
			return Color("F0D7A4")


func _run_combined_capture() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var player := sim.players[0]
	for gun in ["starter_pistol", "shotgun", "rifle"]:
		if not player.owned_weapons.has(gun):
			player.owned_weapons.append(gun)
	player.take_gun("starter_pistol")
	player.choosing = true
	player.resolved = false
	player.reroll_available = true
	player.offer_ids = ["damage", "pistol_a5_execution", "shotgun_b5_bowl"]
	sim.phase = GameSimulation.Phase.LEVEL_UP
	sim.level = 6
	_hud.flourish = _hud.FLOURISH_CARDS
	_hud.hold_full = false
	_sync_views()
	_hud.refresh(sim)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _shot("combined_levelup")
	get_tree().quit()


func _run_goth_capture() -> void:
	# The aim cone would cover the pistol. Don't write the survivor flag back.
	ShotStyle.enabled = false
	Net.play_survivor = false
	await get_tree().process_frame
	await get_tree().process_frame
	_stage_clear()
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.ammo = 8
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	if not player.owned_weapons.has("starter_pistol"):
		player.owned_weapons.append("starter_pistol")
	if not player.owned_weapons.has("smg"):
		player.owned_weapons.append("smg")
	player.take_gun("starter_pistol")
	_sync_views()
	var avatar: PlayerView = _player_views.get(player.id)
	var feet := int(sim.config.player_feet_y)
	# Far enough sideways that the aim is a side view, not the front cone.
	_stage_now()
	player.x = sim.config.walk_x_min + 20.0
	player.goal_x = player.x
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	var right := _stage_enemy(1, "regular_zombie", sim.config.spawn_x_max - 20.0, sim.config.attack_line_y + 10.0, true)
	right.hp = 400.0
	_sync_views()
	await RenderingServer.frame_post_draw
	_log_goth("RIGHT", avatar)
	_crop_zoom("goth_pistol_right", _goth_crop(player.x, feet))
	_stage_now()
	player.x = sim.config.walk_x_max - 20.0
	player.goal_x = player.x
	player.cooldown = 0.0
	var left := _stage_enemy(2, "regular_zombie", sim.config.spawn_x_min + 20.0, sim.config.attack_line_y + 10.0, true)
	left.hp = 400.0
	_sync_views()
	await RenderingServer.frame_post_draw
	_log_goth("LEFT", avatar)
	_crop_zoom("goth_pistol_left", _goth_crop(player.x, feet))
	# Porch zombie straight down the hill. One tick spawns the round on the flash frame.
	_stage_now()
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.ammo = 8
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	player.weapon_id = "starter_pistol"
	var porch := _stage_enemy(3, "regular_zombie", player.x + 6.0, sim.config.attack_line_y + 24.0, true)
	porch.hp = 4000.0
	porch.attack_timer = 30.0
	sim.tick(1.0 / 60.0)
	_apply_events(sim.consume_events(), false, false)
	player.cooldown = 10.0
	_sync_views()
	await RenderingServer.frame_post_draw
	_log_goth("DOWN", avatar)
	var crop_left := int(minf(player.x, porch.x)) - 140
	var crop_right := int(maxf(player.x, porch.x)) + 170
	_crop_zoom("goth_pistol_down_fire", Rect2i(crop_left, 0, crop_right - crop_left, int(porch.y + 80.0)))
	# Side stride while the pistol stays on a target out to the right.
	# A porch body straight below hides the step behind the rail.
	_stage_now()
	player.x = GothRig.WALK_STRIDE * 34.0
	player.goal_x = player.x + 180.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	avatar._last_x = player.x - 14.0
	var walker := _stage_enemy(4, "regular_zombie", sim.config.spawn_x_max - 24.0, sim.config.attack_line_y + 8.0, true)
	walker.hp = 400.0
	_sync_views()
	await RenderingServer.frame_post_draw
	_log_goth("WALK", avatar)
	_crop_zoom("goth_pistol_walk_aim", _goth_crop(player.x, feet))
	_stage_now()
	player.goal_x = player.x
	player.cooldown = 0.0
	player.reload_duration = 2.3
	# Frame 8 is the magazine clear of the pistol. int(ratio * 23) == 8.
	player.reload_left = 2.3 * (1.0 - 8.5 / 23.0)
	avatar._last_x = player.x
	var reloading := _stage_enemy(5, "regular_zombie", player.x, sim.config.attack_line_y + 20.0, true)
	reloading.hp = 400.0
	_sync_views()
	await RenderingServer.frame_post_draw
	_log_goth("RELOAD", avatar)
	_crop_zoom("goth_pistol_reload", _goth_crop(player.x, feet))
	_stage_now()
	player.goal_x = player.x
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	player.cooldown = 0.0
	if not _draw_capture_gun(player, "smg"):
		player.take_gun("smg")
	player.swap_left = 0.0
	player.cooldown = 0.0
	var smg_foe := _stage_enemy(6, "regular_zombie", player.x + 4.0, sim.config.attack_line_y + 16.0, true)
	smg_foe.hp = 400.0
	_sync_views()
	await RenderingServer.frame_post_draw
	_log_goth("SMG", avatar)
	_crop_zoom("goth_pistol_smg", _goth_crop(player.x, feet))
	await _capture_goth_arsenal(player, avatar, feet)
	get_tree().quit()


func _capture_goth_arsenal(player: PlayerState, avatar: PlayerView, feet: int) -> void:
	# Catalog ids, with the pump sheet selected directly. It has no gun of its own.
	# Reload frames are the first one that puts the spare round in her off hand.
	var rows: Array = [
		["sawed_off", "shotgun", 8],
		["crossbow", "crossbow", 8],
		["revolver", "revolver", 10],
		["smg", "smg", 8],
		["pump", "pump", 4],
	]
	for row in rows:
		var prefix := str(row[0])
		var weapon_id := str(row[1])
		var held_frame := int(row[2])
		_stage_now()
		player.x = sim.config.walk_center()
		player.goal_x = player.x
		player.weapon_id = weapon_id
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.reload_duration = 0.0
		player.swap_left = 0.0
		player.ammo = 30
		avatar._last_x = player.x
		var foe := _stage_enemy(20, "regular_zombie", player.x + 8.0, sim.config.attack_line_y + 30.0, true)
		foe.hp = 4000.0
		foe.attack_timer = 30.0
		_sync_views()
		await RenderingServer.frame_post_draw
		_log_goth(prefix.to_upper() + "_AIM", avatar)
		_crop_zoom("goth_%s_aim" % prefix, _goth_gun_crop(player.x, feet))
		player.cooldown = 10.0
		_sync_views()
		await RenderingServer.frame_post_draw
		_log_goth(prefix.to_upper() + "_FIRE", avatar)
		_crop_zoom("goth_%s_fire" % prefix, _goth_gun_crop(player.x, feet))
		var count := 1
		if avatar._goth != null:
			count = maxi(avatar._goth.gun_frame_count("reload"), 1)
		var ratio := (float(held_frame) + 0.5) / float(count)
		player.cooldown = 0.0
		player.reload_duration = 2.0
		player.reload_left = 2.0 * (1.0 - ratio)
		avatar._last_x = player.x
		_sync_views()
		await RenderingServer.frame_post_draw
		_log_goth(prefix.to_upper() + "_RELOAD", avatar)
		_crop_zoom("goth_%s_reload" % prefix, _goth_gun_crop(player.x, feet))


func _goth_gun_crop(x: float, feet: int) -> Rect2i:
	return Rect2i(int(x) - 160, feet - 210, 360, 340)


func _goth_crop(x: float, feet: int) -> Rect2i:
	return Rect2i(int(x) - 120, feet - 170, 280, 250)


func _log_goth(label: String, avatar: PlayerView) -> void:
	var rig := avatar._goth
	if rig == null or not rig.visible:
		var survivor_on := avatar._survivor != null and avatar._survivor.visible
		print("GOTH ", label, " rig-hidden weapon=", avatar._weapon_id, " sheet=", avatar._rig.visible, " survivor=", survivor_on)
		return
	var anchor: Dictionary = avatar.goth_bullet_anchor()
	var sole := rig.position.y + GothRig.SOLE_FROM_CENTER * rig.scale.y
	print("GOTH ", label, " facing=", rig.facing, " left=", rig.is_facing_left(), " body=", rig.body.animation, "/", rig.body.frame, " gun=", rig.gun.animation, "/", rig.gun.frame, " scale=", snappedf(rig.scale.y, 0.001), " sole=", snappedf(sole, 0.01), " gap=", snappedf(rig.hand_gap, 0.01), " reach=", snappedf(rig.fore_ratio, 0.01), " muzzle=", anchor["muzzle"])


func _crop_zoom(name: String, crop: Rect2i, zoom: int = 2) -> void:
	var image := get_viewport().get_texture().get_image()
	var used := crop.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if used.size.x > 8 and used.size.y > 8:
		image = image.get_region(used)
	if zoom > 1 and image.get_width() > 8:
		image.resize(image.get_width() * zoom, image.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	var path := "res://docs/screenshots/%s.png" % name
	image.save_png(ProjectSettings.globalize_path(path))
	print("GOTH_SHOT %s %sx%s" % [path, image.get_width(), image.get_height()])


func _crop_player(name: String, crop: Rect2i) -> void:
	var image := get_viewport().get_texture().get_image()
	var used := crop.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if used.size.x > 8 and used.size.y > 8:
		image = image.get_region(used)
	var path := "res://docs/screenshots/%s.png" % name
	image.save_png(ProjectSettings.globalize_path(path))
	print("HOLD_SHOT %s" % path)


func _shot(name: String) -> void:
	_sync_views()
	_hud.refresh(sim)
	await get_tree().process_frame
	# Fit again after controls have a real minimum size.
	_hud.refresh(sim)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://docs/screenshots/%s.png" % name
	var err := image.save_png(ProjectSettings.globalize_path(path))
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err, " phase=", sim.phase, " hp=", snapped(sim.house_hp, 1))
