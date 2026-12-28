extends RefCounted
class_name RunStatsTracker

## Persistent + per-run combat ledger. Reads PlayerState / GameSimulation
## without writing back into the match. Tests point [member store_path] at a
## scratch file so a suite cannot clobber a real save.

const PATH := "user://codex_stats.json"
const TYPE_FIELDS := {
	"regular_zombie": "stat_kills_regular",
	"fast_skeleton": "stat_kills_skeleton",
	"heavy_zombie": "stat_kills_heavy",
	"crawler": "stat_kills_crawler",
	"ghoul": "stat_kills_ghoul",
	"banshee": "stat_kills_banshee",
	"rindwalker": "stat_kills_rindwalker",
	"troll": "stat_kills_troll",
	"coffin_bearer": "stat_kills_coffin",
	"grave_brute": "stat_kills_brute",
	"grave_colossus": "stat_kills_colossus",
	"lantern_wisp": "stat_kills_wisp",
	"gargoyle_brute": "stat_kills_gargoyle",
}
const BOSS_IDS: Array[String] = ["grave_colossus", "choirless_bishop"]

## Tests override this so a suite cannot clobber a real save.
static var store_path := PATH

var run: Dictionary = {}
var lifetime: Dictionary = {}
var _run_open := false


func _init() -> void:
	reset_run()
	lifetime = empty_lifetime()
	load_persistent()


static func empty_run() -> Dictionary:
	return {
		"weapon_kills": {},
		"weapon_shots": {},
		"weapon_hits": {},
		"weapon_damage": {},
		"shots": 0,
		"hits": 0,
		"damage": 0.0,
		"streak": 0,
		"best_streak": 0,
		"enemy_kills": {},
		"boss_defeats": 0,
		"waves_survived": 0,
		"gold_earned": 0,
		"won": false,
		"favorite_weapon": "",
	}


static func empty_lifetime() -> Dictionary:
	return {
		"runs": 0,
		"wins": 0,
		"lifetime_kills": {},
		"lifetime_weapon_kills": {},
		"discovered": [],
		"best_wave": 0,
		"best_kills": 0,
		"best_gold": 0,
		"best_streak": 0,
		"best_accuracy": 0.0,
		"best_damage": 0.0,
		"best_bosses": 0,
		"last_run": {},
	}


static func accuracy_of(hits: int, shots: int) -> float:
	if shots <= 0:
		return 0.0
	return clampf(float(hits) / float(shots), 0.0, 1.0)


static func grade_for(accuracy: float, shots: int) -> String:
	if shots <= 0:
		return "C"
	if accuracy >= 0.90:
		return "S"
	if accuracy >= 0.75:
		return "A"
	if accuracy >= 0.55:
		return "B"
	return "C"


func reset_run() -> void:
	run = empty_run()
	_run_open = false


func begin_run() -> void:
	reset_run()
	_run_open = true


func record_shot(weapon_id: String, count: int = 1) -> void:
	_ensure_run()
	var n := maxi(count, 0)
	run["shots"] = int(run["shots"]) + n
	_add_count(run["weapon_shots"], weapon_id, n)


func record_hit(weapon_id: String, count: int = 1) -> void:
	_ensure_run()
	var n := maxi(count, 0)
	run["hits"] = int(run["hits"]) + n
	_add_count(run["weapon_hits"], weapon_id, n)


func record_damage(amount: float, weapon_id: String = "") -> void:
	_ensure_run()
	var dealt := maxf(amount, 0.0)
	run["damage"] = float(run["damage"]) + dealt
	if weapon_id != "":
		var bag: Dictionary = run["weapon_damage"]
		bag[weapon_id] = float(bag.get(weapon_id, 0.0)) + dealt


