extends SceneTree

## Potting Shed traps and The Obituaries shop preview.
##   godot --headless --path . -s res://tests/shop_additions_test.gd

const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["offers", _check_offers(db)],
		["purchase", _check_purchase(db)],
		["slot", _check_slot(db)],
		["place", _check_place(db)],
		["snare", _check_snare(db)],
		["salt", _check_salt(db)],
		["salt rind", _check_salt_rind(db)],
		["scarecrow", _check_crow(db)],
		["gourd", _check_gourd(db)],
		["carved", _check_carved(db)],
		["rind pop", _check_rind_pop(db)],
		["obituaries", _check_obituaries(db)],
		["stages", _check_stages(db)],
		["snapshot", _check_snapshot(db)],
		["cooldown", _check_cooldown(db)],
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
	print("SHOP ADDITIONS PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int, players: int = 1) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, players, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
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
		player.coins = 200
		player.coin_cents = 20000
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


func _check_offers(db: ContentDB) -> String:
	var first := Traps.offers_for_shop(5)
	if first.size() != 3:
		return "wave 5 shop should offer 3 traps, got %d" % first.size()
	if first.has(Traps.GOURD):
		return "Volunteer Gourd should stay off the wave 5 shop"
	if not first.has(Traps.SNARE) or not first.has(Traps.SALT) or not first.has(Traps.SCARECROW):
		return "wave 5 shop missed a starting trap"
	var later := Traps.offers_for_shop(10)
	if later.size() != 3:
		return "wave 10 shop should still offer 3 traps"
	if not later.has(Traps.GOURD):
		return "Volunteer Gourd should appear from the wave 10 shop"
	var sim := _fresh(db, 3)
	_open_shop(sim, 5)
	var player := sim.players[0]
	if player.trap_offers.size() != 3:
		return "opening the shop did not roll trap offers"
	return ""


func _check_purchase(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	_open_shop(sim, 5)
	var player := sim.players[0]
	var before := player.coins
	if not sim.command_shop(player.id, "trap", Traps.SNARE):
		return "buying Grave Snare failed"
	if player.coins != before - 14:
		return "Grave Snare did not cost 14"
	if player.trap_id != Traps.SNARE or player.trap_charges != 3:
		return "Grave Snare pack did not fill the slot"
	if sim.command_shop(player.id, "trap", Traps.GOURD):
		return "gourd sold before the wave 10 shop"
	player.coins = 10
	player.coin_cents = 1000
	if sim.command_shop(player.id, "trap", Traps.SALT):
		return "bought a Salt Jar without the coins"
	return ""


func _check_slot(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	_open_shop(sim, 10)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.SNARE):
		return "could not buy the first pack"
	if not sim.command_buy_trap(player.id, Traps.SNARE):
		return "could not stack a second Grave Snare pack"
	if player.trap_charges != 6:
		return "same-trap packs should stack to the charge cap"
	if not sim.command_buy_trap(player.id, Traps.GOURD):
		return "could not replace the slot with a Volunteer Gourd"
	if player.trap_id != Traps.GOURD or player.trap_charges != 2:
		return "buying a different trap should replace the slot"
	return ""


func _check_place(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	_open_shop(sim, 5)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.SALT)
	sim.phase = GameSimulation.Phase.COMBAT
	if sim.command_place_trap(player.id, 40.0, 200.0):
		return "placed a trap off the hill"
	var x := (db.config.spawn_x_min + db.config.spawn_x_max) * 0.5
	var y := db.config.attack_line_y + 180.0
	if not sim.command_place_trap(player.id, x, y):
		return "could not place a Salt Jar on the hill"
	if player.trap_charges != 2:
		return "placing a trap did not spend a charge"
	if Traps.placed_rows(sim).size() != 1:
		return "placed trap missing from the hill"
	if sim.command_place_trap(player.id, x + 20.0, y):
		return "placed a second trap during the cooldown"
	return ""


func _check_snare(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	_open_shop(sim, 5)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.SNARE)
	sim.phase = GameSimulation.Phase.COMBAT
	var x := 960.0
	var y := 720.0
	if not sim.command_place_trap(player.id, x, y):
		return "snare did not plant"
	var regular := _spawn_one(sim, "regular_zombie", x, y)
	Traps.tick(sim, STEP)
	if regular.stun_left < 1.5:
		return "Grave Snare did not root a regular for about 2s"
	if not Traps.placed_rows(sim).is_empty():
		return "Grave Snare stayed after it caught a body"
	player.trap_place_cd = 0.0
	sim.command_place_trap(player.id, x, y)
	var elite := _spawn_one(sim, "heavy_zombie", x, y)
	Traps.tick(sim, STEP)
	if elite.stun_left < 0.7 or elite.stun_left > 1.3:
		return "elite root was not about 1s (%.2f)" % elite.stun_left
	player.trap_place_cd = 0.0
	player.trap_id = Traps.SNARE
	player.trap_charges = 1
	sim.command_place_trap(player.id, x, y)
	var boss := _spawn_one(sim, "grave_colossus", x, y)
	Traps.tick(sim, STEP)
	if boss.stun_left > 0.05:
		return "Grave Snare rooted the Colossus"
	if boss.slow_left <= 0.0:
		return "Grave Snare did not slow the Colossus"
	return ""


func _check_salt(db: ContentDB) -> String:
	var sim := _fresh(db, 8)
	_open_shop(sim, 5)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.SALT)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.command_place_trap(player.id, 960.0, 740.0)
	var enemy := _spawn_one(sim, "regular_zombie", 960.0, 740.0)
	Traps.tick(sim, 0.1)
	if enemy.slow_amount < 0.24:
		return "Salt Jar did not slow 25%"
	var row := StatusRules.row(sim, enemy)
	if float(row.get("salted", 0.0)) <= 0.0:
		return "Salt Jar did not mark the body salted"
	StatusRules.mark_status(sim, enemy, "burn", 1.0, player)
	StatusRules.try_combos(sim, enemy, player, false, false)
	var saw_purge := false
	for event in sim.events:
		if str(event.get("kind", "")) == "combo" and str(event.get("id", "")) == "purge":
			saw_purge = true
	if not saw_purge:
		return "salted plus burn did not open Purge"
	Traps.tick(sim, 8.6)
	if not Traps.placed_rows(sim).is_empty():
		return "Salt Jar lasted past 8.5 seconds"
	return ""


func _check_salt_rind(db: ContentDB) -> String:
	var sim := _fresh(db, 18)
	_open_shop(sim, 5)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.SALT)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.command_place_trap(player.id, 960.0, 740.0)
	var rind := _spawn_one(sim, "rindwalker", 960.0, 740.0)
	Rindwalker.arm(sim, rind)
	rind.hp = 70.0
	Rindwalker.crack(sim, rind, player.id, "starter_pistol")
	Traps.tick(sim, 0.1)
	var salted_row := StatusRules.row(sim, rind)
	if float(salted_row.get("salted", 0.0)) <= 0.0:
		return "Salt Jar did not mark the Lit Rindwalker salted"
	var near := _spawn_one(sim, "regular_zombie", 978.0, 748.0)
	near.hp = 200.0
	var hp_before := near.hp
	rind.hp = 0.0
	Rindwalker.on_death(sim, rind, player.id, "starter_pistol")
	var salted_dealt := hp_before - near.hp
	var plain := _fresh(db, 19)
	plain.phase = GameSimulation.Phase.COMBAT
	var lone := _spawn_one(plain, "rindwalker", 960.0, 740.0)
	Rindwalker.arm(plain, lone)
	lone.hp = 70.0
	Rindwalker.crack(plain, lone, plain.players[0].id, "starter_pistol")
	var other := _spawn_one(plain, "regular_zombie", 978.0, 748.0)
	other.hp = 200.0
	var other_before := other.hp
	lone.hp = 0.0
	Rindwalker.on_death(plain, lone, plain.players[0].id, "starter_pistol")
	var plain_dealt := other_before - other.hp
	if salted_dealt < plain_dealt * 1.2:
		return "Salt Jar did not amplify the Lit Rindwalker burst (%.1f vs %.1f)" % [salted_dealt, plain_dealt]
	var saw_flash := false
	for event in sim.events:
		if str(event.get("kind", "")) == "salt_flash":
			saw_flash = true
	if not saw_flash:
		return "Salt-Jar-salted Lit burst did not emit a salt-flash event"
	return ""


