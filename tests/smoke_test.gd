extends SceneTree

## Headless match simulation.
##   godot --headless --path . -s res://tests/smoke_test.gd
## Plays every seed in SEEDS through all 5 waves, then checks click-priority,
## snapshot restore, and the house-destroyed loss.

const STEP := 1.0 / 60.0
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const MAX_SECONDS := 180.0
## Unattended runs take the strongest of the three cards and skip the reroll.
const PICK_ORDER: Array[String] = [
	"damage", "fire_rate", "reload_speed", "pierce", "repair", "max_hp",
	"crit_chance", "projectile_speed", "crit_damage", "xp_gain", "move_speed",
]

func _init() -> void:
	var code := _run()
	quit(code)

func _run() -> int:
	var db := ContentDB.load_default()
	var content_error := _check_content(db)
	if content_error != "":
		push_error(content_error)
		return 1
	var failed := false
	for seed_value in SEEDS:
		var message := _play_seed(db, seed_value)
		if message != "":
			push_error(message)
			failed = true
	var priority_error := _check_priority(db)
	if priority_error != "":
		push_error(priority_error)
		failed = true
	else:
		print("PASS priority targeting returns to nearest after 1s")
	var snap_error := _check_snapshot(db)
	if snap_error != "":
		push_error(snap_error)
		failed = true
	else:
		print("PASS snapshot roundtrip")
	var loss_error := _check_loss(db)
	if loss_error != "":
		push_error(loss_error)
		failed = true
	else:
		print("PASS house destruction ends the match")
	var level_error := _check_level_up(db)
	if level_error != "":
		push_error(level_error)
		failed = true
	else:
		print("PASS level-up pause, pick, reroll, and snapshot")
	var stack_error := _check_max_stack(db)
	if stack_error != "":
		push_error(stack_error)
		failed = true
	else:
		print("PASS maxed upgrades leave the offer")
	var reload_error := _check_reload(db)
	if reload_error != "":
		push_error(reload_error)
		failed = true
	else:
		print("PASS magazine reload, idle reload, fire rate, and snapshot")
	if failed:
		print("SMOKE FAIL")
		return 1
	print("SMOKE PASS")
	return 0

var _last_summary := ""

func _check_content(db: ContentDB) -> String:
	if db.config == null:
		return "match_config.tres did not load"
	if db.waves.size() != 5:
		return "expected 5 waves, found %d" % db.waves.size()
	for id in ["regular_zombie", "heavy_zombie", "fast_skeleton"]:
		if not db.enemies.has(id):
			return "missing enemy %s" % id
	if not db.weapons.has(db.config.starting_weapon_id):
		return "missing starter weapon"
	if db.config.starting_weapon_id != "starter_pistol":
		return "starter weapon should be the pistol"
	if db.upgrades.size() < 8:
		return "expected at least 8 character upgrades, found %d" % db.upgrades.size()
	if db.progression == null or db.progression.level_xp.size() < 4:
		return "XP curve did not load"
	var total := 0
	for wave in db.waves:
		total += wave.total_count()
		if wave.total_count() <= 0:
			return "a wave has no enemies"
	if total < 20:
		return "waves look empty (%d enemies)" % total
	return ""

func _play_seed(db: ContentDB, seed_value: int) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression)
	var elapsed := 0.0
	var hp_marks: PackedStringArray = PackedStringArray()
	var seen_wave := 0
	while elapsed < MAX_SECONDS and sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if not _choose_upgrade(sim):
				return "seed %d stuck on a level-up card" % seed_value
			sim.consume_events()
			continue
		sim.tick(STEP)
		sim.consume_events()
		elapsed += STEP
		if sim.wave_index != seen_wave:
			hp_marks.append("w%d:%d" % [seen_wave + 1, int(round(sim.house_hp))])
			seen_wave = sim.wave_index
	var expected := 0
	for wave in db.waves:
		expected += wave.total_count()
	var picks: PackedStringArray = PackedStringArray()
	for id in sim._stack_ids():
		picks.append("%s:%d" % [id, int(sim.stacks[id])])
	_last_summary = "seed %d: %s hp=%d/%d kills=%d/%d level=%d ups=%d leaked=%d t=%.1fs [%s] {%s}" % [
		seed_value,
		"WON" if sim.phase == GameSimulation.Phase.WON else ("LOST" if sim.phase == GameSimulation.Phase.LOST else "TIMEOUT"),
		int(round(sim.house_hp)),
		int(round(sim.house_max())),
		sim.kills,
		expected,
		sim.level,
		sim.level - 1,
		int(round(sim.damage_to_house)),
		elapsed,
		", ".join(hp_marks),
		", ".join(picks),
	]
	print(_last_summary)
	if sim.phase != GameSimulation.Phase.WON:
		return "seed %d did not clear 5 waves (%s)" % [seed_value, _last_summary]
	if sim.kills != expected:
		return "seed %d kills %d != %d" % [seed_value, sim.kills, expected]
	if sim.house_hp <= 0.0:
		return "seed %d won with a dead house" % seed_value
	return ""