func record_kill(type_id: String, weapon_id: String = "", is_boss: bool = false) -> void:
	_ensure_run()
	if type_id == "":
		return
	_add_count(run["enemy_kills"], type_id, 1)
	if weapon_id != "":
		_add_count(run["weapon_kills"], weapon_id, 1)
	var boss := is_boss or type_id in BOSS_IDS
	if boss:
		run["boss_defeats"] = int(run["boss_defeats"]) + 1
	run["streak"] = int(run["streak"]) + 1
	if int(run["streak"]) > int(run["best_streak"]):
		run["best_streak"] = int(run["streak"])
	_discover(type_id)


func break_streak() -> void:
	_ensure_run()
	run["streak"] = 0


func record_gold(amount: int) -> void:
	_ensure_run()
	run["gold_earned"] = int(run["gold_earned"]) + maxi(amount, 0)


func record_wave(wave: int) -> void:
	_ensure_run()
	run["waves_survived"] = maxi(int(run["waves_survived"]), maxi(wave, 0))


func accuracy() -> float:
	return accuracy_of(int(run.get("hits", 0)), int(run.get("shots", 0)))


func accuracy_grade() -> String:
	return grade_for(accuracy(), int(run.get("shots", 0)))


func favorite_weapon() -> String:
	return _best_weapon(run.get("weapon_kills", {}), run.get("weapon_damage", {}))


func mvp_weapon() -> String:
	return favorite_weapon()


func top_nemesis() -> String:
	var kills: Dictionary = run.get("enemy_kills", {})
	var best_id := ""
	var best_n := 0
	var ids: Array = kills.keys()
	ids.sort()
	for type_id in ids:
		var n := int(kills.get(type_id, 0))
		if n > best_n:
			best_n = n
			best_id = str(type_id)
		elif n == best_n and n > 0 and str(type_id) in BOSS_IDS and best_id not in BOSS_IDS:
			best_id = str(type_id)
	return best_id


func kill_count(type_id: String) -> int:
	return int(run.get("enemy_kills", {}).get(type_id, 0))


func lifetime_kills(type_id: String) -> int:
	return int(lifetime.get("lifetime_kills", {}).get(type_id, 0))


## Lifetime plus the open night. After [method finish_run] the night is already
## folded into lifetime, so this does not double-count.
func display_kills(type_id: String) -> int:
	var life := lifetime_kills(type_id)
	var current := kill_count(type_id)
	if _run_open:
		return life + current
	return maxi(life, current)


func is_discovered(type_id: String) -> bool:
	var found: Array = lifetime.get("discovered", [])
	return type_id in found or lifetime_kills(type_id) > 0 or kill_count(type_id) > 0


func discovered_ids() -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for type_id in lifetime.get("discovered", []):
		var id := str(type_id)
		if id != "" and not seen.has(id):
			seen[id] = true
			out.append(id)
	for type_id in lifetime.get("lifetime_kills", {}).keys():
		var id := str(type_id)
		if lifetime_kills(id) > 0 and not seen.has(id):
			seen[id] = true
			out.append(id)
	for type_id in run.get("enemy_kills", {}).keys():
		var id := str(type_id)
		if kill_count(id) > 0 and not seen.has(id):
			seen[id] = true
			out.append(id)
	out.sort()
	return out


## Replace the open run with a read-only snapshot of one defender.
## Bishop kills live on [member PlayerState.stat_kills_colossus] in the sim,
## so a Chapel night credits The Choirless Bishop instead of the Colossus.
func ingest_player(player: PlayerState, sim: GameSimulation = null) -> void:
	if player == null:
		return
	_ensure_run()
	run["shots"] = maxi(player.stat_shots, 0)
	run["hits"] = maxi(player.stat_hits, 0)
	run["damage"] = maxf(player.stat_damage, 0.0)
	run["best_streak"] = maxi(player.stat_best_streak, 0)
	run["streak"] = maxi(player.stat_streak, 0)
	run["gold_earned"] = maxi(player.stat_coins_earned, 0)
	run["weapon_kills"] = _copy_int_map(player.stat_weapon_kills)
	run["weapon_damage"] = _copy_float_map(player.stat_weapon_damage)
	var enemy_kills := {}
	for type_id in TYPE_FIELDS.keys():
		var field := str(TYPE_FIELDS[type_id])
		var n := int(player.get(field))
		if n > 0:
			enemy_kills[str(type_id)] = n
			_discover(str(type_id))
	var boss_kills := int(player.stat_kills_colossus)
	if sim != null and str(sim.stage_id) == "cemetery" and boss_kills > 0:
		enemy_kills.erase("grave_colossus")
		enemy_kills["choirless_bishop"] = boss_kills
		_discover("choirless_bishop")
	run["enemy_kills"] = enemy_kills
	run["boss_defeats"] = boss_kills
	if sim != null:
		var won := sim.phase == GameSimulation.Phase.WON
		run["won"] = won
		run["waves_survived"] = sim.waves_cleared() if won else sim.wave_reached()
	run["favorite_weapon"] = favorite_weapon()


