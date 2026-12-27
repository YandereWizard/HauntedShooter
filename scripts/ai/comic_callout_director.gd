extends RefCounted
class_name ComicCalloutDirector

## Turns fight moments into short comic lines and keeps the roof from filling
## up with bubbles. Presentation reads [method tick]; tests can call
## [method try_speak] directly.

const PHRASE_RELOAD := "Reloading!"
const PHRASE_BOSS := "Boss incoming!"
const PHRASE_PORCH := "Cover the porch!"
const PHRASE_NICE := "Nice shot!"

const PLAYER_COOLDOWN := 2.4
const PHRASE_COOLDOWN := 4.2
const GLOBAL_COOLDOWN := 0.85
const MAX_LIVE := 2
const PORCH_TRIGGER := 2
const NICE_STREAK := 3

var live_count: int = 0
var spoken: Array[Dictionary] = []

var _global_cd: float = 0.0
var _player_cd: Dictionary = {}
var _phrase_cd: Dictionary = {}
var _reload_seen: Dictionary = {}
var _streak_seen: Dictionary = {}
var _boss_seen: Dictionary = {}
var _porch_hot := false


func reset() -> void:
	live_count = 0
	spoken.clear()
	_global_cd = 0.0
	_player_cd.clear()
	_phrase_cd.clear()
	_reload_seen.clear()
	_streak_seen.clear()
	_boss_seen.clear()
	_porch_hot = false


func tick(sim: GameSimulation, delta: float) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if sim == null:
		return lines
	_advance(delta)
	if sim.phase != GameSimulation.Phase.COMBAT and sim.phase != GameSimulation.Phase.PREP:
		return lines
	var boss := DefenderTacticalBrain.live_boss(sim)
	if boss != null and not _boss_seen.has(boss.id):
		_boss_seen[boss.id] = true
		var speaker := _speaker_for_boss(sim, boss)
		var line := try_speak(speaker, PHRASE_BOSS)
		if not line.is_empty():
			lines.append(line)
	var pressure := DefenderTacticalBrain.porch_pressure(sim)
	if pressure >= PORCH_TRIGGER:
		if not _porch_hot:
			_porch_hot = true
			var porch_speaker := _first_active(sim)
			var porch_line := try_speak(porch_speaker, PHRASE_PORCH)
			if not porch_line.is_empty():
				lines.append(porch_line)
	else:
		_porch_hot = false
	for player in sim.players:
		if not player.active:
			continue
		var was_reloading := bool(_reload_seen.get(player.id, false))
		var reloading := player.reload_left > 0.0
		_reload_seen[player.id] = reloading
		if reloading and not was_reloading:
			var reload_line := try_speak(player.id, PHRASE_RELOAD)
			if not reload_line.is_empty():
				lines.append(reload_line)
		var streak := player.stat_streak
		var prev_streak := int(_streak_seen.get(player.id, 0))
		_streak_seen[player.id] = streak
		if streak >= NICE_STREAK and streak > prev_streak:
			var nice := try_speak(player.id, PHRASE_NICE)
			if not nice.is_empty():
				lines.append(nice)
	return lines


func try_speak(player_id: int, phrase: String) -> Dictionary:
	if player_id <= 0 or phrase == "":
		return {}
	if live_count >= MAX_LIVE:
		return {}
	if _global_cd > 0.0:
		return {}
	if float(_player_cd.get(player_id, 0.0)) > 0.0:
		return {}
	var phrase_key := "%d:%s" % [player_id, phrase]
	if float(_phrase_cd.get(phrase_key, 0.0)) > 0.0:
		return {}
	_global_cd = GLOBAL_COOLDOWN
	_player_cd[player_id] = PLAYER_COOLDOWN
	_phrase_cd[phrase_key] = PHRASE_COOLDOWN
	live_count += 1
	var line := {"player_id": player_id, "text": phrase}
	spoken.append(line)
	return line


func notify_hidden() -> void:
	live_count = maxi(live_count - 1, 0)


func _advance(delta: float) -> void:
	_global_cd = maxf(_global_cd - delta, 0.0)
	_decay_map(_player_cd, delta)
	_decay_map(_phrase_cd, delta)


func _decay_map(store: Dictionary, delta: float) -> void:
	var keys: Array = store.keys()
	for key in keys:
		var left := maxf(float(store[key]) - delta, 0.0)
		if left <= 0.0:
			store.erase(key)
		else:
			store[key] = left


func _first_active(sim: GameSimulation) -> int:
	for player in sim.players:
		if player.active:
			return player.id
	return 0


func _speaker_for_boss(sim: GameSimulation, boss: EnemyState) -> int:
	var best_id := _first_active(sim)
	var best_d := INF
	for player in sim.players:
		if not player.active:
			continue
		var dist := absf(player.x - boss.x)
		if dist < best_d:
			best_d = dist
			best_id = player.id
	return best_id
