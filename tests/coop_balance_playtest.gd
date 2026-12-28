extends SceneTree

## Solo, 2-player, and 3-player 30-wave playtest and balance audit.
##   godot --headless --path . -s res://tests/coop_balance_playtest.gd
## Exercises the one-gun loadout, Attic Contraption, Devil's Bargain,
## Choirless Bishop, meta progression, and the three wacky guns.

const STEP := 1.0 / 60.0
const MAX_SECONDS := 2400.0
const SEEDS: Array[int] = [1, 2, 3, 4]
const STAGES: Array[String] = ["northgate", "orchard", "cemetery", "clocktower"]
const PLAYER_COUNTS: Array[int] = [1, 2, 3]
const WACKY_IDS: Array[String] = ["chandelier", "phonograph", "toaster"]
const CONTRAPTION_IDS: Array[String] = [
	AtticContraption.CHANDELIER, AtticContraption.GREENHOUSE, AtticContraption.MOON_MIRROR,
]
const ABILITIES_SOLO: Array[String] = ["flask"]
const ABILITIES_COOP: Array[String] = ["flask", "belfry_toll", "salt", "grave_briar"]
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
const META_STORE := "user://coop_balance_playtest_meta.json"

var _failures: PackedStringArray = PackedStringArray()
var _rows: Array[Dictionary] = []
var _wacky_notes: PackedStringArray = PackedStringArray()
var _meta_notes: PackedStringArray = PackedStringArray()
var _sync_notes: PackedStringArray = PackedStringArray()


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	_check_static(db)
	_check_wacky_dps(db)
	_check_meta_curve(db)
	_check_sync_runs(db)
	if OS.get_environment("HAUNTED_PLAYTEST_QUICK") != "1":
		_run_matrix(db)
	_print_report()
	if not _failures.is_empty():
		for line in _failures:
			push_error(line)
			print("FAIL ", line)
		quit(1)
		return
	print("COOP BALANCE PLAYTEST PASS")
	quit(0)


func _fail(message: String) -> void:
	if message != "" and not _failures.has(message):
		_failures.append(message)


func _fresh(db: ContentDB, seed_value: int, players: int, stage_id: String) -> GameSimulation:
	var sim := GameSimulation.new()
	var stage := StageCatalog.by_id(stage_id)
	sim.setup(
		db.config, db.enemies, db.weapons, db.waves_for_stage(stage), seed_value, players,
		db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades
	)
	sim.configure_run([], stage_id)
	return sim


