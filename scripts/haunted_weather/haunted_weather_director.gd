extends RefCounted
class_name HauntedWeatherDirector

## Mid-wave haunted weather state machine.
## IDLE -> TELEGRAPH -> ACTIVE -> TEARDOWN -> IDLE.
## Gameplay modifiers apply only while ACTIVE. Wave end always tears down.

const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")
const Ink := preload("res://scripts/haunted_weather/haunted_weather_ink.gd")

enum Phase { IDLE, TELEGRAPH, ACTIVE, TEARDOWN }

signal shift_telegraphed(id: String)
signal shift_started(id: String)
signal shift_ended(id: String)
signal lightning_struck(zone: Dictionary)
signal puddle_spawned(puddle: Dictionary)
signal ambush_telegraphed(mark: Dictionary)

var seed_value: int = 11
var wave: int = 1
var phase: int = Phase.IDLE
var shift_id: String = Catalog.NONE
var clock: float = 0.0
var wave_clock: float = 0.0
var phase_left: float = 0.0
var shift_left: float = 0.0
var auto_mid_wave: bool = true
var combat_live: bool = false

var lightning_zones: Array = []
var puddles: Array = []
var ambush_marks: Array = []
var shouts: Array = []
var revealed_ids: Dictionary = {}
var player_sizzle: Dictionary = {}

var _next_strike: float = 0.0
var _next_puddle: float = 0.0
var _next_ambush: float = 0.0
var _seen_kills: int = 0
var _seen_xp: float = 0.0
var _seen_enemy_ids: Dictionary = {}
var _phase_backup: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _ended_id: String = Catalog.NONE


func setup(next_seed: int = 11) -> void:
	seed_value = next_seed
	_rng.seed = next_seed + 90210
	reset()


func reset() -> void:
	phase = Phase.IDLE
	shift_id = Catalog.NONE
	clock = 0.0
	wave_clock = 0.0
	phase_left = 0.0
	shift_left = 0.0
	combat_live = false
	_clear_hazards()
	_seen_kills = 0
	_seen_xp = 0.0
	_seen_enemy_ids.clear()
	_phase_backup.clear()
	_ended_id = Catalog.NONE


func begin_wave(wave_index: int, sim = null) -> void:
	if phase != Phase.IDLE:
		end_wave(sim)
	wave = maxi(wave_index, 1)
	wave_clock = 0.0
	combat_live = true
	_seen_kills = int(sim.kills) if sim != null else 0
	_seen_xp = float(sim.xp) if sim != null else 0.0
	_remember_enemies(sim)
	_rng.seed = seed_value * 9176 + wave * 131 + 44021


func end_wave(sim = null) -> void:
	combat_live = false
	if phase == Phase.IDLE:
		_clear_hazards()
		_restore_phases(sim)
		return
	_begin_teardown(sim)


func force_shift(id: String, sim = null) -> bool:
	if not Catalog.is_shift(id):
		return false
	if phase != Phase.IDLE:
		end_wave(sim)
		_finish_teardown(sim)
	_start_telegraph(id)
	return true


func tick(delta: float, sim = null) -> void:
	var step := maxf(delta, 0.0)
	clock += step
	if combat_live:
		wave_clock += step
	_decay_shouts(step)
	match phase:
		Phase.IDLE:
			if combat_live and auto_mid_wave and wave_clock >= Catalog.MID_WAVE_AT:
				_start_telegraph(Catalog.pick_for_wave(wave, seed_value))
		Phase.TELEGRAPH:
			phase_left = maxf(phase_left - step, 0.0)
			if phase_left <= 0.0:
				_activate(sim)
		Phase.ACTIVE:
			shift_left = maxf(shift_left - step, 0.0)
			_tick_active(step, sim)
			if shift_left <= 0.0 or not combat_live:
				_begin_teardown(sim)
		Phase.TEARDOWN:
			phase_left = maxf(phase_left - step, 0.0)
			_tick_hazards(step)
			if phase_left <= 0.0:
				_finish_teardown(sim)
	if sim != null and combat_live:
		_watch_spawns(sim)


func is_active() -> bool:
	return phase == Phase.ACTIVE


