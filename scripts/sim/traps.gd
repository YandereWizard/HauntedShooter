extends RefCounted
class_name Traps

## Potting Shed yard traps. Each defender holds one trap slot. The host owns
## purchases, placement, charges, cooldowns, and triggers. Clients draw the
## snapshotted rows.

const SNARE := "grave_snare"
const SALT := "salt_jar"
const SCARECROW := "scarecrow"
const GOURD := "volunteer_gourd"
const BRIAR := "briar_snare"
const KEG := "pumpkin_keg"
const SPRINKLER := "holy_sprinkler"
const TESLA := "tesla_post"

const IDS: Array[String] = [SNARE, SALT, SCARECROW, GOURD, BRIAR, KEG, SPRINKLER, TESLA]

const PLACE_COOLDOWN := 0.75
const CHARGE_CAP := 6
const MAX_PLACED := 4
const GOURD_SHOP_WAVE := 10
const KEG_SHOP_WAVE := 10
const BRIAR_SHOP_WAVE := 15
const SPRINKLER_SHOP_WAVE := 15
const TESLA_SHOP_WAVE := 20
const RANK_CAP := 2

const SNARE_RADIUS := 42.0
const SNARE_ROOT := 2.3
const SNARE_ELITE := 1.15
const SNARE_COLOSSUS_SLOW := 2.2

const SALT_RADIUS := 88.0
const SALT_TIME := 8.5
const SALT_SLOW := 0.30

const CROW_RADIUS := 250.0
const CROW_TIME := 6.5

const GOURD_RADIUS := 30.0
const GOURD_BURST_RADIUS := 118.0
const GOURD_BURST := 64.0
const CARVED_SCALE := 1.5
const GOURD_AIM := 2.5

const BRIAR_RADIUS := 46.0
const BRIAR_ROOT := 1.8
const BRIAR_ELITE := 2.05
const BRIAR_COLOSSUS_SLOW := 2.6
const BRIAR_SNAP := 0.45
const BRIAR_RANK_ROOT := 0.25
const BRIAR_RANK_CHIP := 18.0

const KEG_RADIUS := 36.0
const KEG_BURST_RADIUS := 148.0
const KEG_BURST := 82.0
const KEG_CHAIN := 168.0

const SPRINKLER_TIME := 9.5
const SPRINKLER_HALF_W := 52.0
const SPRINKLER_REACH := 210.0
const SPRINKLER_SLOW := 0.28
const SPRINKLER_CHIP := 6.0
const SPRINKLER_PULSE := 0.45

const TESLA_TIME := 11.0
const TESLA_RANGE := 160.0
const TESLA_CHAIN_RANGE := 120.0
const TESLA_DAMAGE := 22.0
const TESLA_CD := 0.85
const TESLA_FLASH := 0.22

## Wave-5 shop Rifle price. Potting Shed stays buyable; cards warn when a trap
## would leave a pistol-only wallet short of this gun.
const RIFLE_PRICE := 46
const SWAP_REFUND := 0.5

