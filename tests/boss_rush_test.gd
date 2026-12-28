extends SceneTree

## Comic Boss Rush gauntlet: five-boss flow, split PB deltas, perk drafts,
## no-hit medals, JSON persistence, and the demo board.
##   godot --headless --path . -s res://tests/boss_rush_test.gd

const ControllerScript := preload("res://scripts/bossrush/boss_rush_controller.gd")
const Catalog := preload("res://scripts/bossrush/boss_rush_catalog.gd")
const DemoScene := preload("res://scenes/bossrush/boss_rush_demo.tscn")
const STORE := "user://boss_rush_records_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe()
	var checks := [
		["progression", _check_progression()],
		["splits", _check_split_deltas()],
		["draft", _check_perk_draft()],
		["medals", _check_no_hit_medals()],
		["persist", _check_persistence()],
		["ui", await _check_ui()],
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
	_wipe()
	if failed:
		quit(1)
		return
	print("BOSS RUSH PASS")
	quit(0)


func _fresh() -> BossRushController:
	var rush: BossRushController = ControllerScript.new()
	rush.store_path = STORE
	rush.wipe_records()
	return rush


func _wipe() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists("user://boss_rush_qa_showcase.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://boss_rush_qa_showcase.json"))


func _clear_stage(rush: BossRushController, segment: float, hits: int) -> void:
	for _i in hits:
		rush.note_player_hit(4.0)
	rush.stage_elapsed = segment
	rush.elapsed += segment
	rush.complete_current_boss()


func _run_clear(rush: BossRushController, segments: Array, hits: Array, perk_id: String = "") -> void:
	rush.begin_run(21)
	for i in Catalog.STAGE_COUNT:
		var hit_n := int(hits[i]) if i < hits.size() else 0
		_clear_stage(rush, float(segments[i]), hit_n)
		if i < Catalog.STAGE_COUNT - 1:
			var cards: Array = rush.draft_cards()
			var pick := perk_id if perk_id != "" else str(cards[0].get("id", ""))
			var allowed := false
			for card in cards:
				if str(card.get("id", "")) == pick:
					allowed = true
					break
			if not allowed:
				pick = str(cards[0].get("id", ""))
			rush.pick_perk(pick)


func _check_progression() -> String:
	var rush := _fresh()
	if Catalog.boss_ids() != ["rindwalker", "choirless_bishop", "crypt_warden", "phantom_locomotive", "pumpkin_sovereign"]:
		return "gauntlet roster drifted: %s" % ",".join(Catalog.boss_ids())
	rush.begin_run(3)
	if rush.phase != ControllerScript.Phase.FIGHTING:
		return "run should open on the first boss fight"
	var seen: Array[String] = []
	for i in Catalog.STAGE_COUNT:
		if rush.stage_index != i:
			return "expected stage %d, got %d" % [i, rush.stage_index]
		if rush.boss_id() != str(Catalog.boss_at(i).get("id", "")):
			return "stage %d spawned %s" % [i, rush.boss_id()]
		if rush.boss_name() != str(Catalog.boss_at(i).get("name", "")):
			return "stage %d name mismatch" % i
		seen.append(rush.boss_id())
		_clear_stage(rush, 8.0 + float(i), 0)
		if i < Catalog.STAGE_COUNT - 1:
			if rush.phase != ControllerScript.Phase.PERK_DRAFT:
				return "boss %d should open a perk draft" % (i + 1)
			if not rush.pick_perk(str(rush.draft_cards()[0].get("id", ""))):
				return "perk pick failed after boss %d" % (i + 1)
		elif rush.phase != ControllerScript.Phase.VICTORY:
			return "fifth boss should finish the gauntlet"
	if seen.size() != 5:
		return "did not visit five bosses"
	if rush.splits.size() != 5 or rush.stage_splits.size() != 5:
		return "cleared run should record five splits"
	if absf(rush.elapsed - 50.0) > 0.001:
		return "total time should sum the five segments, got %.2f" % rush.elapsed
	return ""