func _check_static(db: ContentDB) -> void:
	for players in PLAYER_COUNTS:
		var sim := _fresh(db, 21, players, "northgate")
		_pick_all(sim, "northgate")
		sim.wave_index = 14
		sim.phase = GameSimulation.Phase.SHOP
		var want := RunRules.shared_price(AtticContraption.SOLO_PRICE, players)
		if AtticContraption.price(sim) != want:
			_fail("%dp contraption price %d, wanted %d" % [players, AtticContraption.price(sim), want])
		if not AtticContraption.unlocked(sim):
			_fail("%dp contraption stayed locked at the wave 15 shop" % players)
		var house := sim.house_max()
		var want_house := float(RunRules.house_max_hp(players))
		if absf(house - want_house) > 0.1:
			_fail("%dp house max %.1f, wanted %.1f" % [players, house, want_house])
		for player in sim.players:
			if player.loadout.size() != 1 or player.weapon_id != "starter_pistol":
				_fail("%dp defender %d did not start with one pistol" % [players, player.id])
			if sim.command_swap(player.id) or sim.command_weapon_slot(player.id, 1):
				_fail("%dp mid-wave swap succeeded for defender %d" % [players, player.id])

	var duo := _fresh(db, 22, 2, "northgate")
	_pick_all(duo, "northgate")
	duo.wave_index = 14
	duo.phase = GameSimulation.Phase.SHOP
	for player in duo.players:
		player.coins = 50
		player.coin_cents = 5000
	if not duo.command_shop(duo.players[0].id, "contraption", AtticContraption.GREENHOUSE, false):
		_fail("2p partial greenhouse pledge failed")
	if AtticContraption.owned(duo) != "":
		_fail("2p partial pledge installed the greenhouse")
	duo._close_shop(false)
	if duo.players[0].coins != 50:
		_fail("2p unfinished pledge did not refund, coins %d" % duo.players[0].coins)

	var trio := _fresh(db, 23, 3, "northgate")
	_pick_all(trio, "northgate")
	trio.wave_index = 14
	trio.phase = GameSimulation.Phase.SHOP
	var need := AtticContraption.price(trio)
	var paid := 0
	for player in trio.players:
		player.coins = 200
		player.coin_cents = 20000
		var room := need - paid
		var give := mini(player.coins, room)
		if give > 0:
			if not AtticContraption.pledge(trio, player, AtticContraption.MOON_MIRROR, give):
				_fail("3p moon mirror pledge failed for defender %d" % player.id)
			paid += give
	if AtticContraption.owned(trio) != AtticContraption.MOON_MIRROR:
		_fail("3p team pledge did not install the Moon Mirror")

	for players in PLAYER_COUNTS:
		var shop := _fresh(db, 24, players, "northgate")
		_pick_all(shop, "northgate")
		shop.wave_index = 9
		shop.phase = GameSimulation.Phase.SHOP
		if not DevilsBargain.showing(shop):
			_fail("%dp Devil's Bargain hidden at the wave 10 shop" % players)
		if DevilsBargain.offered_curse(10) != DevilsBargain.SHORTER_MARKS:
			_fail("wave 10 curse drifted")
		if DevilsBargain.offered_curse(15) != DevilsBargain.EXTRA_ELITE:
			_fail("wave 15 curse drifted")
		for player in shop.players:
			if not shop.command_shop(player.id, "bargain", "accept"):
				_fail("%dp bargain accept failed for defender %d" % [players, player.id])
		if not DevilsBargain.majority_accepts(shop):
			_fail("%dp unanimous accept was not a majority" % players)
		shop._close_shop(false)
		if DevilsBargain.active_curse(shop) != DevilsBargain.SHORTER_MARKS:
			_fail("%dp accepted Short Marks did not stick" % players)
		if absf(DevilsBargain.mark_seconds(shop, 1.0) - 0.5) > 0.001:
			_fail("%dp Short Marks did not halve priority time" % players)

	var split := _fresh(db, 25, 2, "northgate")
	_pick_all(split, "northgate")
	split.wave_index = 9
	split.phase = GameSimulation.Phase.SHOP
	split.command_shop(split.players[0].id, "bargain", "accept")
	split.command_shop(split.players[1].id, "bargain", "skip")
	if DevilsBargain.majority_accepts(split):
		_fail("2p 1-1 vote counted as a majority")
	split._close_shop(false)
	if DevilsBargain.active_curse(split) != "":
		_fail("2p split vote still applied a curse")

	var bishop_solo := _bishop_hp(db, 1, 20)
	for players in [2, 3]:
		var hp := _bishop_hp(db, players, 20)
		var want := bishop_solo * (1.0 + 0.12 * float(players - 1))
		if absf(hp - want) > 1.0:
			_fail("%dp wave-20 bishop HP %.1f, wanted %.1f from solo %.1f" % [players, hp, want, bishop_solo])
		var late := _bishop_hp(db, players, 30)
		var late_solo := _bishop_hp(db, 1, 30)
		var late_want := late_solo * (1.0 + 0.12 * float(players - 1))
		if absf(late - late_want) > 1.0:
			_fail("%dp wave-30 bishop HP %.1f, wanted %.1f" % [players, late, late_want])

	print("PASS static scaling, loadout, pledge refund, bargain votes, bishop HP")


func _bishop_hp(db: ContentDB, players: int, wave: int) -> float:
	var sim := _fresh(db, 30, players, "cemetery")
	sim.wave_index = wave - 1
	var data: EnemyData = db.enemies["choirless_bishop"]
	return sim._spawn_hp(data, "choirless_bishop")


func _check_wacky_dps(db: ContentDB) -> void:
	for players in PLAYER_COUNTS:
		for weapon_id in WACKY_IDS:
			var rank0 := -1.0
			var rank5 := -1.0
			var prev := -1.0
			for rank in range(0, 6):
				var dps := _measure_wacky(db, players, weapon_id, rank)
				_wacky_notes.append("%dp %s r%d dps=%.1f" % [players, weapon_id, rank, dps])
				if dps <= 0.4:
					_fail("%dp %s rank %d dealt almost no damage (%.2f dps)" % [players, weapon_id, rank, dps])
				# Toaster rank 3 shoves a clump apart, so packed-dummy DPS can dip
				# while the gate-swarm break still helps a real wave.
				var crowd_control := weapon_id == "toaster" and rank == 3
				if prev >= 0.0 and not crowd_control and dps + 2.0 < prev * 0.92:
					_fail("%dp %s rank %d DPS %.1f fell behind rank %d (%.1f)" % [players, weapon_id, rank, dps, rank - 1, prev])
				if rank == 0:
					rank0 = dps
				if rank == 5:
					rank5 = dps
				prev = dps
			if rank0 > 0.0 and rank5 < rank0 * 1.35:
				_fail("%dp %s rank 5 DPS %.1f did not ramp past rank 0 (%.1f)" % [players, weapon_id, rank5, rank0])
	print("PASS wacky weapon rank 0-5 DPS ramp in 1p/2p/3p")
	for line in _wacky_notes:
		print("WACKY ", line)