const CATALOG := {
	SNARE: {
		"id": SNARE,
		"name": "Grave Snare",
		"price": 14,
		"pack": 3,
		"unlock_wave": 5,
		"summary": "Roots the first body that steps in. Elites break sooner. The Colossus only slows.",
	},
	SALT: {
		"id": SALT,
		"name": "Salt Jar",
		"price": 16,
		"pack": 3,
		"unlock_wave": 5,
		"summary": "An 8.5s salt patch. Slows 30% and sets up the salt-and-fire Purge.",
	},
	SCARECROW: {
		"id": SCARECROW,
		"name": "Scarecrow",
		"price": 18,
		"pack": 2,
		"unlock_wave": 5,
		"summary": "Lures nearby undead off the house for up to 6.5 seconds.",
	},
	GOURD: {
		"id": GOURD,
		"name": "Volunteer Gourd",
		"price": 20,
		"pack": 2,
		"unlock_wave": GOURD_SHOP_WAVE,
		"summary": "A planted pumpkin. Shoot it to burst. A Rindwalker blast pops it too.",
	},
	KEG: {
		"id": KEG,
		"name": "Pumpkin Keg",
		"price": 22,
		"pack": 2,
		"unlock_wave": KEG_SHOP_WAVE,
		"summary": "Shoot the keg to blast a pack. Nearby kegs chain-pop. Rank 1-2 hit harder.",
	},
	BRIAR: {
		"id": BRIAR,
		"name": "Briar Snare",
		"price": 18,
		"pack": 2,
		"unlock_wave": BRIAR_SHOP_WAVE,
		"summary": "Bear-trap jaws wrapped in briars. Roots elites longer than a Grave Snare.",
	},
	SPRINKLER: {
		"id": SPRINKLER,
		"name": "Holy Water Sprinkler",
		"price": 20,
		"pack": 2,
		"unlock_wave": SPRINKLER_SHOP_WAVE,
		"summary": "Sprays a lane for 9.5s. Slows and chips bodies. Rank lengthens the spray.",
	},
	TESLA: {
		"id": TESLA,
		"name": "Tesla Fence Post",
		"price": 24,
		"pack": 2,
		"unlock_wave": TESLA_SHOP_WAVE,
		"summary": "Arcs to a nearby zombie, then chains. Rank adds another hop.",
	},
}


static func reset(sim: GameSimulation) -> void:
	sim.trap_state = {"next_id": 1, "placed": []}


static func snapshot(sim: GameSimulation) -> Dictionary:
	var src := _state(sim)
	var rows: Array = []
	for row in src.get("placed", []):
		if typeof(row) == TYPE_DICTIONARY:
			rows.append((row as Dictionary).duplicate(true))
	return {
		"next_id": int(src.get("next_id", 1)),
		"placed": rows,
	}


static func apply_snapshot(sim: GameSimulation, data: Dictionary) -> void:
	if data.is_empty():
		reset(sim)
		return
	var rows: Array = []
	for row in data.get("placed", []):
		if typeof(row) == TYPE_DICTIONARY:
			rows.append((row as Dictionary).duplicate(true))
	sim.trap_state = {
		"next_id": int(data.get("next_id", 1)),
		"placed": rows,
	}


static func offers_for_shop(cleared: int) -> Array[String]:
	var shop := cleared
	if shop < 5:
		shop = 5
	if shop < GOURD_SHOP_WAVE:
		return [SNARE, SALT, SCARECROW]
	match shop:
		10:
			return [SNARE, GOURD, KEG]
		15:
			return [BRIAR, SPRINKLER, KEG]
		20:
			return [TESLA, BRIAR, SPRINKLER]
		_:
			return [TESLA, KEG, GOURD]


static func catalog_row(trap_id: String) -> Dictionary:
	if not CATALOG.has(trap_id):
		return {}
	return (CATALOG[trap_id] as Dictionary).duplicate(true)


static func display_name(trap_id: String) -> String:
	var row := catalog_row(trap_id)
	return str(row.get("name", trap_id))


static func price_of(trap_id: String) -> int:
	return int(catalog_row(trap_id).get("price", 0))


static func pack_of(trap_id: String) -> int:
	return int(catalog_row(trap_id).get("pack", 0))


static func unlocked(trap_id: String, shop_wave: int) -> bool:
	var row := catalog_row(trap_id)
	if row.is_empty():
		return false
	return shop_wave >= int(row.get("unlock_wave", 99))


static func swap_refund(player: PlayerState, trap_id: String) -> int:
	if player == null or player.trap_id == "" or player.trap_id == trap_id:
		return 0
	if player.trap_charges <= 0:
		return 0
	var pack := pack_of(player.trap_id)
	var price := price_of(player.trap_id)
	if pack <= 0 or price <= 0:
		return 0
	return int(floor(float(price) * float(player.trap_charges) / float(pack) * SWAP_REFUND))


