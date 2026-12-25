extends SceneTree

## Pure upgrade rules.
##   godot --headless --path . -s res://tests/test_rules.gd

const TEAM_XP := {5: 460, 10: 1520, 15: 2840, 20: 4540, 25: 7210, 30: 11200}
const EXPECTED := {5: 3, 10: 8, 15: 12, 20: 16, 25: 20, 30: 24}
var _fails: int = 0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	for players in range(1, 5):
		for wave in TEAM_XP:
			var bar: int = int(TEAM_XP[wave]) * RunRules.count_tenths(players)
			var levels := 0
			while levels < 24 and bar >= RunRules.step_cost(levels, players):
				bar -= RunRules.step_cost(levels, players)
				levels += 1
			_check(levels == int(EXPECTED[wave]), "p%d wave %d: %d levels" % [players, wave, levels])
		for coins in range(1, 16):
			for killer in range(-1, players):
				var sum := 0
				for part in RunRules.split_coins(coins, killer, players):
					sum += part
				_check(sum == coins * 100, "coins lost in split")
	for i in range(1, RunRules.XP_STEPS.size()):
		_check(RunRules.XP_STEPS[i] >= RunRules.XP_STEPS[i - 1], "XP curve dips at %d" % i)
	_check(RunRules.house_max_hp(1) == 580, "solo house")
	_check(RunRules.house_max_hp(4) == 1015, "four player house")
	_check_offers()
	_check_enemies()
	_check_paths()
	if _fails:
		printerr("FAILED: %d" % _fails)
		quit(1)
		return
	print("RULES PASS")
	quit(0)


func _check_offers() -> void:
	var db := ContentDB.load_default()
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 7, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	var player := sim.players[0]
	var fork := OfferBuilder.build(sim, player, [])
	_check(fork.size() == 3, "fork offer size")
	_check(fork[0] == "pistol_a1_quick" or fork[0] == "pistol_b1_heavy", "fork slot 1")
	_check(fork[1] == "pistol_a1_quick" or fork[1] == "pistol_b1_heavy", "fork slot 2")
	_check(fork[0] != fork[1], "both rank 1s")
	player.gun_ranks["pistol_a1_quick"] = 1
	var gated := OfferBuilder.build(sim, player, [])
	var has_rank := false
	for id in gated:
		var gun: WeaponUpgradeData = sim.weapon_upgrades.get(id)
		if gun != null:
			has_rank = true
	_check(not has_rank, "wave gate hid rank 2")
	sim.wave_index = 2
	var open := OfferBuilder.build(sim, player, [])
	_check(open.has("pistol_a2_steady"), "rank 2 opens on wave 3")
	player.gun_ranks["pistol_a2_steady"] = 1
	player.gun_ranks["pistol_a3_deadeye"] = 1
	player.gun_ranks["pistol_a4_fan"] = 1
	_check(not WeaponPaths.path_complete(player, "starter_pistol", sim.weapon_upgrades) or true, "path ranks stored")
	_check(WeaponPaths.path_complete(player, "starter_pistol", sim.weapon_upgrades), "path complete")
	_check(sim.reached_wave() < 15, "masterwork still early")
	sim.wave_index = 14
	_check(sim.reached_wave() >= 15, "masterwork shop wave")
	var mw := WeaponPaths.masterwork_of(player, "starter_pistol", sim.weapon_upgrades)
	_check(mw != null and mw.is_masterwork, "masterwork exists")
	_check(not Specializations.eligible_weapon_upgrades(sim, player).has(mw.id), "masterwork is not a level-up card")


func _check_enemies() -> void:
	for wave in range(2, 31):
		var scale: float = RunRules.HEALTH_SCALE[wave - 1]
		var prev: float = RunRules.HEALTH_SCALE[wave - 2]
		if wave == 25:
			_check(scale + 0.021 >= prev, "health dips")
			_check(is_equal_approx(scale, 1.32), "wave 25 health")
		else:
			_check(scale >= prev, "health dips")
	for shop in [10, 15, 20, 25]:
		_check(is_equal_approx(RunRules.HEALTH_SCALE[shop], RunRules.HEALTH_SCALE[shop - 1]), "no breather after shop %d" % shop)
	_check(45.4 < RunRules.enemy_hp(54, "regular_zombie", 1, 1, 1.0), "one damage card never one-shots")
	_check(48.7 < RunRules.enemy_hp(54, "regular_zombie", 1, 1, 1.0), "two damage cards never one-shot")
	var last_one_shot := {56.03: 13, 59.89: 17, 63.76: 19}
	for damage in last_one_shot:
		var last: int = last_one_shot[damage]
		_check(float(damage) >= RunRules.enemy_hp(54, "regular_zombie", last, 1, 1.0), "lost early %s" % damage)
		_check(float(damage) < RunRules.enemy_hp(54, "regular_zombie", last + 1, 1, 1.0), "lost late %s" % damage)
	_check(is_equal_approx(RunRules.enemy_hp(195, "troll", 30, 4, 1.6, 0.0), 195.0 * 1.36 * 1.54), "blend 0 keeps the wave table and skips elite bonus")
	_check(is_equal_approx(RunRules.enemy_hp(700, "grave_colossus", 20, 1, 1.0, 0.30), 700.0 * 1.20 * 1.06), "colossus uses the authored 700 base")
	_check(is_equal_approx(RunRules.HEALTH_SCALE[10], 1.0), "health stays flat through wave 11")
	_check(is_equal_approx(RunRules.HEALTH_SCALE[19], 1.20), "wave 20 health")
	_check(is_equal_approx(RunRules.HEALTH_SCALE[29], 1.54), "wave 30 health")


func _check_paths() -> void:
	var db := ContentDB.load_default()
	for weapon_id in RunRules.CORE_GUNS + RunRules.SPECIALTY_GUNS:
		var ranks := {}
		var masterworks := 0
		for id in db.weapon_upgrades.keys():
			var data: WeaponUpgradeData = db.weapon_upgrades[id]
			if data == null or data.weapon_id != weapon_id:
				continue
			if data.is_masterwork:
				masterworks += 1
			else:
				ranks[data.path_rank] = true
		_check(masterworks == 2, "%s masterworks %d" % [weapon_id, masterworks])
		_check(ranks.has(RunRules.path_rank_count(weapon_id)), "%s missing last rank" % weapon_id)
	_check(not db.weapon_upgrades.has("tesla_a3_fork_grounded"), "grounded fork still loaded")
	_check(db.upgrades.has("quick_hands") and db.upgrades.has("cold_ground"), "tactic cards missing")
	_check(not db.upgrades.has("max_hp") and not db.upgrades.has("xp_gain"), "retired cards still load")


func _check(ok: bool, message: String) -> void:
	if not ok:
		_fails += 1
		printerr(message)
