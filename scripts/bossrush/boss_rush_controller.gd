extends RefCounted
class_name BossRushController

## Five-stage comic boss gauntlet with split timers, perk drafts, crowns, medals,
## and Personal Best persistence at [code]user://boss_rush_records.json[/code].

const Catalog := preload("res://scripts/bossrush/boss_rush_catalog.gd")

const STORE := "user://boss_rush_records.json"
const STEP := 1.0 / 60.0

enum Phase { IDLE, FIGHTING, PERK_DRAFT, VICTORY, DEFEAT }

var store_path := STORE
var phase: Phase = Phase.IDLE
var stage_index := 0
var run_seed := 1
var elapsed := 0.0
var stage_elapsed := 0.0
var player_hp := 100.0
var player_max_hp := 100.0
var player_shield := 0.0
var boss_hp := 0.0
var boss_max_hp := 0.0
var hits_taken_stage := 0
var hits_taken_run := 0
var fire_cooldown := 0.0
var reload_left := 0.0
var ammo := 8
var mag_size := 8
var boss_attack_left := 0.0
var dash_iframes := 0.0
var dash_charges := 0

var fire_rate := 2.35
var reload_time := 1.70
var shot_damage := 18.0
var crit_chance := 0.08
var crit_mult := 1.75
var vampiric := 0.0

var splits: Array[float] = []
var stage_splits: Array[float] = []
var crowns: Array[bool] = []
var picked_perks: Array[String] = []
var draft: Array[Dictionary] = []
var last_medal := ""
var last_total := 0.0

var records: Dictionary = {}

var _rng := RandomNumberGenerator.new()
var _shot_serial := 0


func _init() -> void:
	_reset_loadout()
	records = empty_records()
	load_records()


static func empty_records() -> Dictionary:
	return {
		"version": 1,
		"pb_total": -1.0,
		"pb_splits": [],
		"best_medal": "",
		"best_crowns": [false, false, false, false, false],
		"runs_cleared": 0,
		"runs_started": 0,
	}


func begin_run(seed: int = 1) -> void:
	run_seed = seed if seed != 0 else 1
	_rng.seed = run_seed
	phase = Phase.FIGHTING
	stage_index = 0
	elapsed = 0.0
	stage_elapsed = 0.0
	hits_taken_run = 0
	splits.clear()
	stage_splits.clear()
	crowns.clear()
	picked_perks.clear()
	draft.clear()
	last_medal = ""
	last_total = 0.0
	_reset_loadout()
	_arm_boss()
	records["runs_started"] = int(records.get("runs_started", 0)) + 1
	save_records()


func tick(delta: float) -> void:
	if phase != Phase.FIGHTING:
		return
	var left := maxf(delta, 0.0)
	while left > 0.0 and phase == Phase.FIGHTING:
		var step := minf(STEP, left)
		_step_fight(step)
		left -= step


func note_player_hit(amount: float = -1.0) -> void:
	if phase != Phase.FIGHTING:
		return
	if dash_iframes > 0.0:
		return
	var dmg := amount if amount >= 0.0 else float(Catalog.boss_at(stage_index).get("attack", 10.0))
	if player_shield > 0.0:
		var soaked := minf(player_shield, dmg)
		player_shield -= soaked
		dmg -= soaked
	if dmg <= 0.0:
		hits_taken_stage += 1
		hits_taken_run += 1
		return
	player_hp = maxf(0.0, player_hp - dmg)
	hits_taken_stage += 1
	hits_taken_run += 1
	if player_hp <= 0.0:
		phase = Phase.DEFEAT


func fire_once() -> float:
	if phase != Phase.FIGHTING:
		return 0.0
	if reload_left > 0.0 or fire_cooldown > 0.0:
		return 0.0
	if ammo <= 0:
		_begin_reload()
		return 0.0
	ammo -= 1
	fire_cooldown = 1.0 / maxf(fire_rate, 0.2)
	_shot_serial += 1
	var dmg := shot_damage
	var crit := _rng.randf() < crit_chance
	if crit:
		dmg *= crit_mult
	boss_hp = maxf(0.0, boss_hp - dmg)
	if vampiric > 0.0:
		player_hp = minf(player_max_hp, player_hp + dmg * vampiric)
	if ammo <= 0:
		_begin_reload()
	if boss_hp <= 0.0:
		complete_current_boss()
	return dmg


func try_dash() -> bool:
	if phase != Phase.FIGHTING or dash_charges <= 0 or dash_iframes > 0.0:
		return false
	dash_charges -= 1
	dash_iframes = 0.55
	return true


