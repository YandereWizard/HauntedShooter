extends SceneTree

## Tactical defender brain, co-op spread, reload retreat, and comic callouts.
##   godot --headless --path . -s res://tests/ai_teammates_test.gd

const STEP := 1.0 / 60.0
const LayerScene := preload("res://scenes/ai/comic_callout_layer.tscn")
const BubbleScene := preload("res://scenes/ai/comic_callout_bubble.tscn")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["priority", _check_priority(db)],
		["spread", _check_spread(db)],
		["reload", _check_reload(db)],
		["callouts", _check_callouts(db)],
		["stress_1p", _check_stress(db, 1)],
		["stress_2p", _check_stress(db, 2)],
		["stress_3p", _check_stress(db, 3)],
		["scenes", await _check_scenes(db)],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	if failed:
		quit(1)
		return
	print("AI TEAMMATES PASS")
	quit(0)


func _fresh(db: ContentDB, players: int, seed_value: int = 7) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, players, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 8
	sim.enemies.clear()
	for player in sim.players:
		player.cooldown = 100.0
		player.reload_left = 0.0
		player.priority_enemy_id = -1
		player.priority_time = 0.0
	return sim


func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float, hp: float = 800.0) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	foe.hp = hp
	sim.enemies.append(foe)
	sim.next_enemy_id = maxi(sim.next_enemy_id, id + 1)
	return foe


func _check_priority(db: ContentDB) -> String:
	var sim := _fresh(db, 1)
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	var straggler := _plant(sim, 1, "regular_zombie", player.x, sim.config.spawn_y - 20.0)
	var breacher := _plant(sim, 2, "regular_zombie", player.x + 40.0, sim.config.attack_line_y)
	breacher.attacking = true
	var picked := sim.current_target(player)
	if picked == null or picked.id != breacher.id:
		return "house-breacher lost to a distant straggler"
	if DefenderTacticalBrain.score_enemy(sim, player, breacher) <= DefenderTacticalBrain.score_enemy(sim, player, straggler):
		return "breacher score did not beat the straggler"
	sim.enemies.clear()
	var far_boss := _plant(sim, 3, "grave_colossus", player.x + 80.0, sim.config.spawn_y - 40.0, 4000.0)
	var near_trash := _plant(sim, 4, "regular_zombie", player.x, sim.config.attack_line_y + 160.0)
	picked = sim.current_target(player)
	if picked == null or picked.id != far_boss.id:
		return "active boss was not preferred over a nearer straggler"
	sim.enemies.clear()
	var flanker := _plant(sim, 5, "regular_zombie", sim.config.house_front_x_min + 8.0, sim.config.house_wall_y)
	flanker.slot_x = flanker.x
	flanker.attacking = true
	var distant := _plant(sim, 6, "fast_skeleton", sim.config.walk_center(), sim.config.spawn_y - 10.0)
	picked = sim.current_target(player)
	if picked == null or picked.id != flanker.id:
		return "flanker was not preferred over a distant straggler"
	if not DefenderTacticalBrain.is_flanker(sim, flanker):
		return "wall zombie was not classified as a flanker"
	if DefenderTacticalBrain.is_distant_straggler(sim, distant) != true:
		return "spawn-line skeleton was not classified as a straggler"
	sim.command_priority(player.id, distant.id)
	if sim.current_target(player) == null or sim.current_target(player).id != distant.id:
		return "click priority did not override the tactical pick"
	return ""


func _check_spread(db: ContentDB) -> String:
	var sim := _fresh(db, 3, 11)
	var pin := _plant(sim, 20, "heavy_zombie", sim.config.walk_center(), sim.config.attack_line_y, 9000.0)
	pin.attacking = true
	pin.attack_timer = 30.0
	for _i in 150:
		sim.tick(STEP)
		sim.consume_events()
	var stood: Array[float] = []
	for player in sim.players:
		if not is_finite(player.x) or not is_finite(player.goal_x):
			return "a 3p defender walked to a non-finite x"
		stood.append(player.x)
	stood.sort()
	if stood[1] - stood[0] < 60.0 or stood[2] - stood[1] < 60.0:
		return "3p defenders stacked on one target (%.0f %.0f %.0f)" % [stood[0], stood[1], stood[2]]
	var duo := _fresh(db, 2, 12)
	var duo_pin := _plant(duo, 21, "heavy_zombie", duo.config.walk_center(), duo.config.attack_line_y, 9000.0)
	duo_pin.attacking = true
	for _j in 120:
		duo.tick(STEP)
		duo.consume_events()
	if absf(duo.players[0].x - duo.players[1].x) < 60.0:
		return "2p defenders stacked (%.0f %.0f)" % [duo.players[0].x, duo.players[1].x]
	return ""