static func pistol_only(player: PlayerState) -> bool:
	if player == null:
		return false
	if player.owned_weapons.has("rifle") or player.owned_weapons.has("smg"):
		return false
	for id in player.owned_weapons:
		var gun := str(id)
		if gun != "" and gun != "starter_pistol":
			return false
	return true


static func rifle_warning(sim: GameSimulation, player: PlayerState, trap_id: String) -> String:
	if sim == null or player == null:
		return ""
	if sim.reached_wave() != 5:
		return ""
	if not pistol_only(player):
		return ""
	var price := price_of(trap_id)
	if price <= 0 or player.coins < price:
		return ""
	if player.coins - price + swap_refund(player, trap_id) >= RIFLE_PRICE:
		return ""
	return "Leaves too few coins for the 46-coin Rifle"


static func swap_note(player: PlayerState, trap_id: String) -> String:
	if player == null or player.trap_id == "" or player.trap_id == trap_id:
		return ""
	if player.trap_charges <= 0:
		return ""
	var held := display_name(player.trap_id)
	var refund := swap_refund(player, trap_id)
	var charge_word := "charge" if player.trap_charges == 1 else "charges"
	if refund > 0:
		return "Replaces your %d leftover %s %s · refunds %d coins" % [player.trap_charges, held, charge_word, refund]
	return "Replaces your %d leftover %s %s" % [player.trap_charges, held, charge_word]


static func roll_offers(sim: GameSimulation, player: PlayerState) -> void:
	if player == null:
		return
	player.trap_offers = offers_for_shop(sim.reached_wave())


static func buy(sim: GameSimulation, player: PlayerState, trap_id: String) -> bool:
	if sim == null or player == null or not player.active:
		return false
	if sim.phase != GameSimulation.Phase.SHOP:
		return false
	if not player.trap_offers.has(trap_id) or not unlocked(trap_id, sim.reached_wave()):
		return false
	var price := price_of(trap_id)
	var pack := pack_of(trap_id)
	if price <= 0 or pack <= 0 or player.coins < price:
		return false
	var refund := swap_refund(player, trap_id)
	var same := player.trap_id == trap_id and player.trap_charges > 0
	if player.trap_id != "" and player.trap_id != trap_id and player.trap_charges > 0:
		player.trap_charges = 0
		player.trap_rank = 0
	sim._spend(player, price)
	if refund > 0:
		sim._sync_wallet(player)
		player.coin_cents += refund * 100
		player.coins = player.coin_cents / 100
	player.trap_id = trap_id
	player.trap_charges = mini(player.trap_charges + pack, CHARGE_CAP)
	if same:
		player.trap_rank = mini(player.trap_rank + 1, RANK_CAP)
	elif player.trap_rank < 0:
		player.trap_rank = 0
	sim.purchase_log.append("buy trap %s" % trap_id)
	sim.events.append({
		"kind": "purchase",
		"player_id": player.id,
		"id": trap_id,
		"what": "trap",
	})
	sim.events.append({
		"kind": "trap_bought",
		"player_id": player.id,
		"id": trap_id,
		"charges": player.trap_charges,
	})
	return true


static func hill_ok(sim: GameSimulation, x: float, y: float) -> bool:
	if sim == null or sim.config == null:
		return false
	var left := sim.config.spawn_x_min
	var right := sim.config.spawn_x_max
	var top := sim.config.attack_line_y + 24.0
	var bottom := sim.config.spawn_y - 36.0
	return x >= left and x <= right and y >= top and y <= bottom


static func placed_count(sim: GameSimulation, player_id: int) -> int:
	var n := 0
	for row in _placed(sim):
		if int(row.get("owner_id", 0)) == player_id:
			n += 1
	return n


