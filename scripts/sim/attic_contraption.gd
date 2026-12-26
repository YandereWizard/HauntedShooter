extends RefCounted
class_name AtticContraption

## Shared attic machine. The team funds one of three from the wave-15 shop
## and keeps it for the rest of the run. Unfinished pledges refund when the
## shop closes. The host owns the choice, the pledges, and the wave effects.

const CHANDELIER := "chandelier"
const GREENHOUSE := "greenhouse"
const MOON_MIRROR := "moon_mirror"

const IDS: Array[String] = [CHANDELIER, GREENHOUSE, MOON_MIRROR]

const SHOP_WAVE := 15
const SOLO_PRICE := 120

const CHANDELIER_CROWD := 3
const CHANDELIER_GATE_BAND := 118.0
const CHANDELIER_RADIUS := 132.0
const CHANDELIER_DAMAGE := 88.0
const CHANDELIER_STAGGER := 0.55

const GREENHOUSE_CAP := 2

const MIRROR_SWEEP := 9.5
const MIRROR_WIDTH := 72.0
const MIRROR_LIT := 3.4

const CATALOG := {
	CHANDELIER: {
		"id": CHANDELIER,
		"name": "Falling Chandelier",
		"summary": "Once a wave, the attic chandelier crashes onto a crowd at the gate.",
	},
	GREENHOUSE: {
		"id": GREENHOUSE,
		"name": "Greenhouse",
		"summary": "Grows a free Volunteer Gourd on the hill at the start of each wave.",
	},
	MOON_MIRROR: {
		"id": MOON_MIRROR,
		"name": "Moon Mirror",
		"summary": "A slow moonbeam sweeps the hill and leaves enemies Lit for everyone.",
	},
}


static func reset(sim: GameSimulation) -> void:
	sim.contraption_state = {
		"id": "",
		"pending": "",
		"pledges": {},
		"chandelier_used": false,
		"mirror_x": 0.0,
		"mirror_dir": 1.0,
		"crash_left": 0.0,
		"crash_x": 0.0,
		"crash_y": 0.0,
		"mirror_cue": 0.0,
	}


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"id": str(src.get("id", "")),
		"pending": str(src.get("pending", "")),
		"pledges": (src.get("pledges", {}) as Dictionary).duplicate(true),
		"chandelier_used": bool(src.get("chandelier_used", false)),
		"mirror_x": float(src.get("mirror_x", 0.0)),
		"mirror_dir": float(src.get("mirror_dir", 1.0)),
		"crash_left": float(src.get("crash_left", 0.0)),
		"crash_x": float(src.get("crash_x", 0.0)),
		"crash_y": float(src.get("crash_y", 0.0)),
		"mirror_cue": float(src.get("mirror_cue", 0.0)),
	}


static func apply_snapshot(sim: GameSimulation, data: Dictionary) -> void:
	if data.is_empty():
		reset(sim)
		return
	sim.contraption_state = {
		"id": str(data.get("id", "")),
		"pending": str(data.get("pending", "")),
		"pledges": (data.get("pledges", {}) as Dictionary).duplicate(true),
		"chandelier_used": bool(data.get("chandelier_used", false)),
		"mirror_x": float(data.get("mirror_x", 0.0)),
		"mirror_dir": float(data.get("mirror_dir", 1.0)),
		"crash_left": float(data.get("crash_left", 0.0)),
		"crash_x": float(data.get("crash_x", 0.0)),
		"crash_y": float(data.get("crash_y", 0.0)),
		"mirror_cue": float(data.get("mirror_cue", 0.0)),
	}


static func catalog_row(contraption_id: String) -> Dictionary:
	if not CATALOG.has(contraption_id):
		return {}
	return (CATALOG[contraption_id] as Dictionary).duplicate(true)


static func display_name(contraption_id: String) -> String:
	var row := catalog_row(contraption_id)
	return str(row.get("name", contraption_id))


static func unlocked(sim: GameSimulation) -> bool:
	return sim != null and sim.reached_wave() >= SHOP_WAVE


static func owned(sim: GameSimulation) -> String:
	return str(_state(sim).get("id", ""))


static func pending(sim: GameSimulation) -> String:
	return str(_state(sim).get("pending", ""))


