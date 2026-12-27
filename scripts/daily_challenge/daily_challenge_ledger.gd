extends RefCounted
class_name DailyChallengeLedger

## Local daily-challenge history. Completed nights, medals, high scores, and
## consecutive-day streaks persist to user://daily_challenge_ledger.json.

const PATH := "user://daily_challenge_ledger.json"
const GeneratorScript := preload("res://scripts/daily_challenge/daily_challenge_generator.gd")

const MEDAL_RANK := {
	"NONE": 0,
	"BRONZE": 1,
	"SILVER": 2,
	"GOLD": 3,
}

## Tests point this at a scratch file so a suite cannot clobber a real save.
static var store_path := PATH

var days: Dictionary = {}
var best_streak := 0


func _init() -> void:
	load_persistent()


func load_persistent() -> void:
	days = {}
	best_streak = 0
	if not FileAccess.file_exists(store_path):
		return
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	best_streak = maxi(int(data.get("best_streak", 0)), 0)
	var stored: Variant = data.get("days", {})
	if typeof(stored) != TYPE_DICTIONARY:
		return
	for key in stored.keys():
		var date := str(key)
		if not GeneratorScript.is_valid_date(date):
			continue
		var row: Variant = stored[key]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		days[date] = _normalize_day(row)


func save_persistent() -> void:
	var payload := {
		"version": 1,
		"best_streak": best_streak,
		"days": days,
	}
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		push_error("DailyChallengeLedger could not write %s" % store_path)
		return
	file.store_string(JSON.stringify(payload, "\t"))


func clear_persistent() -> void:
	days = {}
	best_streak = 0
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(_absolute_store_path())


func record_result(date: String, score: int, config: Dictionary = {}) -> Dictionary:
	if not GeneratorScript.is_valid_date(date):
		return {}
	var challenge := config
	if challenge.is_empty() or str(challenge.get("date", "")) != date:
		challenge = GeneratorScript.generate(date)
	if challenge.is_empty():
		return {}
	var safe_score := maxi(score, 0)
	var medal := GeneratorScript.medal_for_score(safe_score, challenge.get("thresholds", {}))
	var prior := day_record(date)
	var best_score := maxi(int(prior.get("high_score", 0)), safe_score)
	var best_medal := _better_medal(str(prior.get("medal", "NONE")), medal)
	var cleared := _medal_rank(best_medal) >= _medal_rank("BRONZE")
	days[date] = {
		"date": date,
		"high_score": best_score,
		"last_score": safe_score,
		"medal": best_medal,
		"cleared": cleared,
		"seed": int(challenge.get("seed", 0)),
		"seed_code": str(challenge.get("seed_code", "")),
		"attempts": int(prior.get("attempts", 0)) + 1,
	}
	best_streak = maxi(best_streak, _longest_cleared_run())
	save_persistent()
	return {
		"date": date,
		"score": safe_score,
		"high_score": best_score,
		"medal": medal,
		"best_medal": best_medal,
		"cleared": cleared,
		"new_best": safe_score > int(prior.get("high_score", 0)),
		"current_streak": current_streak(date),
		"best_streak": best_streak,
	}


func day_record(date: String) -> Dictionary:
	if days.has(date):
		return (days[date] as Dictionary).duplicate(true)
	return {
		"date": date,
		"high_score": 0,
		"last_score": 0,
		"medal": "NONE",
		"cleared": false,
		"seed": 0,
		"seed_code": "",
		"attempts": 0,
	}


func is_cleared(date: String) -> bool:
	return bool(day_record(date).get("cleared", false))


func is_today_cleared(today: String = "") -> bool:
	var stamp := today if today != "" else GeneratorScript.utc_today()
	return is_cleared(stamp)


func high_score(date: String) -> int:
	return int(day_record(date).get("high_score", 0))


func medal_for(date: String) -> String:
	return str(day_record(date).get("medal", "NONE"))


func current_streak(today: String = "") -> int:
	var stamp := today if today != "" else GeneratorScript.utc_today()
	if not GeneratorScript.is_valid_date(stamp):
		return 0
	var cursor := stamp
	if not is_cleared(cursor):
		cursor = GeneratorScript.shift_date(stamp, -1)
		if cursor == "" or not is_cleared(cursor):
			return 0
	var streak := 0
	while cursor != "" and is_cleared(cursor):
		streak += 1
		cursor = GeneratorScript.shift_date(cursor, -1)
	return streak


func best_streak_value() -> int:
	return maxi(best_streak, _longest_cleared_run())


func snapshot() -> Dictionary:
	return {
		"best_streak": best_streak_value(),
		"days": days.duplicate(true),
	}


func top_scores(limit: int = 3) -> Array:
	var rows: Array = []
	for key in days.keys():
		var record: Dictionary = days[key]
		if int(record.get("high_score", 0)) <= 0:
			continue
		rows.append({
			"date": str(record.get("date", key)),
			"score": int(record.get("high_score", 0)),
			"medal": str(record.get("medal", "NONE")),
			"seed_code": str(record.get("seed_code", "")),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.score) == int(b.score):
			return str(a.date) > str(b.date)
		return int(a.score) > int(b.score)
	)
	if rows.size() > limit:
		return rows.slice(0, limit)
	return rows


func _normalize_day(row: Dictionary) -> Dictionary:
	var medal := str(row.get("medal", "NONE")).to_upper()
	if not MEDAL_RANK.has(medal):
		medal = "NONE"
	var cleared := bool(row.get("cleared", false)) or _medal_rank(medal) >= _medal_rank("BRONZE")
	return {
		"date": str(row.get("date", "")),
		"high_score": maxi(int(row.get("high_score", 0)), 0),
		"last_score": maxi(int(row.get("last_score", 0)), 0),
		"medal": medal,
		"cleared": cleared,
		"seed": int(row.get("seed", 0)),
		"seed_code": str(row.get("seed_code", "")),
		"attempts": maxi(int(row.get("attempts", 0)), 0),
	}


func _longest_cleared_run() -> int:
	var cleared_dates: Array[String] = []
	for key in days.keys():
		var date := str(key)
		if is_cleared(date):
			cleared_dates.append(date)
	if cleared_dates.is_empty():
		return 0
	cleared_dates.sort()
	var longest := 1
	var run := 1
	for i in range(1, cleared_dates.size()):
		var prev := cleared_dates[i - 1]
		var expected := GeneratorScript.shift_date(prev, 1)
		if cleared_dates[i] == expected:
			run += 1
			longest = maxi(longest, run)
		else:
			run = 1
	return longest


func _better_medal(left: String, right: String) -> String:
	return left if _medal_rank(left) >= _medal_rank(right) else right


func _medal_rank(medal: String) -> int:
	return int(MEDAL_RANK.get(medal.to_upper(), 0))


func _absolute_store_path() -> String:
	if store_path.begins_with("user://"):
		return ProjectSettings.globalize_path(store_path)
	return store_path