static func plant_house_gourd(sim: GameSimulation, x: float, y: float) -> bool:
	if sim == null or not hill_ok(sim, x, y):
		return false
	var state := _state(sim)
	var trap_uid := int(state.get("next_id", 1))
	state["next_id"] = trap_uid + 1
	var row := {
		"id": trap_uid,
		"kind": GOURD,
		"owner_id": 0,
		"x": x,
		"y": y,
		"life": 0.0,
		"armed": true,
		"greenhouse": true,
	}
	var placed: Array = state.get("placed", [])
	placed.append(row)
	state["placed"] = placed
	sim.trap_state = state
	sim.events.append({
		"kind": "trap_placed",
		"player_id": 0,
		"id": GOURD,
		"trap_id": trap_uid,
		"pos": Vector2(x, y),
		"charges": 0,
		"greenhouse": true,
	})
	return true


static func place(sim: GameSimulation, player: PlayerState, x: float, y: float) -> bool:
	if sim == null or player == null or not player.active:
		return false
	if sim.phase != GameSimulation.Phase.COMBAT and sim.phase != GameSimulation.Phase.PREP:
		return false
	if player.trap_id == "" or player.trap_charges <= 0:
		return false
	if player.trap_place_cd > 0.0:
		return false
	if placed_count(sim, player.id) >= MAX_PLACED:
		return false
	if not hill_ok(sim, x, y):
		return false
	var trap_id := player.trap_id
	player.trap_charges -= 1
	var rank := clampi(player.trap_rank, 0, RANK_CAP)
	if player.trap_charges <= 0:
		player.trap_charges = 0
		player.trap_id = ""
		player.trap_rank = 0
	player.trap_place_cd = PLACE_COOLDOWN
	var state := _state(sim)
	var trap_uid := int(state.get("next_id", 1))
	state["next_id"] = trap_uid + 1
	var life := 0.0
	if trap_id == SALT:
		life = SALT_TIME
	elif trap_id == SCARECROW:
		life = CROW_TIME
	elif trap_id == SPRINKLER:
		life = SPRINKLER_TIME + 1.2 * float(rank)
	elif trap_id == TESLA:
		life = TESLA_TIME + 1.4 * float(rank)
	var row := {
		"id": trap_uid,
		"kind": trap_id,
		"owner_id": player.id,
		"x": x,
		"y": y,
		"life": life,
		"armed": true,
		"triggered": false,
		"rank": rank,
		"cd": 0.0,
		"flash": 0.0,
	}
	var placed: Array = state.get("placed", [])
	placed.append(row)
	state["placed"] = placed
	sim.trap_state = state
	sim.events.append({
		"kind": "trap_placed",
		"player_id": player.id,
		"id": trap_id,
		"trap_id": trap_uid,
		"pos": Vector2(x, y),
		"charges": player.trap_charges,
	})
	return true