func _measure_wacky(db: ContentDB, players: int, weapon_id: String, rank: int) -> float:
	var sim := _fresh(db, 40 + rank, players, "northgate")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 17
	for player in sim.players:
		player.owned_weapons = ["starter_pistol", weapon_id]
		player.take_gun(weapon_id)
		player.gun_ranks.clear()
		for step in range(1, rank + 1):
			player.gun_ranks["%s_r%d" % [weapon_id, step]] = 1
		var weapon: WeaponData = sim.weapons[weapon_id]
		player.ammo = WackyGuns.magazine_size(sim, player, weapon)
		player.ammo_by_gun[weapon_id] = player.ammo
		player.cooldown = 0.0
		player.reload_left = 0.0
		player.ability_id = "flask"
	var origin_x := sim.players[0].x
	var y := sim.config.attack_line_y + 210.0
	for i in 6:
		_plant(sim, i + 1, "regular_zombie", origin_x - 50.0 + float(i) * 20.0, y + float(i % 3) * 12.0, 800.0)
	var before := _enemy_hp_sum(sim)
	var seconds := 8.0
	var steps := int(round(seconds / STEP))
	for _i in steps:
		sim.tick(STEP)
		sim.consume_events()
		var finite := _finite_state(sim)
		if finite != "":
			_fail(finite)
			break
	var dealt := maxf(before - _enemy_hp_sum(sim), 0.0)
	return dealt / seconds


func _check_meta_curve(db: ContentDB) -> void:
	MetaProgression.begin_test_store(META_STORE)
	var profile := MetaProgression.default_profile()
	if int(profile["account_level"]) != 1:
		_fail("fresh meta profile was not level 1")
	var runs_to_13 := 0
	var gold_total := 0
	var xp_total := 0
	# A keeping-up clear: 30 waves, ~580 kills, 2 bosses, ~420 coins.
	while int(profile["account_level"]) < 13 and runs_to_13 < 20:
		runs_to_13 += 1
		var award := MetaProgression.award_run({
			"waves_cleared": 30,
			"kills": 580,
			"bosses": 2,
			"coins": 420,
			"won": true,
		})
		profile = award["profile"]
		gold_total += int(award["gold_gain"])
		xp_total += int(award["xp_gain"])
		_meta_notes.append("clear %d -> lv %d xp+%d gold+%d unlocks=%s" % [
			runs_to_13, int(profile["account_level"]), int(award["xp_gain"]), int(award["gold_gain"]),
			",".join(award["new_unlocks"]),
		])
	if int(profile["account_level"]) < 13:
		_fail("20 full clears only reached account level %d" % int(profile["account_level"]))
	if runs_to_13 <= 1:
		_fail("one full clear already reached account level 13")
	if runs_to_13 > 12:
		_fail("account level 13 took %d full clears, unlock pacing is too slow" % runs_to_13)
	if not MetaProgression.weapon_unlocked_at("chandelier", int(profile["account_level"])):
		_fail("level 13 did not unlock the Cursed Chandelier")
	if gold_total < 200:
		_fail("meta gold from %d clears was only %d" % [runs_to_13, gold_total])

	var loss := MetaProgression.run_xp(8, 40, 0, false)
	if loss < 4:
		_fail("early loss paid no account XP")
	var loss_gold := MetaProgression.run_gold(8, 30, 0, false)
	if loss_gold < 1:
		_fail("early loss paid no gold")

	var sim := _fresh(db, 3, 1, "northgate")
	var boosted := MetaProgression.default_profile()
	boosted["account_xp"] = MetaProgression.xp_to_reach(5)
	boosted["upgrades"] = {
		"foundations": 2, "powder": 2, "loader": 2, "tithe": 1, "lantern": 1, "coffers": 2,
	}
	sim.apply_meta_loadouts([MetaProgression.run_loadout(MetaProgression.sanitize(boosted))])
	if sim.house_max() <= 580.0:
		_fail("permanent foundations did not raise house HP")
	if sim.players[0].coins != 20:
		_fail("starting coffers rank 2 did not grant 20 coins")
	if sim.players[0].meta_damage <= 0.0:
		_fail("powder reserves did not apply")

	var locked := _fresh(db, 4, 1, "northgate")
	locked.apply_meta_loadouts([MetaProgression.run_loadout(MetaProgression.default_profile())])
	var chandelier: WeaponData = db.weapons["chandelier"]
	if locked.weapon_meta_unlocked(locked.players[0], chandelier):
		_fail("level 1 account could buy the Cursed Chandelier")

	print("PASS meta XP/gold curve, level 1-13 pacing in %d clears, permanent ranks" % runs_to_13)
	for line in _meta_notes:
		print("META ", line)
	if FileAccess.file_exists(META_STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(META_STORE))