func _check_crow(db: ContentDB) -> String:
	var sim := _fresh(db, 9)
	_open_shop(sim, 5)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.SCARECROW):
		return "could not buy a Scarecrow"
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 900.0, 780.0):
		return "could not plant the Scarecrow"
	var enemy := _spawn_one(sim, "regular_zombie", 980.0, 860.0)
	var lure := Traps.lure_goal(sim, enemy)
	if lure == Vector2.INF:
		return "Scarecrow did not lure a nearby body"
	sim.spawn_queue.clear()
	sim.enemies = [enemy]
	var before := Vector2(enemy.x, enemy.y).distance_to(lure)
	for _i in 30:
		sim._move_enemies(STEP)
		sim.consume_events()
	var after := Vector2(enemy.x, enemy.y).distance_to(Vector2(900.0, 780.0))
	if after >= before - 4.0:
		return "lured body did not walk toward the Scarecrow"
	Traps.tick(sim, 6.6)
	if Traps.lure_goal(sim, enemy) != Vector2.INF:
		return "Scarecrow kept luring after 6.5 seconds"
	return ""


func _check_gourd(db: ContentDB) -> String:
	var sim := _fresh(db, 10)
	_open_shop(sim, 10)
	var player := sim.players[0]
	if not sim.command_buy_trap(player.id, Traps.GOURD):
		return "could not buy a Volunteer Gourd at the wave 10 shop"
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 960.0, 760.0):
		return "could not plant the gourd"
	var victim := _spawn_one(sim, "regular_zombie", 970.0, 770.0)
	var hp := victim.hp
	var rows := Traps.placed_rows(sim)
	if rows.is_empty():
		return "gourd missing after plant"
	var trap_uid := int(rows[0].get("id", 0))
	if not sim.command_aim_gourd(player.id, trap_uid):
		return "could not aim the planted gourd"
	if not Traps.pop_gourd(sim, trap_uid, player.id, "shot"):
		return "shooting the gourd did not pop it"
	if victim.hp >= hp:
		return "gourd burst did not hurt a nearby body"
	if not Traps.placed_rows(sim).is_empty():
		return "popped gourd stayed on the hill"
	return ""