static func tick(sim: GameSimulation, delta: float) -> void:
	if sim == null:
		return
	for player in sim.players:
		player.trap_place_cd = maxf(player.trap_place_cd - delta, 0.0)
		if player.gourd_aim_left > 0.0:
			player.gourd_aim_left = maxf(player.gourd_aim_left - delta, 0.0)
			if player.gourd_aim_left <= 0.0:
				player.priority_gourd_id = -1
	var keep: Array = []
	for row in _placed(sim):
		var kind := str(row.get("kind", ""))
		var owner := sim.player_by_id(int(row.get("owner_id", 0)))
		if kind == SNARE:
			if _tick_snare(sim, row, owner):
				keep.append(row)
			continue
		if kind == SALT:
			row["life"] = float(row.get("life", 0.0)) - delta
			_tick_salt(sim, row, owner)
			if float(row.get("life", 0.0)) > 0.0:
				keep.append(row)
			else:
				sim.events.append({
					"kind": "trap_expired",
					"id": SALT,
					"trap_id": int(row.get("id", 0)),
					"pos": Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0))),
				})
			continue
		if kind == SCARECROW:
			row["life"] = float(row.get("life", 0.0)) - delta
			if float(row.get("life", 0.0)) > 0.0:
				keep.append(row)
			else:
				sim.events.append({
					"kind": "trap_expired",
					"id": SCARECROW,
					"trap_id": int(row.get("id", 0)),
					"pos": Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0))),
				})
			continue
		if kind == GOURD or kind == KEG:
			keep.append(row)
			continue
		if kind == BRIAR:
			if _tick_briar(sim, row, owner, delta):
				keep.append(row)
			continue
		if kind == SPRINKLER:
			row["life"] = float(row.get("life", 0.0)) - delta
			row["cd"] = float(row.get("cd", 0.0)) - delta
			row["flash"] = maxf(float(row.get("flash", 0.0)) - delta, 0.0)
			if float(row.get("cd", 0.0)) <= 0.0:
				_tick_sprinkler(sim, row, owner)
				row["cd"] = SPRINKLER_PULSE
				row["flash"] = 0.18
			if float(row.get("life", 0.0)) > 0.0:
				keep.append(row)
			else:
				sim.events.append({
					"kind": "trap_expired",
					"id": SPRINKLER,
					"trap_id": int(row.get("id", 0)),
					"pos": Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0))),
				})
			continue
		if kind == TESLA:
			row["life"] = float(row.get("life", 0.0)) - delta
			row["cd"] = float(row.get("cd", 0.0)) - delta
			row["flash"] = maxf(float(row.get("flash", 0.0)) - delta, 0.0)
			if float(row.get("cd", 0.0)) <= 0.0:
				if _tick_tesla(sim, row, owner):
					row["cd"] = TESLA_CD
					row["flash"] = TESLA_FLASH
				else:
					row["cd"] = 0.18
			if float(row.get("life", 0.0)) > 0.0:
				keep.append(row)
			else:
				sim.events.append({
					"kind": "trap_expired",
					"id": TESLA,
					"trap_id": int(row.get("id", 0)),
					"pos": Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0))),
				})
			continue
	var state := _state(sim)
	state["placed"] = keep
	sim.trap_state = state


static func lure_goal(sim: GameSimulation, enemy: EnemyState) -> Vector2:
	if sim == null or enemy == null or enemy.hp <= 0.0:
		return Vector2.INF
	var best := Vector2.INF
	var best_d := CROW_RADIUS
	var here := Vector2(enemy.x, enemy.y)
	for row in _placed(sim):
		if str(row.get("kind", "")) != SCARECROW:
			continue
		if float(row.get("life", 0.0)) <= 0.0:
			continue
		var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
		var dist := here.distance_to(at)
		if dist <= best_d:
			best_d = dist
			best = at
	return best


static func is_shootable(kind: String) -> bool:
	return kind == GOURD or kind == KEG


static func gourd_by_id(sim: GameSimulation, trap_uid: int) -> Dictionary:
	for row in _placed(sim):
		if int(row.get("id", 0)) == trap_uid and is_shootable(str(row.get("kind", ""))):
			return row
	return {}


static func gourd_at(sim: GameSimulation, point: Vector2) -> int:
	var best := -1
	var best_d := 46.0
	for row in _placed(sim):
		if not is_shootable(str(row.get("kind", ""))):
			continue
		var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)) - 18.0)
		var dist := point.distance_to(at)
		if dist <= best_d:
			best_d = dist
			best = int(row.get("id", 0))
	return best


static func aimed_gourd(sim: GameSimulation, player: PlayerState) -> Dictionary:
	if player == null or player.priority_gourd_id < 0 or player.gourd_aim_left <= 0.0:
		return {}
	return gourd_by_id(sim, player.priority_gourd_id)