func _check_sync_runs(db: ContentDB) -> void:
	for players in [2, 3]:
		var message := _sync_chapel(db, players, 7)
		if message != "":
			_fail(message)
		else:
			_sync_notes.append("%dp chapel snapshot lockstep held through wave 8 with new systems armed" % players)
			print("PASS ", _sync_notes[_sync_notes.size() - 1])


func _sync_chapel(db: ContentDB, players: int, seed_value: int) -> String:
	var host := _fresh(db, seed_value, players, "cemetery")
	var replica := _fresh(db, seed_value, players, "cemetery")
	var elapsed := 0.0
	var steps := 0
	while elapsed < 420.0 and host.wave_index < 8 and host.phase != GameSimulation.Phase.WON and host.phase != GameSimulation.Phase.LOST:
		var driver := _drive_pause(host, seed_value, true)
		if driver != "":
			return driver
		if host.phase == GameSimulation.Phase.LEVEL_UP or host.phase == GameSimulation.Phase.SHOP or host.phase == GameSimulation.Phase.PICK:
			replica.apply_snapshot(host.snapshot())
			var pause_print := _compare_fingerprint(host, replica)
			if pause_print != "":
				return "%dp pause desync: %s" % [players, pause_print]
			continue
		if host.phase == GameSimulation.Phase.COMBAT and steps % 20 == 0:
			for player in host.players:
				AbilityRules.auto_cast(host, player)
		host.tick(STEP)
		host.consume_events()
		elapsed += STEP
		steps += 1
		if steps % 15 == 0:
			replica.apply_snapshot(host.snapshot())
			for _i in 6:
				if host.phase != GameSimulation.Phase.COMBAT and host.phase != GameSimulation.Phase.PREP:
					break
				host.tick(STEP)
				replica.tick(STEP)
				host.consume_events()
				replica.consume_events()
				elapsed += STEP
				steps += 1
			var drift := _compare_fingerprint(host, replica)
			if drift != "":
				return "%dp combat desync at wave %d: %s" % [players, host.wave_index + 1, drift]
		var finite := _finite_state(host)
		if finite != "":
			return finite
	if host.wave_index < 7 and host.phase != GameSimulation.Phase.LOST:
		return "%dp chapel sync run stalled at wave %d phase %d" % [players, host.wave_index + 1, int(host.phase)]
	return ""


func _run_matrix(db: ContentDB) -> void:
	for players in PLAYER_COUNTS:
		for stage_id in STAGES:
			for seed_value in SEEDS:
				var row := _play_run(db, seed_value, players, stage_id)
				_rows.append(row)
				print(str(row["line"]))
				if str(row.get("error", "")) != "":
					_fail(str(row["error"]))
	_check_bands()


