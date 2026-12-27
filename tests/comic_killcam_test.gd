extends SceneTree

## Comic killcam rank math, MVP weapon, freeze-frame timing, and Issue card.
##   godot --headless --path . -s res://tests/comic_killcam_test.gd

const Rank := preload("res://scripts/comic_killcam/issue_rank.gd")
const LedgerScript := preload("res://scripts/comic_killcam/issue_ledger.gd")
const FreezeScript := preload("res://scripts/comic_killcam/boss_freeze_frame.gd")
const CardScene := preload("res://scenes/comic_killcam/issue_stats_card.tscn")
const FreezeScene := preload("res://scenes/comic_killcam/boss_freeze_frame.tscn")
const PreviewScene := preload("res://scenes/comic_killcam/killcam_preview.tscn")
const DirectorScript := preload("res://scripts/comic_killcam/killcam_director.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	root.size = Vector2i(1920, 1080)
	var db := ContentDB.load_default()
	var checks := [
		["rank_s_plus", _check_rank_s_plus()],
		["rank_s", _check_rank_s()],
		["rank_a", _check_rank_a()],
		["rank_b", _check_rank_b()],
		["rank_c", _check_rank_c()],
		["rank_cuts", _check_rank_cuts()],
		["mvp", _check_mvp(db)],
		["ledger", _check_ledger(db)],
		["freeze", await _check_freeze()],
		["teardown", await _check_teardown()],
		["slowmo", await _check_slow_mo()],
		["card", await _check_card(db)],
		["director", await _check_director(db)],
		["preview", await _check_preview()],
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
	Engine.time_scale = 1.0
	if failed:
		quit(1)
		return
	print("COMIC KILLCAM PASS")
	quit(0)


func _s_plus_stats() -> Dictionary:
	return {
		"shots": 110,
		"hits": 106,
		"accuracy": 106.0 / 110.0,
		"kills": 128,
		"best_streak": 24,
		"boss_defeats": 2,
		"waves_survived": 30,
		"won": true,
		"souls": 286,
	}


func _s_stats() -> Dictionary:
	return {
		"shots": 80,
		"hits": 72,
		"accuracy": 0.90,
		"kills": 48,
		"best_streak": 12,
		"boss_defeats": 1,
		"waves_survived": 20,
		"won": true,
	}


func _a_stats() -> Dictionary:
	return {
		"shots": 60,
		"hits": 49,
		"accuracy": 49.0 / 60.0,
		"kills": 40,
		"best_streak": 10,
		"boss_defeats": 1,
		"waves_survived": 18,
		"won": false,
	}


func _b_stats() -> Dictionary:
	return {
		"shots": 50,
		"hits": 36,
		"accuracy": 0.72,
		"kills": 36,
		"best_streak": 10,
		"boss_defeats": 0,
		"waves_survived": 15,
		"won": false,
	}


func _c_stats() -> Dictionary:
	return {
		"shots": 40,
		"hits": 14,
		"accuracy": 0.35,
		"kills": 11,
		"best_streak": 3,
		"boss_defeats": 0,
		"waves_survived": 6,
		"won": false,
	}


func _check_rank_s_plus() -> String:
	var stats := _s_plus_stats()
	var score := Rank.score_for(stats)
	if score < Rank.S_PLUS:
		return "S+ fixture scored %d, need >= %d" % [score, Rank.S_PLUS]
	if Rank.grade_for(stats) != "S+":
		return "S+ fixture graded %s" % Rank.grade_for(stats)
	return ""


func _check_rank_s() -> String:
	var stats := _s_stats()
	if Rank.grade_for(stats) != "S":
		return "S fixture graded %s (score %d)" % [Rank.grade_for(stats), Rank.score_for(stats)]
	return ""


func _check_rank_a() -> String:
	var stats := _a_stats()
	if Rank.grade_for(stats) != "A":
		return "A fixture graded %s (score %d)" % [Rank.grade_for(stats), Rank.score_for(stats)]
	return ""


func _check_rank_b() -> String:
	var stats := _b_stats()
	if Rank.grade_for(stats) != "B":
		return "B fixture graded %s (score %d)" % [Rank.grade_for(stats), Rank.score_for(stats)]
	return ""


func _check_rank_c() -> String:
	var stats := _c_stats()
	if Rank.grade_for(stats) != "C":
		return "C fixture graded %s (score %d)" % [Rank.grade_for(stats), Rank.score_for(stats)]
	if Rank.grade_for({"shots": 0, "hits": 0, "kills": 0, "won": false}) != "C":
		return "an empty night should grade C"
	return ""


func _check_rank_cuts() -> String:
	if Rank.grade_for_score(96) != "S+":
		return "96 should stamp S+"
	if Rank.grade_for_score(95) != "S":
		return "95 should stamp S"
	if Rank.grade_for_score(80) != "S":
		return "80 should stamp S"
	if Rank.grade_for_score(79) != "A":
		return "79 should stamp A"
	if Rank.grade_for_score(60) != "A":
		return "60 should stamp A"
	if Rank.grade_for_score(59) != "B":
		return "59 should stamp B"
	if Rank.grade_for_score(40) != "B":
		return "40 should stamp B"
	if Rank.grade_for_score(39) != "C":
		return "39 should stamp C"
	if Rank.accuracy_of(9, 10) < 0.899 or Rank.accuracy_of(9, 10) > 0.901:
		return "accuracy_of should be hits over shots"
	if Rank.accuracy_of(4, 0) != 0.0:
		return "zero shots should read 0 accuracy"
	if Rank.accuracy_points(0.96, 20) != 40:
		return "96% should award 40 accuracy points"
	if Rank.accuracy_points(1.0, 0) != 0:
		return "no shots should award 0 accuracy points"
	return ""


func _check_mvp(db: ContentDB) -> String:
	var kills := {"rifle": 12, "smg": 4, "starter_pistol": 7}
	if Rank.mvp_weapon(kills) != "rifle":
		return "rifle should win on kills"
	var tied := {"smg": 8, "rifle": 8}
	var damage := {"smg": 200.0, "rifle": 640.0}
	if Rank.mvp_weapon(tied, damage) != "rifle":
		return "tied kills should break on damage"
	var hit_tie_kills := {"revolver": 5, "shotgun": 5}
	var hit_tie_damage := {"revolver": 100.0, "shotgun": 100.0}
	var hits := {"revolver": 9, "shotgun": 14}
	if Rank.mvp_weapon(hit_tie_kills, hit_tie_damage, hits) != "shotgun":
		return "tied kills and damage should break on hits"
	if Rank.mvp_weapon({}) != "":
		return "an empty bag should have no MVP"
	if Rank.weapon_display_name("rifle", db) != "Rifle":
		return "rifle display name should read Rifle, got %s" % Rank.weapon_display_name("rifle", db)
	if Rank.weapon_display_name("", db) != "—":
		return "blank MVP should show an em dash"
	return ""


func _check_ledger(db: ContentDB) -> String:
	var ledger: IssueLedger = LedgerScript.new()
	var summary := ledger.seed_s_plus(db)
	if str(summary.get("rank_grade", "")) != "S+":
		return "seed_s_plus should grade S+, got %s (score %d)" % [str(summary.get("rank_grade", "")), int(summary.get("rank_score", 0))]
	if str(summary.get("mvp_weapon", "")) != "rifle":
		return "S+ seed MVP should be rifle, got %s" % str(summary.get("mvp_weapon", ""))
	if str(summary.get("mvp_weapon_name", "")) != "Rifle":
		return "S+ seed MVP name should be Rifle"
	if int(summary.get("accuracy_pct", 0)) < 95:
		return "S+ seed accuracy should sit at 95%+"
	if int(summary.get("souls_earned", 0)) != 286:
		return "S+ seed souls should be 286"
	if int(summary.get("total_kills", 0)) != 128:
		return "S+ seed kills should be 128, got %d" % int(summary.get("total_kills", 0))
	if int(summary.get("longest_killstreak", 0)) != 128:
		return "unbroken S+ seed streak should match kills"
	ledger.begin_run()
	ledger.record_shot("smg", 10)
	ledger.record_hit("smg", 4)
	ledger.record_kill("smg")
	ledger.record_kill("smg")
	ledger.break_streak()
	ledger.record_kill("rifle")
	ledger.record_damage(90.0, "rifle")
	ledger.record_souls(12)
	ledger.record_wave(4)
	var snap := ledger.finish_run(false, db)
	if int(snap.get("best_streak", 0)) != 2:
		return "best streak should remember the two-kill chain"
	if str(snap.get("mvp_weapon", "")) != "smg":
		return "SMG should be MVP after two SMG kills"
	if not LedgerScript.is_boss_type("grave_colossus", db):
		return "Grave Colossus should count as a wave boss"
	if not LedgerScript.is_boss_type("choirless_bishop", db):
		return "Choirless Bishop should count as a wave boss"
	if LedgerScript.is_boss_type("regular_zombie", db):
		return "regular zombies are not wave bosses"
	return ""


func _check_freeze() -> String:
	if absf(FreezeScript.DURATION - 1.2) > 0.001:
		return "freeze duration drifted from 1.2s"
	var freeze: BossFreezeFrame = FreezeScene.instantiate()
	root.add_child(freeze)
	await process_frame
	freeze.size = Vector2(1920, 1080)
	freeze.manual_clock = true
	freeze.apply_time_scale = false
	freeze.play_for_boss("grave_colossus")
	if not freeze.is_showing():
		freeze.queue_free()
		return "colossus freeze did not show"
	if freeze.caption() != FreezeScript.CAPTION_KO:
		freeze.queue_free()
		return "colossus caption was %s" % freeze.caption()
	freeze.advance(0.50)
	if not freeze.is_showing():
		freeze.queue_free()
		return "freeze dismissed before 1.2s"
	if freeze.elapsed() < 0.49:
		freeze.queue_free()
		return "manual clock did not advance"
	freeze.advance(0.70)
	if freeze.is_showing():
		freeze.queue_free()
		return "freeze should teardown after 1.2s"
	if freeze.visible:
		freeze.queue_free()
		return "torn-down freeze should hide"
	freeze.play_for_boss("choirless_bishop")
	if freeze.caption() != FreezeScript.CAPTION_BANISHED:
		freeze.queue_free()
		return "bishop caption was %s" % freeze.caption()
	freeze.advance(1.20)
	if freeze.is_showing():
		freeze.queue_free()
		return "bishop freeze did not finish"
	freeze.queue_free()
	return ""


func _check_teardown() -> String:
	var freeze: BossFreezeFrame = FreezeScript.new()
	root.add_child(freeze)
	await process_frame
	freeze.manual_clock = true
	freeze.apply_time_scale = false
	var finished := {"hit": false, "caption": ""}
	freeze.freeze_finished.connect(func(caption: String) -> void:
		finished["hit"] = true
		finished["caption"] = caption
	)
	freeze.play("grave_colossus", "K.O.!! ISSUE COMPLETE!")
	freeze.advance(0.40)
	freeze.teardown()
	if freeze.is_showing() or freeze.visible:
		freeze.queue_free()
		return "manual teardown left the freeze visible"
	if not bool(finished["hit"]):
		freeze.queue_free()
		return "teardown did not emit freeze_finished"
	if str(finished["caption"]) != "K.O.!! ISSUE COMPLETE!":
		freeze.queue_free()
		return "teardown caption mismatch"
	freeze.teardown()
	freeze.queue_free()
	return ""


func _check_slow_mo() -> String:
	Engine.time_scale = 1.0
	var freeze: BossFreezeFrame = FreezeScript.new()
	root.add_child(freeze)
	await process_frame
	freeze.manual_clock = true
	freeze.apply_time_scale = true
	var scales: Array[float] = []
	freeze.slow_mo_hook.connect(func(scale: float) -> void:
		scales.append(scale)
	)
	freeze.play_for_boss("grave_colossus")
	if absf(Engine.time_scale - FreezeScript.SLOW_MO_SCALE) > 0.001:
		freeze.teardown()
		freeze.queue_free()
		Engine.time_scale = 1.0
		return "freeze should slow Engine.time_scale"
	freeze.advance(1.20)
	if absf(Engine.time_scale - 1.0) > 0.001:
		freeze.queue_free()
		Engine.time_scale = 1.0
		return "teardown should restore time scale, got %s" % str(Engine.time_scale)
	if scales.size() < 2:
		freeze.queue_free()
		return "slow-mo hook did not fire start and restore"
	if absf(scales[0] - FreezeScript.SLOW_MO_SCALE) > 0.001:
		freeze.queue_free()
		return "slow-mo start scale was %s" % str(scales[0])
	if absf(scales[scales.size() - 1] - 1.0) > 0.001:
		freeze.queue_free()
		return "slow-mo did not restore 1.0"
	freeze.queue_free()
	return ""


func _check_card(db: ContentDB) -> String:
	var ledger: IssueLedger = LedgerScript.new()
	var summary := ledger.seed_s_plus(db)
	var card: IssueStatsCard = CardScene.instantiate()
	if card == null:
		return "issue card scene did not instantiate"
	root.add_child(card)
	await process_frame
	card.size = Vector2(1920, 1080)
	card.show_issue(summary, db)
	await process_frame
	if not card.visible:
		card.queue_free()
		return "issue card should be visible"
	if card.grade_text() != "S+":
		card.queue_free()
		return "card grade should stamp S+, got %s" % card.grade_text()
	if card.accuracy_text() != "%d%%" % int(summary.get("accuracy_pct", 0)):
		card.queue_free()
		return "accuracy row was %s" % card.accuracy_text()
	if card.kills_text() != "128":
		card.queue_free()
		return "kills row was %s" % card.kills_text()
	if card.mvp_text().find("Rifle") < 0:
		card.queue_free()
		return "MVP row should name the Rifle, got %s" % card.mvp_text()
	if card.souls_text() != "286":
		card.queue_free()
		return "souls row was %s" % card.souls_text()
	if card.play_again_button() == null or card.play_again_button().text != "Play Again":
		card.queue_free()
		return "Play Again button missing"
	if card.main_menu_button() == null or card.main_menu_button().text != "Main Menu":
		card.queue_free()
		return "Main Menu button missing"
	var sheet := card.sheet()
	if sheet == null:
		card.queue_free()
		return "issue sheet missing"
	if sheet.size.x < 1600.0 or sheet.size.y < 800.0:
		card.queue_free()
		return "issue sheet is too small: %s" % str(sheet.size)
	card.queue_free()
	return ""


func _check_director(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	var director: KillcamDirector = DirectorScript.new()
	root.add_child(director)
	await process_frame
	director.auto_show_issue = true
	director.freeze.manual_clock = true
	director.freeze.apply_time_scale = false
	director.bind_sim(sim, db)
	var boss := EnemyState.new()
	boss.id = 77
	boss.type_id = "grave_colossus"
	boss.x = sim.players[0].x
	boss.y = sim.config.attack_line_y
	boss.slot_x = boss.x
	boss.hp = 20.0
	sim.enemies.append(boss)
	director.poll()
	if director.living_boss_ids().is_empty():
		director.queue_free()
		return "director should see the living colossus"
	if director.freeze.is_showing():
		director.queue_free()
		return "freeze should wait until the boss falls"
	sim.hurt_enemy(boss, 80.0, sim.players[0].id, Vector2(boss.x, boss.y), "rifle")
	director.poll()
	if not director.freeze.is_showing():
		director.queue_free()
		return "boss defeat should trigger the freeze-frame"
	if director.freeze.caption() != FreezeScript.CAPTION_KO:
		director.queue_free()
		return "colossus finisher caption was %s" % director.freeze.caption()
	director.freeze.advance(1.20)
	if director.freeze.is_showing():
		director.queue_free()
		return "director freeze did not teardown"
	sim.players[0].stat_shots = 110
	sim.players[0].stat_hits = 106
	sim.players[0].stat_kills = 128
	sim.players[0].stat_best_streak = 24
	sim.players[0].stat_kills_colossus = 2
	sim.players[0].stat_coins_earned = 286
	sim.players[0].stat_weapon_kills = {"rifle": 98, "revolver": 30}
	sim.players[0].stat_weapon_damage = {"rifle": 2860.0, "revolver": 740.0}
	sim.phase = GameSimulation.Phase.WON
	director.poll()
	if not director.card.visible:
		director.queue_free()
		return "run end should open the Issue card"
	if director.card.grade_text() != "S+":
		director.queue_free()
		return "director card should stamp S+, got %s (score %d)" % [director.card.grade_text(), int(director.card.summary().get("rank_score", 0))]
	director.queue_free()
	return ""


func _check_preview() -> String:
	var packed := PreviewScene.instantiate() as Control
	if packed == null:
		return "preview scene did not instantiate"
	root.add_child(packed)
	await process_frame
	await process_frame
	if packed.get("freeze") == null:
		packed.queue_free()
		return "preview is missing BossFreezeFrame"
	if packed.get("card") == null:
		packed.queue_free()
		return "preview is missing IssueStatsCard"
	packed.call("_play_freeze", "choirless_bishop")
	var freeze: BossFreezeFrame = packed.get("freeze")
	if freeze == null or not freeze.is_showing():
		packed.queue_free()
		return "preview did not play the bishop freeze"
	if freeze.caption() != FreezeScript.CAPTION_BANISHED:
		packed.queue_free()
		return "preview bishop caption mismatch"
	freeze.teardown()
	packed.call("_show_card", true)
	var card: IssueStatsCard = packed.get("card")
	if card == null or not card.visible:
		packed.queue_free()
		return "preview did not open the S+ Issue card"
	if card.grade_text() != "S+":
		packed.queue_free()
		return "preview card graded %s" % card.grade_text()
	packed.queue_free()
	return ""