static func aim_gourd(sim: GameSimulation, player: PlayerState, trap_uid: int) -> bool:
	if sim == null or player == null or not player.active:
		return false
	if sim.phase != GameSimulation.Phase.COMBAT:
		return false
	var row := gourd_by_id(sim, trap_uid)
	if row.is_empty():
		return false
	player.priority_gourd_id = trap_uid
	player.gourd_aim_left = GOURD_AIM
	player.priority_enemy_id = -1
	player.priority_time = 0.0
	return true


static func pop_aimed(sim: GameSimulation, player: PlayerState) -> bool:
	var row := aimed_gourd(sim, player)
	if row.is_empty():
		return false
	return pop_gourd(sim, int(row.get("id", 0)), player.id if player != null else 0, "shot")


static func projectile_hits_gourd(sim: GameSimulation, shot: ProjectileState, previous: Vector2) -> bool:
	if sim == null or shot == null:
		return false
	var current := Vector2(shot.x, shot.y)
	for row in _placed(sim):
		var kind := str(row.get("kind", ""))
		if not is_shootable(kind):
			continue
		var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)) - 16.0)
		var dist := _segment_distance(previous, current, at)
		var hit_r := (KEG_RADIUS if kind == KEG else GOURD_RADIUS) + 10.0
		if dist <= hit_r:
			pop_gourd(sim, int(row.get("id", 0)), shot.owner_id, "shot")
			return true
	return false


static func on_rind_burst(sim: GameSimulation, at: Vector2, owner_id: int) -> void:
	if sim == null:
		return
	var hits: Array[int] = []
	for row in _placed(sim):
		if not is_shootable(str(row.get("kind", ""))):
			continue
		var pos := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
		if pos.distance_to(at) <= Rindwalker.BURST_RADIUS + 8.0:
			hits.append(int(row.get("id", 0)))
	for trap_uid in hits:
		pop_gourd(sim, trap_uid, owner_id, "rind")


static func pop_gourd(sim: GameSimulation, trap_uid: int, popper_id: int, cause: String) -> bool:
	var state := _state(sim)
	var placed: Array = state.get("placed", [])
	var found: Dictionary = {}
	var keep: Array = []
	for row in placed:
		if int(row.get("id", 0)) == trap_uid and is_shootable(str(row.get("kind", ""))) and found.is_empty():
			found = row
			continue
		keep.append(row)
	if found.is_empty():
		return false
	state["placed"] = keep
	sim.trap_state = state
	var kind := str(found.get("kind", GOURD))
	var planter := int(found.get("owner_id", 0))
	var rank := clampi(int(found.get("rank", 0)), 0, RANK_CAP)
	var carved := popper_id != 0 and planter != 0 and popper_id != planter
	var dealt := gourd_damage(sim) * (CARVED_SCALE if carved else 1.0)
	var radius := GOURD_BURST_RADIUS
	var event_kind := "gourd_burst"
	if kind == KEG:
		dealt = keg_damage(sim, rank)
		radius = KEG_BURST_RADIUS + 10.0 * float(rank)
		event_kind = "keg_burst"
		carved = false
	var at := Vector2(float(found.get("x", 0.0)), float(found.get("y", 0.0)))
	sim.note_trap_trigger()
	sim.events.append({
		"kind": event_kind,
		"trap_id": trap_uid,
		"pos": at,
		"radius": radius,
		"damage": dealt,
		"carved": carved,
		"callout": "Carved!" if carved else "",
		"cause": cause,
		"owner_id": popper_id,
		"planter_id": planter,
	})
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if Vector2(enemy.x, enemy.y).distance_to(at) > radius:
			continue
		sim.hurt_enemy(enemy, dealt, popper_id, Vector2(enemy.x, enemy.y), "", event_kind)
	if kind == KEG:
		var chained: Array[int] = []
		for row in keep:
			if str(row.get("kind", "")) != KEG:
				continue
			var pos := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
			if pos.distance_to(at) <= KEG_CHAIN:
				chained.append(int(row.get("id", 0)))
		for other_id in chained:
			pop_gourd(sim, other_id, popper_id, "chain")
	for player in sim.players:
		if player.priority_gourd_id == trap_uid:
			player.priority_gourd_id = -1
			player.gourd_aim_left = 0.0
	return true


