extends RefCounted
class_name IssueLedger

## Per-run comic Issue ledger. Reads PlayerState / GameSimulation without
## writing back into the match.

const Rank := preload("res://scripts/comic_killcam/issue_rank.gd")
const BOSS_IDS: Array[String] = ["grave_colossus", "choirless_bishop"]

var run: Dictionary = {}


func _init() -> void:
	reset_run()


static func empty_run() -> Dictionary:
	return {
		"weapon_kills": {},
		"weapon_shots": {},
		"weapon_hits": {},
		"weapon_damage": {},
		"shots": 0,
		"hits": 0,
		"kills": 0,
		"best_streak": 0,
		"streak": 0,
		"boss_defeats": 0,
		"waves_survived": 0,
		"souls": 0,
		"won": false,
		"mvp_weapon": "",
		"accuracy": 0.0,
		"rank_score": 0,
		"rank_grade": "C",
	}


func reset_run() -> void:
	run = empty_run()


func begin_run() -> void:
	reset_run()


func record_shot(weapon_id: String, count: int = 1) -> void:
	var n := maxi(count, 0)
	run["shots"] = int(run["shots"]) + n
	_add_count(run["weapon_shots"], weapon_id, n)


func record_hit(weapon_id: String, count: int = 1) -> void:
	var n := maxi(count, 0)
	run["hits"] = int(run["hits"]) + n
	_add_count(run["weapon_hits"], weapon_id, n)


func record_damage(amount: float, weapon_id: String = "") -> void:
	if weapon_id == "":
		return
	var bag: Dictionary = run["weapon_damage"]
	bag[weapon_id] = float(bag.get(weapon_id, 0.0)) + maxf(amount, 0.0)


func record_kill(weapon_id: String = "", is_boss: bool = false) -> void:
	run["kills"] = int(run["kills"]) + 1
	if weapon_id != "":
		_add_count(run["weapon_kills"], weapon_id, 1)
	if is_boss:
		run["boss_defeats"] = int(run["boss_defeats"]) + 1
	run["streak"] = int(run["streak"]) + 1
	if int(run["streak"]) > int(run["best_streak"]):
		run["best_streak"] = int(run["streak"])


func break_streak() -> void:
	run["streak"] = 0


func record_souls(amount: int) -> void:
	run["souls"] = int(run["souls"]) + maxi(amount, 0)


func record_wave(wave: int) -> void:
	run["waves_survived"] = maxi(int(run["waves_survived"]), maxi(wave, 0))


func ingest_player(player: PlayerState, sim: GameSimulation = null) -> void:
	if player == null:
		return
	run["shots"] = maxi(player.stat_shots, 0)
	run["hits"] = maxi(player.stat_hits, 0)
	run["kills"] = maxi(player.stat_kills, 0)
	run["best_streak"] = maxi(player.stat_best_streak, 0)
	run["streak"] = maxi(player.stat_streak, 0)
	run["souls"] = maxi(player.stat_coins_earned, 0)
	run["weapon_kills"] = _copy_int_map(player.stat_weapon_kills)
	run["weapon_damage"] = _copy_float_map(player.stat_weapon_damage)
	run["boss_defeats"] = maxi(player.stat_kills_colossus, 0)
	if sim != null:
		var won := sim.phase == GameSimulation.Phase.WON
		run["won"] = won
		run["waves_survived"] = sim.waves_cleared() if won else sim.wave_reached()


func ingest_sim(sim: GameSimulation, player_id: int = -1) -> void:
	if sim == null or sim.players.is_empty():
		return
	var player: PlayerState = sim.players[0]
	if player_id >= 0:
		var found := sim.player_by_id(player_id)
		if found != null:
			player = found
	ingest_player(player, sim)


func snapshot(db: ContentDB = null) -> Dictionary:
	var copy := _clone_run(run)
	copy["accuracy"] = Rank.accuracy_of(int(copy["hits"]), int(copy["shots"]))
	copy["mvp_weapon"] = Rank.mvp_weapon(
		copy.get("weapon_kills", {}),
		copy.get("weapon_damage", {}),
		copy.get("weapon_hits", {})
	)
	copy["mvp_weapon_name"] = Rank.weapon_display_name(str(copy["mvp_weapon"]), db)
	copy["rank_score"] = Rank.score_for(copy)
	copy["rank_grade"] = Rank.grade_for_score(int(copy["rank_score"]))
	copy["accuracy_pct"] = int(round(float(copy["accuracy"]) * 100.0))
	copy["longest_killstreak"] = int(copy["best_streak"])
	copy["total_kills"] = int(copy["kills"])
	copy["souls_earned"] = int(copy["souls"])
	return copy


func finish_run(won: bool = false, db: ContentDB = null) -> Dictionary:
	run["won"] = won or bool(run.get("won", false))
	return snapshot(db)


func seed_s_plus(db: ContentDB = null) -> Dictionary:
	## Sample night used by QA captures. Grades S+.
	begin_run()
	record_shot("rifle", 90)
	record_hit("rifle", 87)
	record_shot("revolver", 20)
	record_hit("revolver", 19)
	record_damage(2860.0, "rifle")
	record_damage(740.0, "revolver")
	for _i in 96:
		record_kill("rifle")
	for _i in 30:
		record_kill("revolver")
	record_kill("rifle", true)
	record_kill("rifle", true)
	record_souls(286)
	record_wave(30)
	return finish_run(true, db)


static func is_boss_type(type_id: String, db: ContentDB = null) -> bool:
	if type_id in BOSS_IDS:
		return true
	if db != null and db.enemies.has(type_id):
		var data: EnemyData = db.enemies[type_id]
		return data != null and data.is_boss
	return false


func _add_count(bag: Dictionary, key: String, amount: int) -> void:
	if key == "" or amount == 0:
		return
	bag[key] = int(bag.get(key, 0)) + amount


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


func _clone_run(source: Dictionary) -> Dictionary:
	var copy := empty_run()
	copy["weapon_kills"] = _copy_int_map(source.get("weapon_kills", {}))
	copy["weapon_shots"] = _copy_int_map(source.get("weapon_shots", {}))
	copy["weapon_hits"] = _copy_int_map(source.get("weapon_hits", {}))
	copy["weapon_damage"] = _copy_float_map(source.get("weapon_damage", {}))
	copy["shots"] = int(source.get("shots", 0))
	copy["hits"] = int(source.get("hits", 0))
	copy["kills"] = int(source.get("kills", 0))
	copy["best_streak"] = int(source.get("best_streak", 0))
	copy["streak"] = int(source.get("streak", 0))
	copy["boss_defeats"] = int(source.get("boss_defeats", 0))
	copy["waves_survived"] = int(source.get("waves_survived", 0))
	copy["souls"] = int(source.get("souls", 0))
	copy["won"] = bool(source.get("won", false))
	copy["mvp_weapon"] = str(source.get("mvp_weapon", ""))
	return copy