func ingest_sim(sim: GameSimulation, player_id: int = -1) -> void:
	if sim == null or sim.players.is_empty():
		return
	var player: PlayerState = sim.players[0]
	if player_id >= 0:
		var found := sim.player_by_id(player_id)
		if found != null:
			player = found
	ingest_player(player, sim)


func snapshot_run() -> Dictionary:
	var copy := _clone_run(run)
	copy["favorite_weapon"] = favorite_weapon()
	copy["accuracy"] = accuracy()
	copy["accuracy_grade"] = accuracy_grade()
	copy["mvp_weapon"] = mvp_weapon()
	copy["top_nemesis"] = top_nemesis()
	copy["kills"] = _sum_counts(copy.get("enemy_kills", {}))
	return copy


func finish_run(won: bool = false) -> Dictionary:
	_ensure_run()
	run["won"] = won or bool(run.get("won", false))
	run["favorite_weapon"] = favorite_weapon()
	var summary := snapshot_run()
	var prior := lifetime.duplicate(true)
	lifetime["runs"] = int(lifetime.get("runs", 0)) + 1
	if bool(summary.get("won", false)):
		lifetime["wins"] = int(lifetime.get("wins", 0)) + 1
	_merge_lifetime_kills(summary.get("enemy_kills", {}))
	_merge_lifetime_weapons(summary.get("weapon_kills", {}))
	for type_id in summary.get("enemy_kills", {}).keys():
		if int(summary["enemy_kills"][type_id]) > 0:
			_discover(str(type_id))
	var kills := int(summary.get("kills", 0))
	var wave := int(summary.get("waves_survived", 0))
	var gold := int(summary.get("gold_earned", 0))
	var streak := int(summary.get("best_streak", 0))
	var acc := float(summary.get("accuracy", 0.0))
	var damage := float(summary.get("damage", 0.0))
	var bosses := int(summary.get("boss_defeats", 0))
	summary["new_wave"] = wave > int(prior.get("best_wave", 0))
	summary["new_kills"] = kills > int(prior.get("best_kills", 0))
	summary["new_gold"] = gold > int(prior.get("best_gold", 0))
	summary["new_streak"] = streak > int(prior.get("best_streak", 0))
	summary["new_accuracy"] = int(summary.get("shots", 0)) > 0 and acc > float(prior.get("best_accuracy", 0.0))
	summary["new_damage"] = damage > float(prior.get("best_damage", 0.0))
	summary["new_bosses"] = bosses > int(prior.get("best_bosses", 0))
	summary["personal_best"] = (
		bool(summary["new_wave"])
		or bool(summary["new_kills"])
		or bool(summary["new_gold"])
		or bool(summary["new_streak"])
		or bool(summary["new_accuracy"])
		or bool(summary["new_damage"])
		or bool(summary["new_bosses"])
	)
	lifetime["best_wave"] = maxi(wave, int(prior.get("best_wave", 0)))
	lifetime["best_kills"] = maxi(kills, int(prior.get("best_kills", 0)))
	lifetime["best_gold"] = maxi(gold, int(prior.get("best_gold", 0)))
	lifetime["best_streak"] = maxi(streak, int(prior.get("best_streak", 0)))
	lifetime["best_accuracy"] = maxf(acc, float(prior.get("best_accuracy", 0.0)))
	lifetime["best_damage"] = maxf(damage, float(prior.get("best_damage", 0.0)))
	lifetime["best_bosses"] = maxi(bosses, int(prior.get("best_bosses", 0)))
	lifetime["last_run"] = summary.duplicate(true)
	save_persistent()
	_run_open = false
	return summary