static func gourd_damage(sim: GameSimulation) -> float:
	var wave := maxi(sim.reached_wave(), 1)
	var scale: float = RunRules.table_health_scale(wave)
	scale *= 1.0 + 0.12 * float(maxi(sim.players.size(), 1) - 1)
	return GOURD_BURST * scale


static func keg_damage(sim: GameSimulation, rank: int = 0) -> float:
	var wave := maxi(sim.reached_wave(), 1)
	var scale: float = RunRules.table_health_scale(wave)
	scale *= 1.0 + 0.12 * float(maxi(sim.players.size(), 1) - 1)
	scale *= 1.0 + 0.14 * float(clampi(rank, 0, RANK_CAP))
	return KEG_BURST * scale


static func placed_rows(sim: GameSimulation) -> Array:
	return _placed(sim)


static func _tick_snare(sim: GameSimulation, row: Dictionary, owner: PlayerState) -> bool:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var best: EnemyState = null
	var best_d := SNARE_RADIUS
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var dist := Vector2(enemy.x, enemy.y).distance_to(at)
		if dist <= best_d:
			best_d = dist
			best = enemy
	if best == null:
		return true
	if best.type_id == "grave_colossus":
		StatusRules.apply_slow(sim, best, RunRules.COLOSSUS_SLOW_CAP, SNARE_COLOSSUS_SLOW, owner)
	elif RunRules.is_elite(best.type_id):
		StatusRules.apply_hard_control(sim, best, SNARE_ELITE, owner)
	else:
		StatusRules.apply_hard_control(sim, best, SNARE_ROOT, owner)
	sim.note_trap_trigger()
	sim.events.append({
		"kind": "trap_snare",
		"trap_id": int(row.get("id", 0)),
		"enemy_id": best.id,
		"pos": at,
		"elite": RunRules.is_elite(best.type_id),
		"colossus": best.type_id == "grave_colossus",
	})
	return false


static func _tick_briar(sim: GameSimulation, row: Dictionary, owner: PlayerState, delta: float) -> bool:
	if bool(row.get("triggered", false)):
		row["life"] = float(row.get("life", 0.0)) - delta
		return float(row.get("life", 0.0)) > 0.0
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var rank := clampi(int(row.get("rank", 0)), 0, RANK_CAP)
	var best: EnemyState = null
	var best_d := BRIAR_RADIUS
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var dist := Vector2(enemy.x, enemy.y).distance_to(at)
		if dist <= best_d:
			best_d = dist
			best = enemy
	if best == null:
		return true
	var elite_root := BRIAR_ELITE + BRIAR_RANK_ROOT * float(rank)
	if best.type_id == "grave_colossus":
		StatusRules.apply_slow(sim, best, RunRules.COLOSSUS_SLOW_CAP, BRIAR_COLOSSUS_SLOW, owner)
	elif RunRules.is_elite(best.type_id):
		StatusRules.apply_hard_control(sim, best, elite_root, owner)
	else:
		StatusRules.apply_hard_control(sim, best, BRIAR_ROOT, owner)
	if rank >= 2:
		sim.hurt_enemy(best, BRIAR_RANK_CHIP, owner.id if owner != null else 0, at, "", "briar_snare")
	row["triggered"] = true
	row["armed"] = false
	row["life"] = BRIAR_SNAP
	sim.note_trap_trigger()
	sim.events.append({
		"kind": "trap_briar",
		"trap_id": int(row.get("id", 0)),
		"enemy_id": best.id,
		"pos": at,
		"elite": RunRules.is_elite(best.type_id),
		"colossus": best.type_id == "grave_colossus",
	})
	return true


