extends RefCounted
class_name ChallengeRuns

## Deterministic Daily and Weekly mutator nights. Seeds come from the calendar
## date so every machine sees the same card. Personal bests stay local.

const DAILY := "daily"
const WEEKLY := "weekly"
const PATH := "user://challenge_records.json"
const SCHEMA_VERSION := 1

static var store_path := PATH
## Tests pin "today" so a suite does not depend on the wall clock.
static var pinned_date: Dictionary = {}

const GLASS_CANNON := "glass_cannon"
const FAST_RELOADS := "fast_reloads"
const HEAVY_FOG := "heavy_fog"
const SKELETON_SWARM := "skeleton_swarm"
const WACKY_ARSENAL := "wacky_arsenal"
const DOUBLE_BOSSES := "double_bosses"

const GLASS_DAMAGE := 1.45
const GLASS_HOUSE := 0.72
const FAST_RELOAD := 0.62
const FOG_RANGE := 0.82
const SWARM_SHARE := 0.38

const BLOOD_POOL: Array[String] = [
	BloodMoon.CRIMSON_TIDE,
	BloodMoon.CURSED_PORCELAIN,
	BloodMoon.RESTLESS_DEAD,
	BloodMoon.ENDLESS_FOG,
	BloodMoon.IRON_HARVEST,
]


static func is_mode(mode: String) -> bool:
	var key := str(mode).strip_edges()
	return key == DAILY or key == WEEKLY


static func catalog() -> Array:
	return [
		{"id": GLASS_CANNON, "name": "Glass Cannon", "short": "Glass", "risk": "House HP down", "reward": "+45% gun damage"},
		{"id": FAST_RELOADS, "name": "Fast Reloads", "short": "Reload", "risk": "Hungry magazines", "reward": "Reloads finish sooner"},
		{"id": HEAVY_FOG, "name": "Heavy Fog", "short": "Fog", "risk": "Shorter gun range", "reward": "Night stays readable up close"},
		{"id": SKELETON_SWARM, "name": "Skeleton Swarm", "short": "Swarm", "risk": "More fast skeletons", "reward": "Brittle bodies"},
		{"id": WACKY_ARSENAL, "name": "Wacky Arsenal", "short": "Wacky", "risk": "Odd guns only in the shop mix", "reward": "Chandelier, Phonograph, Toaster open"},
		{"id": DOUBLE_BOSSES, "name": "Double Bosses", "short": "Double", "risk": "Boss waves walk on in pairs", "reward": "Two finales of loot"},
		{"id": BloodMoon.CRIMSON_TIDE, "name": "Crimson Tide", "short": "Tide", "risk": "Faster waves", "reward": "+15% coins"},
		{"id": BloodMoon.CURSED_PORCELAIN, "name": "Cursed Porcelain", "short": "Porcelain", "risk": "Lower gate HP", "reward": "+25% crits"},
		{"id": BloodMoon.RESTLESS_DEAD, "name": "Restless Dead", "short": "Restless", "risk": "Heavier specials", "reward": "Faster ability charge"},
		{"id": BloodMoon.ENDLESS_FOG, "name": "Endless Fog", "short": "Blood Fog", "risk": "Heavier fog", "reward": "+12% bounty"},
		{"id": BloodMoon.IRON_HARVEST, "name": "Iron Harvest", "short": "Harvest", "risk": "Tougher elites", "reward": "+30% elite coins"},
	]


static func known(id: String) -> bool:
	for row in catalog():
		if str(row["id"]) == id:
			return true
	return false


static func display_name(id: String) -> String:
	for row in catalog():
		if str(row["id"]) == id:
			return str(row["name"])
	return id


static func short_name(id: String) -> String:
	for row in catalog():
		if str(row["id"]) == id:
			return str(row.get("short", id))
	if BloodMoon.known(id):
		return BloodMoon.short_name(id)
	return id


static func today() -> Dictionary:
	if not pinned_date.is_empty():
		return pinned_date.duplicate()
	return Time.get_date_dict_from_system()


static func date_key(date: Dictionary = {}) -> String:
	var row := date if not date.is_empty() else today()
	return "%04d-%02d-%02d" % [int(row.get("year", 1970)), int(row.get("month", 1)), int(row.get("day", 1))]


static func week_key(date: Dictionary = {}) -> String:
	var row := date if not date.is_empty() else today()
	var iso := iso_week(row)
	return "%04d-W%02d" % [int(iso["year"]), int(iso["week"])]


