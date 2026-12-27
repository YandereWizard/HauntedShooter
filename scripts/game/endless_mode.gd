extends RefCounted
class_name EndlessMode

## Endless Survival. Classic nights still win at wave 30. Endless keeps the
## authored tables through that finale, then writes later waves from smooth
## HP, speed, spawn-budget, and payout curves. Mini-bosses land every five
## waves after 30; dual bosses land every ten.

const MODE := "endless"
const CLASSIC_WAVES := 30
const SHOP_EVERY := 5
const LEADERBOARD_PATH := "user://endless_leaderboard.json"
const LEADERBOARD_CAP := 10
const SCHEMA_VERSION := 1

## Tests point this at a scratch file so a suite cannot clobber a real board.
static var store_path := LEADERBOARD_PATH

const BASE_HEALTH := 1.54
const BASE_SPEED := 1.10
const BASE_INTERVAL := 0.26
const BASE_BUDGET := 47
const BASE_XP := 1.1185
const BASE_COINS := 1.1412
const SPEED_CAP := 1.92
const INTERVAL_FLOOR := 0.13
const LIVE_CAP_FLOOR := 13
const LIVE_CAP_CEILING := 22


static func is_mode(mode: String) -> bool:
	return str(mode).strip_edges() == MODE


static func is_active(sim) -> bool:
	if sim == null:
		return false
	return bool(sim.get("endless_active")) or is_mode(str(sim.get("run_mode")))


static func authored_count(sim) -> int:
	if sim == null:
		return CLASSIC_WAVES
	var authored := int(sim.get("authored_wave_count"))
	if authored > 0:
		return authored
	if sim.waves != null:
		return maxi(sim.waves.size(), 1)
	return CLASSIC_WAVES


static func shop_after(cleared: int) -> bool:
	return cleared > 0 and cleared % SHOP_EVERY == 0


static func extra_waves(wave: int) -> int:
	return maxi(wave - CLASSIC_WAVES, 0)


## Smooth HP curve past the finale. Wave 30 stays 1.54; later waves climb
## without a step discontinuity.
static func health_scale(wave: int) -> float:
	var extra := float(extra_waves(wave))
	if extra <= 0.0:
		var index := clampi(wave, 1, RunRules.HEALTH_SCALE.size()) - 1
		return RunRules.HEALTH_SCALE[index]
	var curve := 1.0 + 0.048 * extra + 0.00115 * extra * extra
	return BASE_HEALTH * curve


static func speed_scale(wave: int) -> float:
	var extra := float(extra_waves(wave))
	if extra <= 0.0:
		return 1.0 if wave <= 20 else minf(1.0 + 0.01 * float(wave - 20), BASE_SPEED)
	return minf(BASE_SPEED + 0.011 * extra + 0.00018 * extra * extra, SPEED_CAP)


static func spawn_interval(wave: int) -> float:
	var extra := float(extra_waves(wave))
	if extra <= 0.0:
		return BASE_INTERVAL
	return maxf(BASE_INTERVAL - 0.0024 * extra, INTERVAL_FLOOR)


static func spawn_budget(wave: int) -> int:
	var extra := extra_waves(wave)
	if extra <= 0:
		return BASE_BUDGET
	return BASE_BUDGET + int(round(1.35 * float(extra) + 0.035 * float(extra * extra)))


static func xp_mult(wave: int) -> float:
	var extra := float(extra_waves(wave))
	if extra <= 0.0:
		return BASE_XP
	return BASE_XP + 0.028 * extra + 0.0004 * extra * extra


static func coin_mult(wave: int) -> float:
	var extra := float(extra_waves(wave))
	if extra <= 0.0:
		return BASE_COINS
	return BASE_COINS + 0.032 * extra + 0.0005 * extra * extra


static func live_cap(wave: int) -> int:
	var extra := extra_waves(wave)
	if extra <= 0:
		return LIVE_CAP_FLOOR
	return clampi(LIVE_CAP_FLOOR + int(floor(float(extra) / 4.0)), LIVE_CAP_FLOOR, LIVE_CAP_CEILING)


static func is_mini_boss_wave(wave: int) -> bool:
	return wave > CLASSIC_WAVES and wave % 5 == 0 and wave % 10 != 0


static func is_dual_boss_wave(wave: int) -> bool:
	return wave > CLASSIC_WAVES and wave % 10 == 0


static func boss_id_for_stage(stage_id: String) -> String:
	return "choirless_bishop" if str(stage_id) == "cemetery" else "grave_colossus"