func complete_current_boss() -> void:
	if phase != Phase.FIGHTING:
		return
	boss_hp = 0.0
	splits.append(elapsed)
	stage_splits.append(stage_elapsed)
	crowns.append(hits_taken_stage <= 0)
	if stage_index >= Catalog.STAGE_COUNT - 1:
		_finish_victory()
		return
	phase = Phase.PERK_DRAFT
	draft = roll_draft()


func roll_draft() -> Array[Dictionary]:
	var pool: Array[String] = Catalog.perk_ids()
	var offer: Array[Dictionary] = []
	var bag := pool.duplicate()
	while offer.size() < Catalog.DRAFT_SIZE and not bag.is_empty():
		var idx := _rng.randi_range(0, bag.size() - 1)
		var perk_id := str(bag[idx])
		bag.remove_at(idx)
		offer.append(Catalog.perk_by_id(perk_id))
	draft = offer
	return draft.duplicate(true)


func pick_perk(perk_id: String) -> bool:
	if phase != Phase.PERK_DRAFT:
		return false
	var found := false
	for card in draft:
		if str(card.get("id", "")) == perk_id:
			found = true
			break
	if not found:
		return false
	_apply_perk(perk_id)
	picked_perks.append(perk_id)
	draft.clear()
	stage_index += 1
	stage_elapsed = 0.0
	hits_taken_stage = 0
	phase = Phase.FIGHTING
	_arm_boss()
	return true


func fail_run() -> void:
	if phase == Phase.FIGHTING or phase == Phase.PERK_DRAFT:
		phase = Phase.DEFEAT


func current_boss() -> Dictionary:
	return Catalog.boss_at(stage_index)


func boss_id() -> String:
	return str(current_boss().get("id", ""))


func boss_name() -> String:
	return str(current_boss().get("name", ""))


func draft_cards() -> Array[Dictionary]:
	return draft.duplicate(true)


func has_personal_best() -> bool:
	return float(records.get("pb_total", -1.0)) > 0.0 and (records.get("pb_splits", []) as Array).size() == Catalog.STAGE_COUNT


func pb_stage_split(index: int) -> float:
	var rows: Array = records.get("pb_splits", [])
	if index < 0 or index >= rows.size():
		return -1.0
	return float(rows[index])


func split_delta(index: int) -> float:
	if index < 0 or index >= stage_splits.size():
		return 0.0
	var pb := pb_stage_split(index)
	if pb < 0.0:
		return 0.0
	return stage_splits[index] - pb


func split_tone(index: int) -> String:
	if index < 0 or index >= stage_splits.size():
		return "NONE"
	var pb := pb_stage_split(index)
	if pb < 0.0:
		return "NONE"
	if stage_splits[index] <= pb + 0.0001:
		return "GREEN"
	return "RED"


func live_split_tone() -> String:
	if phase != Phase.FIGHTING:
		return "NONE"
	var pb := pb_stage_split(stage_index)
	if pb < 0.0:
		return "NONE"
	if stage_elapsed <= pb + 0.0001:
		return "GREEN"
	return "RED"


func live_split_delta() -> float:
	var pb := pb_stage_split(stage_index)
	if pb < 0.0:
		return 0.0
	return stage_elapsed - pb


func crown_count() -> int:
	var n := 0
	for earned in crowns:
		if earned:
			n += 1
	return n


func medal_for_run(total_time: float, crowns_earned: int) -> String:
	var medal := Catalog.medal_for_time(total_time)
	if crowns_earned >= Catalog.STAGE_COUNT:
		medal = Catalog.upgrade_medal(medal)
	return medal


func format_time(seconds: float) -> String:
	var t := maxf(seconds, 0.0)
	var minutes := int(t / 60.0)
	var secs := t - float(minutes) * 60.0
	return "%d:%05.2f" % [minutes, secs]


func format_delta(delta: float) -> String:
	var sign := "-" if delta < 0.0 else "+"
	return "%s%.2f" % [sign, absf(delta)]


func snapshot() -> Dictionary:
	return {
		"phase": phase,
		"stage_index": stage_index,
		"boss_id": boss_id() if phase != Phase.IDLE else "",
		"elapsed": elapsed,
		"stage_elapsed": stage_elapsed,
		"player_hp": player_hp,
		"player_shield": player_shield,
		"boss_hp": boss_hp,
		"boss_max_hp": boss_max_hp,
		"splits": splits.duplicate(),
		"stage_splits": stage_splits.duplicate(),
		"crowns": crowns.duplicate(),
		"picked_perks": picked_perks.duplicate(),
		"draft": draft.duplicate(true),
		"medal": last_medal,
		"hits_taken_run": hits_taken_run,
		"fire_rate": fire_rate,
		"reload_time": reload_time,
		"crit_chance": crit_chance,
		"vampiric": vampiric,
		"dash_charges": dash_charges,
	}