static func price(sim: GameSimulation) -> int:
	if sim == null:
		return SOLO_PRICE
	var cost := RunRules.shared_price(SOLO_PRICE, sim.players.size())
	var discount := Callings.house_work_discount(sim)
	if discount > 0.0:
		cost = int(round(float(cost) * (1.0 - discount)))
	return cost


static func pledged(sim: GameSimulation) -> int:
	var row: Dictionary = _state(sim).get("pledges", {})
	var total := 0
	for key in row.keys():
		total += int(row[key])
	return total


static func pledge(sim: GameSimulation, player: PlayerState, contraption_id: String, coins: int) -> bool:
	if sim == null or player == null or not player.active:
		return false
	if sim.phase != GameSimulation.Phase.SHOP:
		return false
	if not unlocked(sim) or owned(sim) != "":
		return false
	if not IDS.has(contraption_id):
		return false
	var locked := pending(sim)
	if locked != "" and locked != contraption_id:
		return false
	var need := price(sim)
	var already := pledged(sim)
	var room := need - already
	if room <= 0:
		return false
	var pay := mini(mini(coins, room), player.coins)
	if pay <= 0:
		return false
	sim._spend(player, pay)
	var state := _state(sim)
	state["pending"] = contraption_id
	var row: Dictionary = state.get("pledges", {})
	row[str(player.id)] = int(row.get(str(player.id), 0)) + pay
	state["pledges"] = row
	sim.contraption_state = state
	if pledged(sim) >= need:
		_complete(sim, contraption_id)
	sim.events.append({
		"kind": "contraption_pledge",
		"player_id": player.id,
		"id": contraption_id,
		"coins": pay,
	})
	return true


static func refund_open(sim: GameSimulation) -> void:
	if sim == null:
		return
	if owned(sim) != "":
		var kept := _state(sim)
		kept["pending"] = ""
		kept["pledges"] = {}
		sim.contraption_state = kept
		return
	var row: Dictionary = _state(sim).get("pledges", {})
	for key in row.keys():
		var player := sim.player_by_id(int(key))
		var amount := int(row[key])
		if player != null and amount > 0:
			player.coins += amount
			player.coin_cents += amount * 100
			player.stat_coins_spent = maxi(player.stat_coins_spent - amount, 0)
	var state := _state(sim)
	state["pending"] = ""
	state["pledges"] = {}
	sim.contraption_state = state


static func on_wave_started(sim: GameSimulation) -> void:
	if sim == null:
		return
	var state := _state(sim)
	state["chandelier_used"] = false
	state["crash_left"] = 0.0
	if sim.config != null:
		state["mirror_x"] = sim.config.spawn_x_min
		state["mirror_dir"] = 1.0
	sim.contraption_state = state
	if owned(sim) == GREENHOUSE:
		_grow_gourd(sim)


static func tick(sim: GameSimulation, delta: float) -> void:
	if sim == null or delta <= 0.0:
		return
	var id := owned(sim)
	if id == "":
		return
	var state := _state(sim)
	if float(state.get("crash_left", 0.0)) > 0.0:
		state["crash_left"] = maxf(float(state.get("crash_left", 0.0)) - delta, 0.0)
		sim.contraption_state = state
	if id == CHANDELIER:
		_tick_chandelier(sim)
	elif id == MOON_MIRROR:
		_tick_mirror(sim, delta)


static func mirror_x(sim: GameSimulation) -> float:
	return float(_state(sim).get("mirror_x", 0.0))


static func crash_left(sim: GameSimulation) -> float:
	return float(_state(sim).get("crash_left", 0.0))


static func crash_pos(sim: GameSimulation) -> Vector2:
	var state := _state(sim)
	return Vector2(float(state.get("crash_x", 0.0)), float(state.get("crash_y", 0.0)))


static func greenhouse_gourd_count(sim: GameSimulation) -> int:
	var n := 0
	for row in Traps.placed_rows(sim):
		if str(row.get("kind", "")) == Traps.GOURD and bool(row.get("greenhouse", false)):
			n += 1
	return n


