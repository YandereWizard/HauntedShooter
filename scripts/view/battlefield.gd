extends Node2D

## Presentation root. Owns one GameSimulation and mirrors it into sprites.
## Input for the local defender is applied as a command; the sim itself never
## reads the mouse. [member local_player_id] is the only "which player am I" fact.

const STEP := 1.0 / 60.0

@export var local_player_id: int = 1

var sim: GameSimulation
var _db: ContentDB
var _art: ArtBank
var _world: Node2D
var _environment
var _enemies_root: Node2D
var _players_root: Node2D
var _shots
var _fx
var _wisps
var _hud
var _sfx
var _enemy_views: Dictionary = {}
var _player_views: Dictionary = {}
var _accum := 0.0
var _shake := 0.0
var _capturing := false
var _hold_level_up := false

func _ready() -> void:
	_db = ContentDB.load_default()
	_art = ArtBank.new()
	_art.load_all()
	_build_tree()
	sim = GameSimulation.new()
	var seed_value := int(Time.get_unix_time_from_system() * 1000.0) % 100000
	var env_seed := OS.get_environment("HAUNTED_SEED")
	if env_seed.is_valid_int():
		seed_value = env_seed.to_int()
	sim.setup(_db.config, _db.enemies, _db.weapons, _db.waves, seed_value, 1, _db.upgrades, _db.progression)
	_shots.sim = sim
	if OS.get_environment("HAUNTED_CAPTURE") == "1":
		_capturing = true
		get_window().borderless = true
		get_window().size = Vector2i(1920, 1080)
		get_window().position = Vector2i(0, 0)
		_run_capture()

func _process(delta: float) -> void:
	if _capturing or sim == null:
		return
	_accum += delta
	var guard := 0
	while _accum >= STEP and guard < 5:
		sim.tick(STEP)
		_apply_events(sim.consume_events(), true)
		_accum -= STEP
		guard += 1
	_shake = maxf(_shake - delta, 0.0)
	if _shake > 0.0:
		_world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 10.0
	else:
		_world.position = Vector2.ZERO
	_sync_views()
	_hud.refresh(sim)

func _unhandled_input(event: InputEvent) -> void:
	if sim == null:
		return
	if sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST:
		if event.is_action_pressed("ui_accept"):
			get_tree().reload_current_scene()
		return
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			var enemy_id := _enemy_at(get_global_mouse_position())
			if enemy_id >= 0:
				sim.command_priority(local_player_id, enemy_id)

func _build_tree() -> void:
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_environment = preload("res://scripts/view/environment_view.gd").new()
	_environment.name = "Environment"
	_environment.build(_db.config)
	_world.add_child(_environment)
	_enemies_root = Node2D.new()
	_enemies_root.name = "Enemies"
	_world.add_child(_enemies_root)
	_players_root = Node2D.new()
	_players_root.name = "Players"
	_world.add_child(_players_root)
	_shots = preload("res://scripts/view/projectile_layer.gd").new()
	_shots.name = "Projectiles"
	_shots.z_index = 3000
	_world.add_child(_shots)
	_fx = preload("res://scripts/view/fx_layer.gd").new()
	_fx.name = "FX"
	_fx.z_index = 4000
	_world.add_child(_fx)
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
	_wisps.bind(_hud, _sfx)
	_hud.bind_wisps(_wisps)

func _sync_views() -> void:
	var local := sim.player_by_id(local_player_id)
	var target: EnemyState = sim.current_target(local) if local != null and sim.phase == GameSimulation.Phase.COMBAT else null
	var target_id := target.id if target != null else -1
	var priority_id := local.priority_enemy_id if local != null and local.priority_time > 0.0 else -1
	var alive := {}
	for enemy in sim.enemies:
		alive[enemy.id] = true
		var view: EnemyView = _enemy_views.get(enemy.id)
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
			avatar.setup(player.id, _art.get_frames("player"))
			_players_root.add_child(avatar)
			_player_views[player.id] = avatar
		avatar.sync(player, sim)
		if player.id == local_player_id:
			_wisps.defender_pos = Vector2(player.x, sim.config.player_feet_y - sim.config.player_height * 0.68)
func _apply_events(ev: Array, audio: bool, wisps: bool = true) -> void:
	for event in ev:
		var kind := str(event.get("kind", ""))
		match kind:
			"shot":
				_fx.muzzle(event["pos"], event.get("dir", Vector2.DOWN))
				if audio:
					_sfx.play("shot", randf_range(0.94, 1.06))
			"reload_started":
				if audio:
					_sfx.play("reload", 1.0)
			"hit":
				_fx.hit(event["pos"])
				var view: EnemyView = _enemy_views.get(event["enemy_id"])
				if view != null:
					view.punch()
				if audio:
					_sfx.play("hit", randf_range(0.92, 1.08))
			"died":
				var dying: EnemyView = _enemy_views.get(event["enemy_id"])
				var tex: Texture2D = null
				var fitted := 0.2
				if dying != null and dying._sprite != null and dying._sprite.texture != null:
					tex = dying._sprite.texture
					fitted = dying._sprite.scale.y
				_fx.death(tex, event["pos"], fitted, 80.0)
				if wisps:
					var feet: Vector2 = event["pos"]
					var height := float(event.get("height", 90.0))
					_wisps.spawn_xp(feet + Vector2(0.0, -height * 0.45), float(event.get("xp", 0.0)), audio)
				if audio:
					_sfx.play("death", randf_range(0.9, 1.05))
			"house_hit":
				_environment.hurt()
				_shake = 1.0
				_fx.splinters(event["pos"])
				if audio:
					_sfx.play("house", randf_range(0.94, 1.06))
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
		if enemy.hp <= 0.0:
			continue
		var center := Vector2(enemy.x, enemy.y - sim.body_height_of(enemy) * 0.45)
		var reach := maxf(42.0, sim.body_radius_of(enemy) * 1.6)
		var distance := point.distance_to(center)
		if distance <= reach and distance < best_d:
			best_d = distance
			best = enemy.id
	return best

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
		sim.tick(STEP)
		var ev := sim.consume_events()
		steps += 1
		var died := false
		for event in ev:
			if str(event.get("kind", "")) == "died" and sim.phase == GameSimulation.Phase.COMBAT:
				died = true
				break
		if died:
			_fx.clear()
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
		sim.tick(STEP)
		last_events = sim.consume_events()
		steps += 1
	# Juice from the skipped ticks would all draw at once. Keep the last tick.
	# When that tick's wisps are shown, the bar keeps every earlier kill and
	# only waits on the XP still in the air.
	_fx.clear()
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
		"damage", "fire_rate", "reload_speed", "pierce", "repair", "max_hp",
		"crit_chance", "projectile_speed", "crit_damage", "xp_gain", "move_speed",
	]
	var best := 0
	var best_rank := 99
	for i in sim.offer_ids.size():
		var rank := order.find(sim.offer_ids[i])
		if rank < 0:
			rank = 50
		if rank < best_rank:
			best_rank = rank
			best = i
	return sim.command_choose(best)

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
		sim.tick(STEP)
		var ev := sim.consume_events()
		steps += 1
		var fired := false
		for event in ev:
			if str(event.get("kind", "")) == "shot":
				fired = true
				break
		if fired:
			_fx.clear()
			_apply_events(ev, false, false)
			break
	_sync_views()
	_hud.refresh(sim)

func _force_loss_scene() -> void:
	_fx.clear()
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
