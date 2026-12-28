extends SceneTree

## New Potting Shed yard traps: Briar Snare, Pumpkin Keg, Holy Water Sprinkler,
## and Tesla Fence Post. Each one buys, plants, triggers, damages or roots, and
## cools down or expires.
##   godot --headless --path . -s res://tests/yard_traps_test.gd

const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["offers", _check_offers()],
		["rank", _check_rank(db)],
		["briar", _check_briar(db)],
		["keg", _check_keg(db)],
		["sprinkler", _check_sprinkler(db)],
		["tesla", _check_tesla(db)],
		["cooldown", _check_place_cooldown(db)],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	if failed:
		quit(1)
		return
	print("YARD TRAPS PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for player in sim.players:
		sim.command_pick(player.id, "flask")
		sim.command_pick_ready(player.id)
	sim.pending_level_ups = 0
	return sim


func _open_shop(sim: GameSimulation, cleared: int) -> void:
	sim.wave_index = cleared - 1
	sim.phase = GameSimulation.Phase.SHOP
	sim.shop_time = 0.0
	for player in sim.players:
		player.shop_ready = false
		player.coins = 240
		player.coin_cents = 24000
		Traps.roll_offers(sim, player)


func _spawn_one(sim: GameSimulation, type_id: String, x: float, y: float) -> EnemyState:
	var data: EnemyData = sim.enemy_defs.get(type_id)
	var enemy := EnemyState.new()
	enemy.id = sim.next_enemy_id
	sim.next_enemy_id += 1
	enemy.type_id = type_id
	enemy.x = x
	enemy.y = y
	enemy.slot_x = x
	enemy.hp = data.max_health if data != null else 40.0
	sim.enemies.append(enemy)
	return enemy


func _check_offers() -> String:
	var wave5 := Traps.offers_for_shop(5)
	if wave5.has(Traps.KEG) or wave5.has(Traps.BRIAR) or wave5.has(Traps.SPRINKLER) or wave5.has(Traps.TESLA):
		return "new traps leaked onto the wave 5 shop"
	var wave10 := Traps.offers_for_shop(10)
	if not wave10.has(Traps.KEG) or not wave10.has(Traps.GOURD):
		return "wave 10 shop should offer the Pumpkin Keg beside the Volunteer Gourd"
	if wave10.has(Traps.BRIAR) or wave10.has(Traps.TESLA):
		return "Briar Snare or Tesla Fence Post opened before their shop"
	var wave15 := Traps.offers_for_shop(15)
	if not wave15.has(Traps.BRIAR) or not wave15.has(Traps.SPRINKLER):
		return "wave 15 shop missed Briar Snare or Holy Water Sprinkler"
	var wave20 := Traps.offers_for_shop(20)
	if not wave20.has(Traps.TESLA):
		return "wave 20 shop missed the Tesla Fence Post"
	if Traps.unlocked(Traps.TESLA, 15):
		return "Tesla Fence Post unlocked before the wave 20 shop"
	return ""


func _check_rank(db: ContentDB) -> String:
	var sim := _fresh(db, 21)
	_open_shop(sim, 15)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.BRIAR):
		return "could not buy the first Briar Snare pack"
	if player.trap_rank != 0:
		return "first Briar pack should stay rank 0"
	if not sim.command_buy_trap(player.id, Traps.BRIAR):
		return "could not buy a second Briar Snare pack"
	if player.trap_rank != 1:
		return "second Briar pack did not raise the trap rank"
	if player.trap_charges != 4:
		return "Briar packs did not stack charges"
	return ""


func _check_briar(db: ContentDB) -> String:
	var sim := _fresh(db, 22)
	_open_shop(sim, 15)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.BRIAR):
		return "could not buy a Briar Snare"
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 960.0, 740.0):
		return "Briar Snare did not plant"
	var elite := _spawn_one(sim, "heavy_zombie", 960.0, 740.0)
	Traps.tick(sim, STEP)
	if elite.stun_left < 1.7:
		return "Briar Snare did not root an elite for about 2s (%.2f)" % elite.stun_left
	var rows := Traps.placed_rows(sim)
	if rows.is_empty() or not bool(rows[0].get("triggered", false)):
		return "Briar Snare did not enter the triggered snap state"
	Traps.tick(sim, Traps.BRIAR_SNAP + 0.05)
	if not Traps.placed_rows(sim).is_empty():
		return "Briar Snare stayed after the snap cooldown"
	return ""