func is_telegraphing() -> bool:
	return phase == Phase.TELEGRAPH


func banner_text() -> String:
	if phase == Phase.IDLE:
		return ""
	return Catalog.banner_for(shift_id if shift_id != Catalog.NONE else _ended_id)


func timer_seconds() -> float:
	if phase == Phase.TELEGRAPH:
		return phase_left
	if phase == Phase.ACTIVE:
		return shift_left
	if phase == Phase.TEARDOWN:
		return phase_left
	return 0.0


func enemy_speed_scale() -> float:
	return Catalog.speed_scale(shift_id) if phase == Phase.ACTIVE else 1.0


func drop_scale() -> float:
	return Catalog.drop_scale(shift_id) if phase == Phase.ACTIVE else 1.0


func lantern_radius() -> float:
	return Catalog.LANTERN_RADIUS if phase == Phase.ACTIVE and shift_id == Catalog.BAYOU_FOG else 0.0


func fog_on() -> bool:
	return phase == Phase.ACTIVE and shift_id == Catalog.BAYOU_FOG


func is_revealed(enemy) -> bool:
	if enemy == null:
		return false
	if phase != Phase.ACTIVE or shift_id != Catalog.THUNDERBOLT:
		return false
	return revealed_ids.has(int(enemy.id))


func lightning_hits(x: float, y: float) -> bool:
	for zone in lightning_zones:
		if float(zone.get("life", 0.0)) <= 0.0:
			continue
		var dx := x - float(zone["x"])
		var dy := y - float(zone["y"])
		if dx * dx + dy * dy <= float(zone["radius"]) * float(zone["radius"]):
			return true
	return false


func puddle_hits(x: float, y: float) -> bool:
	for puddle in puddles:
		if float(puddle.get("life", 0.0)) <= 0.0:
			continue
		var dx := x - float(puddle["x"])
		var dy := (y - float(puddle["y"])) * 1.35
		if dx * dx + dy * dy <= float(puddle["radius"]) * float(puddle["radius"]):
			return true
	return false


func strike_at(x: float, y: float, sim = null) -> Dictionary:
	var zone := {
		"x": x,
		"y": y,
		"radius": Catalog.LIGHTNING_RADIUS,
		"life": Catalog.LIGHTNING_LIFE,
		"stun": Catalog.LIGHTNING_STUN,
	}
	lightning_zones.append(zone)
	_push_shout("KRACK-OOM!", x, y - 80.0, Ink.BOLT)
	lightning_struck.emit(zone)
	if sim != null:
		_apply_lightning(sim)
	return zone


func spawn_puddle(x: float, y: float, radius: float = Catalog.PUDDLE_RADIUS) -> Dictionary:
	var puddle := {
		"x": x,
		"y": y,
		"radius": radius,
		"life": Catalog.PUDDLE_LIFE,
	}
	puddles.append(puddle)
	puddle_spawned.emit(puddle)
	return puddle


func queue_ambush(x: float, y: float, enemy_id: int = -1) -> Dictionary:
	var mark := {
		"x": x,
		"y": y,
		"enemy_id": enemy_id,
		"life": Catalog.AMBUSH_TELEGRAPH,
	}
	ambush_marks.append(mark)
	ambush_telegraphed.emit(mark)
	return mark


func snapshot() -> Dictionary:
	return {
		"phase": phase,
		"shift_id": shift_id,
		"wave": wave,
		"shift_left": shift_left,
		"phase_left": phase_left,
		"lightning": lightning_zones.size(),
		"puddles": puddles.size(),
		"ambush": ambush_marks.size(),
		"speed": enemy_speed_scale(),
		"drops": drop_scale(),
	}


func _start_telegraph(id: String) -> void:
	shift_id = id
	phase = Phase.TELEGRAPH
	phase_left = Catalog.TELEGRAPH_SECONDS
	shift_left = Catalog.SHIFT_SECONDS
	_push_shout(Catalog.shout_for(id), 960.0, 220.0, Catalog.card_for(id).get("fill", Ink.GOLD))
	shift_telegraphed.emit(id)