func _check_reload(db: ContentDB) -> String:
	var sim := _fresh(db, 1, 5)
	var player := sim.players[0]
	player.cooldown = 0.0
	player.ammo = 8
	var foe := _plant(sim, 30, "regular_zombie", player.x, sim.config.attack_line_y, 9000.0)
	foe.attacking = true
	foe.attack_timer = 30.0
	var start_x := player.x
	player.ammo = 0
	sim.tick(STEP)
	sim.consume_events()
	if player.reload_left <= 0.0:
		return "empty magazine did not start a reload"
	var moved := 0.0
	for _i in 36:
		sim.tick(STEP)
		sim.consume_events()
		moved = maxf(moved, absf(player.x - start_x))
	if player.planted:
		return "reloading defender stayed planted"
	if moved < 8.0:
		return "reloading defender did not retreat (moved %.1f)" % moved
	# Quiet field: low ammo and only a distant straggler should top off early.
	var quiet := _fresh(db, 1, 6)
	var quiet_player := quiet.players[0]
	quiet_player.ammo = 2
	quiet_player.cooldown = 100.0
	_plant(quiet, 31, "regular_zombie", quiet_player.x, quiet.config.spawn_y - 16.0)
	if not DefenderTacticalBrain.wants_early_reload(quiet, quiet_player):
		return "low ammo with only a distant straggler did not request an early reload"
	quiet.tick(STEP)
	quiet.consume_events()
	if quiet_player.reload_left <= 0.0:
		return "smart reload timing did not start the reload"
	# A porch breacher keeps the last rounds in the gun.
	var hot := _fresh(db, 1, 8)
	var hot_player := hot.players[0]
	hot_player.ammo = 2
	var porch := _plant(hot, 32, "regular_zombie", hot_player.x, hot.config.attack_line_y)
	porch.attacking = true
	if DefenderTacticalBrain.wants_early_reload(hot, hot_player):
		return "early reload fired while a house-breacher was biting"
	return ""


func _check_callouts(db: ContentDB) -> String:
	var director := ComicCalloutDirector.new()
	var first := director.try_speak(1, ComicCalloutDirector.PHRASE_RELOAD)
	if first.is_empty() or str(first.get("text", "")) != "Reloading!":
		return "first reload callout was dropped"
	var spam := director.try_speak(1, ComicCalloutDirector.PHRASE_NICE)
	if not spam.is_empty():
		return "callout throttle allowed a second bubble inside the cooldown"
	var accepted := 1
	for i in 12:
		director.tick(_fresh(db, 1), ComicCalloutDirector.GLOBAL_COOLDOWN + 0.05)
		director.notify_hidden()
		var line := director.try_speak(1, ComicCalloutDirector.PHRASE_RELOAD if i % 2 == 0 else ComicCalloutDirector.PHRASE_PORCH)
		if not line.is_empty():
			accepted += 1
			director.notify_hidden()
	if accepted > 6:
		return "callout throttle accepted %d lines in a short window" % accepted
	if accepted < 2:
		return "callout throttle never reopened"
	var sim := _fresh(db, 2, 9)
	var live := ComicCalloutDirector.new()
	sim.players[0].reload_left = 1.2
	sim.players[0].reload_duration = 2.3
	var reload_lines := live.tick(sim, STEP)
	var saw_reload := false
	for line in reload_lines:
		if str(line.get("text", "")) == ComicCalloutDirector.PHRASE_RELOAD:
			saw_reload = true
	if not saw_reload:
		return "reload start did not raise a Reloading! callout"
	live.notify_hidden()
	for _i in 160:
		live.tick(sim, STEP)
	var boss := _plant(sim, 40, "grave_colossus", sim.config.walk_center(), sim.config.attack_line_y + 40.0, 4000.0)
	boss.attacking = false
	var boss_lines := live.tick(sim, STEP)
	var saw_boss := false
	for line in boss_lines:
		if str(line.get("text", "")) == ComicCalloutDirector.PHRASE_BOSS:
			saw_boss = true
	if not saw_boss:
		return "boss spawn did not raise a Boss incoming! callout"
	live.notify_hidden()
	for _j in 160:
		live.tick(sim, STEP)
	var left := _plant(sim, 41, "regular_zombie", sim.config.house_steps_x_min + 10.0, sim.config.attack_line_y)
	left.attacking = true
	var right := _plant(sim, 42, "regular_zombie", sim.config.house_steps_x_max - 10.0, sim.config.house_door_y)
	right.attacking = true
	var porch_lines := live.tick(sim, STEP)
	var saw_porch := false
	for line in porch_lines:
		if str(line.get("text", "")) == ComicCalloutDirector.PHRASE_PORCH:
			saw_porch = true
	if not saw_porch:
		return "porch pressure did not raise a Cover the porch! callout"
	live.notify_hidden()
	for _k in 160:
		live.tick(sim, STEP)
	sim.players[1].stat_streak = 3
	var nice_lines := live.tick(sim, STEP)
	var saw_nice := false
	for line in nice_lines:
		if str(line.get("text", "")) == ComicCalloutDirector.PHRASE_NICE:
			saw_nice = true
	if not saw_nice:
		return "kill streak did not raise a Nice shot! callout"
	return ""


