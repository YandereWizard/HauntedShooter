extends SceneTree

## Field Guide tracker, serialization, bestiary filters, and UI instantiation.
##   godot --headless --path . -s res://tests/codex_stats_test.gd

const TrackerScript := preload("res://scripts/codex/run_stats_tracker.gd")
const CatalogScript := preload("res://scripts/codex/bestiary_catalog.gd")
const BestiaryScene := preload("res://scenes/codex/comic_bestiary_panel.tscn")
const SummaryScene := preload("res://scenes/codex/post_run_summary_card.tscn")
const STORE := "user://codex_stats_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	TrackerScript.store_path = STORE
	_wipe_store()
	var db := ContentDB.load_default()
	var message := _check_tracking()
	if message == "":
		message = _check_grades()
	if message == "":
		message = _check_serialization()
	if message == "":
		message = _check_persist_and_discovery()
	if message == "":
		message = _check_ingest(db)
	if message == "":
		message = _check_bestiary_filter(db)
	if message == "":
		message = _check_pagination(db)
	if message == "":
		message = await _check_ui(db)
	_wipe_store()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("CODEX STATS PASS")
	quit(0)


func _wipe_store() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


func _check_tracking() -> String:
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.begin_run()
	tracker.record_shot("rifle", 10)
	tracker.record_hit("rifle", 8)
	tracker.record_shot("revolver", 4)
	tracker.record_hit("revolver", 2)
	tracker.record_damage(120.0, "rifle")
	tracker.record_damage(40.0, "revolver")
	tracker.record_kill("regular_zombie", "rifle")
	tracker.record_kill("regular_zombie", "rifle")
	tracker.record_kill("banshee", "revolver")
	tracker.record_kill("grave_colossus", "rifle", true)
	tracker.break_streak()
	tracker.record_kill("fast_skeleton", "rifle")
	tracker.record_gold(37)
	tracker.record_wave(12)
	if int(tracker.run["shots"]) != 14:
		return "shots should total 14"
	if int(tracker.run["hits"]) != 10:
		return "hits should total 10"
	if absf(tracker.accuracy() - (10.0 / 14.0)) > 0.0001:
		return "accuracy should be hits over shots"
	if tracker.favorite_weapon() != "rifle":
		return "rifle should be the favorite weapon"
	if tracker.mvp_weapon() != "rifle":
		return "MVP weapon should follow favorite weapon"
	if tracker.top_nemesis() != "regular_zombie":
		return "regular zombies should be the top nemesis"
	if tracker.kill_count("banshee") != 1:
		return "banshee kill was not recorded"
	if int(tracker.run["boss_defeats"]) != 1:
		return "boss defeat was not recorded"
	if int(tracker.run["best_streak"]) != 4:
		return "best streak should remember the four-kill chain"
	if int(tracker.run["gold_earned"]) != 37:
		return "gold haul mismatch"
	if int(tracker.run["waves_survived"]) != 12:
		return "waves survived mismatch"
	if absf(float(tracker.run["damage"]) - 160.0) > 0.01:
		return "total damage mismatch"
	if not tracker.is_discovered("banshee"):
		return "a recorded kill should discover the banshee"
	return ""


func _check_grades() -> String:
	if TrackerScript.grade_for(0.95, 20) != "S":
		return "95% should grade S"
	if TrackerScript.grade_for(0.80, 20) != "A":
		return "80% should grade A"
	if TrackerScript.grade_for(0.60, 20) != "B":
		return "60% should grade B"
	if TrackerScript.grade_for(0.40, 20) != "C":
		return "40% should grade C"
	if TrackerScript.grade_for(1.0, 0) != "C":
		return "a night with no shots should grade C"
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.begin_run()
	tracker.record_shot("smg", 10)
	tracker.record_hit("smg", 9)
	if tracker.accuracy_grade() != "S":
		return "tracker grade should read S at 90%"
	return ""


func _check_serialization() -> String:
	_wipe_store()
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.begin_run()
	tracker.record_shot("rifle", 5)
	tracker.record_hit("rifle", 4)
	tracker.record_damage(88.5, "rifle")
	tracker.record_kill("ghoul", "rifle")
	tracker.record_gold(9)
	tracker.record_wave(7)
	var blob := tracker.to_dict()
	var encoded := JSON.stringify(blob)
	var parsed: Variant = JSON.parse_string(encoded)
	if not (parsed is Dictionary):
		return "serialized tracker was not a dictionary"
	var restored: RunStatsTracker = TrackerScript.new()
	restored.from_dict(parsed)
	if int(restored.run["shots"]) != 5:
		return "round-trip lost shots"
	if int(restored.run["hits"]) != 4:
		return "round-trip lost hits"
	if restored.kill_count("ghoul") != 1:
		return "round-trip lost ghoul kills"
	if absf(float(restored.run["damage"]) - 88.5) > 0.01:
		return "round-trip lost damage"
	if int(restored.run["gold_earned"]) != 9:
		return "round-trip lost gold"
	tracker.finish_run(false)
	var loaded: RunStatsTracker = TrackerScript.new()
	loaded.load_persistent()
	if int(loaded.lifetime.get("runs", 0)) != 1:
		return "persistent save did not keep the finished run"
	if loaded.lifetime_kills("ghoul") != 1:
		return "persistent save did not keep ghoul kills"
	if not loaded.is_discovered("ghoul"):
		return "persistent save did not keep discovery"
	return ""