func _check_carved(db: ContentDB) -> String:
	var sim := _fresh(db, 11, 2)
	_open_shop(sim, 10)
	var planter := sim.players[0]
	var popper := sim.players[1]
	sim.command_buy_trap(planter.id, Traps.GOURD)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.command_place_trap(planter.id, 960.0, 760.0)
	var rows := Traps.placed_rows(sim)
	var trap_uid := int(rows[0].get("id", 0))
	Traps.pop_gourd(sim, trap_uid, popper.id, "shot")
	var carved := false
	var dealt := 0.0
	for event in sim.events:
		if str(event.get("kind", "")) == "gourd_burst":
			carved = bool(event.get("carved", false))
			dealt = float(event.get("damage", 0.0))
	if not carved:
		return "a different player popping the gourd did not Carve"
	var solo := Traps.gourd_damage(sim) * Traps.CARVED_SCALE
	if absf(dealt - solo) > 0.2:
		return "Carved bonus was not 50%"
	return ""


func _check_rind_pop(db: ContentDB) -> String:
	var sim := _fresh(db, 12)
	_open_shop(sim, 10)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.GOURD)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.command_place_trap(player.id, 960.0, 760.0)
	Traps.on_rind_burst(sim, Vector2(970.0, 770.0), player.id)
	if not Traps.placed_rows(sim).is_empty():
		return "a Rindwalker burst did not pop the nearby gourd"
	return ""