func load_records() -> Dictionary:
	records = empty_records()
	if not FileAccess.file_exists(store_path):
		return records.duplicate(true)
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return records.duplicate(true)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return records.duplicate(true)
	var data: Dictionary = parsed
	records["version"] = int(data.get("version", 1))
	records["pb_total"] = float(data.get("pb_total", -1.0))
	records["best_medal"] = str(data.get("best_medal", ""))
	records["runs_cleared"] = int(data.get("runs_cleared", 0))
	records["runs_started"] = int(data.get("runs_started", 0))
	records["pb_splits"] = _float_array(data.get("pb_splits", []))
	records["best_crowns"] = _bool_array(data.get("best_crowns", []))
	return records.duplicate(true)


func save_records() -> bool:
	var payload := {
		"version": 1,
		"pb_total": float(records.get("pb_total", -1.0)),
		"pb_splits": records.get("pb_splits", []),
		"best_medal": str(records.get("best_medal", "")),
		"best_crowns": records.get("best_crowns", []),
		"runs_cleared": int(records.get("runs_cleared", 0)),
		"runs_started": int(records.get("runs_started", 0)),
	}
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func wipe_records() -> void:
	records = empty_records()
	if FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))


func seed_qa_records() -> void:
	records = empty_records()
	records["pb_total"] = 86.40
	records["pb_splits"] = [15.20, 18.80, 17.10, 16.40, 18.90]
	records["best_medal"] = "SILVER"
	records["best_crowns"] = [true, false, true, false, false]
	records["runs_cleared"] = 4
	records["runs_started"] = 7
	save_records()


func _reset_loadout() -> void:
	player_max_hp = 100.0
	player_hp = 100.0
	player_shield = 0.0
	fire_rate = 2.35
	reload_time = 1.70
	shot_damage = 18.0
	crit_chance = 0.08
	crit_mult = 1.75
	vampiric = 0.0
	mag_size = 8
	ammo = mag_size
	reload_left = 0.0
	fire_cooldown = 0.0
	dash_iframes = 0.0
	dash_charges = 0
	_shot_serial = 0


func _arm_boss() -> void:
	var boss := Catalog.boss_at(stage_index)
	boss_max_hp = float(boss.get("hp", 200.0))
	boss_hp = boss_max_hp
	boss_attack_left = float(boss.get("interval", 1.5))
	hits_taken_stage = 0
	ammo = mag_size
	reload_left = 0.0
	fire_cooldown = 0.0
	if dash_charges < 0:
		dash_charges = 0


func _step_fight(step: float) -> void:
	elapsed += step
	stage_elapsed += step
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - step)
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - step)
		if reload_left <= 0.0:
			ammo = mag_size
	if dash_iframes > 0.0:
		dash_iframes = maxf(0.0, dash_iframes - step)
	boss_attack_left -= step
	if boss_attack_left <= 0.0:
		var boss := Catalog.boss_at(stage_index)
		note_player_hit(float(boss.get("attack", 10.0)))
		boss_attack_left += float(boss.get("interval", 1.5))
		if phase != Phase.FIGHTING:
			return
	if reload_left <= 0.0 and fire_cooldown <= 0.0:
		fire_once()


func _begin_reload() -> void:
	if reload_left > 0.0:
		return
	reload_left = reload_time


func _apply_perk(perk_id: String) -> void:
	match perk_id:
		"fire_rate":
			fire_rate *= 1.35
		"vampiric":
			vampiric += 0.18
		"reload":
			reload_time *= 0.5
		"cursed_crit":
			crit_chance = minf(0.72, crit_chance + 0.22)
			crit_mult += 0.45
		"medkit":
			player_hp = player_max_hp
			player_shield += 35.0
		"turbo_dash":
			dash_charges += 2
		_:
			pass


func _finish_victory() -> void:
	phase = Phase.VICTORY
	last_total = elapsed
	last_medal = medal_for_run(last_total, crown_count())
	_commit_records()


func _commit_records() -> void:
	records["runs_cleared"] = int(records.get("runs_cleared", 0)) + 1
	var best := str(records.get("best_medal", ""))
	records["best_medal"] = Catalog.better_medal(best, last_medal)
	var pb_total := float(records.get("pb_total", -1.0))
	if pb_total < 0.0 or last_total < pb_total:
		records["pb_total"] = last_total
		records["pb_splits"] = stage_splits.duplicate()
		records["best_crowns"] = crowns.duplicate()
	save_records()


func _float_array(value: Variant) -> Array:
	var out: Array = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for item in value:
		out.append(float(item))
	return out


func _bool_array(value: Variant) -> Array:
	var out: Array = [false, false, false, false, false]
	if typeof(value) != TYPE_ARRAY:
		return out
	for i in mini(Catalog.STAGE_COUNT, value.size()):
		out[i] = bool(value[i])
	return out
