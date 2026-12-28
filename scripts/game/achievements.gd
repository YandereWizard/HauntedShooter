extends RefCounted
class_name Achievements

## Comic-night badges. Unlocks persist locally. The simulation never reads the
## save; views feed a snapshot of the run and toast whatever just opened.

const PATH := "user://achievements.json"
const SCHEMA_VERSION := 1

static var store_path := PATH


static func catalog() -> Array:
	return [
		{"id": "first_blood", "name": "First Blood", "blurb": "Drop the first monster of the night.", "icon": "fang"},
		{"id": "hundred_graves", "name": "Hundred Graves", "blurb": "Score 100 kills in one run.", "icon": "graves"},
		{"id": "headhunter", "name": "Headhunter", "blurb": "Land 25 headshots or crits in one run.", "icon": "crosshair"},
		{"id": "untouched_porch", "name": "Untouched Porch", "blurb": "Clear wave 10 with the house still whole.", "icon": "porch"},
		{"id": "colossus_down", "name": "Colossus Down", "blurb": "Fell a Grave Colossus.", "icon": "colossus"},
		{"id": "choir_dismissed", "name": "Choir Dismissed", "blurb": "Silence The Choirless Bishop.", "icon": "choir"},
		{"id": "double_feature", "name": "Double Feature", "blurb": "Drop two bosses in the same wave.", "icon": "twin"},
		{"id": "wax_museum", "name": "Wax Museum", "blurb": "Score a kill with The Cursed Chandelier.", "icon": "wax"},
		{"id": "broken_record", "name": "Broken Record", "blurb": "Score a kill with The Graveyard Phonograph.", "icon": "vinyl"},
		{"id": "toast_of_the_town", "name": "Toast of the Town", "blurb": "Score a kill with The Gargoyle Toaster-Cannon.", "icon": "toast"},
		{"id": "blood_moon_rising", "name": "Blood Moon Rising", "blurb": "Clear wave 30 with a Blood Moon mutator.", "icon": "moon"},
		{"id": "harvest_moon", "name": "Harvest Moon", "blurb": "Clear wave 30 with three or more mutators.", "icon": "harvest"},
		{"id": "past_the_gate", "name": "Past the Gate", "blurb": "Reach Endless wave 31.", "icon": "gate"},
		{"id": "night_shift", "name": "Night Shift", "blurb": "Reach Endless wave 40.", "icon": "clock"},
		{"id": "unending_hill", "name": "Unending Hill", "blurb": "Reach Endless wave 50.", "icon": "hill"},
		{"id": "gourd_season", "name": "Gourd Season", "blurb": "Pop a monster with a carved gourd.", "icon": "gourd"},
		{"id": "salt_and_circle", "name": "Salt and Circle", "blurb": "Trigger a Potting Shed trap.", "icon": "salt"},
		{"id": "daily_devotee", "name": "Daily Devotee", "blurb": "Clear a Daily Challenge.", "icon": "daily"},
		{"id": "weekly_encore", "name": "Weekly Encore", "blurb": "Clear a Weekly Challenge.", "icon": "weekly"},
		{"id": "palette_debut", "name": "Palette Debut", "blurb": "Unlock any alternate defender palette.", "icon": "palette"},
	]


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in catalog():
		out.append(str(row["id"]))
	return out


static func entry(id: String) -> Dictionary:
	for row in catalog():
		if str(row["id"]) == id:
			return row
	return {}


static func display_name(id: String) -> String:
	return str(entry(id).get("name", id))


static func load_state() -> Dictionary:
	var empty := {"schema": SCHEMA_VERSION, "unlocked": [], "dates": {}}
	if not FileAccess.file_exists(store_path):
		return empty
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return empty
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return empty
	var data: Dictionary = parsed
	var unlocked: Array[String] = []
	for item in data.get("unlocked", []):
		var id := str(item)
		if ids().has(id) and not unlocked.has(id):
			unlocked.append(id)
	var dates: Dictionary = data.get("dates", {}) if typeof(data.get("dates", {})) == TYPE_DICTIONARY else {}
	return {"schema": SCHEMA_VERSION, "unlocked": unlocked, "dates": dates}


static func is_unlocked(id: String) -> bool:
	return load_state()["unlocked"].has(id)


static func unlocked_ids() -> Array[String]:
	var out: Array[String] = []
	for id in load_state()["unlocked"]:
		out.append(str(id))
	return out


static func unlock(id: String) -> bool:
	if not ids().has(id):
		return false
	var state := load_state()
	if state["unlocked"].has(id):
		return false
	state["unlocked"].append(id)
	var dates: Dictionary = state["dates"]
	dates[id] = _today()
	state["dates"] = dates
	_write(state)
	return true


static func clear() -> void:
	_write({"schema": SCHEMA_VERSION, "unlocked": [], "dates": {}})


