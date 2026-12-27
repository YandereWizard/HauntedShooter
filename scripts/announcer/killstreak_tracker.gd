extends RefCounted
class_name KillstreakTracker

## Rapid multi-kill combos and no-damage killstreaks. Overlay hosts call
## [method tick] each frame so the combo window can decay.

signal medal_earned(medal_id: String, title: String, color: Color)
signal combo_changed(count: int, multiplier: float, time_ratio: float)
signal streak_broken(final_streak: int)

const DEFAULT_COMBO_WINDOW := 3.0
const CLOSE_SHAVE_RATIO := 0.20
const MIN_MULTIPLIER := 1.0
const MAX_MULTIPLIER := 4.0

const MEDAL_ORDER: Array[String] = [
	"double_tap",
	"triple_spook",
	"crypt_sweep",
	"bone_collector",
	"graveyard_shift",
	"undead_legend",
	"boss_buster",
	"close_shave",
]

const MEDALS := {
	"double_tap": {"title": "DOUBLE TAP!", "color": Color("F5C542"), "kind": "combo", "need": 2},
	"triple_spook": {"title": "TRIPLE SPOOK!", "color": Color("2EC4B6"), "kind": "combo", "need": 3},
	"crypt_sweep": {"title": "CRYPT SWEEP!", "color": Color("F08A24"), "kind": "combo", "need": 5},
	"bone_collector": {"title": "BONE COLLECTOR", "color": Color("FFF4D6"), "kind": "streak", "need": 10},
	"graveyard_shift": {"title": "GRAVEYARD SHIFT", "color": Color("7B4DFF"), "kind": "streak", "need": 25},
	"undead_legend": {"title": "UNDEAD LEGEND", "color": Color("FF5FA2"), "kind": "streak", "need": 50},
	"boss_buster": {"title": "BOSS BUSTER", "color": Color("E23D3D"), "kind": "boss", "need": 1},
	"close_shave": {"title": "CLOSE SHAVE", "color": Color("4DB7FF"), "kind": "hp", "need": 1},
}

var combo_window := DEFAULT_COMBO_WINDOW
var combo_count := 0
var streak_count := 0
var combo_time_left := 0.0
var medal_counts: Dictionary = {}
var _combo_awarded: Dictionary = {}
var _streak_awarded: Dictionary = {}


func _init() -> void:
	reset_run()


static func medal_ids() -> Array[String]:
	return MEDAL_ORDER.duplicate()


static func medal_title(medal_id: String) -> String:
	var row: Dictionary = MEDALS.get(medal_id, {})
	return str(row.get("title", medal_id))


static func medal_color(medal_id: String) -> Color:
	var row: Dictionary = MEDALS.get(medal_id, {})
	return row.get("color", Color("F5C542"))


func reset_run() -> void:
	combo_count = 0
	streak_count = 0
	combo_time_left = 0.0
	medal_counts.clear()
	_combo_awarded.clear()
	_streak_awarded.clear()
	for medal_id in MEDAL_ORDER:
		medal_counts[medal_id] = 0
	combo_changed.emit(0, get_multiplier(), 0.0)


func tick(delta: float) -> void:
	if combo_count <= 0:
		return
	combo_time_left = maxf(combo_time_left - maxf(delta, 0.0), 0.0)
	if combo_time_left <= 0.0:
		combo_count = 0
		_combo_awarded.clear()
		combo_changed.emit(0, get_multiplier(), 0.0)
		return
	combo_changed.emit(combo_count, get_multiplier(), combo_time_ratio())


func record_kill(is_boss: bool = false, hp_ratio: float = 1.0) -> void:
	if combo_count > 0 and combo_time_left > 0.0:
		combo_count += 1
	else:
		combo_count = 1
		_combo_awarded.clear()
	combo_time_left = maxf(combo_window, 0.05)
	streak_count += 1
	_award_combo_medals()
	_award_streak_medals()
	if is_boss:
		_award("boss_buster")
	if hp_ratio < CLOSE_SHAVE_RATIO:
		_award("close_shave")
	combo_changed.emit(combo_count, get_multiplier(), combo_time_ratio())


func record_hit() -> void:
	if streak_count <= 0:
		return
	var broken := streak_count
	streak_count = 0
	_streak_awarded.clear()
	streak_broken.emit(broken)
	combo_changed.emit(combo_count, get_multiplier(), combo_time_ratio())


func combo_time_ratio() -> float:
	if combo_count <= 0 or combo_window <= 0.0:
		return 0.0
	return clampf(combo_time_left / combo_window, 0.0, 1.0)


func get_multiplier() -> float:
	var from_combo := MIN_MULTIPLIER
	if combo_count >= 8:
		from_combo = 4.0
	elif combo_count >= 6:
		from_combo = 3.5
	elif combo_count >= 5:
		from_combo = 3.0
	elif combo_count >= 4:
		from_combo = 2.5
	elif combo_count >= 3:
		from_combo = 2.0
	elif combo_count >= 2:
		from_combo = 1.5
	var from_streak := MIN_MULTIPLIER
	if streak_count >= 50:
		from_streak = 4.0
	elif streak_count >= 25:
		from_streak = 3.5
	elif streak_count >= 10:
		from_streak = 3.0
	elif streak_count >= 5:
		from_streak = 2.0
	elif streak_count >= 3:
		from_streak = 1.5
	return clampf(maxf(from_combo, from_streak), MIN_MULTIPLIER, MAX_MULTIPLIER)


func get_medal_summary() -> Dictionary:
	var summary := {}
	var total := 0
	for medal_id in MEDAL_ORDER:
		var count := int(medal_counts.get(medal_id, 0))
		summary[medal_id] = count
		total += count
	summary["total"] = total
	summary["combo"] = combo_count
	summary["streak"] = streak_count
	summary["multiplier"] = get_multiplier()
	return summary


func force_medal(medal_id: String) -> bool:
	if not MEDALS.has(medal_id):
		return false
	_award(medal_id)
	return true


func _award_combo_medals() -> void:
	if combo_count >= 2:
		_award_once_combo("double_tap")
	if combo_count >= 3:
		_award_once_combo("triple_spook")
	if combo_count >= 5:
		_award_once_combo("crypt_sweep")


func _award_streak_medals() -> void:
	if streak_count >= 10:
		_award_once_streak("bone_collector")
	if streak_count >= 25:
		_award_once_streak("graveyard_shift")
	if streak_count >= 50:
		_award_once_streak("undead_legend")


func _award_once_combo(medal_id: String) -> void:
	if bool(_combo_awarded.get(medal_id, false)):
		return
	_combo_awarded[medal_id] = true
	_award(medal_id)


func _award_once_streak(medal_id: String) -> void:
	if bool(_streak_awarded.get(medal_id, false)):
		return
	_streak_awarded[medal_id] = true
	_award(medal_id)


func _award(medal_id: String) -> void:
	medal_counts[medal_id] = int(medal_counts.get(medal_id, 0)) + 1
	medal_earned.emit(medal_id, medal_title(medal_id), medal_color(medal_id))