func _check_priority(db: ContentDB) -> String:
	var config := db.config.duplicate() as MatchConfig
	var sim := GameSimulation.new()
	sim.setup(config, db.enemies, db.weapons, db.waves, 11, 1, db.upgrades, db.progression)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.cooldown = 100.0
	var close := EnemyState.new()
	close.id = 1
	close.type_id = "regular_zombie"
	close.x = player.x
	close.y = config.attack_line_y
	close.hp = 800.0
	close.attacking = true
	close.attack_timer = 5.0
	var distant := EnemyState.new()
	distant.id = 2
	distant.type_id = "fast_skeleton"
	distant.x = config.walk_x_min
	distant.y = config.spawn_y
	distant.hp = 800.0
	sim.enemies.append(close)
	sim.enemies.append(distant)
	var nearest := sim.current_target(player)
	if nearest == null or nearest.id != close.id:
		return "nearest target was not the closer zombie"
	sim.command_priority(player.id, distant.id)
	if sim.current_target(player).id != distant.id:
		return "click priority did not override nearest"
	for _i in 30:
		sim.tick(STEP)
		sim.consume_events()
	if sim.current_target(sim.players[0]).id != distant.id:
		return "priority dropped before 1 second"
	for _i in 50:
		sim.tick(STEP)
		sim.consume_events()
	if sim.players[0].priority_time > 0.0:
		return "priority timer still active after 1 second"
	var back := sim.current_target(sim.players[0])
	if back == null or back.id != close.id:
		return "targeting did not return to the nearest enemy"
	return ""

func _check_snapshot(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression)
	for _i in 180:
		sim.tick(STEP)
		sim.consume_events()
	var snap := sim.snapshot()
	for _i in 90:
		sim.tick(STEP)
		sim.consume_events()
	var house := sim.house_hp
	var kills := sim.kills
	var marks: Array = []
	for enemy in sim.enemies:
		marks.append("%d:%.2f:%.2f:%.2f" % [enemy.id, enemy.x, enemy.y, enemy.hp])
	marks.sort()
	var player_x := sim.players[0].x
	sim.apply_snapshot(snap)
	for _i in 90:
		sim.tick(STEP)
		sim.consume_events()
	if not is_equal_approx(sim.house_hp, house):
		return "snapshot house hp %s != %s" % [sim.house_hp, house]
	if sim.kills != kills:
		return "snapshot kills diverged"
	if not is_equal_approx(sim.players[0].x, player_x):
		return "snapshot player x diverged"
	var again: Array = []
	for enemy in sim.enemies:
		again.append("%d:%.2f:%.2f:%.2f" % [enemy.id, enemy.x, enemy.y, enemy.hp])
	again.sort()
	if again.size() != marks.size():
		return "snapshot enemy count diverged"
	for i in marks.size():
		if again[i] != marks[i]:
			return "snapshot enemy state diverged (%s vs %s)" % [again[i], marks[i]]
	return ""

func _check_loss(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 1, 1, db.upgrades, db.progression)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.house_hp = 8.0
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = "regular_zombie"
	foe.x = 900.0
	foe.y = db.config.attack_line_y
	foe.hp = 9999.0
	foe.attacking = true
	foe.attack_timer = 0.02
	sim.enemies.append(foe)
	for _i in 180:
		sim.tick(STEP)
		sim.consume_events()
		if sim.phase == GameSimulation.Phase.LOST:
			break
	if sim.phase != GameSimulation.Phase.LOST:
		return "house was not destroyed by an enemy at the door"
	if sim.house_hp > 0.0:
		return "loss left house hp above zero"
	return ""