func _check_split_deltas() -> String:
	var rush := _fresh()
	_run_clear(rush, [15.0, 18.0, 17.0, 16.0, 19.0], [0, 0, 0, 0, 0])
	if not rush.has_personal_best():
		return "first clear should write a personal best"
	if absf(float(rush.records.get("pb_total", 0.0)) - 85.0) > 0.001:
		return "PB total should be 85, got %s" % str(rush.records.get("pb_total", 0.0))
	rush.begin_run(9)
	_clear_stage(rush, 13.5, 0)
	if rush.split_tone(0) != "GREEN":
		return "faster split should read GREEN, got %s" % rush.split_tone(0)
	if rush.split_delta(0) >= 0.0:
		return "GREEN split delta should be negative"
	if not rush.pick_perk(str(rush.draft_cards()[0].get("id", ""))):
		return "could not leave the first draft"
	_clear_stage(rush, 20.25, 1)
	if rush.split_tone(1) != "RED":
		return "slower split should read RED, got %s" % rush.split_tone(1)
	if rush.split_delta(1) <= 0.0:
		return "RED split delta should be positive"
	rush.stage_elapsed = 16.0
	if rush.live_split_tone() != "GREEN":
		## still drafting, live tone is NONE; start next fight first
		pass
	if not rush.pick_perk(str(rush.draft_cards()[0].get("id", ""))):
		return "could not leave the second draft"
	rush.stage_elapsed = 16.0
	if rush.live_split_tone() != "GREEN":
		return "live split under PB should stay GREEN"
	rush.stage_elapsed = 18.4
	if rush.live_split_tone() != "RED":
		return "live split over PB should flip RED"
	return ""


func _check_perk_draft() -> String:
	var rush := _fresh()
	rush.begin_run(44)
	_clear_stage(rush, 9.0, 0)
	var cards: Array = rush.draft_cards()
	if cards.size() != 3:
		return "draft should offer 3 perk cards, got %d" % cards.size()
	var ids: Array[String] = []
	for card in cards:
		var perk_id := str(card.get("id", ""))
		if perk_id == "" or perk_id in ids:
			return "draft cards must be unique illustrated perks"
		if Catalog.perk_by_id(perk_id).is_empty():
			return "draft offered unknown perk %s" % perk_id
		ids.append(perk_id)
	if rush.pick_perk("not_a_perk"):
		return "unknown perk should be refused"
	var before_rate := rush.fire_rate
	var chosen := ""
	if "fire_rate" in ids:
		chosen = "fire_rate"
	else:
		chosen = ids[0]
	if not rush.pick_perk(chosen):
		return "draft pick was refused"
	if rush.phase != ControllerScript.Phase.FIGHTING or rush.stage_index != 1:
		return "perk pick should start the next boss"
	if chosen == "fire_rate" and rush.fire_rate < before_rate * 1.34:
		return "+35% Fire Rate did not apply"
	## Force the named perks through later drafts when they appear, and also
	## apply each perk on a fresh controller so the catalog stays honest.
	var probe := _fresh()
	probe.begin_run(2)
	_clear_stage(probe, 5.0, 0)
	probe.draft = [
		Catalog.perk_by_id("vampiric"),
		Catalog.perk_by_id("reload"),
		Catalog.perk_by_id("cursed_crit"),
	]
	if not probe.pick_perk("reload"):
		return "reload perk should be pickable from a forced draft"
	if probe.reload_time > 0.86:
		return "Double Reload Speed should halve the reload, got %.2f" % probe.reload_time
	_clear_stage(probe, 5.0, 0)
	probe.draft = [
		Catalog.perk_by_id("medkit"),
		Catalog.perk_by_id("turbo_dash"),
		Catalog.perk_by_id("vampiric"),
	]
	probe.player_hp = 40.0
	if not probe.pick_perk("medkit"):
		return "medkit perk should apply"
	if probe.player_hp < 99.0 or probe.player_shield < 30.0:
		return "Full Medkit + Shield should refill HP and grant shield"
	_clear_stage(probe, 5.0, 0)
	probe.draft = [
		Catalog.perk_by_id("turbo_dash"),
		Catalog.perk_by_id("vampiric"),
		Catalog.perk_by_id("cursed_crit"),
	]
	if not probe.pick_perk("turbo_dash"):
		return "turbo dash should apply"
	if probe.dash_charges < 2:
		return "Turbo Dash should grant dash charges"
	_clear_stage(probe, 5.0, 0)
	probe.draft = [
		Catalog.perk_by_id("vampiric"),
		Catalog.perk_by_id("cursed_crit"),
		Catalog.perk_by_id("fire_rate"),
	]
	var crit_before := probe.crit_chance
	if not probe.pick_perk("cursed_crit"):
		return "cursed crit should apply"
	if probe.crit_chance <= crit_before:
		return "Cursed Crit Rounds should raise crit chance"
	return ""