## Inspect a live or finished run and unlock every badge whose trigger is met.
## Returns the ids that were newly earned this call.
static func consider_run(sim, summary: Dictionary = {}) -> Array[String]:
	var newly: Array[String] = []
	if sim == null:
		return newly
	var snap := snapshot_from_sim(sim, summary)
	for id in _triggers(snap):
		if unlock(id):
			newly.append(id)
	return newly


static func snapshot_from_sim(sim, summary: Dictionary = {}) -> Dictionary:
	var kills := int(summary.get("kills", sim.kills))
	var crits := int(summary.get("crits", 0))
	var weapon_kills := {}
	var bosses := 0
	var bishop := 0
	if sim.players != null:
		for player in sim.players:
			crits = maxi(crits, 0) + (0 if summary.has("crits") else int(player.stat_crits))
			bosses += int(player.stat_kills_colossus)
			weapon_kills["chandelier"] = int(weapon_kills.get("chandelier", 0)) + int(player.stat_weapon_kills.get("chandelier", 0))
			weapon_kills["phonograph"] = int(weapon_kills.get("phonograph", 0)) + int(player.stat_weapon_kills.get("phonograph", 0))
			weapon_kills["toaster"] = int(weapon_kills.get("toaster", 0)) + int(player.stat_weapon_kills.get("toaster", 0))
	if summary.has("crits"):
		crits = int(summary.get("crits", 0))
	var wave := int(summary.get("wave", sim.wave_reached() if sim.has_method("wave_reached") else sim.reached_wave()))
	var won := bool(summary.get("won", sim.phase == GameSimulation.Phase.WON))
	var mutators: Array = []
	for id in sim.mutators:
		mutators.append(str(id))
	for id in sim.challenge_mutators:
		mutators.append(str(id))
	return {
		"kills": kills,
		"crits": crits,
		"wave": wave,
		"won": won,
		"house_hp": float(sim.house_hp),
		"house_max": float(sim.house_max()),
		"waves_cleared": int(sim.waves_cleared()),
		"bosses": bosses,
		"bishop": bishop,
		"bosses_this_wave": int(sim.feat_bosses_this_wave),
		"weapon_kills": weapon_kills,
		"trap_kills": int(sim.feat_trap_kills),
		"trap_triggers": int(sim.feat_trap_triggers),
		"mutators": mutators,
		"run_mode": str(sim.run_mode),
		"endless": EndlessMode.is_active(sim) or wave >= 31,
		"stage_id": str(sim.stage_id),
	}


static func _triggers(snap: Dictionary) -> Array[String]:
	var hit: Array[String] = []
	if int(snap.get("kills", 0)) >= 1:
		hit.append("first_blood")
	if int(snap.get("kills", 0)) >= 100:
		hit.append("hundred_graves")
	if int(snap.get("crits", 0)) >= 25:
		hit.append("headhunter")
	if int(snap.get("waves_cleared", 0)) >= 10 and float(snap.get("house_hp", 0.0)) >= float(snap.get("house_max", 1.0)) - 0.5:
		hit.append("untouched_porch")
	if int(snap.get("bosses", 0)) >= 1:
		hit.append("colossus_down")
	if str(snap.get("stage_id", "")) == "cemetery" and int(snap.get("bosses", 0)) >= 1:
		hit.append("choir_dismissed")
	if int(snap.get("bosses_this_wave", 0)) >= 2:
		hit.append("double_feature")
	var weapons: Dictionary = snap.get("weapon_kills", {})
	if int(weapons.get("chandelier", 0)) >= 1:
		hit.append("wax_museum")
	if int(weapons.get("phonograph", 0)) >= 1:
		hit.append("broken_record")
	if int(weapons.get("toaster", 0)) >= 1:
		hit.append("toast_of_the_town")
	var mutators: Array = snap.get("mutators", [])
	var won_thirty := bool(snap.get("won", false)) or int(snap.get("wave", 0)) >= 30 and int(snap.get("waves_cleared", 0)) >= 30
	if won_thirty and mutators.size() >= 1:
		hit.append("blood_moon_rising")
	if won_thirty and mutators.size() >= 3:
		hit.append("harvest_moon")
	if bool(snap.get("endless", false)) and int(snap.get("wave", 0)) >= 31:
		hit.append("past_the_gate")
	if bool(snap.get("endless", false)) and int(snap.get("wave", 0)) >= 40:
		hit.append("night_shift")
	if bool(snap.get("endless", false)) and int(snap.get("wave", 0)) >= 50:
		hit.append("unending_hill")
	if int(snap.get("trap_kills", 0)) >= 1:
		hit.append("gourd_season")
	if int(snap.get("trap_triggers", 0)) >= 1:
		hit.append("salt_and_circle")
	if str(snap.get("run_mode", "")) == ChallengeRuns.DAILY and won_thirty:
		hit.append("daily_devotee")
	if str(snap.get("run_mode", "")) == ChallengeRuns.WEEKLY and won_thirty:
		hit.append("weekly_encore")
	return hit


static func _today() -> String:
	var date := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(date.year), int(date.month), int(date.day)]


static func _write(state: Dictionary) -> void:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state, "\t"))