func _activate(sim) -> void:
	phase = Phase.ACTIVE
	shift_left = Catalog.SHIFT_SECONDS
	_next_strike = 0.35
	_next_puddle = 0.20
	_next_ambush = 0.15
	if sim != null:
		_seen_kills = int(sim.kills)
		_seen_xp = float(sim.xp)
	shift_started.emit(shift_id)
	if shift_id == Catalog.THUNDERBOLT and sim != null and sim.enemies.size() > 0:
		var foe = sim.enemies[0]
		strike_at(float(foe.x), float(foe.y), sim)
	elif shift_id == Catalog.ACID_RAIN:
		spawn_puddle(720.0, 780.0)
		spawn_puddle(1180.0, 860.0)
		spawn_puddle(980.0, 168.0, 42.0)


func _begin_teardown(sim) -> void:
	if phase == Phase.TEARDOWN or phase == Phase.IDLE:
		return
	_ended_id = shift_id
	phase = Phase.TEARDOWN
	phase_left = 0.45
	_restore_phases(sim)
	shift_ended.emit(_ended_id)


func _finish_teardown(sim) -> void:
	_restore_phases(sim)
	_clear_hazards()
	phase = Phase.IDLE
	shift_id = Catalog.NONE
	phase_left = 0.0
	shift_left = 0.0
	_ended_id = Catalog.NONE


func _tick_active(delta: float, sim) -> void:
	_tick_hazards(delta)
	match shift_id:
		Catalog.BLOOD_MOON:
			_tick_blood_moon(delta, sim)
		Catalog.BAYOU_FOG:
			_tick_fog(delta, sim)
		Catalog.THUNDERBOLT:
			_tick_thunder(delta, sim)
		Catalog.ACID_RAIN:
			_tick_acid(delta, sim)
	if sim != null:
		_grant_bonus_drops(sim)


func _tick_blood_moon(delta: float, sim) -> void:
	if sim == null:
		return
	var extra := Catalog.BLOOD_SPEED - 1.0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or enemy.stun_left > 0.0 or enemy.attacking:
			continue
		var data = sim.enemy_defs.get(enemy.type_id)
		if data == null:
			continue
		var step: float = float(data.move_speed) * extra * delta
		enemy.y = maxf(enemy.y - step, 0.0)


func _tick_fog(delta: float, sim) -> void:
	_next_ambush -= delta
	if _next_ambush > 0.0:
		return
	_next_ambush = 1.55
	if sim != null and not sim.spawn_queue.is_empty():
		var x := _rng.randf_range(420.0, 1500.0)
		queue_ambush(x, 1040.0)
	elif sim != null:
		for enemy in sim.enemies:
			if enemy.hp > 0.0 and enemy.y > 860.0:
				queue_ambush(enemy.x, enemy.y, enemy.id)
				break


func _tick_thunder(delta: float, sim) -> void:
	_next_strike -= delta
	if _next_strike <= 0.0:
		_next_strike = Catalog.LIGHTNING_GAP
		var x := _rng.randf_range(480.0, 1440.0)
		var y := _rng.randf_range(560.0, 920.0)
		if sim != null and sim.enemies.size() > 0:
			var foe = sim.enemies[_rng.randi_range(0, sim.enemies.size() - 1)]
			x = float(foe.x)
			y = float(foe.y)
		strike_at(x, y, sim)
	if sim != null:
		_apply_lightning(sim)
		_reveal_phasing(sim)


func _tick_acid(delta: float, sim) -> void:
	_next_puddle -= delta
	if _next_puddle <= 0.0:
		_next_puddle = 1.35
		spawn_puddle(_rng.randf_range(480.0, 1440.0), _rng.randf_range(620.0, 980.0))
		if _rng.randf() < 0.45:
			spawn_puddle(_rng.randf_range(860.0, 1340.0), 168.0, 40.0)
		_push_shout("PITTER-ZAP!", _rng.randf_range(520.0, 1400.0), 300.0, Ink.ACID)
	if sim == null:
		return
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if puddle_hits(enemy.x, enemy.y):
			sim.hurt_enemy(enemy, Catalog.PUDDLE_MOB_DPS * delta, 0, Vector2(enemy.x, enemy.y), "", "acid_rain")
	for player in sim.players:
		if not player.active:
			continue
		var roof_y := 136.0
		if sim.config != null:
			roof_y = float(sim.config.player_feet_y)
		if puddle_hits(player.x, roof_y):
			player.fire_slow_left = maxf(player.fire_slow_left, Catalog.PUDDLE_PLAYER_SLOW_TIME)
			player.fire_slow_amount = maxf(player.fire_slow_amount, Catalog.PUDDLE_PLAYER_SLOW)
			player_sizzle[player.id] = Catalog.PUDDLE_PLAYER_SLOW_TIME
		elif player_sizzle.has(player.id):
			player_sizzle[player.id] = maxf(float(player_sizzle[player.id]) - delta, 0.0)


