extends SceneTree

## Solo wave-30 balance simulation.
##   godot --headless --path . -s res://tools/balance_sim.gd
## Keeping-up uses the smoke buyer. Stalled picks the flask, takes the first
## level-up card, and readies out of every shop without buying.

const STEP := 1.0 / 60.0
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const MAX_SECONDS := 2400.0
const PICK_ORDER: Array[String] = [
	"calling_gravekeeper", "deepen_gravekeeper", "calling_warden", "deepen_warden",
	"pistol_b1_heavy", "pistol_b2_wounds", "pistol_b3_magnum", "pistol_b4_ap",
	"pistol_a1_quick", "pistol_a3_deadeye",
	"rifle_b1_recoil", "rifle_b2_mag", "rifle_b3_overdrive", "rifle_b4_hollow",
	"rifle_a1_sights", "rifle_a3_precision", "rifle_a4_ap",
	"smg_a2_cycle", "smg_a1_mag",
	"shotgun_a1_buck", "crossbow_a1_reinforced", "crossbow_a2_tips",
	"damage", "fire_rate", "reload_speed", "pierce",
	"crit_chance", "projectile_speed", "crit_damage",
	"hold_the_line", "can_opener", "follow_finger", "first_impressions", "crossfire",
]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	print("BALANCE keeping-up buyer, enemy_blend %.2f" % db.config.enemy_blend)
	_run_mode(db, false)
	print("BALANCE stalled buyer, enemy_blend %.2f" % db.config.enemy_blend)
	_run_mode(db, true)
	quit(0)


func _run_mode(db: ContentDB, stalled: bool) -> void:
	var wins := 0
	var reached_twenty := 0
	var reached_thirty := 0
	for seed_value in SEEDS:
		var row := _play(db, seed_value, stalled)
		print(row["line"])
		if bool(row["won"]):
			wins += 1
		if int(row["wave"]) >= 20:
			reached_twenty += 1
		if int(row["wave"]) >= 30:
			reached_thirty += 1
	print("SUMMARY %s wins=%d/8 (%.0f%%) reach20=%d/8 reach30=%d/8" % [
		"stalled" if stalled else "keeping-up",
		wins,
		100.0 * float(wins) / float(SEEDS.size()),
		reached_twenty,
		reached_thirty,
	])


func _play(db: ContentDB, seed_value: int, stalled: bool) -> Dictionary:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	var elapsed := 0.0
	var steps := 0
	while elapsed < MAX_SECONDS and sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if stalled:
				sim.command_choose(sim.players[0].id, 0)
			elif not _choose_upgrade(sim):
				break
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.SHOP:
			if stalled:
				sim.command_shop_ready(sim.players[0].id, true)
			else:
				ShopAI.settle(sim, sim.players[0].id)
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.PICK:
			sim.command_pick(sim.players[0].id, "flask")
			sim.command_pick_ready(sim.players[0].id)
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.COMBAT and steps % 20 == 0:
			AbilityRules.auto_cast(sim, sim.players[0])
		sim.tick(STEP)
		sim.consume_events()
		elapsed += STEP
		steps += 1
		if not stalled and steps % 90 == 0:
			ShopAI.pick_gun(sim, sim.players[0])
	var won := sim.phase == GameSimulation.Phase.WON
	var wave_no := sim.wave_index + 1
	var line := "seed %d: %s wave=%d hp=%d/%d kills=%d level=%d t=%.1fs" % [
		seed_value,
		"WON" if won else ("LOST" if sim.phase == GameSimulation.Phase.LOST else "TIMEOUT"),
		wave_no,
		int(round(sim.house_hp)),
		int(round(sim.house_max())),
		sim.kills,
		sim.level,
		elapsed,
	]
	return {"won": won, "wave": wave_no, "line": line}


func _choose_upgrade(sim: GameSimulation) -> bool:
	var player := sim.players[0]
	if player.offer_ids.is_empty():
		return false
	var pick := 0
	for id in PICK_ORDER:
		var index := player.offer_ids.find(id)
		if index >= 0:
			pick = index
			break
	return sim.command_choose(player.id, pick)