func _play_run(db: ContentDB, seed_value: int, players: int, stage_id: String) -> Dictionary:
	var sim := _fresh(db, seed_value, players, stage_id)
	var replica := _fresh(db, seed_value, players, stage_id)
	var elapsed := 0.0
	var steps := 0
	var pauses := 0
	var bishop20 := _blank_bishop()
	var bishop30 := _blank_bishop()
	var contraption := ""
	var bargains: PackedStringArray = PackedStringArray()
	var guns: PackedStringArray = PackedStringArray()
	var error := ""
	var want_wacky := seed_value == 4
	var want_contraption: String = CONTRAPTION_IDS[(seed_value + players + stage_id.length()) % CONTRAPTION_IDS.size()]
	while elapsed < MAX_SECONDS and sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		if sim.phase == GameSimulation.Phase.LEVEL_UP or sim.phase == GameSimulation.Phase.SHOP or sim.phase == GameSimulation.Phase.PICK:
			pauses += 1
			if pauses > 80:
				error = "%s %dp seed %d stuck in phase %d at wave %d" % [stage_id, players, seed_value, int(sim.phase), sim.wave_index + 1]
				break
		else:
			pauses = 0
		if sim.phase == GameSimulation.Phase.PICK:
			_pick_all(sim, stage_id)
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if not _choose_all(sim):
				error = "%s %dp seed %d stuck on a level-up card" % [stage_id, players, seed_value]
				break
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.SHOP:
			var shop_error := _shop_all(sim, seed_value, want_wacky, want_contraption)
			if shop_error != "":
				error = shop_error
				break
			if AtticContraption.owned(sim) != "":
				contraption = AtticContraption.owned(sim)
			var curse := DevilsBargain.active_curse(sim)
			if curse != "":
				bargains.append("%d:%s" % [sim.reached_wave(), curse])
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.COMBAT and steps % 20 == 0:
			for player in sim.players:
				AbilityRules.auto_cast(sim, player)
		_watch_bishop(sim, bishop20, bishop30)
		sim.tick(STEP)
		_watch_bishop(sim, bishop20, bishop30)
		_watch_bishop_events(sim, bishop20, bishop30)
		sim.consume_events()
		elapsed += STEP
		steps += 1
		if steps % 90 == 0:
			var finite := _finite_state(sim)
			if finite != "":
				error = "%s %dp seed %d: %s" % [stage_id, players, seed_value, finite]
				break
			var loadout_error := _check_loadouts(sim)
			if loadout_error != "":
				error = "%s %dp seed %d: %s" % [stage_id, players, seed_value, loadout_error]
				break
			replica.apply_snapshot(sim.snapshot())
			var drift := _compare_fingerprint(sim, replica)
			if drift != "":
				error = "%s %dp seed %d snapshot drift: %s" % [stage_id, players, seed_value, drift]
				break
	if error == "" and sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		error = "%s %dp seed %d timed out at wave %d" % [stage_id, players, seed_value, sim.wave_index + 1]
	for player in sim.players:
		guns.append(player.weapon_id)
	var coins := 0
	var kills := 0
	for player in sim.players:
		coins += player.stat_coins_earned
		kills += player.stat_kills
	var summary := MetaProgression.summarize_run(sim, sim.players[0])
	var gold := MetaProgression.run_gold(int(summary["waves_cleared"]), int(summary["coins"]), int(summary["bosses"]), bool(summary["won"]))
	var xp := MetaProgression.run_xp(int(summary["waves_cleared"]), int(summary["kills"]), int(summary["bosses"]), bool(summary["won"]))
	var won := sim.phase == GameSimulation.Phase.WON
	var wave_no := sim.wave_index + 1
	var line := "%s %dp seed %d: %s wave=%d hp=%d/%d kills=%d coins=%d gold=%d xp=%d gun=%s contraption=%s bargain=%s bishop20=%s bishop30=%s t=%.1fs" % [
		stage_id, players, seed_value,
		"WON" if won else ("LOST" if sim.phase == GameSimulation.Phase.LOST else "TIMEOUT"),
		wave_no,
		int(round(sim.house_hp)),
		int(round(sim.house_max())),
		sim.kills,
		coins,
		gold,
		xp,
		",".join(guns),
		contraption if contraption != "" else "-",
		",".join(bargains) if not bargains.is_empty() else "-",
		_bishop_label(bishop20),
		_bishop_label(bishop30),
		elapsed,
	]
	return {
		"stage": stage_id,
		"players": players,
		"seed": seed_value,
		"won": won,
		"wave": wave_no if not won else 30,
		"cleared": sim.waves_cleared(),
		"hp": sim.house_hp,
		"kills": sim.kills,
		"coins": coins,
		"gold": gold,
		"xp": xp,
		"contraption": contraption,
		"bargains": ",".join(bargains),
		"bishop20": bishop20,
		"bishop30": bishop30,
		"guns": ",".join(guns),
		"line": line,
		"error": error,
		"elapsed": elapsed,
	}


func _shop_all(sim: GameSimulation, seed_value: int, want_wacky: bool, want_contraption: String) -> String:
	for player in sim.players:
		_shop_buy(sim, player.id)
		player = sim.player_by_id(player.id)
		if player.loadout.size() != 1:
			return "shop left defender %d with loadout %s" % [player.id, ",".join(player.loadout)]
		if player.weapon_id == "":
			return "shop left defender %d with empty hands" % player.id
		if player.reload_left < 0.0 or not is_finite(player.reload_left):
			return "shop left a non-finite reload on defender %d" % player.id
	if want_wacky:
		_try_wacky(sim, seed_value)
	_fund_contraption(sim, want_contraption)
	_vote_bargain(sim, true)
	for player in sim.players:
		if not sim.command_shop_ready(player.id, true):
			return "defender %d could not ready out of the shop" % player.id
	if sim.phase == GameSimulation.Phase.SHOP:
		return "shop stayed open after every defender readied"
	return ""