func _tick_hazards(delta: float) -> void:
	_age_list(lightning_zones, delta)
	_age_list(puddles, delta)
	_age_list(ambush_marks, delta)
	var stale: Array = []
	for id in revealed_ids.keys():
		revealed_ids[id] = float(revealed_ids[id]) - delta
		if float(revealed_ids[id]) <= 0.0:
			stale.append(id)
	for id in stale:
		revealed_ids.erase(id)


func _apply_lightning(sim) -> void:
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if lightning_hits(enemy.x, enemy.y):
			enemy.stun_left = maxf(enemy.stun_left, Catalog.LIGHTNING_STUN)


func _reveal_phasing(sim) -> void:
	if lightning_zones.is_empty():
		_restore_phases(sim)
		return
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if enemy.phase_left > 0.0 and lightning_hits(enemy.x, enemy.y):
			if not _phase_backup.has(enemy.id):
				_phase_backup[enemy.id] = enemy.phase_left
			enemy.phase_left = 0.0
			revealed_ids[enemy.id] = Catalog.LIGHTNING_LIFE
		elif revealed_ids.has(enemy.id):
			revealed_ids[enemy.id] = Catalog.LIGHTNING_LIFE


func _restore_phases(sim) -> void:
	if sim == null:
		_phase_backup.clear()
		revealed_ids.clear()
		return
	for enemy in sim.enemies:
		if _phase_backup.has(enemy.id) and enemy.hp > 0.0:
			enemy.phase_left = maxf(enemy.phase_left, float(_phase_backup[enemy.id]))
	_phase_backup.clear()
	revealed_ids.clear()


func _grant_bonus_drops(sim) -> void:
	var scale := drop_scale()
	if scale <= 1.001:
		_seen_kills = int(sim.kills)
		_seen_xp = float(sim.xp)
		return
	var gained_xp: float = float(sim.xp) - _seen_xp
	if gained_xp > 0.0:
		sim.xp += gained_xp * (scale - 1.0)
	if int(sim.kills) > _seen_kills:
		var extra_kills := int(sim.kills) - _seen_kills
		for player in sim.players:
			player.coin_cents += extra_kills * 50
			player.coins = int(player.coin_cents / 100)
	_seen_kills = int(sim.kills)
	_seen_xp = float(sim.xp)


func _watch_spawns(sim) -> void:
	if not fog_on():
		_remember_enemies(sim)
		return
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if not _seen_enemy_ids.has(enemy.id):
			queue_ambush(enemy.x, enemy.y, enemy.id)
	_remember_enemies(sim)


func _remember_enemies(sim) -> void:
	_seen_enemy_ids.clear()
	if sim == null:
		return
	for enemy in sim.enemies:
		_seen_enemy_ids[enemy.id] = true


func _clear_hazards() -> void:
	lightning_zones.clear()
	puddles.clear()
	ambush_marks.clear()
	shouts.clear()
	revealed_ids.clear()
	player_sizzle.clear()


func _age_list(items: Array, delta: float) -> void:
	var keep: Array = []
	for item in items:
		item["life"] = float(item.get("life", 0.0)) - delta
		if float(item["life"]) > 0.0:
			keep.append(item)
	items.clear()
	for item in keep:
		items.append(item)


func _push_shout(text: String, x: float, y: float, color: Color) -> void:
	shouts.append({"text": text, "x": x, "y": y, "life": 0.85, "color": color})


func _decay_shouts(delta: float) -> void:
	_age_list(shouts, delta)