func _check_level_up(db: ContentDB) -> String:
	var sim := _fresh(db, 21)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.xp = sim.progression.xp_to_reach(2) - 1.0
	var player := sim.players[0]
	player.cooldown = 0.0
	var victim := EnemyState.new()
	victim.id = 1
	victim.type_id = "regular_zombie"
	victim.x = player.x
	victim.y = db.config.attack_line_y + 40.0
	victim.hp = 1.0
	var walker := EnemyState.new()
	walker.id = 2
	walker.type_id = "heavy_zombie"
	walker.x = player.x + 40.0
	walker.y = db.config.spawn_y
	walker.hp = 5000.0
	sim.enemies.append(victim)
	sim.enemies.append(walker)
	var steps := 0
	while sim.phase != GameSimulation.Phase.LEVEL_UP and steps < 400:
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "a killing blow did not pause for a level-up"
	if sim.offer_ids.size() != 3:
		return "level-up offered %d cards" % sim.offer_ids.size()
	var frozen_y := _enemy_y(sim, 2)
	var frozen_x := sim.players[0].x
	for _i in 40:
		sim.tick(STEP)
		sim.consume_events()
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "the match left the level-up pause on its own"
	if not is_equal_approx(_enemy_y(sim, 2), frozen_y):
		return "enemies kept walking during the level-up pause"
	if not is_equal_approx(sim.players[0].x, frozen_x):
		return "the defender kept walking during the level-up pause"
	if not sim.reroll_available:
		return "the free reroll was missing"
	var first := "|".join(sim.offer_ids)
	if not sim.command_reroll():
		return "reroll was rejected"
	if sim.reroll_available:
		return "reroll stayed available"
	var second := "|".join(sim.offer_ids)
	if second == first:
		return "reroll drew the same three cards"
	for id in sim.offer_ids:
		if first.contains(id):
			return "reroll repeated %s while other upgrades were open" % id
	var locked := "|".join(sim.offer_ids)
	if sim.command_reroll():
		return "a second reroll was accepted"
	if "|".join(sim.offer_ids) != locked:
		return "the spent reroll changed the cards"
	if sim.command_choose(9):
		return "an empty card slot was accepted"
	var snap := sim.snapshot()
	var picked := sim.offer_ids[0]
	if not sim.command_choose(0):
		return "picking a card failed"
	if int(sim.stacks.get(picked, 0)) != 1:
		return "the picked upgrade did not gain a stack"
	sim.apply_snapshot(snap)
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "snapshot dropped the level-up pause"
	if "|".join(sim.offer_ids) != locked:
		return "snapshot changed the offered cards"
	if int(sim.stacks.get(picked, 0)) != 0:
		return "snapshot kept a stack from after the pick"
	if not sim.command_choose(0):
		return "pick after restore failed"
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		return "the match stayed paused after the pick"
	var before := _enemy_y(sim, 2)
	sim.tick(STEP)
	sim.consume_events()
	if not (_enemy_y(sim, 2) < before):
		return "combat did not resume after the pick"
	return ""

func _check_max_stack(db: ContentDB) -> String:
	var sim := _fresh(db, 22)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var kept := "damage"
	for id in sim.upgrades.keys():
		var data: UpgradeData = sim.upgrades[id]
		sim.stacks[id] = data.max_stacks if str(id) != kept else data.max_stacks - 1
	var blocker := EnemyState.new()
	blocker.id = 7
	blocker.type_id = "heavy_zombie"
	blocker.x = 1000.0
	blocker.y = 900.0
	blocker.hp = 9000.0
	sim.enemies.append(blocker)
	sim.players[0].cooldown = 50.0
	sim.pending_level_ups = 1
	sim.tick(STEP)
	sim.consume_events()
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "a level-up with one upgrade left did not open"
	if sim.offer_ids.size() != 1 or sim.offer_ids[0] != kept:
		return "a maxed upgrade was still offered (%s)" % "|".join(sim.offer_ids)
	if not sim.command_choose(0):
		return "could not take the last stack"
	var data: UpgradeData = sim.upgrades[kept]
	if int(sim.stacks.get(kept, 0)) != data.max_stacks:
		return "the last stack did not reach the cap"
	sim.pending_level_ups = 1
	sim.players[0].cooldown = 50.0
	sim.tick(STEP)
	sim.consume_events()
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		return "a fully maxed pool still opened cards"
	if sim.pending_level_ups != 0:
		return "a skipped level-up stayed queued"
	for id in sim.offer_ids:
		if id == kept:
			return "the maxed upgrade was offered again"
	return ""