static func second_boss_id(stage_id: String) -> String:
	return "grave_colossus" if str(stage_id) == "cemetery" else "choirless_bishop"


## Endless XP keeps climbing after the authored 24-step curve so a long night
## still levels. Classic runs never call this because they stop at 24.
static func step_cost(step_index: int, players: int) -> int:
	if step_index < RunRules.XP_STEPS.size():
		return RunRules.step_cost(step_index, players)
	var extra := step_index - RunRules.XP_STEPS.size() + 1
	var base := 1080 + extra * 70 + extra * extra * 4
	return base * RunRules.count_tenths(players)


static func xp_to_reach(progression: ProgressionData, target_level: int, players: int = 1) -> float:
	if progression == null:
		return INF
	if target_level <= 1:
		return 0.0
	var authored := progression.xp_to_reach(target_level)
	if not is_inf(authored):
		return authored
	var total := 0.0
	var last_authored := progression.level_xp.size() + 1
	if last_authored > 1:
		total = progression.xp_to_reach(last_authored)
	for level in range(last_authored + 1, target_level + 1):
		total += float(step_cost(level - 2, players))
	return total


static func generate_wave(wave_number: int, stage_id: String, finale: WaveData = null) -> WaveData:
	var wave := WaveData.new()
	var budget := spawn_budget(wave_number)
	var boss := boss_id_for_stage(stage_id)
	var dual := is_dual_boss_wave(wave_number)
	var mini := is_mini_boss_wave(wave_number)
	var ids := PackedStringArray()
	var counts := PackedInt32Array()
	var reserved := 0
	if dual:
		ids.append(boss)
		counts.append(1)
		ids.append(second_boss_id(stage_id))
		counts.append(1)
		reserved = 2
	elif mini:
		ids.append(boss)
		counts.append(1)
		reserved = 1
	var remaining := maxi(budget - reserved, 8)
	var mix := _roster_mix(wave_number, remaining, finale)
	for type_id in mix.keys():
		var count := int(mix[type_id])
		if count <= 0:
			continue
		ids.append(str(type_id))
		counts.append(count)
	wave.enemy_ids = ids
	wave.enemy_counts = counts
	wave.spawn_interval = spawn_interval(wave_number)
	wave.health_scale = health_scale(wave_number)
	wave.speed_scale = speed_scale(wave_number)
	wave.xp_mult = xp_mult(wave_number)
	wave.coin_mult = coin_mult(wave_number)
	wave.live_cap = live_cap(wave_number)
	if dual:
		wave.lead_with = boss
		wave.set_piece = "dual_boss"
	elif mini:
		wave.lead_with = boss
		wave.set_piece = "mini_boss"
	else:
		wave.lead_with = ""
		wave.set_piece = "endless"
	return wave


static func ensure_wave(sim, wave_number: int) -> void:
	if sim == null or wave_number <= 0:
		return
	var authored := authored_count(sim)
	if wave_number <= authored:
		return
	while sim.waves.size() < wave_number:
		var next_number: int = sim.waves.size() + 1
		var finale: WaveData = null
		if authored > 0 and sim.waves.size() >= authored:
			finale = sim.waves[authored - 1]
		elif not sim.waves.is_empty():
			finale = sim.waves[sim.waves.size() - 1]
		sim.waves.append(generate_wave(next_number, str(sim.stage_id), finale))


static func prepare_next(sim) -> void:
	if sim == null or not is_active(sim):
		return
	ensure_wave(sim, int(sim.wave_index) + 6)


static func ensure_current(sim) -> void:
	if sim == null or not is_active(sim):
		return
	ensure_wave(sim, int(sim.wave_index) + 1)


static func hud_caption(sim) -> String:
	if sim == null:
		return "Wave 1 / 30"
	var shown := int(sim.wave_index) + 1
	if is_active(sim):
		return "Wave %d  ·  Endless" % shown
	var total := authored_count(sim)
	return "Wave %d / %d" % [mini(shown, total), total]


static func run_score(wave: int, kills: int, crits: int, house_hp: float) -> int:
	var base := maxi(kills, 0) * 12 + maxi(wave, 0) * 90 + maxi(crits, 0) * 18 + int(round(maxf(house_hp, 0.0))) * 3
	var extra := extra_waves(wave)
	var bonus := 1.0 + 0.04 * float(extra)
	return int(round(float(base) * bonus))