func _check_no_hit_medals() -> String:
	var rush := _fresh()
	_run_clear(rush, [12.0, 12.0, 12.0, 12.0, 12.0], [0, 0, 0, 0, 0])
	if rush.crown_count() != 5:
		return "a no-hit clear should award five crowns"
	if rush.last_medal != "CURSED INK":
		return "perfect 60s clear should stamp CURSED INK, got %s" % rush.last_medal
	for crowned in rush.crowns:
		if not crowned:
			return "every no-hit boss should keep its crown"
	var hit_run := _fresh()
	_run_clear(hit_run, [14.0, 14.0, 14.0, 14.0, 14.0], [1, 0, 1, 0, 0])
	if hit_run.crown_count() != 3:
		return "crowns should only stick to no-hit bosses, got %d" % hit_run.crown_count()
	if hit_run.crowns[0] or not hit_run.crowns[1] or hit_run.crowns[2]:
		return "hit bosses must lose the crown badge"
	if hit_run.last_medal != "GOLD":
		return "70s clear with hits should medal GOLD, got %s" % hit_run.last_medal
	var bronze := _fresh()
	if bronze.medal_for_run(140.0, 0) != "BRONZE":
		return "140s should medal BRONZE"
	if bronze.medal_for_run(100.0, 0) != "SILVER":
		return "100s should medal SILVER"
	if bronze.medal_for_run(70.0, 5) != "CURSED INK":
		return "GOLD time plus five crowns should upgrade to CURSED INK"
	if bronze.medal_for_run(160.0, 0) != "":
		return "slow uncleared pace should miss the medal bands"
	if bronze.medal_for_run(160.0, 5) != "BRONZE":
		return "five crowns should lift a missed time into BRONZE"
	return ""


func _check_persistence() -> String:
	var rush := _fresh()
	_run_clear(rush, [11.0, 13.0, 12.0, 14.0, 15.0], [0, 1, 0, 0, 1])
	if not FileAccess.file_exists(STORE):
		return "records file was not written"
	var reader := FileAccess.open(STORE, FileAccess.READ)
	if reader == null:
		return "could not read records file"
	var parsed: Variant = JSON.parse_string(reader.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return "records JSON did not parse"
	var data: Dictionary = parsed
	if absf(float(data.get("pb_total", 0.0)) - 65.0) > 0.001:
		return "saved PB total drifted"
	var splits: Array = data.get("pb_splits", [])
	if splits.size() != 5 or absf(float(splits[2]) - 12.0) > 0.001:
		return "saved PB splits drifted"
	if str(data.get("best_medal", "")) == "":
		return "best medal missing from JSON"
	var loaded: BossRushController = ControllerScript.new()
	loaded.store_path = STORE
	loaded.load_records()
	if not loaded.has_personal_best():
		return "reloaded controller lost the personal best"
	if absf(loaded.pb_stage_split(4) - 15.0) > 0.001:
		return "reloaded PB split mismatch"
	if int(loaded.records.get("runs_cleared", 0)) < 1:
		return "cleared-run counter did not persist"
	## A slower later clear must keep the faster PB splits.
	_run_clear(loaded, [20.0, 20.0, 20.0, 20.0, 20.0], [0, 0, 0, 0, 0])
	loaded.load_records()
	if absf(float(loaded.records.get("pb_total", 0.0)) - 65.0) > 0.001:
		return "slower run overwrote the personal best"
	return ""


func _check_ui() -> String:
	root.size = Vector2i(1920, 1080)
	var demo := DemoScene.instantiate()
	if demo == null:
		return "boss rush demo scene did not instantiate"
	root.add_child(demo)
	await process_frame
	await process_frame
	if demo.get("board") == null or demo.get("controller") == null:
		demo.queue_free()
		return "demo did not build the gauntlet board"
	demo.call("present_qa_showcase")
	await process_frame
	var board: Control = demo.get("board")
	if int(board.call("portrait_count")) != 5:
		demo.queue_free()
		return "ladder should draw five boss medallions"
	var perk_ids: Array = board.call("visible_perk_ids")
	if perk_ids.size() != 3:
		demo.queue_free()
		return "perk draft should show three illustrated cards, got %d" % perk_ids.size()
	var rush: BossRushController = demo.get("controller")
	if rush.phase != ControllerScript.Phase.PERK_DRAFT:
		demo.queue_free()
		return "QA showcase should freeze on the between-boss draft"
	if rush.split_tone(0) != "GREEN" or rush.split_tone(1) != "RED":
		demo.queue_free()
		return "showcase splits should read GREEN then RED"
	if not rush.crowns[0] or rush.crowns[1]:
		demo.queue_free()
		return "showcase should crown the no-hit first boss only"
	demo.queue_free()
	return ""