func _check_keg(db: ContentDB) -> String:
	var sim := _fresh(db, 23)
	_open_shop(sim, 10)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.KEG):
		return "could not buy a Pumpkin Keg at the wave 10 shop"
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 960.0, 760.0):
		return "could not plant the Pumpkin Keg"
	var victim := _spawn_one(sim, "regular_zombie", 980.0, 770.0)
	victim.hp = 200.0
	var hp := victim.hp
	var rows := Traps.placed_rows(sim)
	if rows.is_empty():
		return "keg missing after plant"
	var trap_uid := int(rows[0].get("id", 0))
	if Traps.gourd_at(sim, Vector2(960.0, 742.0)) != trap_uid:
		return "clicking the keg did not find the shootable trap"
	if not Traps.pop_gourd(sim, trap_uid, player.id, "shot"):
		return "shooting the keg did not pop it"
	if victim.hp >= hp:
		return "keg burst did not hurt a nearby body"
	if not Traps.placed_rows(sim).is_empty():
		return "popped keg stayed on the hill"
	return ""


func _check_sprinkler(db: ContentDB) -> String:
	var sim := _fresh(db, 24)
	_open_shop(sim, 15)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.SPRINKLER):
		return "could not buy a Holy Water Sprinkler"
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 960.0, 700.0):
		return "could not plant the sprinkler"
	var in_lane := _spawn_one(sim, "regular_zombie", 960.0, 820.0)
	in_lane.hp = 80.0
	var off_lane := _spawn_one(sim, "regular_zombie", 1200.0, 820.0)
	off_lane.hp = 80.0
	var hp := in_lane.hp
	Traps.tick(sim, 0.05)
	if in_lane.hp >= hp:
		return "sprinkler did not chip a body in the lane"
	if in_lane.slow_amount < 0.2:
		return "sprinkler did not slow a body in the lane"
	if off_lane.hp < 80.0:
		return "sprinkler chipped a body outside the lane"
	var rows := Traps.placed_rows(sim)
	if rows.is_empty():
		return "sprinkler vanished on the first pulse"
	var cd := float(rows[0].get("cd", 0.0))
	if cd <= 0.0:
		return "sprinkler did not enter its pulse cooldown"
	Traps.tick(sim, Traps.SPRINKLER_TIME + 1.4)
	if not Traps.placed_rows(sim).is_empty():
		return "sprinkler lasted past its spray window"
	return ""


func _check_tesla(db: ContentDB) -> String:
	var sim := _fresh(db, 25)
	_open_shop(sim, 20)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.TESLA):
		return "could not buy a Tesla Fence Post"
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 960.0, 740.0):
		return "could not plant the Tesla Fence Post"
	var a := _spawn_one(sim, "regular_zombie", 980.0, 760.0)
	var b := _spawn_one(sim, "regular_zombie", 1040.0, 780.0)
	a.hp = 120.0
	b.hp = 120.0
	var hp_a := a.hp
	var hp_b := b.hp
	Traps.tick(sim, 0.05)
	if a.hp >= hp_a:
		return "Tesla Fence Post did not arc to the nearest zombie"
	if b.hp >= hp_b:
		return "Tesla Fence Post did not chain to a nearby zombie"
	var rows := Traps.placed_rows(sim)
	if rows.is_empty():
		return "Tesla Fence Post vanished after one arc"
	if float(rows[0].get("cd", 0.0)) <= 0.0:
		return "Tesla Fence Post did not enter arc cooldown"
	var mid := a.hp
	Traps.tick(sim, 0.2)
	if a.hp < mid - 0.1:
		return "Tesla Fence Post arced again during cooldown"
	Traps.tick(sim, Traps.TESLA_TIME + 1.6)
	if not Traps.placed_rows(sim).is_empty():
		return "Tesla Fence Post lasted past its post window"
	return ""


func _check_place_cooldown(db: ContentDB) -> String:
	var sim := _fresh(db, 26)
	_open_shop(sim, 20)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.TESLA)
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 900.0, 740.0):
		return "could not plant the first Tesla post"
	if sim.command_place_trap(player.id, 980.0, 740.0):
		return "planted a second trap during the place cooldown"
	Traps.tick(sim, Traps.PLACE_COOLDOWN + 0.05)
	if not sim.command_place_trap(player.id, 980.0, 740.0):
		return "place cooldown did not clear for the second Tesla post"
	return ""