func to_dict() -> Dictionary:
	return {
		"run": _clone_run(run),
		"lifetime": lifetime.duplicate(true),
		"run_open": _run_open,
	}


func from_dict(data: Dictionary) -> void:
	if data.has("run") and data["run"] is Dictionary:
		run = _normalize_run(data["run"])
	else:
		run = empty_run()
	if data.has("lifetime") and data["lifetime"] is Dictionary:
		lifetime = _normalize_lifetime(data["lifetime"])
	else:
		lifetime = empty_lifetime()
	_run_open = bool(data.get("run_open", false))


func save_persistent() -> void:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		push_error("RunStatsTracker could not write %s" % store_path)
		return
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()


func load_persistent() -> void:
	if not FileAccess.file_exists(store_path):
		lifetime = empty_lifetime()
		return
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		lifetime = empty_lifetime()
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		from_dict(parsed)
	else:
		lifetime = empty_lifetime()


func clear_persistent() -> void:
	lifetime = empty_lifetime()
	reset_run()
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path) if store_path.begins_with("user://") else store_path)
	save_persistent()


func seed_demo() -> void:
	## Sample night used by QA captures. Does not write the save file.
	begin_run()
	record_shot("rifle", 80)
	record_hit("rifle", 74)
	record_shot("revolver", 20)
	record_hit("revolver", 16)
	record_damage(1860.0, "rifle")
	record_damage(640.0, "revolver")
	for _i in 18:
		record_kill("regular_zombie", "rifle")
	for _i in 9:
		record_kill("fast_skeleton", "rifle")
	for _i in 6:
		record_kill("heavy_zombie", "rifle")
	for _i in 4:
		record_kill("crawler", "rifle")
	for _i in 3:
		record_kill("ghoul", "rifle")
	for _i in 5:
		record_kill("banshee", "revolver")
	record_kill("rindwalker", "rifle")
	record_kill("rindwalker", "revolver")
	record_kill("troll", "rifle")
	record_kill("coffin_bearer", "rifle")
	record_kill("grave_brute", "rifle")
	record_kill("grave_colossus", "rifle", true)
	record_gold(214)
	record_wave(20)
	lifetime["best_wave"] = 16
	lifetime["best_kills"] = 40
	lifetime["best_gold"] = 180
	lifetime["best_streak"] = 12
	lifetime["best_accuracy"] = 0.81
	lifetime["best_damage"] = 1900.0
	lifetime["best_bosses"] = 0
	lifetime["runs"] = 4
	lifetime["wins"] = 1


func _ensure_run() -> void:
	if run.is_empty():
		run = empty_run()
	_run_open = true


func _discover(type_id: String) -> void:
	if type_id == "":
		return
	var found: Array = lifetime.get("discovered", [])
	if type_id in found:
		return
	found.append(type_id)
	lifetime["discovered"] = found


func _add_count(bag: Dictionary, key: String, amount: int) -> void:
	if key == "" or amount == 0:
		return
	bag[key] = int(bag.get(key, 0)) + amount


func _best_weapon(kills: Dictionary, damage: Dictionary) -> String:
	var best_id := ""
	var best_kills := -1
	var best_damage := -1.0
	var ids: Array = []
	for weapon_id in kills.keys():
		ids.append(str(weapon_id))
	for weapon_id in damage.keys():
		if str(weapon_id) not in ids:
			ids.append(str(weapon_id))
	ids.sort()
	for weapon_id in ids:
		var n := int(kills.get(weapon_id, 0))
		var dealt := float(damage.get(weapon_id, 0.0))
		if n > best_kills or (n == best_kills and dealt > best_damage):
			best_kills = n
			best_damage = dealt
			best_id = str(weapon_id)
	if best_kills <= 0 and best_damage <= 0.0:
		return ""
	return best_id