static func _complete(sim: GameSimulation, contraption_id: String) -> void:
	var state := _state(sim)
	state["id"] = contraption_id
	state["pending"] = ""
	state["pledges"] = {}
	sim.contraption_state = state
	if Callings.house_work_discount(sim) > 0.0:
		sim.scavenger_discount_used = true
	sim.purchase_log.append("contraption %s" % contraption_id)
	sim.events.append({"kind": "contraption_built", "id": contraption_id})


static func _grow_gourd(sim: GameSimulation) -> void:
	if sim.config == null:
		return
	if greenhouse_gourd_count(sim) >= GREENHOUSE_CAP:
		return
	var x := (sim.config.spawn_x_min + sim.config.spawn_x_max) * 0.5
	var y := (sim.config.attack_line_y + sim.config.spawn_y) * 0.5
	if Traps.plant_house_gourd(sim, x, y):
		sim.events.append({
			"kind": "greenhouse_grow",
			"pos": Vector2(x, y),
		})


static func _tick_chandelier(sim: GameSimulation) -> void:
	var state := _state(sim)
	if bool(state.get("chandelier_used", false)):
		return
	if sim.config == null:
		return
	var crowd: Array[EnemyState] = []
	var gate_y := sim.config.attack_line_y + CHANDELIER_GATE_BAND
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if enemy.y <= gate_y:
			crowd.append(enemy)
	if crowd.size() < CHANDELIER_CROWD:
		return
	var cx := 0.0
	var cy := 0.0
	for enemy in crowd:
		cx += enemy.x
		cy += enemy.y
	cx /= float(crowd.size())
	cy /= float(crowd.size())
	state["chandelier_used"] = true
	state["crash_left"] = 0.85
	state["crash_x"] = cx
	state["crash_y"] = cy
	sim.contraption_state = state
	var dealt := _scaled_damage(sim, CHANDELIER_DAMAGE)
	sim.events.append({
		"kind": "chandelier_crash",
		"pos": Vector2(cx, cy),
		"radius": CHANDELIER_RADIUS,
		"damage": dealt,
		"count": crowd.size(),
	})
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if Vector2(enemy.x, enemy.y).distance_to(Vector2(cx, cy)) > CHANDELIER_RADIUS:
			continue
		sim.hurt_enemy(enemy, dealt, 0, Vector2(enemy.x, enemy.y), "", "chandelier")
		if enemy.hp > 0.0 and enemy.type_id != "grave_colossus":
			StatusRules.apply_hard_control(sim, enemy, CHANDELIER_STAGGER, null)


static func _tick_mirror(sim: GameSimulation, delta: float) -> void:
	if sim.config == null:
		return
	var left := sim.config.spawn_x_min
	var right := sim.config.spawn_x_max
	var span := maxf(right - left, 1.0)
	var state := _state(sim)
	var x := float(state.get("mirror_x", left))
	var dir := float(state.get("mirror_dir", 1.0))
	if dir == 0.0:
		dir = 1.0
	x += dir * (span / MIRROR_SWEEP) * delta
	if x >= right:
		x = right
		dir = -1.0
	elif x <= left:
		x = left
		dir = 1.0
	state["mirror_x"] = x
	state["mirror_dir"] = dir
	var cue := maxf(float(state.get("mirror_cue", 0.0)) - delta, 0.0)
	state["mirror_cue"] = cue
	sim.contraption_state = state
	var lit_any := false
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if absf(enemy.x - x) > MIRROR_WIDTH:
			continue
		StatusRules.mark_status(sim, enemy, "lit", MIRROR_LIT, null)
		lit_any = true
	if lit_any and cue <= 0.0:
		state["mirror_cue"] = 0.45
		sim.contraption_state = state
		sim.events.append({
			"kind": "moon_mirror",
			"x": x,
			"width": MIRROR_WIDTH,
		})


static func _scaled_damage(sim: GameSimulation, base: float) -> float:
	var wave := clampi(sim.reached_wave(), 1, RunRules.HEALTH_SCALE.size())
	var scale: float = RunRules.HEALTH_SCALE[wave - 1]
	scale *= 1.0 + 0.12 * float(maxi(sim.players.size(), 1) - 1)
	return base * scale


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.contraption_state.is_empty():
		reset(sim)
	return sim.contraption_state
