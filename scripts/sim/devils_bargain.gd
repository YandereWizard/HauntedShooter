extends RefCounted
class_name DevilsBargain

## Team vote curse. From the wave-10 shop the table can accept one curse for
## the next five waves. Skipping is free and is the default. Surviving the
## stretch pays every defender an equal share of about 15% of that stretch's
## coins. After the wave-25 shop the same share mends the house instead.

const SHOP_WAVE := 10
const STRETCH := 5
const PAYOUT := 0.15
const MARK_SCALE := 0.5

const SHORTER_MARKS := "shorter_marks"
const EXTRA_ELITE := "extra_elite"

const CURSES := {
	SHORTER_MARKS: {
		"id": SHORTER_MARKS,
		"name": "Short Marks",
		"summary": "Priority marks last half as long for the next five waves.",
	},
	EXTRA_ELITE: {
		"id": EXTRA_ELITE,
		"name": "Extra Elite",
		"summary": "One extra elite walks onto the hill each of the next five waves, except a wave that already leads with a boss.",
	},
}

const ELITE_DEBUT := {
	"heavy_zombie": 3,
	"troll": 14,
	"coffin_bearer": 16,
	"grave_brute": 18,
}


static func reset(sim: GameSimulation) -> void:
	sim.bargain_state = {
		"votes": {},
		"curse": "",
		"shop": 0,
		"until": 0,
		"stretch_cents": 0,
		"paid": false,
	}


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	return {
		"votes": (src.get("votes", {}) as Dictionary).duplicate(true),
		"curse": str(src.get("curse", "")),
		"shop": int(src.get("shop", 0)),
		"until": int(src.get("until", 0)),
		"stretch_cents": int(src.get("stretch_cents", 0)),
		"paid": bool(src.get("paid", false)),
	}


static func apply_snapshot(sim: GameSimulation, data: Dictionary) -> void:
	if data.is_empty():
		reset(sim)
		return
	sim.bargain_state = {
		"votes": (data.get("votes", {}) as Dictionary).duplicate(true),
		"curse": str(data.get("curse", "")),
		"shop": int(data.get("shop", 0)),
		"until": int(data.get("until", 0)),
		"stretch_cents": int(data.get("stretch_cents", 0)),
		"paid": bool(data.get("paid", false)),
	}


static func showing(sim: GameSimulation) -> bool:
	return sim != null and sim.phase == GameSimulation.Phase.SHOP and sim.reached_wave() >= SHOP_WAVE


static func offered_curse(shop_wave: int) -> String:
	match shop_wave:
		10, 20:
			return SHORTER_MARKS
		15, 25:
			return EXTRA_ELITE
		_:
			return ""


static func curse_row(curse_id: String) -> Dictionary:
	if not CURSES.has(curse_id):
		return {}
	return (CURSES[curse_id] as Dictionary).duplicate(true)


static func curse_name(curse_id: String) -> String:
	return str(curse_row(curse_id).get("name", curse_id))


static func active_curse(sim: GameSimulation) -> String:
	if sim == null:
		return ""
	var state := _state(sim)
	var curse := str(state.get("curse", ""))
	if curse == "":
		return ""
	if bool(state.get("paid", false)):
		return ""
	return curse


static func shorter_marks(sim: GameSimulation) -> bool:
	return active_curse(sim) == SHORTER_MARKS


static func extra_elite(sim: GameSimulation) -> bool:
	return active_curse(sim) == EXTRA_ELITE


static func mark_seconds(sim: GameSimulation, base: float) -> float:
	if shorter_marks(sim):
		return maxf(base * MARK_SCALE, 0.2)
	return base


static func vote_of(sim: GameSimulation, player_id: int) -> String:
	var votes: Dictionary = _state(sim).get("votes", {})
	return str(votes.get(str(player_id), "skip"))


static func vote(sim: GameSimulation, player: PlayerState, choice: String) -> bool:
	if sim == null or player == null or not player.active:
		return false
	if not showing(sim):
		return false
	if offered_curse(sim.reached_wave()) == "":
		return false
	if choice != "accept" and choice != "skip":
		return false
	var state := _state(sim)
	var votes: Dictionary = state.get("votes", {})
	votes[str(player.id)] = choice
	state["votes"] = votes
	sim.bargain_state = state
	sim.events.append({
		"kind": "bargain_vote",
		"player_id": player.id,
		"choice": choice,
	})
	return true


static func tally(sim: GameSimulation) -> Dictionary:
	var accepts := 0
	var skips := 0
	var active := 0
	for player in sim.players:
		if not player.active:
			continue
		active += 1
		if vote_of(sim, player.id) == "accept":
			accepts += 1
		else:
			skips += 1
	return {"accepts": accepts, "skips": skips, "active": active}


static func majority_accepts(sim: GameSimulation) -> bool:
	var row := tally(sim)
	var active := int(row.get("active", 0))
	if active <= 0:
		return false
	return int(row.get("accepts", 0)) * 2 > active


static func on_shop_opened(sim: GameSimulation, cleared: int) -> void:
	settle(sim, false)
	var state := _state(sim)
	state["votes"] = {}
	sim.bargain_state = state
	if cleared < SHOP_WAVE:
		return


