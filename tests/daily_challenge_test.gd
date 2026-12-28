extends SceneTree

## Date-seeded Daily Challenge generator, ledger streaks, and corkboard UI.
##   godot --headless --path . -s res://tests/daily_challenge_test.gd

const GeneratorScript := preload("res://scripts/daily_challenge/daily_challenge_generator.gd")
const LedgerScript := preload("res://scripts/daily_challenge/daily_challenge_ledger.gd")
const BoardScene := preload("res://scenes/daily_challenge/daily_challenge_board.tscn")
const STORE := "user://daily_challenge_ledger_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	LedgerScript.store_path = STORE
	_wipe_store()
	var checks := [
		["dates", _check_dates()],
		["hash", _check_hash()],
		["determinism", _check_determinism()],
		["config", _check_config_shape()],
		["spread", _check_spread()],
		["medals", _check_medals()],
		["ledger", _check_ledger()],
		["streak", _check_streak()],
		["persist", _check_persist()],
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
	var ui_message := await _check_ui()
	if ui_message != "":
		push_error(ui_message)
		print("FAIL ui: ", ui_message)
		failed = true
	else:
		print("PASS ui")
	_wipe_store()
	LedgerScript.store_path = LedgerScript.PATH
	if failed:
		quit(1)
		return
	print("DAILY CHALLENGE PASS")
	quit(0)


func _wipe_store() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


func _check_dates() -> String:
	if not GeneratorScript.is_valid_date("2026-12-27"):
		return "2026-12-27 should be valid"
	if not GeneratorScript.is_valid_date("2024-02-29"):
		return "leap day 2024-02-29 should be valid"
	if GeneratorScript.is_valid_date("2025-02-29"):
		return "2025-02-29 should be invalid"
	if GeneratorScript.is_valid_date("2026-13-01"):
		return "month 13 should be invalid"
	if GeneratorScript.is_valid_date("2026-00-10"):
		return "month 00 should be invalid"
	if GeneratorScript.is_valid_date("26-12-27"):
		return "short year should be invalid"
	if GeneratorScript.is_valid_date("2026/12/27"):
		return "slash dates should be invalid"
	if GeneratorScript.shift_date("2026-12-31", 1) != "2027-01-01":
		return "year wrap failed, got %s" % GeneratorScript.shift_date("2026-12-31", 1)
	if GeneratorScript.shift_date("2024-03-01", -1) != "2024-02-29":
		return "leap-day step back failed, got %s" % GeneratorScript.shift_date("2024-03-01", -1)
	if GeneratorScript.shift_date("2026-01-01", -1) != "2025-12-31":
		return "year step back failed"
	if GeneratorScript.utc_today().length() != 10:
		return "utc_today should return YYYY-MM-DD"
	if not GeneratorScript.generate("not-a-date").is_empty():
		return "invalid dates should yield an empty config"
	return ""


func _check_hash() -> String:
	var seed_a := GeneratorScript.hash_date("2026-12-27")
	var seed_b := GeneratorScript.hash_date("2026-12-27")
	if seed_a != seed_b:
		return "hash_date should be stable"
	if seed_a < 0 or seed_a > 0xFFFFFFFF:
		return "seed should fit in 32 bits, got %d" % seed_a
	if GeneratorScript.hash_date("2026-12-28") == seed_a:
		return "adjacent dates should not share a seed"
	var code := GeneratorScript.seed_code_for("2026-12-27", seed_a)
	if not code.begins_with("HS-20261227-"):
		return "seed code prefix mismatch: %s" % code
	if code.length() != 16:
		return "seed code should be HS-YYYYMMDD-XXXX, got %s" % code
	var again := GeneratorScript.seed_code_for("2026-12-27", seed_a)
	if again != code:
		return "seed code should be deterministic"
	return ""


func _check_determinism() -> String:
	var first: Dictionary = GeneratorScript.generate("2026-12-27")
	var second: Dictionary = GeneratorScript.generate("2026-12-27")
	if GeneratorScript.fingerprint(first) != GeneratorScript.fingerprint(second):
		return "same date should yield identical challenge configs"
	if int(first.get("seed", -1)) != GeneratorScript.hash_date("2026-12-27"):
		return "config seed should match hash_date"
	var other: Dictionary = GeneratorScript.generate("2026-12-28")
	if GeneratorScript.fingerprint(first) == GeneratorScript.fingerprint(other):
		return "different dates should not clone the same flyer"
	return ""


func _check_config_shape() -> String:
	var config: Dictionary = GeneratorScript.generate("2026-07-04")
	if str(config.get("date", "")) != "2026-07-04":
		return "config date mismatch"
	var map_id := str(config.get("map_id", ""))
	var map_ids: Array[String] = ["northgate", "cemetery", "orchard"]
	if map_id not in map_ids:
		return "featured map should be a shipped stage, got %s" % map_id
	if str(config.get("map_name", "")) == "":
		return "featured map needs a display name"
	var defender_id := str(config.get("defender_id", ""))
	var defender_ids: Array[String] = ["p1", "p2", "p3", "p4", "p5_agnes", "p6_barnaby"]
	if defender_id not in defender_ids:
		return "starting defender should be a catalog skin, got %s" % defender_id
	var mutators: Array = config.get("mutators", [])
	if mutators.size() != 2:
		return "daily challenge should pick 2 mutators"
	if str(mutators[0].get("id", "")) == str(mutators[1].get("id", "")):
		return "mutators must be distinct"
	var known := {}
	for row in GeneratorScript.MUTATORS:
		known[str(row.id)] = true
	for row in mutators:
		if not known.has(str(row.get("id", ""))):
			return "unknown mutator %s" % str(row.get("id", ""))
		if str(row.get("name", "")) == "" or str(row.get("blurb", "")) == "":
			return "mutators need names and blurbs"
	var objective: Dictionary = config.get("bonus_objective", {})
	if str(objective.get("id", "")) == "" or str(objective.get("name", "")) == "":
		return "bonus objective missing"
	var thresholds: Dictionary = config.get("thresholds", {})
	var gold := int(thresholds.get("gold", 0))
	var silver := int(thresholds.get("silver", 0))
	var bronze := int(thresholds.get("bronze", 0))
	if not (gold > silver and silver > bronze and bronze > 0):
		return "thresholds should rank gold > silver > bronze > 0, got %d/%d/%d" % [gold, silver, bronze]
	var code := str(config.get("seed_code", ""))
	if not code.begins_with("HS-20260704-"):
		return "July 4 seed code mismatch: %s" % code
	if str(config.get("weapon_id", "")) == "":
		return "featured loadout weapon missing"
	if GeneratorScript.parse_seed_code(code) != "2026-07-04":
		return "seed ticket should parse back to its UTC date"
	return ""


func _check_spread() -> String:
	var maps := {}
	var defenders := {}
	var mutators := {}
	var objectives := {}
	var day := "2026-01-01"
	for _i in 60:
		var config: Dictionary = GeneratorScript.generate(day)
		maps[str(config.get("map_id", ""))] = true
		defenders[str(config.get("defender_id", ""))] = true
		for row in config.get("mutators", []):
			mutators[str(row.get("id", ""))] = true
		objectives[str(config.get("bonus_objective", {}).get("id", ""))] = true
		day = GeneratorScript.shift_date(day, 1)
	if maps.size() < 3:
		return "sixty days should visit every featured map, saw %d" % maps.size()
	if defenders.size() < 4:
		return "sixty days should rotate several defenders, saw %d" % defenders.size()
	if mutators.size() < 6:
		return "sixty days should surface every curated mutator, saw %d" % mutators.size()
	if objectives.size() < 4:
		return "sixty days should rotate bonus objectives, saw %d" % objectives.size()
	return ""


func _check_medals() -> String:
	var thresholds := {"gold": 10000, "silver": 7000, "bronze": 4000}
	if GeneratorScript.medal_for_score(10000, thresholds) != "GOLD":
		return "gold threshold should award GOLD"
	if GeneratorScript.medal_for_score(7000, thresholds) != "SILVER":
		return "silver threshold should award SILVER"
	if GeneratorScript.medal_for_score(4000, thresholds) != "BRONZE":
		return "bronze threshold should award BRONZE"
	if GeneratorScript.medal_for_score(3999, thresholds) != "NONE":
		return "below bronze should award NONE"
	return ""


func _check_ledger() -> String:
	_wipe_store()
	var ledger: DailyChallengeLedger = LedgerScript.new()
	ledger.clear_persistent()
	var date := "2026-12-27"
	var config: Dictionary = GeneratorScript.generate(date)
	var bronze := int(config.thresholds.bronze)
	var gold := int(config.thresholds.gold)
	if ledger.is_cleared(date):
		return "fresh ledger should not mark the day cleared"
	var fail: Dictionary = ledger.record_result(date, bronze - 1, config)
	if str(fail.get("medal", "")) != "NONE":
		return "sub-bronze run should medal NONE"
	if ledger.is_cleared(date):
		return "NONE medal should not clear the day"
	if ledger.high_score(date) != bronze - 1:
		return "high score should keep the failed attempt"
	var clear: Dictionary = ledger.record_result(date, bronze, config)
	if str(clear.get("medal", "")) != "BRONZE":
		return "bronze score should medal BRONZE"
	if not ledger.is_cleared(date):
		return "bronze should clear the day"
	if not bool(clear.get("new_best", false)):
		return "bronze clear should be a new best"
	var gold_run: Dictionary = ledger.record_result(date, gold + 50, config)
	if str(gold_run.get("best_medal", "")) != "GOLD":
		return "later gold run should upgrade the stored medal"
	if ledger.medal_for(date) != "GOLD":
		return "ledger medal should stay GOLD"
	var weaker: Dictionary = ledger.record_result(date, bronze, config)
	if str(weaker.get("best_medal", "")) != "GOLD":
		return "weaker replay should not downgrade GOLD"
	if ledger.high_score(date) != gold + 50:
		return "high score should keep the gold run"
	if int(ledger.day_record(date).get("attempts", 0)) != 4:
		return "ledger should count four attempts"
	return ""


func _check_streak() -> String:
	_wipe_store()
	var ledger: DailyChallengeLedger = LedgerScript.new()
	ledger.clear_persistent()
	var today := "2026-12-27"
	if ledger.current_streak(today) != 0:
		return "empty ledger streak should be 0"
	_clear_day(ledger, "2026-12-25")
	_clear_day(ledger, "2026-12-26")
	if ledger.current_streak(today) != 2:
		return "uncleared today should keep yesterday's 2-day streak, got %d" % ledger.current_streak(today)
	if ledger.is_today_cleared(today):
		return "today should still be open"
	_clear_day(ledger, today)
	if not ledger.is_today_cleared(today):
		return "today should be cleared after a bronze-or-better run"
	if ledger.current_streak(today) != 3:
		return "cleared today should extend the streak to 3, got %d" % ledger.current_streak(today)
	_clear_day(ledger, "2026-12-20")
	if ledger.best_streak_value() < 3:
		return "best streak should remember the 3-day run"
	if ledger.current_streak("2026-12-29") != 0:
		return "a skipped day should break the current streak"
	_clear_day(ledger, "2026-12-28")
	if ledger.current_streak("2026-12-28") != 4:
		return "clearing the next day should continue the streak, got %d" % ledger.current_streak("2026-12-28")
	if ledger.best_streak_value() != 4:
		return "best streak should update to 4, got %d" % ledger.best_streak_value()
	return ""


func _check_persist() -> String:
	_wipe_store()
	var writer: DailyChallengeLedger = LedgerScript.new()
	writer.clear_persistent()
	_clear_day(writer, "2026-12-26")
	_clear_day(writer, "2026-12-27")
	var reader: DailyChallengeLedger = LedgerScript.new()
	if not reader.is_cleared("2026-12-27"):
		return "reloaded ledger should remember a cleared day"
	if reader.medal_for("2026-12-26") != "BRONZE":
		return "reloaded ledger should remember the bronze medal"
	if reader.current_streak("2026-12-27") != 2:
		return "reloaded streak should be 2, got %d" % reader.current_streak("2026-12-27")
	if reader.best_streak_value() != 2:
		return "reloaded best streak should be 2"
	if not FileAccess.file_exists(STORE):
		return "ledger file was not written"
	return ""


func _check_ui() -> String:
	_wipe_store()
	root.size = Vector2i(1280, 720)
	var ledger: DailyChallengeLedger = LedgerScript.new()
	ledger.clear_persistent()
	_clear_day(ledger, "2026-12-26")
	var board := BoardScene.instantiate() as Control
	if board == null:
		return "daily challenge board did not instantiate"
	root.add_child(board)
	await process_frame
	board.call("bind_ledger", ledger)
	board.call("set_today", "2026-12-27")
	await process_frame
	var config: Dictionary = board.call("current_config")
	var expected: Dictionary = GeneratorScript.generate("2026-12-27")
	if GeneratorScript.fingerprint(config) != GeneratorScript.fingerprint(expected):
		board.queue_free()
		return "board config should match the generator for the preview date"
	if str(board.call("seed_code_text")) != str(expected.get("seed_code", "")):
		board.queue_free()
		return "board should show seed code %s, got %s" % [expected.get("seed_code", ""), board.call("seed_code_text")]
	if str(board.call("streak_text")).find("1 DAY") < 0:
		board.queue_free()
		return "streak badge should read 1 DAY while today is open, got %s" % board.call("streak_text")
	board.call("step_date", -1)
	await process_frame
	if str(board.call("current_date")) != "2026-12-26":
		board.queue_free()
		return "prev stepper should preview yesterday"
	var yesterday: Dictionary = GeneratorScript.generate("2026-12-26")
	if str(board.call("seed_code_text")) != str(yesterday.get("seed_code", "")):
		board.queue_free()
		return "stepper should refresh the seed code"
	board.call("step_date", 2)
	await process_frame
	if str(board.call("current_date")) != "2026-12-28":
		board.queue_free()
		return "next stepper should preview tomorrow"
	board.call("jump_to_today")
	await process_frame
	if str(board.call("current_date")) != "2026-12-27":
		board.queue_free()
		return "TODAY should restore the live dare"
	var launched := {"count": 0, "code": ""}
	board.connect("daily_run_requested", func(run_config: Dictionary) -> void:
		launched["count"] = int(launched["count"]) + 1
		launched["code"] = str(run_config.get("seed_code", ""))
	)
	board.call("launch_daily_run")
	await process_frame
	if int(launched["count"]) != 1:
		board.queue_free()
		return "Launch Daily Run should emit daily_run_requested once"
	if str(launched["code"]) != str(expected.get("seed_code", "")):
		board.queue_free()
		return "launch signal should carry the previewed config"
	var copied := str(board.call("copy_seed"))
	if copied != str(expected.get("seed_code", "")):
		board.queue_free()
		return "COPY SEED should return the live seed code"
	if not bool(board.call("apply_custom_seed", str(yesterday.get("seed_code", "")))):
		board.queue_free()
		return "CUSTOM SEED should accept a valid HS ticket"
	if str(board.call("current_date")) != "2026-12-26":
		board.queue_free()
		return "custom seed should preview the ticket date"
	if bool(board.call("apply_custom_seed", "HS-19990101-0000")):
		board.queue_free()
		return "CUSTOM SEED should reject a mismatched ticket"
	var leaders: Array = ledger.top_scores(3)
	if leaders.is_empty():
		board.queue_free()
		return "leaderboard should list recorded daily scores"
	board.queue_free()
	return ""


func _clear_day(ledger: DailyChallengeLedger, date: String) -> void:
	var config: Dictionary = GeneratorScript.generate(date)
	var bronze := int(config.get("thresholds", {}).get("bronze", 1))
	ledger.record_result(date, bronze, config)