func _check_obituaries(db: ContentDB) -> String:
	var sim := _fresh(db, 13)
	_open_shop(sim, 5)
	if not Obituaries.showing(sim):
		return "Obituaries stayed hidden during the shop"
	var cards := Obituaries.next_waves(sim)
	if cards.size() != 5:
		return "Obituaries should preview five waves, got %d" % cards.size()
	if int(cards[0].get("wave", 0)) != 6 or int(cards[4].get("wave", 0)) != 10:
		return "wave 5 shop should preview waves 6 through 10"
	var saw_crawler := false
	var saw_rind := false
	var crawler_new := false
	var rind_new := false
	for card in cards:
		for row in card.get("enemies", []):
			if str(row.get("id", "")) == "regular_zombie":
				return "Obituaries listed regular fodder"
			if str(row.get("id", "")) == "crawler":
				saw_crawler = true
				if bool(row.get("is_new", false)) and int(card.get("wave", 0)) == 6:
					crawler_new = true
			if str(row.get("id", "")) == "rindwalker":
				saw_rind = true
				if bool(row.get("is_new", false)) and int(card.get("wave", 0)) == 8:
					rind_new = true
				if not bool(row.get("dangerous", false)):
					return "Rindwalker was not marked dangerous"
	if not saw_crawler:
		return "Obituaries missed the crawler in the next five waves"
	if not saw_rind:
		return "Obituaries missed the Rindwalker debut"
	if Obituaries.first_wave_of(sim, "crawler") != 6:
		return "crawler first wave drifted"
	if Obituaries.first_wave_of(sim, "rindwalker") != 8:
		return "Rindwalker first wave drifted"
	var wave6: Dictionary = cards[0]
	var marked := false
	for row in wave6.get("enemies", []):
		if str(row.get("id", "")) == "crawler" and bool(row.get("is_new", false)):
			marked = true
	if not marked or not crawler_new:
		return "Obituaries did not mark the crawler NEW on wave 6"
	if not rind_new:
		return "Obituaries did not mark the Rindwalker NEW on wave 8"
	sim.phase = GameSimulation.Phase.COMBAT
	if Obituaries.showing(sim):
		return "Obituaries stayed up after the shop closed"
	return ""


func _stage_sim(db: ContentDB, seed_value: int, stage_id: String) -> GameSimulation:
	var sim := GameSimulation.new()
	var stage := StageCatalog.by_id(stage_id)
	sim.setup(db.config, db.enemies, db.weapons, db.waves_for_stage(stage), seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], stage_id)
	for player in sim.players:
		sim.command_pick(player.id, "flask")
		sim.command_pick_ready(player.id)
	sim.pending_level_ups = 0
	return sim