func _check_reload(db: ContentDB) -> String:
	var pistol: WeaponData = db.weapons.get("starter_pistol")
	if pistol == null:
		return "pistol resource missing"
	if pistol.magazine_size < 6 or pistol.magazine_size > 16:
		return "pistol magazine %d is outside the tuned range" % pistol.magazine_size
	if pistol.reload_seconds < 0.6 or pistol.reload_seconds > 1.6:
		return "pistol reload %.2f is outside the tuned range" % pistol.reload_seconds
	var sim := _fresh(db, 31)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.cooldown = 0.0
	player.ammo = 1
	var foe := EnemyState.new()
	foe.id = 4
	foe.type_id = "heavy_zombie"
	foe.x = player.x
	foe.y = db.config.attack_line_y + 30.0
	foe.hp = 9000.0
	foe.attacking = true
	foe.attack_timer = 30.0
	sim.enemies.append(foe)
	sim.tick(STEP)
	sim.consume_events()
	if player.ammo != 0:
		return "the last round did not empty the magazine"
	if player.reload_left <= 0.0:
		return "an empty magazine did not start a reload"
	var extra_shots := 0
	for _i in 24:
		sim.tick(STEP)
		for event in sim.consume_events():
			if str(event["kind"]) == "shot":
				extra_shots += 1
	if extra_shots > 0:
		return "the defender fired during a reload"
	if player.reload_left <= 0.0:
		return "reload finished too quickly"
	var saved_ammo := player.ammo
	var saved_left := player.reload_left
	var mid := sim.snapshot()
	player.ammo = 99
	player.reload_left = 0.0
	sim.apply_snapshot(mid)
	if sim.players[0].ammo != saved_ammo or not is_equal_approx(sim.players[0].reload_left, saved_left):
		return "snapshot did not restore magazine and reload"
	player = sim.players[0]
	# Drop the target so the tick that finishes the reload does not spend the first new round.
	sim.enemies.clear()
	var guard := 0
	while player.reload_left > 0.0 and guard < 120:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if player.ammo != pistol.magazine_size:
		return "reload filled %d rounds, magazine is %d" % [player.ammo, pistol.magazine_size]
	var before_rate := player.cooldown
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	foe.hp = 9000.0
	foe.attack_timer = 30.0
	sim.enemies = [foe]
	sim.stacks["fire_rate"] = 4
	player.cooldown = 0.0
	player.ammo = pistol.magazine_size
	sim.tick(STEP)
	sim.consume_events()
	var boosted := player.cooldown
	sim.stacks.erase("fire_rate")
	var base_cooldown := 1.0 / pistol.shots_per_second
	if boosted <= 0.0 or boosted >= base_cooldown - 0.005:
		return "fire rate upgrade did not shorten the shot cooldown (%.3f vs %.3f, was %.3f)" % [boosted, base_cooldown, before_rate]
	# Partial magazine reloads on its own once the hill is empty.
	sim.enemies.clear()
	sim.projectiles.clear()
	player.ammo = 3
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.no_target_time = 0.0
	var idle_steps := int(pistol.idle_reload_seconds / STEP) - 2
	for _i in idle_steps:
		sim.tick(STEP)
		sim.consume_events()
	if player.reload_left > 0.0:
		return "idle reload started before %.2fs" % pistol.idle_reload_seconds
	for _i in 8:
		sim.tick(STEP)
		sim.consume_events()
	if player.reload_left <= 0.0:
		return "a partial magazine did not reload after the idle delay"
	var snap := sim.snapshot()
	var ammo := player.ammo
	var left := player.reload_left
	player.ammo = 99
	player.reload_left = 0.0
	sim.apply_snapshot(snap)
	if sim.players[0].ammo != ammo or not is_equal_approx(sim.players[0].reload_left, left):
		return "snapshot did not restore magazine and reload"
	return ""

func _choose_upgrade(sim: GameSimulation) -> bool:
	var best := 0
	var best_rank := 99
	for i in sim.offer_ids.size():
		var rank := PICK_ORDER.find(sim.offer_ids[i])
		if rank < 0:
			rank = 50
		if rank < best_rank:
			best_rank = rank
			best = i
	return sim.command_choose(best)

func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression)
	return sim

func _enemy_y(sim: GameSimulation, enemy_id: int) -> float:
	var enemy := sim.enemy_by_id(enemy_id)
	if enemy == null:
		return -1.0
	return enemy.y