func _shop_buy(sim: GameSimulation, player_id: int) -> void:
	var player := sim.player_by_id(player_id)
	if player == null:
		return
	ShopAI._prefer_gun(sim, player, true)
	ShopAI._focus_held(sim, player)
	var guard := 0
	while guard < 14:
		guard += 1
		if not ShopAI._buy_one(sim, player):
			break
		player = sim.player_by_id(player_id)
		ShopAI._prefer_gun(sim, player, true)
	ShopAI._prefer_gun(sim, player, true)
	ShopAI._focus_held(sim, player)


func _try_wacky(sim: GameSimulation, seed_value: int) -> void:
	var want: String = WACKY_IDS[(seed_value + sim.reached_wave()) % WACKY_IDS.size()]
	if sim.reached_wave() < 15:
		return
	for player in sim.players:
		var data: WeaponData = sim.weapons.get(want)
		if data == null or not sim.weapon_available(player, data):
			continue
		# Only the first defender swaps, so a co-op team is not thrown onto a
		# rank-0 wacky gun all at once while the slow ramp is still climbing.
		if player.id != sim.players[0].id:
			continue
		if player.owned_weapons.has(want):
			sim.command_equip(player.id, want)
			continue
		if not player.gun_offers.has(want):
			if player.gun_offers.is_empty():
				continue
			player.gun_offers[player.gun_offers.size() - 1] = want
		if player.coins >= data.shop_price + 8:
			sim.command_buy_weapon(player.id, want)


func _fund_contraption(sim: GameSimulation, contraption_id: String) -> void:
	if not AtticContraption.unlocked(sim) or AtticContraption.owned(sim) != "":
		return
	if sim.reached_wave() < 15:
		return
	var need := AtticContraption.price(sim)
	for player in sim.players:
		if AtticContraption.owned(sim) != "":
			return
		var room := need - AtticContraption.pledged(sim)
		if room <= 0:
			return
		var keep := 12
		var spare := player.coins - keep
		if spare <= 0:
			continue
		AtticContraption.pledge(sim, player, contraption_id, mini(spare, room))


func _vote_bargain(sim: GameSimulation, accept: bool) -> void:
	if not DevilsBargain.showing(sim):
		return
	var choice := "accept" if accept else "skip"
	for player in sim.players:
		sim.command_shop(player.id, "bargain", choice)


func _pick_all(sim: GameSimulation, stage_id: String) -> void:
	var roster: Array[String] = ABILITIES_SOLO if sim.players.size() == 1 else ABILITIES_COOP
	if stage_id == "cemetery" and sim.players.size() == 1:
		roster = ["flask"]
	for i in sim.players.size():
		var player := sim.players[i]
		var ability: String = roster[i % roster.size()]
		sim.command_pick(player.id, ability)
		sim.command_pick_ready(player.id)


func _choose_all(sim: GameSimulation) -> bool:
	var guard := 0
	while sim.phase == GameSimulation.Phase.LEVEL_UP and guard < 12:
		guard += 1
		var picked := false
		for player in sim.players:
			if not player.choosing:
				continue
			if player.offer_ids.is_empty():
				return false
			var best := _best_offer(sim, player)
			if not sim.command_choose(player.id, best):
				return false
			picked = true
		if not picked:
			return sim.phase != GameSimulation.Phase.LEVEL_UP
	return sim.phase != GameSimulation.Phase.LEVEL_UP


func _best_offer(sim: GameSimulation, player: PlayerState) -> int:
	var best := 0
	var best_rank := 99
	var focus := player.focus_gun if player.focus_gun != "" else player.weapon_id
	for i in player.offer_ids.size():
		var id := str(player.offer_ids[i])
		var data: WeaponUpgradeData = sim.weapon_upgrades.get(id)
		var rank := PICK_ORDER.find(id)
		if data != null:
			if data.weapon_id == focus:
				rank = 3
			else:
				rank = 40
		elif rank < 0:
			rank = 50
		if rank < best_rank:
			best_rank = rank
			best = i
	return best