static func record_run(run: Dictionary) -> Dictionary:
	var board := load_board()
	var entry := {
		"wave": maxi(int(run.get("wave", 0)), 0),
		"score": maxi(int(run.get("score", 0)), 0),
		"kills": maxi(int(run.get("kills", 0)), 0),
		"defender": str(run.get("defender", "Defender")),
		"weapon": str(run.get("weapon", "starter_pistol")),
		"date": str(run.get("date", _today())),
		"stage": str(run.get("stage", "northgate")),
	}
	var rows: Array = board.get("runs", [])
	rows.append(entry)
	rows.sort_custom(func(a, b) -> bool:
		if int(a.get("wave", 0)) == int(b.get("wave", 0)):
			return int(a.get("score", 0)) > int(b.get("score", 0))
		return int(a.get("wave", 0)) > int(b.get("wave", 0))
	)
	if rows.size() > LEADERBOARD_CAP:
		rows = rows.slice(0, LEADERBOARD_CAP)
	board["runs"] = rows
	board["best_wave"] = int(rows[0].get("wave", 0)) if not rows.is_empty() else 0
	board["best_score"] = _best_score(rows)
	_write_board(board)
	return board


static func load_board() -> Dictionary:
	var empty := {"schema": SCHEMA_VERSION, "runs": [], "best_wave": 0, "best_score": 0}
	if not FileAccess.file_exists(store_path):
		return empty
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return empty
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return empty
	var data: Dictionary = parsed
	var rows: Array = []
	for item in data.get("runs", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		rows.append({
			"wave": maxi(int(item.get("wave", 0)), 0),
			"score": maxi(int(item.get("score", 0)), 0),
			"kills": maxi(int(item.get("kills", 0)), 0),
			"defender": str(item.get("defender", "Defender")),
			"weapon": str(item.get("weapon", "")),
			"date": str(item.get("date", "")),
			"stage": str(item.get("stage", "northgate")),
		})
	return {
		"schema": SCHEMA_VERSION,
		"runs": rows,
		"best_wave": maxi(int(data.get("best_wave", 0)), 0),
		"best_score": maxi(int(data.get("best_score", 0)), 0),
	}


static func clear_board() -> void:
	_write_board({"schema": SCHEMA_VERSION, "runs": [], "best_wave": 0, "best_score": 0})


static func _roster_mix(wave_number: int, remaining: int, finale: WaveData) -> Dictionary:
	var weights := {
		"regular_zombie": 8,
		"heavy_zombie": 18,
		"fast_skeleton": 14,
		"banshee": 6,
		"coffin_bearer": 5,
		"crawler": 6,
		"ghoul": 5,
		"troll": 3,
		"grave_brute": 4,
		"rindwalker": 5,
	}
	if finale != null:
		for i in finale.enemy_ids.size():
			var type_id := str(finale.enemy_ids[i])
			if type_id == "grave_colossus" or type_id == "choirless_bishop":
				continue
			var count := int(finale.enemy_counts[i]) if i < finale.enemy_counts.size() else 0
			if count > 0:
				weights[type_id] = maxi(int(weights.get(type_id, 1)), count)
	var extra := extra_waves(wave_number)
	weights["heavy_zombie"] = int(weights["heavy_zombie"]) + extra / 3
	weights["fast_skeleton"] = int(weights["fast_skeleton"]) + extra / 4
	weights["rindwalker"] = int(weights["rindwalker"]) + extra / 6
	var total_weight := 0
	for key in weights.keys():
		total_weight += int(weights[key])
	total_weight = maxi(total_weight, 1)
	var mix := {}
	var assigned := 0
	var keys: Array = weights.keys()
	keys.sort()
	for i in keys.size():
		var type_id := str(keys[i])
		var share := remaining - assigned if i == keys.size() - 1 else int(round(float(remaining) * float(weights[type_id]) / float(total_weight)))
		share = maxi(share, 0)
		mix[type_id] = share
		assigned += share
	if assigned < remaining:
		mix["heavy_zombie"] = int(mix.get("heavy_zombie", 0)) + (remaining - assigned)
	elif assigned > remaining:
		mix["regular_zombie"] = maxi(int(mix.get("regular_zombie", 0)) - (assigned - remaining), 0)
	return mix


static func _best_score(rows: Array) -> int:
	var best := 0
	for row in rows:
		best = maxi(best, int(row.get("score", 0)))
	return best


static func _today() -> String:
	var date := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(date.year), int(date.month), int(date.day)]


static func _write_board(board: Dictionary) -> void:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(board, "\t"))