static func iso_week(date: Dictionary) -> Dictionary:
	var year := int(date.get("year", 1970))
	var month := int(date.get("month", 1))
	var day := int(date.get("day", 1))
	var unix := Time.get_unix_time_from_datetime_dict({
		"year": year, "month": month, "day": day, "hour": 12, "minute": 0, "second": 0,
	})
	var weekday := int(Time.get_datetime_dict_from_unix_time(unix).get("weekday", 0))
	# Godot weekday: 0 Sunday .. 6 Saturday. ISO: Monday=1 .. Sunday=7.
	var iso_dow := 7 if weekday == 0 else weekday
	var thursday := unix + (4 - iso_dow) * 86400
	var thursday_date := Time.get_datetime_dict_from_unix_time(thursday)
	var iso_year := int(thursday_date.get("year", year))
	var jan4 := Time.get_unix_time_from_datetime_dict({
		"year": iso_year, "month": 1, "day": 4, "hour": 12, "minute": 0, "second": 0,
	})
	var jan4_weekday := int(Time.get_datetime_dict_from_unix_time(jan4).get("weekday", 0))
	var jan4_iso := 7 if jan4_weekday == 0 else jan4_weekday
	var week1_monday := jan4 - (jan4_iso - 1) * 86400
	var week := int(floor(float(thursday - week1_monday) / 604800.0)) + 1
	return {"year": iso_year, "week": week}


static func seed_for(kind: String, date: Dictionary = {}) -> int:
	var key := date_key(date) if kind == DAILY else week_key(date)
	return hash_seed("%s:%s" % [kind, key])


static func hash_seed(text: String) -> int:
	var hash_value := 2166136261
	for i in text.length():
		hash_value = int((hash_value ^ text.unicode_at(i)) * 16777619) & 0x7fffffff
	if hash_value == 0:
		return 1
	return hash_value


static func card_for(kind: String, date: Dictionary = {}) -> Dictionary:
	var mode := DAILY if kind != WEEKLY else WEEKLY
	var seed_value := seed_for(mode, date)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array[String] = []
	for row in catalog():
		pool.append(str(row["id"]))
	var picks: Array[String] = []
	var want := 3 if mode == DAILY else 4
	var guard := 0
	while picks.size() < want and guard < 48:
		guard += 1
		var id := pool[rng.randi_range(0, pool.size() - 1)]
		if picks.has(id):
			continue
		if id == HEAVY_FOG and picks.has(BloodMoon.ENDLESS_FOG):
			continue
		if id == BloodMoon.ENDLESS_FOG and picks.has(HEAVY_FOG):
			continue
		picks.append(id)
	var blood: Array[String] = []
	var extra: Array[String] = []
	for id in picks:
		if BloodMoon.known(id):
			blood.append(id)
		else:
			extra.append(id)
	var key := date_key(date) if mode == DAILY else week_key(date)
	return {
		"kind": mode,
		"key": key,
		"seed": seed_value,
		"mutators": picks,
		"blood_moon": blood,
		"challenge": extra,
		"title": "Daily Challenge" if mode == DAILY else "Weekly Challenge",
	}


static func daily_card(date: Dictionary = {}) -> Dictionary:
	return card_for(DAILY, date)


static func weekly_card(date: Dictionary = {}) -> Dictionary:
	return card_for(WEEKLY, date)


static func has(active, id: String) -> bool:
	return sanitize(active).has(id)


static func sanitize(raw) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	var list: Array = []
	if raw is PackedStringArray:
		for item in raw:
			list.append(str(item))
	elif raw is Array:
		list = raw
	for item in list:
		var id := str(item).strip_edges()
		if id == "" or seen.has(id) or BloodMoon.known(id) or not known(id):
			continue
		seen[id] = true
		out.append(id)
	return out


static func packed(active) -> PackedStringArray:
	var out := PackedStringArray()
	for id in sanitize(active):
		out.append(id)
	return out


static func damage_scale(sim) -> float:
	return GLASS_DAMAGE if _has_sim(sim, GLASS_CANNON) else 1.0


static func house_scale(sim) -> float:
	return GLASS_HOUSE if _has_sim(sim, GLASS_CANNON) else 1.0


static func reload_scale(sim) -> float:
	return FAST_RELOAD if _has_sim(sim, FAST_RELOADS) else 1.0


static func fog_on(sim) -> bool:
	return _has_sim(sim, HEAVY_FOG)


static func range_scale(sim) -> float:
	return FOG_RANGE if fog_on(sim) else 1.0


static func wacky_open(sim) -> bool:
	return _has_sim(sim, WACKY_ARSENAL)