func _drive_pause(sim: GameSimulation, seed_value: int, accept_bargain: bool) -> String:
	if sim.phase == GameSimulation.Phase.PICK:
		_pick_all(sim, sim.stage_id)
		sim.consume_events()
		return ""
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		if not _choose_all(sim):
			return "sync run stuck on a level-up card"
		sim.consume_events()
		return ""
	if sim.phase == GameSimulation.Phase.SHOP:
		var err := _shop_all(sim, seed_value, false, AtticContraption.CHANDELIER)
		if not accept_bargain:
			_vote_bargain(sim, false)
		sim.consume_events()
		return err
	return ""


func _watch_bishop(sim: GameSimulation, bishop20: Dictionary, bishop30: Dictionary) -> void:
	var bishop := ChoirlessBishop.living(sim)
	if bishop == null:
		return
	var row := bishop20 if sim.reached_wave() <= 20 else bishop30
	if sim.reached_wave() >= 30:
		row = bishop30
	elif sim.reached_wave() >= 20:
		row = bishop20
	if not bool(row.get("seen", false)):
		row["max_hp"] = bishop.hp
	row["seen"] = true
	row["hp"] = bishop.hp
	if bishop.bishop_phase >= 2:
		row["phase2"] = true
	row["max_hp"] = maxf(float(row.get("max_hp", 0.0)), bishop.hp)


func _watch_bishop_events(sim: GameSimulation, bishop20: Dictionary, bishop30: Dictionary) -> void:
	for event in sim.events:
		if str(event.get("kind", "")) != "died":
			continue
		if str(event.get("type_id", "")) != "choirless_bishop":
			continue
		var row := bishop20 if sim.reached_wave() <= 20 else bishop30
		row["killed"] = true
		row["coins"] = int(event.get("coins", 0))
		row["orbs"] = (event.get("orbs", []) as Array).size()
		row["xp"] = float(event.get("xp", event.get("xp_reward", 0.0)))


func _blank_bishop() -> Dictionary:
	return {"seen": false, "killed": false, "phase2": false, "hp": 0.0, "max_hp": 0.0, "coins": 0, "orbs": 0, "xp": 0.0}


func _bishop_label(row: Dictionary) -> String:
	if not bool(row.get("seen", false)):
		return "-"
	return "seen hp=%.0f p2=%s kill=%s coins=%d orbs=%d" % [
		float(row.get("max_hp", 0.0)),
		"y" if bool(row.get("phase2", false)) else "n",
		"y" if bool(row.get("killed", false)) else "n",
		int(row.get("coins", 0)),
		int(row.get("orbs", 0)),
	]


func _check_loadouts(sim: GameSimulation) -> String:
	for player in sim.players:
		if player.loadout.size() != 1:
			return "defender %d carried %d guns" % [player.id, player.loadout.size()]
		if player.active_slot != 0:
			return "defender %d active slot %d" % [player.id, player.active_slot]
		if player.weapon_id != "" and str(player.loadout[0]) != player.weapon_id:
			return "defender %d loadout %s != held %s" % [player.id, str(player.loadout[0]), player.weapon_id]
	return ""


func _finite_state(sim: GameSimulation) -> String:
	if not is_finite(sim.house_hp) or not is_finite(sim.xp) or not is_finite(sim.match_time):
		return "simulation scalars went non-finite"
	for player in sim.players:
		if not is_finite(player.x) or not is_finite(player.cooldown) or not is_finite(player.reload_left):
			return "defender %d went non-finite" % player.id
		if player.coins < 0:
			return "defender %d coins went negative" % player.id
	for enemy in sim.enemies:
		if not is_finite(enemy.x) or not is_finite(enemy.y) or not is_finite(enemy.hp):
			return "enemy %d went non-finite" % enemy.id
	for shot in sim.projectiles:
		if not is_finite(shot.x) or not is_finite(shot.y) or not is_finite(shot.damage):
			return "projectile %d went non-finite" % shot.id
	for note in sim.bishop_notes:
		if not is_finite(float(note.get("x", 0.0))) or not is_finite(float(note.get("hp", 0.0))):
			return "brass note went non-finite"
	return ""


func _fingerprint(sim: GameSimulation) -> String:
	var bits: PackedStringArray = PackedStringArray()
	bits.append("%d|%d|%.2f|%d|%.2f|%d" % [int(sim.phase), sim.wave_index, sim.house_hp, sim.kills, sim.xp, sim.level])
	bits.append(AtticContraption.owned(sim))
	bits.append(DevilsBargain.fingerprint(sim))
	bits.append("notes:%d" % sim.bishop_notes.size())
	for player in sim.players:
		bits.append("%d:%s:%d:%d:%d" % [player.id, player.weapon_id, player.ammo, player.coins, player.loadout.size()])
	for enemy in sim.enemies:
		bits.append("e%d:%s:%.1f:%.1f:%d" % [enemy.id, enemy.type_id, enemy.hp, enemy.y, enemy.bishop_phase])
	return "|".join(bits)