func _check_persist_and_discovery() -> String:
	_wipe_store()
	var first: RunStatsTracker = TrackerScript.new()
	first.clear_persistent()
	first.begin_run()
	first.record_kill("crawler", "starter_pistol")
	first.record_wave(6)
	var summary := first.finish_run(false)
	if not bool(summary.get("new_wave", false)):
		return "first wave-6 night should mark a new best wave"
	var second: RunStatsTracker = TrackerScript.new()
	second.load_persistent()
	if not second.is_discovered("crawler"):
		return "crawler discovery should survive a reload"
	if second.is_discovered("troll"):
		return "troll should stay hidden until a kill"
	second.begin_run()
	second.record_kill("troll", "rifle")
	second.record_wave(14)
	second.record_gold(50)
	var again := second.finish_run(true)
	if not bool(again.get("new_wave", false)):
		return "wave 14 should beat the wave-6 best"
	if int(second.lifetime.get("wins", 0)) != 1:
		return "a won night should increment wins"
	if second.lifetime_kills("crawler") != 1 or second.lifetime_kills("troll") != 1:
		return "lifetime kills should accumulate across nights"
	return ""


func _check_ingest(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	var foe := EnemyState.new()
	foe.id = 41
	foe.type_id = "regular_zombie"
	foe.x = sim.players[0].x
	foe.y = sim.config.attack_line_y
	foe.slot_x = foe.x
	foe.hp = 8.0
	sim.enemies.append(foe)
	sim.hurt_enemy(foe, 40.0, sim.players[0].id, Vector2(foe.x, foe.y), "starter_pistol")
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.begin_run()
	tracker.ingest_sim(sim)
	if tracker.kill_count("regular_zombie") < 1:
		return "ingest should read the credited regular zombie kill"
	if sim.players[0].stat_kills < 1:
		return "the planted zombie should credit a defender kill"
	if int(tracker.run["gold_earned"]) != sim.players[0].stat_coins_earned:
		return "ingest should copy gold earned"
	if int(sim.players[0].stat_weapon_kills.get("starter_pistol", 0)) > 0 and tracker.favorite_weapon() != "starter_pistol":
		return "ingest should keep the pistol as favorite after a pistol kill"
	sim.stage_id = "cemetery"
	sim.players[0].stat_kills_colossus = 2
	tracker.ingest_sim(sim)
	if tracker.kill_count("choirless_bishop") != 2:
		return "Chapel ingest should credit The Choirless Bishop"
	if tracker.kill_count("grave_colossus") != 0:
		return "Chapel ingest should not also credit the Grave Colossus"
	return ""


func _check_bestiary_filter(db: ContentDB) -> String:
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.begin_run()
	tracker.record_kill("regular_zombie", "rifle")
	tracker.record_kill("banshee", "revolver")
	tracker.record_kill("grave_colossus", "rifle", true)
	var discovered: Array = CatalogScript.entries(db, tracker, "discovered")
	if discovered.size() != 3:
		return "discovered filter should list the three felled types, got %d" % discovered.size()
	var bosses: Array = CatalogScript.entries(db, tracker, "bosses")
	if bosses.size() != 2:
		return "boss filter should list Colossus and Bishop"
	var spirits: Array = CatalogScript.entries(db, tracker, "spirits")
	var spirit_ids: Array[String] = []
	for row in spirits:
		spirit_ids.append(str(row.get("id", "")))
	if spirit_ids != ["lantern_wisp", "banshee"]:
		return "spirit filter should list the lantern wisp and the banshee, got %s" % str(spirit_ids)
	var elites: Array = CatalogScript.entries(db, tracker, "elites")
	if elites.size() < 8:
		return "elite filter should list the dangerous roster"
	var all_rows: Array = CatalogScript.entries(db, tracker, "all")
	if all_rows.size() != db.enemies.size():
		return "all filter should list every ContentDB enemy"
	var locked := 0
	for row in all_rows:
		if not bool(row.get("discovered", false)):
			locked += 1
	if locked != db.enemies.size() - 3:
		return "undiscovered cards should stay locked on the all filter"
	var banshee := CatalogScript.entry_for("banshee", db, tracker)
	if str(banshee.get("tip", "")).find("Silver Revolver") < 0:
		return "banshee tip should mention the Silver Revolver"
	if not bool(banshee.get("is_spirit", false)):
		return "banshee entry should keep the spirit flag"
	return ""


func _check_pagination(db: ContentDB) -> String:
	var tracker: RunStatsTracker = TrackerScript.new()
	var all_rows: Array = CatalogScript.entries(db, tracker, "all")
	var first: Dictionary = CatalogScript.page_of(all_rows, 0, 6)
	if int(first.get("pages", 0)) != 3:
		return "fourteen enemies at six per page should make three pages"
	if first.get("cards", []).size() != 6:
		return "page 0 should hold six cards"
	var second: Dictionary = CatalogScript.page_of(all_rows, 1, 6)
	if second.get("cards", []).size() != 6:
		return "page 1 should hold six cards"
	var third: Dictionary = CatalogScript.page_of(all_rows, 2, 6)
	if third.get("cards", []).size() != 2:
		return "page 2 should hold the remaining two cards"
	var clamped: Dictionary = CatalogScript.page_of(all_rows, 9, 6)
	if int(clamped.get("page", -1)) != 2:
		return "page index should clamp to the last page"
	var empty: Dictionary = CatalogScript.page_of([], 0, 6)
	if int(empty.get("pages", 0)) != 1 or empty.get("cards", []).size() != 0:
		return "an empty guide should still report one blank page"
	return ""


func _check_ui(db: ContentDB) -> String:
	root.size = Vector2i(1920, 1080)
	var tracker: RunStatsTracker = TrackerScript.new()
	tracker.clear_persistent()
	tracker.seed_demo()
	var packed_bestiary := BestiaryScene.instantiate() as Control
	if packed_bestiary == null:
		return "bestiary scene did not instantiate"
	root.add_child(packed_bestiary)
	await process_frame
	packed_bestiary.call("open", db, tracker)
	await process_frame
	if not packed_bestiary.visible:
		packed_bestiary.queue_free()
		return "bestiary should be visible after open"
	packed_bestiary.call("set_filter", "all")
	await process_frame
	if int(packed_bestiary.call("filtered_count")) != db.enemies.size():
		packed_bestiary.queue_free()
		return "bestiary all-filter count mismatch"
	if int(packed_bestiary.call("page_count")) != 3:
		packed_bestiary.queue_free()
		return "bestiary should paginate the full roster"
	var page0: Array = packed_bestiary.call("visible_ids")
	if page0.size() != 6:
		packed_bestiary.queue_free()
		return "bestiary page should show six cards"
	packed_bestiary.call("next_page")
	await process_frame
	if int(packed_bestiary.call("current_page")) != 1:
		packed_bestiary.queue_free()
		return "bestiary next_page did not advance"
	var page1: Array = packed_bestiary.call("visible_ids")
	if page1.is_empty() or str(page1[0]) == str(page0[0]):
		packed_bestiary.queue_free()
		return "bestiary page 2 should show the later roster cards"
	packed_bestiary.call("set_filter", "bosses")
	await process_frame
	if int(packed_bestiary.call("filtered_count")) != 2:
		packed_bestiary.queue_free()
		return "bestiary boss filter should show two cards"
	packed_bestiary.queue_free()
	await process_frame

	var summary := tracker.finish_run(true)
	var packed_summary := SummaryScene.instantiate() as Control
	if packed_summary == null:
		return "post-run scene did not instantiate"
	root.add_child(packed_summary)
	await process_frame
	packed_summary.call("show_summary", summary, db)
	await process_frame
	if not packed_summary.visible:
		packed_summary.queue_free()
		return "post-run card should be visible"
	if str(packed_summary.call("grade_text")) != "S":
		packed_summary.queue_free()
		return "demo night accuracy should grade S, got %s" % packed_summary.call("grade_text")
	if str(packed_summary.call("mvp_text")).find("Rifle") < 0:
		packed_summary.queue_free()
		return "MVP stamp should name the Rifle, got %s" % packed_summary.call("mvp_text")
	if str(packed_summary.call("gold_text")) != "214":
		packed_summary.queue_free()
		return "gold stamp should read 214, got %s" % packed_summary.call("gold_text")
	if str(packed_summary.call("nemesis_text")).find("Zombie") < 0:
		packed_summary.queue_free()
		return "top nemesis should be the Regular Zombie, got %s" % packed_summary.call("nemesis_text")
	packed_summary.queue_free()
	return ""