static func apply_to_sim(sim, card: Dictionary) -> void:
	if sim == null:
		return
	sim.challenge_mutators = sanitize(card.get("challenge", card.get("mutators", [])))
	sim.challenge_key = str(card.get("key", ""))
	sim.challenge_seed = int(card.get("seed", 0))
	if wacky_open(sim):
		sim.sandbox_unlock_all = true
	sim.house_hp = sim.house_max()


static func remix_queue(queue: Array[String], sim) -> Array[String]:
	if sim == null or queue.is_empty():
		return queue
	var mixed: Array[String] = queue.duplicate()
	if has(sim.challenge_mutators, SKELETON_SWARM):
		mixed = _skeleton_swarm(mixed, int(sim.challenge_seed) + int(sim.reached_wave()) * 17)
	if has(sim.challenge_mutators, DOUBLE_BOSSES):
		mixed = _double_bosses(mixed, sim)
	return mixed


static func record_run(kind: String, key: String, run: Dictionary) -> Dictionary:
	var data := load_records()
	var bucket_name := "daily" if kind != WEEKLY else "weekly"
	var bucket: Dictionary = data.get(bucket_name, {})
	var prior: Dictionary = bucket.get(key, {})
	var score := maxi(int(run.get("score", 0)), 0)
	var wave := maxi(int(run.get("wave", 0)), 0)
	var won := bool(run.get("won", false))
	var better := prior.is_empty() or score > int(prior.get("score", 0)) or (won and not bool(prior.get("won", false)))
	if better:
		bucket[key] = {
			"score": score,
			"wave": wave,
			"kills": maxi(int(run.get("kills", 0)), 0),
			"won": won or bool(prior.get("won", false)),
			"seed": int(run.get("seed", 0)),
			"date": str(run.get("date", key)),
		}
		data[bucket_name] = bucket
		_write(data)
	return best_for(kind, key)


static func best_for(kind: String, key: String) -> Dictionary:
	var data := load_records()
	var bucket: Dictionary = data.get("daily" if kind != WEEKLY else "weekly", {})
	var row: Dictionary = bucket.get(key, {})
	return {
		"score": maxi(int(row.get("score", 0)), 0),
		"wave": maxi(int(row.get("wave", 0)), 0),
		"kills": maxi(int(row.get("kills", 0)), 0),
		"won": bool(row.get("won", false)),
		"seed": int(row.get("seed", 0)),
		"date": str(row.get("date", key)),
	}


static func load_records() -> Dictionary:
	var empty := {"schema": SCHEMA_VERSION, "daily": {}, "weekly": {}}
	if not FileAccess.file_exists(store_path):
		return empty
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return empty
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return empty
	var data: Dictionary = parsed
	return {
		"schema": SCHEMA_VERSION,
		"daily": data.get("daily", {}) if typeof(data.get("daily", {})) == TYPE_DICTIONARY else {},
		"weekly": data.get("weekly", {}) if typeof(data.get("weekly", {})) == TYPE_DICTIONARY else {},
	}


static func clear_records() -> void:
	_write({"schema": SCHEMA_VERSION, "daily": {}, "weekly": {}})


static func _has_sim(sim, id: String) -> bool:
	if sim == null:
		return false
	return has(sim.get("challenge_mutators"), id)


static func _skeleton_swarm(queue: Array[String], seed_value: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else 1
	var mixed: Array[String] = queue.duplicate()
	var swaps := maxi(int(floor(float(mixed.size()) * SWARM_SHARE)), 1)
	var guard := 0
	while swaps > 0 and guard < mixed.size() * 2:
		guard += 1
		var index := rng.randi_range(0, mixed.size() - 1)
		if mixed[index] != "regular_zombie" and mixed[index] != "heavy_zombie":
			continue
		mixed[index] = "fast_skeleton"
		swaps -= 1
	return mixed


static func _double_bosses(queue: Array[String], sim) -> Array[String]:
	var mixed: Array[String] = queue.duplicate()
	var boss := EndlessMode.boss_id_for_stage(str(sim.stage_id))
	var other := EndlessMode.second_boss_id(str(sim.stage_id))
	var has_boss := mixed.has(boss) or mixed.has(other) or mixed.has("grave_colossus") or mixed.has("choirless_bishop")
	if not has_boss:
		return mixed
	if sim.enemy_defs.has(other) and not mixed.has(other):
		mixed.append(other)
	elif sim.enemy_defs.has(boss):
		mixed.append(boss)
	return mixed


static func _write(data: Dictionary) -> void:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
