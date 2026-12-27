extends SceneTree

## Comic intro panel navigation, lore unlocks, kill persistence, and tab filters.
##   godot --headless --path . -s res://tests/comic_codex_test.gd

const Catalog := preload("res://scripts/comic_codex/lore_catalog.gd")
const ProgressScript := preload("res://scripts/comic_codex/lore_progress.gd")
const IntroScene := preload("res://scenes/comic_codex/comic_intro_strip.tscn")
const CodexScene := preload("res://scenes/comic_codex/lore_codex_page.tscn")
const STORE := "user://comic_lore_codex_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	root.size = Vector2i(1920, 1080)
	ProgressScript.store_path = STORE
	_wipe()
	var checks := [
		["catalog", _check_catalog()],
		["unlocks", _check_unlocks()],
		["kills", _check_kill_counts()],
		["persist", _check_persist()],
		["corrupt", _check_corrupt()],
		["tabs", _check_tab_filter()],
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
	var intro_message := await _check_intro()
	if intro_message != "":
		push_error(intro_message)
		print("FAIL intro: ", intro_message)
		failed = true
	else:
		print("PASS intro")
	var ui_message := await _check_codex_ui()
	if ui_message != "":
		push_error(ui_message)
		print("FAIL ui: ", ui_message)
		failed = true
	else:
		print("PASS ui")
	_wipe()
	if failed:
		quit(1)
		return
	print("COMIC CODEX PASS")
	quit(0)


func _wipe() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


func _check_catalog() -> String:
	if Catalog.TABS != ["monsters", "hunters", "maps"]:
		return "tabs should be monsters, hunters, maps"
	if Catalog.ISSUE_TITLE.find("ISSUE #1") < 0:
		return "issue title should read ISSUE #1"
	if Catalog.monster_ids().size() != 12:
		return "monster roster should list 12 types"
	if Catalog.ids_for("hunters").size() != 6:
		return "hunter roster should list 6 defenders"
	if Catalog.ids_for("maps").size() != 3:
		return "map roster should list 3 nights"
	var rind := Catalog.entry("monsters", "rindwalker")
	if str(rind.get("weakness", "")).find("Lit") < 0:
		return "rindwalker weakness should mention the Lit window"
	if str(rind.get("tip", "")) == "":
		return "rindwalker needs a tip callout"
	var chapel := Catalog.entry("maps", "cemetery")
	if str(chapel.get("name", "")).find("Chapel") < 0:
		return "cemetery map should name the Chapel"
	if Catalog.tab_label("maps") != "Haunted Maps":
		return "maps tab label mismatch"
	return ""


func _check_unlocks() -> String:
	var progress: LoreProgress = ProgressScript.new()
	progress.reset()
	if not progress.is_unlocked("monsters", "regular_zombie"):
		return "regular zombie should start unlocked"
	if progress.is_unlocked("monsters", "fast_skeleton"):
		return "fast skeleton should stay locked at 0 kills"
	if not progress.is_unlocked("hunters", "p1"):
		return "Pistol Guard should start unlocked"
	if progress.is_unlocked("hunters", "p5_agnes"):
		return "Sister Agnes should stay locked before 25 squad kills"
	if not progress.is_unlocked("maps", "northgate"):
		return "Northgate should start unlocked"
	if progress.is_unlocked("maps", "cemetery"):
		return "Chapel should stay locked before 20 squad kills"
	progress.record_kill("fast_skeleton", 5)
	if not progress.is_unlocked("monsters", "fast_skeleton"):
		return "five skeleton kills should unlock the skeleton page"
	progress.record_kill("regular_zombie", 20)
	if not progress.is_unlocked("maps", "cemetery"):
		return "20 squad kills should unlock the Chapel map"
	if progress.is_unlocked("maps", "orchard"):
		return "Orchard should stay locked before 50 squad kills"
	progress.preview_unlock_all = true
	if not progress.is_unlocked("maps", "orchard"):
		return "preview unlock should open every page"
	return ""


func _check_kill_counts() -> String:
	var progress: LoreProgress = ProgressScript.new()
	progress.reset()
	progress.record_kill("banshee", 3)
	progress.record_kill("banshee", 2)
	progress.record_kills({"regular_zombie": 4, "rindwalker": 1})
	if progress.kill_count("banshee") != 5:
		return "banshee kills should total 5"
	if progress.kill_count("regular_zombie") != 4:
		return "regular zombie kills should total 4"
	if progress.total_kills() != 10:
		return "squad kills should total 10, got %d" % progress.total_kills()
	if progress.progress_for("hunters", "p6_barnaby") != 10:
		return "hunter progress should follow squad kills"
	progress.record_kill("banshee", -2)
	if progress.kill_count("banshee") != 3:
		return "negative kill records should subtract without going wild"
	return ""


func _check_persist() -> String:
	var progress: LoreProgress = ProgressScript.new()
	progress.wipe_disk()
	progress.record_kills({"heavy_zombie": 8, "grave_colossus": 1})
	progress.mark_intro_seen()
	if not progress.save_to_disk():
		return "save_to_disk failed"
	var loaded: LoreProgress = ProgressScript.new()
	if not loaded.load_from_disk():
		return "load_from_disk failed"
	if loaded.kill_count("heavy_zombie") != 8:
		return "heavy zombie kills did not persist"
	if loaded.kill_count("grave_colossus") != 1:
		return "colossus kills did not persist"
	if not loaded.intro_seen:
		return "intro_seen did not persist"
	if not loaded.is_unlocked("monsters", "heavy_zombie"):
		return "persisted heavy kills should unlock the page"
	if not loaded.is_unlocked("monsters", "grave_colossus"):
		return "one colossus kill should unlock the boss page"
	return ""


func _check_corrupt() -> String:
	var file := FileAccess.open(STORE, FileAccess.WRITE)
	if file == null:
		return "could not write corrupt fixture"
	file.store_string("{not json")
	file.close()
	var progress: LoreProgress = ProgressScript.new()
	if progress.load_from_disk():
		return "corrupt json should fail closed"
	if progress.total_kills() != 0:
		return "corrupt load should reset kill counts"
	if progress.intro_seen:
		return "corrupt load should clear intro_seen"
	return ""


func _check_tab_filter() -> String:
	var progress: LoreProgress = ProgressScript.new()
	progress.reset()
	progress.record_kills({
		"regular_zombie": 10,
		"fast_skeleton": 5,
		"rindwalker": 10,
	})
	var monsters: Array = progress.filtered_ids("monsters", false)
	if monsters.size() != 12:
		return "monster tab should list the full roster"
	var unlocked: Array = progress.filtered_ids("monsters", true)
	if unlocked.size() != 3:
		return "unlocked-only monster filter should list 3 pages, got %d" % unlocked.size()
	if "fast_skeleton" not in unlocked or "rindwalker" not in unlocked:
		return "unlocked monster filter missed a page"
	var hunters: Array = progress.filtered_ids("hunters", true)
	if hunters.size() != 5:
		return "25 squad kills should unlock five hunters, got %d" % hunters.size()
	if "p6_barnaby" in hunters:
		return "Barnaby should stay locked at 25 squad kills"
	var maps: Array = progress.filtered_ids("maps", false)
	if maps.size() != 3:
		return "maps tab should list three nights"
	var open_maps: Array = progress.filtered_ids("maps", true)
	if open_maps.size() != 2:
		return "25 squad kills should unlock Northgate and the Chapel"
	return ""


func _check_intro() -> String:
	var packed := IntroScene.instantiate() as Control
	if packed == null:
		return "intro scene did not instantiate"
	root.add_child(packed)
	await process_frame
	packed.call("start")
	await process_frame
	if int(packed.call("panel_count")) != 4:
		packed.queue_free()
		return "intro should have 4 panels"
	if int(packed.call("current_panel")) != 0:
		packed.queue_free()
		return "intro should start on panel 0"
	if not packed.visible:
		packed.queue_free()
		return "intro should be visible after start"
	packed.call("advance")
	await process_frame
	if int(packed.call("current_panel")) != 1:
		packed.queue_free()
		return "advance should move to panel 1"
	packed.call("advance")
	packed.call("advance")
	await process_frame
	if int(packed.call("current_panel")) != 3:
		packed.queue_free()
		return "three advances should land on panel 3"
	packed.call("retreat")
	await process_frame
	if int(packed.call("current_panel")) != 2:
		packed.queue_free()
		return "retreat should return to panel 2"
	packed.call("go_to_panel", 0)
	packed.call("advance")
	if int(packed.call("current_panel")) != 1:
		packed.queue_free()
		return "go_to_panel plus advance failed"
	packed.call("reveal_all")
	if int(packed.call("current_panel")) != 3:
		packed.queue_free()
		return "reveal_all should land on the last panel"
	packed.call("start")
	packed.call("skip")
	await process_frame
	if not bool(packed.call("is_finished")):
		packed.queue_free()
		return "skip should finish the intro"
	if not bool(packed.call("was_skipped")):
		packed.queue_free()
		return "skip should mark the intro skipped"
	if packed.visible:
		packed.queue_free()
		return "skip should hide the intro"
	packed.call("start")
	packed.call("advance")
	packed.call("advance")
	packed.call("advance")
	packed.call("advance")
	await process_frame
	if not bool(packed.call("is_finished")):
		packed.queue_free()
		return "advancing past the last panel should finish"
	if bool(packed.call("was_skipped")):
		packed.queue_free()
		return "finishing the last panel should not count as skip"
	packed.queue_free()
	return ""


func _check_codex_ui() -> String:
	var progress: LoreProgress = ProgressScript.new()
	progress.reset()
	progress.seed_demo()
	var packed := CodexScene.instantiate() as Control
	if packed == null:
		return "codex scene did not instantiate"
	root.add_child(packed)
	await process_frame
	packed.call("open", progress)
	await process_frame
	if not packed.visible:
		packed.queue_free()
		return "codex should be visible after open"
	if str(packed.call("current_tab")) != "monsters":
		packed.queue_free()
		return "codex should open on the Monsters tab"
	if int(packed.call("filtered_count")) != 12:
		packed.queue_free()
		return "monsters tab should list 12 cards"
	packed.call("set_unlocked_only", true)
	await process_frame
	var unlocked_n := int(packed.call("filtered_count"))
	if unlocked_n != progress.unlocked_ids("monsters").size():
		packed.queue_free()
		return "unlocked-only filter count mismatch"
	packed.call("set_unlocked_only", false)
	packed.call("set_tab", "hunters")
	await process_frame
	if str(packed.call("current_tab")) != "hunters":
		packed.queue_free()
		return "set_tab did not switch to hunters"
	if int(packed.call("filtered_count")) != 6:
		packed.queue_free()
		return "hunters tab should list 6 cards"
	packed.call("select_entry", "p5_agnes")
	if str(packed.call("selected_id")) != "p5_agnes":
		packed.queue_free()
		return "select_entry did not keep Sister Agnes"
	packed.call("set_tab", "maps")
	await process_frame
	if int(packed.call("filtered_count")) != 3:
		packed.queue_free()
		return "maps tab should list 3 cards"
	packed.call("set_tab", "not_a_tab")
	if str(packed.call("current_tab")) != "maps":
		packed.queue_free()
		return "unknown tabs should be ignored"
	packed.call("close")
	await process_frame
	if packed.visible:
		packed.queue_free()
		return "close should hide the codex"
	packed.queue_free()
	return ""
