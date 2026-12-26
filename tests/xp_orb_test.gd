extends SceneTree

## Tiered XP orb drops, exact kill totals, pickup banking, and snapshots.
##   godot --headless --path . -s res://tests/xp_orb_test.gd

const STEP := 1.0 / 60.0
const WispLayerScript := preload("res://scripts/view/wisp_layer.gd")

class BankHud:
	var banked := 0.0
	func on_wisp_landed(amount: float) -> void:
		banked += amount
	func xp_home() -> Vector2:
		return Vector2(960.0, 80.0)


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_drop_table(db)
	if message == "":
		message = _check_kill_events(db)
	if message == "":
		message = _check_collect_and_level(db)
	if message == "":
		message = _check_snapshot(db)
	if message == "":
		message = _check_layer_collect()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("XP ORB PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	return sim


func _plant(sim: GameSimulation, type_id: String, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = sim.next_enemy_id
	sim.next_enemy_id += 1
	foe.type_id = type_id
	foe.x = 960.0
	foe.y = sim.config.attack_line_y + 180.0
	foe.hp = hp
	foe.slot_x = foe.x
	sim.enemies.append(foe)
	return foe


func _kill(sim: GameSimulation, type_id: String) -> Dictionary:
	var data: EnemyData = sim.enemy_defs[type_id]
	var foe := _plant(sim, type_id, 1.0)
	var before := sim.xp
	sim.hurt_enemy(foe, 40.0, sim.players[0].id, Vector2(foe.x, foe.y))
	var died := {}
	for event in sim.events:
		if str(event.get("kind", "")) == "died" and str(event.get("type_id", "")) == type_id:
			died = event
	return {
		"gained": sim.xp - before,
		"event": died,
		"want": data.xp_reward,
	}


func _check_drop_table(db: ContentDB) -> String:
	for type_id in XpOrbs.SMALL_IDS:
		var amount: float = db.enemies[type_id].xp_reward
		var orbs: Array = XpOrbs.drops(type_id, amount)
		if orbs.size() != 1:
			return "%s dropped %d orbs, wanted 1" % [type_id, orbs.size()]
		if str(orbs[0].get("tier", "")) != XpOrbs.TIER_SMALL:
			return "%s drop was not a small orb" % type_id
		if absf(XpOrbs.total(orbs) - amount) > 0.001:
			return "%s small orb lost XP (%.3f != %.3f)" % [type_id, XpOrbs.total(orbs), amount]
	for type_id in XpOrbs.MEDIUM_IDS:
		var amount: float = db.enemies[type_id].xp_reward
		var orbs: Array = XpOrbs.drops(type_id, amount)
		if orbs.size() < 2 or orbs.size() > 3:
			return "%s dropped %d orbs, wanted 2-3" % [type_id, orbs.size()]
		if not XpOrbs.has_tier(orbs, XpOrbs.TIER_MEDIUM):
			return "%s drop had no medium orb" % type_id
		if XpOrbs.has_tier(orbs, XpOrbs.TIER_LARGE):
			return "%s drop used a large orb" % type_id
		if absf(XpOrbs.total(orbs) - amount) > 0.001:
			return "%s medium cluster lost XP" % type_id
	for type_id in XpOrbs.ELITE_IDS:
		var amount: float = db.enemies[type_id].xp_reward
		var orbs: Array = XpOrbs.drops(type_id, amount)
		if orbs.size() < 4:
			return "%s elite cluster was only %d orbs" % [type_id, orbs.size()]
		if not XpOrbs.has_tier(orbs, XpOrbs.TIER_LARGE):
			return "%s elite drop had no large orb" % type_id
		if absf(XpOrbs.total(orbs) - amount) > 0.001:
			return "%s elite cluster lost XP" % type_id
	var boss_amount: float = db.enemies["grave_colossus"].xp_reward
	var boss_orbs: Array = XpOrbs.drops("grave_colossus", boss_amount)
	if boss_orbs.size() < 6:
		return "colossus fountain was only %d orbs" % boss_orbs.size()
	var large_count := 0
	for orb in boss_orbs:
		if str(orb.get("tier", "")) == XpOrbs.TIER_LARGE:
			large_count += 1
	if large_count < 2:
		return "colossus fountain had %d large orbs" % large_count
	if absf(XpOrbs.total(boss_orbs) - boss_amount) > 0.001:
		return "colossus fountain lost XP"
	var scaled := 20.0 * 10.0 / 17.0
	var scaled_orbs: Array = XpOrbs.drops("heavy_zombie", scaled)
	if absf(XpOrbs.total(scaled_orbs) - scaled) > 0.001:
		return "co-op scaled heavy drop lost XP"
	return ""


func _check_kill_events(db: ContentDB) -> String:
	var sim := _fresh(db, 11)
	for type_id in ["regular_zombie", "fast_skeleton", "crawler"]:
		sim.enemies.clear()
		sim.events.clear()
		var row := _kill(sim, type_id)
		if float(row["gained"]) <= 0.0:
			return "%s kill granted no XP" % type_id
		if absf(float(row["gained"]) - float(row["event"].get("xp", 0.0))) > 0.001:
			return "%s kill XP did not match the death event" % type_id
		var event: Dictionary = row["event"]
		if event.is_empty():
			return "%s death event missing" % type_id
		var orbs: Array = event.get("orbs", [])
		if orbs.size() != 1 or str(orbs[0].get("tier", "")) != XpOrbs.TIER_SMALL:
			return "%s death event was not one small orb" % type_id
		if absf(XpOrbs.total(orbs) - float(event.get("xp", 0.0))) > 0.001:
			return "%s death orbs did not sum to event XP" % type_id
	for type_id in ["ghoul", "heavy_zombie", "banshee", "rindwalker"]:
		sim.enemies.clear()
		sim.events.clear()
		var row := _kill(sim, type_id)
		var orbs: Array = row["event"].get("orbs", [])
		if orbs.size() < 2:
			return "%s kill spawned %d orbs" % [type_id, orbs.size()]
		if absf(XpOrbs.total(orbs) - float(row["gained"])) > 0.001:
			return "%s kill orbs did not sum to granted XP" % type_id
	for type_id in ["coffin_bearer", "grave_brute", "troll", "grave_colossus"]:
		sim.enemies.clear()
		sim.events.clear()
		var row := _kill(sim, type_id)
		var orbs: Array = row["event"].get("orbs", [])
		if not XpOrbs.has_tier(orbs, XpOrbs.TIER_LARGE):
			return "%s kill had no large orb" % type_id
		if absf(XpOrbs.total(orbs) - float(row["gained"])) > 0.001:
			return "%s kill orbs did not sum to granted XP" % type_id
	return ""


func _check_collect_and_level(db: ContentDB) -> String:
	var sim := _fresh(db, 21)
	sim.xp = sim.progression.xp_to_reach(2) - 1.0
	var foe := _plant(sim, "regular_zombie", 1.0)
	sim.hurt_enemy(foe, 40.0, sim.players[0].id, Vector2(foe.x, foe.y))
	if sim.xp + 0.001 < sim.progression.xp_to_reach(2):
		return "regular zombie XP did not reach the next level"
	var steps := 0
	while sim.phase != GameSimulation.Phase.LEVEL_UP and steps < 8:
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "collecting the kill XP did not open a level-up"
	if sim.level < 2:
		return "level-up left the team at level %d" % sim.level
	return ""


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	sim.enemies.clear()
	var row := _kill(sim, "grave_colossus")
	var snap := sim.snapshot()
	if absf(float(snap.get("xp", 0.0)) - sim.xp) > 0.001:
		return "snapshot XP diverged from the live total"
	var restored := GameSimulation.new()
	restored.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	restored.apply_snapshot(snap)
	if absf(restored.xp - sim.xp) > 0.001:
		return "snapshot restore lost kill XP"
	if absf(float(row["gained"]) - XpOrbs.total(row["event"].get("orbs", []))) > 0.001:
		return "snapshot kill orbs did not match granted XP"
	var duo := GameSimulation.new()
	duo.setup(db.config, db.enemies, db.weapons, db.waves, 3, 2, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	duo.phase = GameSimulation.Phase.COMBAT
	duo.spawn_queue.clear()
	duo.wave_players = 2
	var heavy := _plant(duo, "heavy_zombie", 1.0)
	duo.hurt_enemy(heavy, 40.0, duo.players[0].id, Vector2(heavy.x, heavy.y))
	var died := {}
	for event in duo.events:
		if str(event.get("kind", "")) == "died":
			died = event
	if died.is_empty():
		return "co-op heavy kill had no death event"
	if absf(XpOrbs.total(died.get("orbs", [])) - float(died.get("xp", 0.0))) > 0.001:
		return "co-op heavy orbs did not sum to scaled XP"
	var duo_snap := duo.snapshot()
	if absf(float(duo_snap.get("xp", -1.0)) - duo.xp) > 0.001:
		return "co-op snapshot dropped scaled XP"
	return ""


func _check_layer_collect() -> String:
	var layer = WispLayerScript.new()
	if layer == null:
		return "orb layer script did not construct"
	var hud := BankHud.new()
	layer.bind(hud, null)
	layer.defender_pos = Vector2(200.0, 80.0)
	var small: Array = XpOrbs.drops("regular_zombie", 11.0)
	layer.spawn_orbs(Vector2(200.0, 420.0), small, false)
	if layer.count() != 1:
		layer.free()
		return "small mob spawn left %d orbs" % layer.count()
	if layer.orb_tiers()[0] != XpOrbs.TIER_SMALL:
		layer.free()
		return "small mob orb was not small"
	var boss: Array = XpOrbs.drops("grave_colossus", 80.0)
	layer.spawn_orbs(Vector2(260.0, 460.0), boss, false)
	if layer.count() != 1 + boss.size():
		layer.free()
		return "boss fountain left %d live orbs" % layer.count()
	var steps := 0
	while layer.count() > 0 and steps < 360:
		layer._process(STEP)
		steps += 1
	if layer.count() != 0:
		layer.free()
		return "orbs did not magnetize and collect (%d left)" % layer.count()
	if absf(hud.banked - 91.0) > 0.05:
		layer.free()
		return "collected orbs banked %.2f XP, wanted 91" % hud.banked
	layer.free()
	return ""