func _sum_counts(bag: Dictionary) -> int:
	var total := 0
	for key in bag.keys():
		total += int(bag[key])
	return total


func _copy_int_map(source: Dictionary) -> Dictionary:
	var out := {}
	for key in source.keys():
		out[str(key)] = int(source[key])
	return out


func _copy_float_map(source: Dictionary) -> Dictionary:
	var out := {}
	for key in source.keys():
		out[str(key)] = float(source[key])
	return out


func _merge_lifetime_kills(bag: Dictionary) -> void:
	var life: Dictionary = lifetime.get("lifetime_kills", {})
	for type_id in bag.keys():
		var id := str(type_id)
		life[id] = int(life.get(id, 0)) + int(bag[type_id])
	lifetime["lifetime_kills"] = life


func _merge_lifetime_weapons(bag: Dictionary) -> void:
	var life: Dictionary = lifetime.get("lifetime_weapon_kills", {})
	for weapon_id in bag.keys():
		var id := str(weapon_id)
		life[id] = int(life.get(id, 0)) + int(bag[weapon_id])
	lifetime["lifetime_weapon_kills"] = life


func _clone_run(source: Dictionary) -> Dictionary:
	var copy := empty_run()
	copy["weapon_kills"] = _copy_int_map(source.get("weapon_kills", {}))
	copy["weapon_shots"] = _copy_int_map(source.get("weapon_shots", {}))
	copy["weapon_hits"] = _copy_int_map(source.get("weapon_hits", {}))
	copy["weapon_damage"] = _copy_float_map(source.get("weapon_damage", {}))
	copy["shots"] = int(source.get("shots", 0))
	copy["hits"] = int(source.get("hits", 0))
	copy["damage"] = float(source.get("damage", 0.0))
	copy["streak"] = int(source.get("streak", 0))
	copy["best_streak"] = int(source.get("best_streak", 0))
	copy["enemy_kills"] = _copy_int_map(source.get("enemy_kills", {}))
	copy["boss_defeats"] = int(source.get("boss_defeats", 0))
	copy["waves_survived"] = int(source.get("waves_survived", 0))
	copy["gold_earned"] = int(source.get("gold_earned", 0))
	copy["won"] = bool(source.get("won", false))
	copy["favorite_weapon"] = str(source.get("favorite_weapon", ""))
	return copy


func _normalize_run(source: Dictionary) -> Dictionary:
	return _clone_run(source)


func _normalize_lifetime(source: Dictionary) -> Dictionary:
	var copy := empty_lifetime()
	copy["runs"] = int(source.get("runs", 0))
	copy["wins"] = int(source.get("wins", 0))
	copy["lifetime_kills"] = _copy_int_map(source.get("lifetime_kills", {}))
	copy["lifetime_weapon_kills"] = _copy_int_map(source.get("lifetime_weapon_kills", {}))
	var discovered: Array = []
	for type_id in source.get("discovered", []):
		var id := str(type_id)
		if id != "" and id not in discovered:
			discovered.append(id)
	copy["discovered"] = discovered
	copy["best_wave"] = int(source.get("best_wave", 0))
	copy["best_kills"] = int(source.get("best_kills", 0))
	copy["best_gold"] = int(source.get("best_gold", 0))
	copy["best_streak"] = int(source.get("best_streak", 0))
	copy["best_accuracy"] = float(source.get("best_accuracy", 0.0))
	copy["best_damage"] = float(source.get("best_damage", 0.0))
	copy["best_bosses"] = int(source.get("best_bosses", 0))
	if source.get("last_run", {}) is Dictionary:
		copy["last_run"] = source.get("last_run", {}).duplicate(true)
	return copy