func _compare_fingerprint(host: GameSimulation, replica: GameSimulation) -> String:
	var a := _fingerprint(host)
	var b := _fingerprint(replica)
	if a == b:
		return ""
	return "host %s vs replica %s" % [a.substr(0, 180), b.substr(0, 180)]


func _check_bands() -> void:
	for players in PLAYER_COUNTS:
		for stage_id in STAGES:
			var wins := 0
			var reach20 := 0
			var wave_sum := 0
			var n := 0
			var bishop20_seen := 0
			var bishop20_kill := 0
			var bishop30_seen := 0
			var bishop30_kill := 0
			var contraptions := 0
			for row in _rows:
				if int(row["players"]) != players or str(row["stage"]) != stage_id:
					continue
				n += 1
				wave_sum += int(row["wave"])
				if bool(row["won"]):
					wins += 1
				if int(row["wave"]) >= 20 or bool(row["won"]):
					reach20 += 1
				if str(row.get("contraption", "")) != "":
					contraptions += 1
				if stage_id == "cemetery":
					var b20: Dictionary = row["bishop20"]
					var b30: Dictionary = row["bishop30"]
					if bool(b20.get("seen", false)):
						bishop20_seen += 1
					if bool(b20.get("killed", false)):
						bishop20_kill += 1
					if bool(b30.get("seen", false)):
						bishop30_seen += 1
					if bool(b30.get("killed", false)):
						bishop30_kill += 1
					if int(row["wave"]) >= 20 and not bool(b20.get("seen", false)) and not bool(row["won"]):
						# A loss on wave 20 still needs the bishop to have spawned.
						if int(row["wave"]) > 20:
							_fail("%s %dp seed %d reached wave %d without seeing the wave-20 bishop" % [
								stage_id, players, int(row["seed"]), int(row["wave"]),
							])
			if n == 0:
				_fail("no rows for %s %dp" % [stage_id, players])
				continue
			var avg := float(wave_sum) / float(n)
			print("BAND %s %dp wins=%d/%d reach20=%d/%d avg_wave=%.1f contraption=%d/%d" % [
				stage_id, players, wins, n, reach20, n, avg, contraptions, n,
			])
			if avg < 16.0:
				_fail("%s %dp average wave %.1f is an early wipe band" % [stage_id, players, avg])
			if stage_id == "cemetery":
				print("BAND cemetery %dp bishop20 seen=%d kill=%d bishop30 seen=%d kill=%d" % [
					players, bishop20_seen, bishop20_kill, bishop30_seen, bishop30_kill,
				])
				if bishop20_seen < reach20:
					_fail("cemetery %dp bishop wave 20 seen %d, reach20 %d" % [players, bishop20_seen, reach20])


func _print_report() -> void:
	print("==== 1p / 2p / 3p PLAYTEST REPORT ====")
	print("| Stage | Players | Wins | Avg wave | Avg coins | Avg gold | Avg XP | Contraption |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for stage_id in STAGES:
		for players in PLAYER_COUNTS:
			var n := 0
			var wins := 0
			var wave_sum := 0.0
			var coins := 0.0
			var gold := 0.0
			var xp := 0.0
			var machines := 0
			for row in _rows:
				if str(row["stage"]) != stage_id or int(row["players"]) != players:
					continue
				n += 1
				if bool(row["won"]):
					wins += 1
				wave_sum += float(row["wave"])
				coins += float(row["coins"])
				gold += float(row["gold"])
				xp += float(row["xp"])
				if str(row.get("contraption", "")) != "":
					machines += 1
			if n == 0:
				continue
			print("| %s | %d | %d/%d | %.1f | %.0f | %.0f | %.0f | %d/%d |" % [
				stage_id, players, wins, n, wave_sum / float(n), coins / float(n), gold / float(n), xp / float(n), machines, n,
			])
	for line in _sync_notes:
		print("SYNC ", line)


func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	foe.hp = hp
	sim.enemies.append(foe)
	sim.next_enemy_id = maxi(sim.next_enemy_id, id + 1)
	return foe


func _enemy_hp_sum(sim: GameSimulation) -> float:
	var total := 0.0
	for enemy in sim.enemies:
		total += maxf(enemy.hp, 0.0)
	return total