func _check_stages(db: ContentDB) -> String:
	if db.stages.size() < 3:
		return "need Northgate, Chapel, and Orchard to prove the shop additions travel"
	var north := _stage_sim(db, 14, "northgate")
	var chapel := _stage_sim(db, 14, "cemetery")
	var orchard := _stage_sim(db, 14, "orchard")
	_open_shop(north, 10)
	_open_shop(chapel, 10)
	_open_shop(orchard, 10)
	if Obituaries.fingerprint(north) != Obituaries.fingerprint(chapel):
		return "Obituaries changed between Northgate and Chapel"
	if Obituaries.fingerprint(north) == Obituaries.fingerprint(orchard):
		return "Orchard Obituaries matched the shared Northgate fingerprint"
	if Traps.offers_for_shop(north.reached_wave()) != Traps.offers_for_shop(chapel.reached_wave()):
		return "trap offers changed between stages"
	if Traps.offers_for_shop(orchard.reached_wave()) != Traps.offers_for_shop(north.reached_wave()):
		return "Orchard trap offers drifted from the shared shop"
	chapel.phase = GameSimulation.Phase.COMBAT
	var player := chapel.players[0]
	player.trap_id = Traps.SNARE
	player.trap_charges = 1
	player.trap_place_cd = 0.0
	if not chapel.command_place_trap(player.id, 960.0, 740.0):
		return "could not plant a trap on the chapel hill"
	if not Traps.hill_ok(chapel, 960.0, 740.0):
		return "chapel hill rejected a legal plant"
	orchard.phase = GameSimulation.Phase.COMBAT
	var mill := orchard.players[0]
	mill.trap_id = Traps.SALT
	mill.trap_charges = 1
	mill.trap_place_cd = 0.0
	if not orchard.command_place_trap(mill.id, 960.0, 740.0):
		return "could not plant a trap on the orchard hill"
	_open_shop(orchard, 5)
	if Obituaries.first_wave_of(orchard, "ghoul") != 6:
		return "Orchard Ghoul debut drifted from wave 6"
	var cards := Obituaries.next_waves(orchard)
	if cards.is_empty() or int(cards[0].get("wave", 0)) != 6:
		return "Orchard wave 5 shop should preview wave 6 first"
	var ghoul_new := false
	var ghoul_visible := false
	var shown := 0
	for row in cards[0].get("enemies", []):
		shown += 1
		if shown > 4:
			break
		if str(row.get("id", "")) == "ghoul":
			ghoul_visible = true
			if bool(row.get("is_new", false)):
				ghoul_new = true
			if str(row.get("name", "")) != "Ghoul":
				return "Orchard Ghoul chip did not use the short name"
	if not ghoul_visible or not ghoul_new:
		return "Orchard wave-6 Ghoul NEW was hidden behind the other chips"
	var names := {}
	for card in cards:
		for row in card.get("enemies", []):
			names[str(row.get("name", ""))] = true
	for needed in ["Heavy", "Skeleton", "Crawler", "Ghoul"]:
		if not names.has(needed):
			return "Orchard Obituaries missed the short name %s" % needed
	_open_shop(north, 5)
	var buyer := north.players[0]
	buyer.coins = 54
	buyer.coin_cents = 5400
	buyer.owned_weapons = ["starter_pistol"]
	var warn := Traps.rifle_warning(north, buyer, Traps.SNARE)
	if warn.find("46-coin Rifle") < 0:
		return "wave 5 pistol wallet did not warn that a trap leaves too few coins for the Rifle"
	if not north.command_buy_trap(buyer.id, Traps.SNARE):
		return "Potting Shed softlocked the wave 5 Snare buy"
	buyer.trap_charges = 2
	var note := Traps.swap_note(buyer, Traps.SALT)
	if note.find("leftover") < 0 or note.find("refunds") < 0:
		return "trap swap note did not name leftover charges and the refund"
	var before_swap := buyer.coins
	var refund := Traps.swap_refund(buyer, Traps.SALT)
	if refund <= 0:
		return "swapping leftover Snare charges paid no refund"
	if not north.command_buy_trap(buyer.id, Traps.SALT):
		return "could not swap the trap slot to a Salt Jar"
	if buyer.coins != before_swap - Traps.price_of(Traps.SALT) + refund:
		return "trap swap did not refund half the unused charges"
	orchard.configure_run([BloodMoon.RESTLESS_DEAD], "orchard")
	_open_shop(orchard, 5)
	var mixed_print := Obituaries.fingerprint(orchard)
	orchard.configure_run([], "orchard")
	_open_shop(orchard, 5)
	if mixed_print == Obituaries.fingerprint(orchard):
		return "Restless Dead did not change the Orchard Obituaries preview"
	return ""


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 15)
	_open_shop(sim, 10)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.GOURD)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.command_place_trap(player.id, 940.0, 750.0)
	var snap := sim.snapshot()
	var copy := GameSimulation.new()
	copy.setup(db.config, db.enemies, db.weapons, db.waves, 15, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	copy.apply_snapshot(snap)
	var restored := copy.players[0]
	if restored.trap_id != Traps.GOURD or restored.trap_charges != 1:
		return "snapshot lost the trap slot"
	if Traps.placed_rows(copy).size() != 1:
		return "snapshot lost the planted gourd"
	if copy.players[0].trap_offers.size() != 3:
		return "snapshot lost trap offers"
	return ""


func _check_cooldown(db: ContentDB) -> String:
	var sim := _fresh(db, 16)
	_open_shop(sim, 5)
	var player := sim.players[0]
	sim.command_buy_trap(player.id, Traps.SNARE)
	sim.phase = GameSimulation.Phase.COMBAT
	if not sim.command_place_trap(player.id, 920.0, 760.0):
		return "first snare plant failed"
	if player.trap_place_cd <= 0.0:
		return "placement did not start a cooldown"
	Traps.tick(sim, Traps.PLACE_COOLDOWN + 0.01)
	if player.trap_place_cd > 0.0:
		return "placement cooldown did not expire"
	if not sim.command_place_trap(player.id, 980.0, 780.0):
		return "could not plant after the cooldown"
	return ""