func _check_stress(db: ContentDB, players: int) -> String:
	var sim := _fresh(db, players, 20 + players)
	_plant(sim, 50, "regular_zombie", sim.config.walk_x_min, sim.config.spawn_y - 30.0)
	_plant(sim, 51, "fast_skeleton", sim.config.walk_x_max, sim.config.spawn_y - 50.0)
	var flank := _plant(sim, 52, "regular_zombie", sim.config.house_front_x_min + 6.0, sim.config.house_wall_y + 20.0)
	flank.slot_x = flank.x
	var porch := _plant(sim, 53, "heavy_zombie", sim.config.walk_center(), sim.config.attack_line_y, 2000.0)
	porch.attacking = true
	if players >= 2:
		_plant(sim, 54, "grave_colossus", sim.config.walk_center() + 30.0, sim.config.attack_line_y + 80.0, 5000.0)
	for player in sim.players:
		player.cooldown = 0.0
		player.ammo = 8
	for step in 240:
		sim.tick(STEP)
		var events := sim.consume_events()
		for event in events:
			if typeof(event) != TYPE_DICTIONARY:
				return "%dp stress emitted a non-dictionary event" % players
		for player in sim.players:
			if not is_finite(player.x) or not is_finite(player.goal_x) or not is_finite(player.reload_left):
				return "%dp defender %d went non-finite" % [players, player.id]
			if player.x < sim.config.walk_x_min - 0.1 or player.x > sim.config.walk_x_max + 0.1:
				return "%dp defender %d left the roof (%.1f)" % [players, player.id, player.x]
		if step == 40:
			sim.players[0].ammo = 0
	if players >= 2:
		var xs: Array[float] = []
		for player in sim.players:
			xs.append(player.x)
		xs.sort()
		for i in range(1, xs.size()):
			if xs[i] - xs[i - 1] < 40.0:
				return "%dp stress stacked defenders" % players
	var target := sim.current_target(sim.players[0])
	if target == null:
		return "%dp stress lost every target" % players
	return ""


func _check_scenes(db: ContentDB) -> String:
	var bubble: ComicCalloutBubble = BubbleScene.instantiate()
	if bubble == null:
		return "comic callout bubble scene did not instance"
	root.add_child(bubble)
	bubble.show_line("Reloading!", Color("F08A24"))
	if bubble.text != "Reloading!":
		bubble.queue_free()
		return "bubble did not keep the spoken line"
	var layer: ComicCalloutLayer = LayerScene.instantiate()
	if layer == null:
		bubble.queue_free()
		return "comic callout layer scene did not instance"
	root.add_child(layer)
	var sim := _fresh(db, 2, 4)
	sim.players[0].reload_left = 1.0
	sim.players[0].reload_duration = 2.3
	layer.sync(sim, STEP)
	if layer.live_bubbles() < 1:
		bubble.queue_free()
		layer.queue_free()
		return "callout layer did not spawn a bubble on reload"
	if layer.live_bubbles() > ComicCalloutDirector.MAX_LIVE:
		bubble.queue_free()
		layer.queue_free()
		return "callout layer spawned more bubbles than the live cap"
	bubble.queue_free()
	layer.queue_free()
	return ""