static func on_shop_closed(sim: GameSimulation) -> void:
	if sim == null or sim.reached_wave() < SHOP_WAVE:
		_clear_votes(sim)
		return
	var curse := offered_curse(sim.reached_wave())
	if curse != "" and majority_accepts(sim) and active_curse(sim) == "":
		var state := _state(sim)
		state["curse"] = curse
		state["shop"] = sim.reached_wave()
		state["until"] = sim.reached_wave() + STRETCH
		state["stretch_cents"] = 0
		state["paid"] = false
		state["votes"] = {}
		sim.bargain_state = state
		sim.purchase_log.append("bargain %s" % curse)
		sim.events.append({
			"kind": "bargain_accepted",
			"curse": curse,
			"until": int(state["until"]),
		})
		return
	_clear_votes(sim)


static func on_wave_started(sim: GameSimulation) -> void:
	if not extra_elite(sim):
		return
	# Wave 20 and 30 already lead with a boss. An extra brute on that same
	# wave wiped solo Chapel seeds that otherwise killed The Choirless Bishop.
	if _boss_wave(sim):
		return
	var elite := elite_for_wave(sim)
	if elite == "":
		return
	sim.spawn_queue.append(elite)
	sim.wave_size = sim.spawn_queue.size()
	sim.events.append({
		"kind": "bargain_elite",
		"id": elite,
		"wave": sim.reached_wave(),
	})


static func _boss_wave(sim: GameSimulation) -> bool:
	if sim == null or sim.wave_index < 0 or sim.wave_index >= sim.waves.size():
		return false
	var wave: WaveData = sim.waves[sim.wave_index]
	if wave == null:
		return false
	var lead := str(wave.lead_with)
	return lead == "grave_colossus" or lead == "choirless_bishop" or str(wave.set_piece) == "finale"


static func note_coins(sim: GameSimulation, cents: int) -> void:
	if sim == null or cents <= 0:
		return
	if active_curse(sim) == "":
		return
	if sim.phase != GameSimulation.Phase.COMBAT and sim.phase != GameSimulation.Phase.PREP:
		return
	var state := _state(sim)
	state["stretch_cents"] = int(state.get("stretch_cents", 0)) + cents
	sim.bargain_state = state


static func settle(sim: GameSimulation, won: bool) -> void:
	if sim == null:
		return
	var state := _state(sim)
	var curse := str(state.get("curse", ""))
	if curse == "" or bool(state.get("paid", false)):
		return
	if sim.phase == GameSimulation.Phase.LOST or sim.house_hp <= 0.0:
		state["curse"] = ""
		state["paid"] = true
		sim.bargain_state = state
		sim.events.append({"kind": "bargain_failed", "curse": curse})
		return
	var until := int(state.get("until", 0))
	if not won:
		if sim.phase != GameSimulation.Phase.SHOP:
			return
		if sim.reached_wave() < until:
			return
	var stretch_coins := int(state.get("stretch_cents", 0)) / 100
	var pool := int(floor(float(stretch_coins) * PAYOUT))
	var shop := int(state.get("shop", 0))
	var repair := shop >= 25
	if repair:
		_pay_repairs(sim, pool)
	else:
		_pay_coins(sim, pool)
	state["paid"] = true
	state["curse"] = ""
	sim.bargain_state = state
	sim.events.append({
		"kind": "bargain_paid",
		"curse": curse,
		"pool": pool,
		"repair": repair,
		"stretch_coins": stretch_coins,
	})


static func elite_for_wave(sim: GameSimulation) -> String:
	if sim == null:
		return "heavy_zombie"
	var wave := sim.reached_wave()
	var best := "heavy_zombie"
	var best_wave := 0
	for id in ELITE_DEBUT.keys():
		var debut := int(ELITE_DEBUT[id])
		if wave >= debut and debut >= best_wave and sim.enemy_defs.has(str(id)):
			best = str(id)
			best_wave = debut
	return best


static func fingerprint(sim: GameSimulation) -> String:
	if sim == null:
		return ""
	var bits: PackedStringArray = PackedStringArray()
	bits.append(offered_curse(sim.reached_wave()))
	bits.append(active_curse(sim))
	bits.append(str(int(_state(sim).get("stretch_cents", 0))))
	var row := tally(sim)
	bits.append("%d/%d" % [int(row.get("accepts", 0)), int(row.get("active", 0))])
	for player in sim.players:
		bits.append("%d:%s" % [player.id, vote_of(sim, player.id)])
	return ",".join(bits)


static func _pay_coins(sim: GameSimulation, pool: int) -> void:
	if pool <= 0:
		return
	var living: Array[PlayerState] = []
	for player in sim.players:
		living.append(player)
	if living.is_empty():
		return
	var each := pool / living.size()
	var rem := pool % living.size()
	for i in living.size():
		var player := living[i]
		var grant := each + (1 if i < rem else 0)
		if grant <= 0:
			continue
		sim._sync_wallet(player)
		player.coin_cents += grant * 100
		player.coins = player.coin_cents / 100
		player.stat_coins_earned += grant


static func _pay_repairs(sim: GameSimulation, pool: int) -> void:
	if pool <= 0:
		return
	var missing := maxf(sim.house_max() - sim.house_hp, 0.0)
	if missing <= 0.5:
		_pay_coins(sim, pool)
		return
	var heal := minf(float(pool), missing)
	sim.house_hp = minf(sim.house_hp + heal, sim.house_max())
	var leftover := pool - int(round(heal))
	if leftover > 0:
		_pay_coins(sim, leftover)


static func _clear_votes(sim: GameSimulation) -> void:
	if sim == null:
		return
	var state := _state(sim)
	state["votes"] = {}
	sim.bargain_state = state


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.bargain_state.is_empty():
		reset(sim)
	return sim.bargain_state