static func _in_sprinkler_lane(at: Vector2, enemy: EnemyState) -> bool:
	if absf(enemy.x - at.x) > SPRINKLER_HALF_W:
		return false
	var dy := enemy.y - at.y
	return dy >= -36.0 and dy <= SPRINKLER_REACH


static func _tick_sprinkler(sim: GameSimulation, row: Dictionary, owner: PlayerState) -> void:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var rank := clampi(int(row.get("rank", 0)), 0, RANK_CAP)
	var chip := SPRINKLER_CHIP + 1.5 * float(rank)
	var slow := SPRINKLER_SLOW + 0.04 * float(rank)
	var owner_id := owner.id if owner != null else 0
	var hit := 0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if not _in_sprinkler_lane(at, enemy):
			continue
		StatusRules.apply_slow(sim, enemy, slow, 0.55, owner)
		sim.hurt_enemy(enemy, chip, owner_id, Vector2(enemy.x, enemy.y), "", "holy_sprinkler")
		hit += 1
	if hit > 0:
		sim.note_trap_trigger()
		sim.events.append({
			"kind": "sprinkler_pulse",
			"trap_id": int(row.get("id", 0)),
			"pos": at,
			"hits": hit,
		})


static func _tick_tesla(sim: GameSimulation, row: Dictionary, owner: PlayerState) -> bool:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var rank := clampi(int(row.get("rank", 0)), 0, RANK_CAP)
	var hops := 2 + rank
	var owner_id := owner.id if owner != null else 0
	var first: EnemyState = null
	var best_d := TESLA_RANGE
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		var dist := Vector2(enemy.x, enemy.y).distance_to(at)
		if dist <= best_d:
			best_d = dist
			first = enemy
	if first == null:
		return false
	var chained: Array[EnemyState] = [first]
	var cursor := first
	for _hop in hops:
		var next: EnemyState = null
		var next_d := TESLA_CHAIN_RANGE
		for enemy in sim.enemies:
			if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
				continue
			if chained.has(enemy):
				continue
			var dist := Vector2(enemy.x, enemy.y).distance_to(Vector2(cursor.x, cursor.y))
			if dist <= next_d:
				next_d = dist
				next = enemy
		if next == null:
			break
		chained.append(next)
		cursor = next
	var ids: Array = []
	var points: Array = [at]
	for body in chained:
		var dealt := TESLA_DAMAGE + 4.0 * float(rank)
		sim.hurt_enemy(body, dealt, owner_id, Vector2(body.x, body.y), "", "tesla_post")
		ids.append(body.id)
		points.append(Vector2(body.x, body.y))
	sim.note_trap_trigger()
	sim.events.append({
		"kind": "trap_tesla",
		"trap_id": int(row.get("id", 0)),
		"pos": at,
		"ids": ids,
		"points": points,
	})
	return true


static func _tick_salt(sim: GameSimulation, row: Dictionary, owner: PlayerState) -> void:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or sim.is_untargetable(enemy):
			continue
		if Vector2(enemy.x, enemy.y).distance_to(at) > SALT_RADIUS:
			continue
		StatusRules.apply_slow(sim, enemy, SALT_SLOW, 0.35, owner)
		StatusRules.mark_status(sim, enemy, "salted", 0.45, owner)


static func _segment_distance(start: Vector2, finish: Vector2, point: Vector2) -> float:
	var span := finish - start
	var length_sq := span.length_squared()
	if length_sq < 0.001:
		return start.distance_to(point)
	var t := clampf((point - start).dot(span) / length_sq, 0.0, 1.0)
	return (start + span * t).distance_to(point)


static func _placed(sim: GameSimulation) -> Array:
	return _state(sim).get("placed", [])


static func _state(sim: GameSimulation) -> Dictionary:
	if sim.trap_state.is_empty():
		reset(sim)
	return sim.trap_state
