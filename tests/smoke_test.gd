extends SceneTree

## Headless match simulation.
##   godot --headless --path . -s res://tests/smoke_test.gd
## Plays every seed in SEEDS at the real 1/60 step (headless, not a bigger
## delta), then checks the 30-wave band, the live-enemy cap, click-priority,
## snapshot restore, enemies that walk onto the house, and the loss that follows.

const STEP := 1.0 / 60.0
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const MAX_SECONDS := 2400.0
const WispLayerScript := preload("res://scripts/view/wisp_layer.gd")
const DefenseViewScript := preload("res://scripts/view/defense_view.gd")
const SurvivorViewScript := preload("res://scripts/view/survivor_view.gd")
const ProjectileLayerScript := preload("res://scripts/view/projectile_layer.gd")
## Unattended runs take the strongest of the three cards and skip the reroll.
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
	# The suite used to run inside _init, before this tree enters the scene
	# tree. The armory replace buttons call grab_focus, which Godot refuses
	# until the node is inside the tree, so the checks start on the first frame.
	call_deferred("_start")


func _start() -> void:
	if OS.get_environment("HAUNTED_BOARDS_ONLY") == "1":
		var boards_db := ContentDB.load_default()
		var boards_message := _check_boards_spare_survivors(boards_db)
		if boards_message != "":
			push_error(boards_message)
			quit(1)
			return
		print("BOARDS CHECK PASS")
		quit(0)
		return
	if OS.get_environment("HAUNTED_TESLA_ONLY") == "1":
		var db := ContentDB.load_default()
		var message := _check_tesla(db)
		if message != "":
			push_error(message)
			quit(1)
			return
		print("TESLA CHECK PASS")
		quit(0)
		return
	if OS.get_environment("HAUNTED_HORDE_ONLY") == "1":
		var horde_db := ContentDB.load_default()
		var horde_message := _check_batch2(horde_db)
		if horde_message != "":
			push_error(horde_message)
			quit(1)
			return
		print("HORDE CHECK PASS")
		quit(0)
		return
	if OS.get_environment("HAUNTED_BATCH_ONLY") == "1":
		var batch_db := ContentDB.load_default()
		var batch_message := _check_batch_guns(batch_db)
		if batch_message != "":
			push_error(batch_message)
			quit(1)
			return
		var range_message := _check_shotgun_range(batch_db)
		if range_message != "":
			push_error(range_message)
			quit(1)
			return
		print("BATCH CHECK PASS")
		quit(0)
		return
	var code := _run()
	quit(code)

func _run() -> int:
	var db := ContentDB.load_default()
	var content_error := _check_content(db)
	if content_error != "":
		push_error(content_error)
		return 1
	var mob_error := _check_new_mobs(db)
	if mob_error != "":
		push_error(mob_error)
		return 1
	print("PASS banshee phase, scream, and coffin shatter")
	var failed := false
	_wins = 0
	_reached_mid = 0
	_reached_ten = 0
	_late_losses = 0
	_reached_twenty = 0
	_gun_buys = {
		"starter_pistol": 0, "rifle": 0, "smg": 0, "tesla": 0,
		"censer": 0, "pumpkin": 0, "organ": 0,
		"shotgun": 0, "revolver": 0, "blunderbuss": 0, "crossbow": 0,
	}
	_gun_damage = {
		"starter_pistol": 0.0, "rifle": 0.0, "smg": 0.0, "tesla": 0.0,
		"censer": 0.0, "pumpkin": 0.0, "organ": 0.0,
		"shotgun": 0.0, "revolver": 0.0, "blunderbuss": 0.0, "crossbow": 0.0,
	}
	for seed_value in SEEDS:
		var message := _play_seed(db, seed_value)
		if message != "":
			push_error(message)
			failed = true
	_print_gun_use()
	var band_error := _check_campaign_band()
	if band_error != "":
		push_error(band_error)
		failed = true
	else:
		print("PASS campaign band (%d/8 clear wave 30, %d reach wave 20, %d reach wave 12)" % [_wins, _reached_twenty, _reached_mid])
	_print_gun_share()
	var cap_error := _check_live_cap(db)
	if cap_error != "":
		push_error(cap_error)
		failed = true
	else:
		print("PASS live enemy cap queues the rest of the wave")
	var wisp_error := _check_wisp_cap()
	if wisp_error != "":
		push_error(wisp_error)
		failed = true
	else:
		print("PASS wisp cap")
	var scale_error := _check_wave_health_scale(db)
	if scale_error != "":
		push_error(scale_error)
		failed = true
	else:
		print("PASS wave health stacks under the co-op scale")
	var priority_error := _check_priority(db)
	if priority_error != "":
		push_error(priority_error)
		failed = true
	else:
		print("PASS priority targeting returns to nearest after 1s")
	var snap_error := _check_snapshot(db)
	if snap_error != "":
		push_error(snap_error)
		failed = true
	else:
		print("PASS snapshot roundtrip")
	var bite_error := _check_house_bites(db)
	if bite_error != "":
		push_error(bite_error)
		failed = true
	else:
		print("PASS enemies standing at the house reduce its HP")
	var loss_error := _check_loss(db)
	if loss_error != "":
		push_error(loss_error)
		failed = true
	else:
		print("PASS house destruction ends the match")
	var level_error := _check_level_up(db)
	if level_error != "":
		push_error(level_error)
		failed = true
	else:
		print("PASS level-up pause, pick, reroll, and snapshot")
	var stack_error := _check_max_stack(db)
	if stack_error != "":
		push_error(stack_error)
		failed = true
	else:
		print("PASS maxed upgrades leave the offer")
	var reload_error := _check_reload(db)
	if reload_error != "":
		push_error(reload_error)
		failed = true
	else:
		print("PASS magazine reload, idle reload, fire rate, and snapshot")
	var squad_error := _check_squad(db)
	if squad_error != "":
		push_error(squad_error)
		failed = true
	else:
		print("PASS squad spread, scaling, per-defender cards, and inactive defenders")
	var ability_error := _check_abilities(db)
	if ability_error != "":
		push_error(ability_error)
		failed = true
	else:
		print("PASS ability charge, cast, picker, and upgrades")
	var loadout_error := _check_loadout(db)
	if loadout_error != "":
		push_error(loadout_error)
		failed = true
	else:
		print("PASS two-gun loadout, swap lock, and slot replace")
	var offer_error := _check_gun_offers(db)
	if offer_error != "":
		push_error(offer_error)
		failed = true
	else:
		print("PASS gun offers, cancel, and slot replace")
	var shop_error := _check_shop(db)
	if shop_error != "":
		push_error(shop_error)
		failed = true
	else:
		print("PASS shop, coins, defenses, guns, and side spawns")
	var accuracy_error := _check_accuracy(db)
	if accuracy_error != "":
		push_error(accuracy_error)
		failed = true
	else:
		print("PASS cone, bloom, recovery, and per-gun accuracy")
	var smg_range_error := _check_smg_range(db)
	if smg_range_error != "":
		push_error(smg_range_error)
		failed = true
	else:
		print("PASS SMG far spray is much looser than its close spray")
	var survivor_error := _check_survivors(db)
	if survivor_error != "":
		push_error(survivor_error)
		failed = true
	else:
		print("PASS window survivors")
	var boards_error := _check_boards_spare_survivors(db)
	if boards_error != "":
		push_error(boards_error)
		failed = true
	else:
		print("PASS boards leave neighbours, flashes, and shots visible")
	var stats_error := _check_match_stats(db)
	if stats_error != "":
		push_error(stats_error)
		failed = true
	else:
		print("PASS match stats, accuracy, and kill counters")
	var tesla_error := _check_tesla(db)
	if tesla_error != "":
		push_error(tesla_error)
		failed = true
	else:
		print("PASS tesla chain, path lock, respec, fork, and capstones")
	var horde_error := _check_batch2(db)
	if horde_error != "":
		push_error(horde_error)
		failed = true
	else:
		print("PASS censer, pumpkin, and organ")
	var batch_error := _check_batch_guns(db)
	if batch_error != "":
		push_error(batch_error)
		failed = true
	else:
		print("PASS coffin shotgun, silver revolver, salt blunderbuss, and stake crossbow")
	var shotgun_range_error := _check_shotgun_range(db)
	if shotgun_range_error != "":
		push_error(shotgun_range_error)
		failed = true
	else:
		print("PASS shotgun fires down the hill, spreads, and falls off")
	var speed_error := _check_double_speed(db)
	if speed_error != "":
		push_error(speed_error)
		failed = true
	else:
		print("PASS 2x reaches the same state in half the wall frames")
	var testing_error := _check_testing_visuals(db)
	if testing_error != "":
		push_error(testing_error)
		failed = true
	else:
		print("PASS testing toggle hides the cone and persists")
	if failed:
		print("SMOKE FAIL")
		return 1
	print("SMOKE PASS")
	return 0

var _last_summary := ""
var _wins := 0
var _gun_damage := {
	"starter_pistol": 0.0,
	"rifle": 0.0,
	"smg": 0.0,
	"tesla": 0.0,
	"censer": 0.0,
	"pumpkin": 0.0,
	"organ": 0.0,
	"shotgun": 0.0,
	"revolver": 0.0,
	"blunderbuss": 0.0,
	"crossbow": 0.0,
}
var _gun_buys := {
	"starter_pistol": 0,
	"rifle": 0,
	"smg": 0,
	"tesla": 0,
	"censer": 0,
	"pumpkin": 0,
	"organ": 0,
	"shotgun": 0,
	"revolver": 0,
	"blunderbuss": 0,
	"crossbow": 0,
}
var _reached_mid := 0
var _reached_ten := 0
var _late_losses := 0
var _reached_twenty := 0

func _check_content(db: ContentDB) -> String:
	if db.config == null:
		return "match_config.tres did not load"
	if db.waves.size() != 30:
		return "expected 30 waves, found %d" % db.waves.size()
	if db.config.max_live_enemies < 8 or db.config.max_live_enemies > 24:
		return "live enemy cap %d is outside 8-24" % db.config.max_live_enemies
	var early := _check_early_waves(db)
	if early != "":
		return early
	var climb := _check_late_climb(db)
	if climb != "":
		return climb
	if db.progression.level_xp.size() != 24:
		return "XP curve should have 24 level-ups, found %d" % db.progression.level_xp.size()
	var kept: Array[float] = [60.0, 110.0, 150.0, 190.0, 200.0, 210.0, 220.0, 240.0]
	for i in kept.size():
		if not is_equal_approx(db.progression.level_xp[i], kept[i]):
			return "XP step %d changed (%.0f)" % [i, db.progression.level_xp[i]]
	for i in range(1, db.progression.level_xp.size()):
		if db.progression.level_xp[i] + 0.001 < db.progression.level_xp[i - 1]:
			return "XP curve dipped at step %d" % i
	for id in ["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "troll", "crawler", "ghoul", "grave_brute", "grave_colossus", "rindwalker"]:
		if not db.enemies.has(id):
			return "missing enemy %s" % id
	if not db.weapons.has(db.config.starting_weapon_id):
		return "missing starter weapon"
	if db.config.starting_weapon_id != "starter_pistol":
		return "starter weapon should be the pistol"
	if db.weapons.has("starter_rifle"):
		return "starter rifle is still in the weapon folder"
	var pistol: WeaponData = db.weapons["starter_pistol"]
	if pistol.damage < 23.0 or pistol.damage > 25.0:
		return "pistol damage is %.0f, wanted about 24" % pistol.damage
	if pistol.shots_per_second < 2.45 or pistol.shots_per_second > 2.65:
		return "pistol close rate is %.2f shots/s, wanted about 2.55" % pistol.shots_per_second
	var aim_error := _check_aim_rate(db, pistol)
	if aim_error != "":
		return aim_error
	if pistol.reload_seconds < 2.2 or pistol.reload_seconds > 2.4:
		return "pistol reload %.2f is outside 2.2-2.4s" % pistol.reload_seconds
	if pistol.far_interval_penalty < 0.49 or pistol.far_interval_penalty > 0.51:
		return "pistol far interval penalty is %.2f, wanted 0.50s" % pistol.far_interval_penalty
	var far_interval := Gunfire.base_shot_interval(pistol, 1.0)
	if absf(far_interval - 1.085) > 0.02:
		return "pistol far interval %.3fs, wanted about 1.085s" % far_interval
	var far_rate := Gunfire.far_shots_per_second(pistol)
	if absf(far_rate - 0.92) > 0.02:
		return "pistol far rate %.3f, wanted about 0.92 shots/s" % far_rate
	if not Gunfire.rate_blurb(pistol).contains("0.92"):
		return "weapons text hid the far pistol rate (%s)" % Gunfire.rate_blurb(pistol)
	if pistol.magazine_size < 6 or pistol.magazine_size > 8:
		return "pistol magazine %d, wanted 6-8" % pistol.magazine_size
	var regular: EnemyData = db.enemies["regular_zombie"]
	var shots := int(ceil(regular.max_health / pistol.damage))
	if shots < 2 or shots > 3:
		return "a regular zombie takes %d shots at level 1, wanted 2-3" % shots
	if db.upgrades.size() < 8:
		return "expected at least 8 character upgrades, found %d" % db.upgrades.size()
	for id in ["flask", "salt", "spectral", "prayer", "belfry_toll", "grave_briar"]:
		if not db.abilities.has(id):
			return "missing ability %s" % id
	if db.ability_upgrades.size() < 6:
		return "expected an upgrade track for each ability"
	if db.progression == null or db.progression.level_xp.size() < 4:
		return "XP curve did not load"
	var total := 0
	for wave in db.waves:
		total += wave.total_count()
		if wave.total_count() <= 0:
			return "a wave has no enemies"
	if total < 20:
		return "waves look empty (%d enemies)" % total
	return ""

func _play_seed(db: ContentDB, seed_value: int) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	var elapsed := 0.0
	var steps := 0
	var hp_marks: PackedStringArray = PackedStringArray()
	var seen_wave := 0
	var peak_live := 0
	var wave5_hp := -1.0
	var wave5_max := 1.0
	var pauses := 0
	var house_damage := {}
	while elapsed < MAX_SECONDS and sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		if sim.phase == GameSimulation.Phase.LEVEL_UP or sim.phase == GameSimulation.Phase.SHOP or sim.phase == GameSimulation.Phase.PICK:
			pauses += 1
			if pauses > 40:
				return "seed %d stuck in phase %d at wave %d" % [seed_value, int(sim.phase), sim.wave_index + 1]
		else:
			pauses = 0
		if sim.phase == GameSimulation.Phase.LEVEL_UP:
			if not _choose_upgrade(sim):
				return "seed %d stuck on a level-up card" % seed_value
			sim.consume_events()
			continue
		if sim.phase == GameSimulation.Phase.SHOP:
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
		for event in sim.events:
			if str(event.get("kind", "")) != "house_hit":
				continue
			var type_id := str(event.get("type_id", "unknown"))
			house_damage[type_id] = float(house_damage.get(type_id, 0.0)) + float(event.get("damage", 0.0))
		sim.consume_events()
		elapsed += STEP
		steps += 1
		if steps % 90 == 0:
			ShopAI.pick_gun(sim, sim.players[0])
		var alive := 0
		for enemy in sim.enemies:
			if enemy.hp > 0.0:
				alive += 1
		# A coffin that spills at the gate can step past the spawn cap.
		# The dedicated cap test still guards the spawner.
		if alive > peak_live:
			peak_live = alive
		if sim.wave_index == 5 and sim.phase == GameSimulation.Phase.PREP and wave5_hp < 0.0:
			wave5_hp = sim.house_hp
			wave5_max = sim.house_max()
		if sim.wave_index != seen_wave:
			hp_marks.append("w%d:%d" % [seen_wave + 1, int(round(sim.house_hp))])
			seen_wave = sim.wave_index
	# Gate spills add fragile crawlers and skeletons. Early coffin kills add none.
	var expected := sim.bodies_spawned
	var picks: PackedStringArray = PackedStringArray()
	var stack_ids: Array = sim.players[0].stacks.keys()
	stack_ids.sort()
	for id in stack_ids:
		picks.append("%s:%d" % [id, int(sim.players[0].stacks[id])])
	var rank_ids: Array = sim.players[0].gun_ranks.keys()
	rank_ids.sort()
	for id in rank_ids:
		picks.append("%s:%d" % [id, int(sim.players[0].gun_ranks[id])])
	var hp_ratio := sim.house_hp / maxf(sim.house_max(), 1.0)
	var wave_no := sim.wave_index + 1
	var won := sim.phase == GameSimulation.Phase.WON
	_last_summary = "seed %d: %s wave=%d hp=%d/%d (%.0f%%) w5=%d/%d kills=%d/%d level=%d peak=%d t=%.1fs [%s] {%s}" % [
		seed_value,
		"WON" if won else ("LOST" if sim.phase == GameSimulation.Phase.LOST else "TIMEOUT"),
		wave_no,
		int(round(sim.house_hp)),
		int(round(sim.house_max())),
		hp_ratio * 100.0,
		int(round(wave5_hp)),
		int(round(wave5_max)),
		sim.kills,
		expected,
		sim.level,
		peak_live,
		elapsed,
		", ".join(hp_marks),
		", ".join(picks),
	]
	_last_summary += " shop[%s]" % ", ".join(sim.purchase_log)
	var house_total := 0.0
	for key in house_damage.keys():
		house_total += float(house_damage[key])
	var share_keys: Array = house_damage.keys()
	share_keys.sort()
	var share_bits: PackedStringArray = PackedStringArray()
	for key in share_keys:
		var amount := float(house_damage[key])
		var pct := 0.0 if house_total <= 0.0 else 100.0 * amount / house_total
		share_bits.append("%s:%.0f(%.0f%%)" % [str(key), amount, pct])
	_last_summary += " house[%s]" % ", ".join(share_bits)
	_note_gun_use(sim)
	print(_last_summary)
	if sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		return "seed %d did not finish (%s)" % [seed_value, _last_summary]
	if won and sim.kills != expected:
		return "seed %d kills %d != %d" % [seed_value, sim.kills, expected]
	if won and sim.house_hp <= 0.0:
		return "seed %d won with a dead house" % seed_value
	var stats_error := _check_seed_stats(sim, seed_value)
	if stats_error != "":
		return stats_error
	_note_gun_share(sim)
	if won:
		_wins += 1
	if wave_no >= 20:
		_reached_twenty += 1
	if wave_no >= 12:
		_reached_mid += 1
	if wave_no >= 11:
		_reached_ten += 1
	if not won and wave_no >= 16:
		_late_losses += 1
	return ""

func _check_campaign_band() -> String:
	if _wins < 3 or _wins > 4:
		return "%d of 8 seeds cleared wave 30, wanted 3-4" % _wins
	if _reached_twenty < SEEDS.size():
		return "only %d of 8 seeds reached wave 20" % _reached_twenty
	if _reached_ten < SEEDS.size():
		return "only %d of 8 seeds reached wave 11" % _reached_ten
	if _reached_mid < 6:
		return "only %d of 8 seeds reached wave 12" % _reached_mid
	return ""

func _check_early_waves(db: ContentDB) -> String:
	var ids: Array = [
		PackedStringArray(["regular_zombie"]),
		PackedStringArray(["regular_zombie", "fast_skeleton"]),
		PackedStringArray(["regular_zombie", "heavy_zombie", "fast_skeleton"]),
		PackedStringArray(["regular_zombie", "heavy_zombie", "fast_skeleton"]),
		PackedStringArray(["regular_zombie", "heavy_zombie", "fast_skeleton"]),
	]
	var counts: Array = [
		PackedInt32Array([5]),
		PackedInt32Array([5, 1]),
		PackedInt32Array([5, 1, 1]),
		PackedInt32Array([5, 1, 2]),
		PackedInt32Array([5, 2, 2]),
	]
	var intervals: Array[float] = [2.00, 1.80, 1.62, 1.51, 1.43]
	for i in 5:
		var wave: WaveData = db.waves[i]
		if wave.enemy_ids != ids[i] or wave.enemy_counts != counts[i]:
			return "wave %d composition changed" % (i + 1)
		if not is_equal_approx(wave.spawn_interval, intervals[i]):
			return "wave %d interval changed" % (i + 1)
		if not is_equal_approx(wave.health_scale, 1.0):
			return "wave %d health scale is %.2f, waves 1-5 stay at 1" % [i + 1, wave.health_scale]
	return ""

func _check_late_climb(db: ContentDB) -> String:
	var known := ["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "troll", "crawler", "ghoul", "grave_brute", "grave_colossus", "rindwalker"]
	var prev_total: int = (db.waves[4] as WaveData).total_count()
	var prev_interval := 999.0
	var prev_share := -1.0
	var prev_health := 0.0
	var prev_speed := 0.0
	var wave20_total := 0
	for i in range(5, db.waves.size()):
		var wave: WaveData = db.waves[i]
		var total := 0
		var specials := 0
		var banshees := 0
		var coffins := 0
		var crawlers := 0
		var ghouls := 0
		var trolls := 0
		var brutes := 0
		var bosses := 0
		var rindwalkers := 0
		for n in wave.enemy_ids.size():
			var type_id := str(wave.enemy_ids[n])
			if not known.has(type_id):
				return "wave %d uses %s" % [i + 1, type_id]
			var count := int(wave.enemy_counts[n]) if n < wave.enemy_counts.size() else 0
			total += count
			if type_id != "regular_zombie":
				specials += count
			if type_id == "banshee":
				banshees += count
			if type_id == "coffin_bearer":
				coffins += count
			if type_id == "crawler":
				crawlers += count
			if type_id == "ghoul":
				ghouls += count
			if type_id == "troll":
				trolls += count
			if type_id == "grave_brute":
				brutes += count
			if type_id == "grave_colossus":
				bosses += count
			if type_id == "rindwalker":
				rindwalkers += count
		if i < 11 and banshees > 0:
			return "banshees appear before wave 12"
		if i < 15 and coffins > 0:
			return "coffin bearers appear before wave 16"
		if i < 5 and crawlers > 0:
			return "crawlers appear before wave 6"
		if i < 9 and ghouls > 0:
			return "ghouls appear before wave 10"
		if i < 13 and trolls > 0:
			return "trolls appear before wave 14"
		if i < 17 and brutes > 0:
			return "grave brutes appear before wave 18"
		if i < 7 and rindwalkers > 0:
			return "rindwalkers appear before wave 8"
		if i == 7 and rindwalkers != 1:
			return "wave 8 should introduce one rindwalker"
		if i == 7 and wave.lead_with != "rindwalker":
			return "wave 8 should lead with the rindwalker"
		if i == 19 and rindwalkers > 0:
			return "wave 20 should leave the rindwalker out"
		if i == 29 and rindwalkers != 2:
			return "wave 30 should field two rindwalkers"
		if i == 1 and not wave.enemy_ids.has("fast_skeleton"):
			return "wave 2 should introduce the skeleton"
		if i == 2 and int(wave.enemy_counts[wave.enemy_ids.find("heavy_zombie")]) != 1:
			return "wave 3 should introduce one heavy"
		if i < 19 and bosses > 0:
			return "the grave colossus appears before wave 20"
		if i == 19 and bosses != 1:
			return "wave 20 should be the first grave colossus encounter"
		if i == 29 and bosses != 1:
			return "wave 30 should bring the grave colossus back"
		if total < prev_total and rindwalkers <= 0:
			return "wave %d has fewer enemies than the wave before it" % (i + 1)
		if total + 2 < prev_total:
			return "wave %d dropped too far below the wave before it" % (i + 1)
		if i != 29 and wave.spawn_interval > prev_interval + 0.001:
			return "wave %d spawn interval loosened" % (i + 1)
		if i == 29 and not is_equal_approx(wave.spawn_interval, 0.26):
			return "wave 30 spawn interval is %.2f, wanted 0.26" % wave.spawn_interval
		var share := float(specials) / float(maxi(total, 1))
		if i != 24 and share + 0.001 < prev_share:
			return "wave %d special share dropped" % (i + 1)
		var health_cap := 1.21 if i < 20 else 1.65
		if wave.health_scale < 1.0 or wave.health_scale > health_cap:
			return "wave %d health scale %.2f is outside 1.00-%.2f" % [i + 1, wave.health_scale, health_cap]
		if prev_health > 0.0 and wave.health_scale + 0.021 < prev_health:
			return "wave %d health scale dropped more than a little" % (i + 1)
		if i < 20:
			if not is_equal_approx(wave.speed_scale, 1.0):
				return "wave %d speed scale is %.2f, waves 1-20 stay at 1" % [i + 1, wave.speed_scale]
			if wave.live_cap != 0:
				return "wave %d raises the live cap" % (i + 1)
			if wave.set_piece != "":
				return "wave %d is marked as a set piece" % (i + 1)
		else:
			if prev_speed > 0.0 and wave.speed_scale + 0.001 < prev_speed:
				return "wave %d speed scale dropped" % (i + 1)
		if i == 24 and wave.set_piece != "choir":
			return "wave 25 should be the choir set piece"
		elif i == 29 and wave.set_piece != "finale":
			return "wave 30 should be the finale set piece"
		elif i != 24 and i != 29 and wave.set_piece != "":
			return "wave %d is marked as a set piece" % (i + 1)
		prev_total = total
		prev_interval = wave.spawn_interval
		prev_share = share
		prev_health = wave.health_scale
		prev_speed = wave.speed_scale
		if i == 19:
			wave20_total = total
	if wave20_total < 20:
		return "wave 20 is still a small wave (%d)" % wave20_total
	if prev_total < 45 or prev_total > 52:
		return "wave 30 should land near 47 bodies (%d)" % prev_total
	return ""

func _check_live_cap(db: ContentDB) -> String:
	var wave := WaveData.new()
	wave.enemy_ids = PackedStringArray(["regular_zombie"])
	wave.enemy_counts = PackedInt32Array([40])
	wave.spawn_interval = 0.01
	var waves: Array[WaveData] = [wave]
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, waves, 4, 1, db.upgrades, db.progression)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.wave_index = 0
	var queue: Array[String] = []
	for _i in 40:
		queue.append("regular_zombie")
	sim.spawn_queue = queue
	sim.spawn_timer = 0.0
	sim.players[0].weapon_id = ""
	var cap := sim.config.max_live_enemies
	for _i in 40:
		sim.tick(STEP)
		sim.consume_events()
		if _live(sim) > cap:
			return "live enemies %d exceeded cap %d" % [_live(sim), cap]
	if _live(sim) != cap:
		return "live cap did not fill (%d of %d, queued %d)" % [_live(sim), cap, sim.spawn_queue.size()]
	if sim.spawn_queue.is_empty():
		return "the spawn queue emptied past the live cap"
	var queued := sim.spawn_queue.size()
	sim.enemies[0].hp = 0.0
	sim.tick(STEP)
	sim.consume_events()
	if _live(sim) != cap:
		return "a death did not release one queued enemy (%d live)" % _live(sim)
	if sim.spawn_queue.size() != queued - 1:
		return "queue went from %d to %d after one death" % [queued, sim.spawn_queue.size()]
	return ""

func _check_wisp_cap() -> String:
	var layer = WispLayerScript.new()
	if layer == null:
		return "wisp layer script did not construct"
	for _i in 80:
		layer.spawn_xp(Vector2(120.0, 400.0), 11.0, false)
	if layer.count() != layer.MAX_WISPS:
		return "80 xp bursts left %d orbs, cap is %d" % [layer.count(), layer.MAX_WISPS]
	layer.spawn_xp(Vector2(120.0, 400.0), 20.0, false)
	if layer.count() > layer.MAX_WISPS:
		return "a full orb layer grew to %d" % layer.count()
	layer.free()
	return ""

func _check_wave_health_scale(db: ContentDB) -> String:
	var index := -1
	for i in db.waves.size():
		if db.waves[i].health_scale > 1.001:
			index = i
			break
	if index < 0:
		return "no wave raises enemy health"
	var wave: WaveData = db.waves[index]
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 6, 2, db.upgrades, db.progression)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.wave_index = index
	var queue: Array[String] = ["regular_zombie"]
	sim.spawn_queue = queue
	sim.spawn_timer = 0.0
	for player in sim.players:
		player.weapon_id = ""
	sim.tick(STEP)
	sim.consume_events()
	if sim.enemies.is_empty():
		return "a scaled wave spawned nothing"
	var data: EnemyData = db.enemies["regular_zombie"]
	var expected := RunRules.enemy_hp(data.max_health, "regular_zombie", sim.reached_wave(), 2, wave.health_scale, sim.enemy_blend())
	if absf(sim.enemies[0].hp - expected) > 0.05:
		return "enemy health %.2f != blended scale %.2f" % [sim.enemies[0].hp, expected]
	var today := RunRules.enemy_hp(data.max_health, "regular_zombie", sim.reached_wave(), 2, wave.health_scale, 0.0)
	var coop := 1.0 + db.config.health_scale_per_extra_player
	if absf(today - data.max_health * coop * RunRules.HEALTH_SCALE[sim.reached_wave() - 1]) > 0.05:
		return "blend 0 left the wave health table"
	return ""

func _live(sim: GameSimulation) -> int:
	var alive := 0
	for enemy in sim.enemies:
		if enemy.hp > 0.0:
			alive += 1
	return alive

func _check_priority(db: ContentDB) -> String:
	var config := db.config.duplicate() as MatchConfig
	var sim := GameSimulation.new()
	sim.setup(config, db.enemies, db.weapons, db.waves, 11, 1, db.upgrades, db.progression)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.cooldown = 100.0
	var close := EnemyState.new()
	close.id = 1
	close.type_id = "regular_zombie"
	close.x = player.x
	close.y = config.attack_line_y
	close.hp = 800.0
	close.attacking = true
	close.attack_timer = 5.0
	var distant := EnemyState.new()
	distant.id = 2
	distant.type_id = "fast_skeleton"
	distant.x = config.walk_x_min
	distant.y = config.spawn_y
	distant.hp = 800.0
	sim.enemies.append(close)
	sim.enemies.append(distant)
	var nearest := sim.current_target(player)
	if nearest == null or nearest.id != close.id:
		return "nearest target was not the closer zombie"
	sim.command_priority(player.id, distant.id)
	if sim.current_target(player).id != distant.id:
		return "click priority did not override nearest"
	for _i in 30:
		sim.tick(STEP)
		sim.consume_events()
	if sim.current_target(sim.players[0]).id != distant.id:
		return "priority dropped before 1 second"
	for _i in 50:
		sim.tick(STEP)
		sim.consume_events()
	if sim.players[0].priority_time > 0.0:
		return "priority timer still active after 1 second"
	var back := sim.current_target(sim.players[0])
	if back == null or back.id != close.id:
		return "targeting did not return to the nearest enemy"
	return ""

func _check_snapshot(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression)
	for _i in 180:
		sim.tick(STEP)
		sim.consume_events()
	var snap := sim.snapshot()
	for _i in 90:
		sim.tick(STEP)
		sim.consume_events()
	var house := sim.house_hp
	var kills := sim.kills
	var marks: Array = []
	for enemy in sim.enemies:
		marks.append("%d:%.2f:%.2f:%.2f" % [enemy.id, enemy.x, enemy.y, enemy.hp])
	marks.sort()
	var player_x := sim.players[0].x
	sim.apply_snapshot(snap)
	for _i in 90:
		sim.tick(STEP)
		sim.consume_events()
	if not is_equal_approx(sim.house_hp, house):
		return "snapshot house hp %s != %s" % [sim.house_hp, house]
	if sim.kills != kills:
		return "snapshot kills diverged"
	if not is_equal_approx(sim.players[0].x, player_x):
		return "snapshot player x diverged"
	var again: Array = []
	for enemy in sim.enemies:
		again.append("%d:%.2f:%.2f:%.2f" % [enemy.id, enemy.x, enemy.y, enemy.hp])
	again.sort()
	if again.size() != marks.size():
		return "snapshot enemy count diverged"
	for i in marks.size():
		if again[i] != marks[i]:
			return "snapshot enemy state diverged (%s vs %s)" % [again[i], marks[i]]
	return ""

func _check_house_bites(db: ContentDB) -> String:
	# The gun is unloaded and nobody starts already attacking. They have to
	# walk from off the facade onto the house, then the shared HP has to fall
	# at each type's own attack_damage / attack_interval.
	var config := db.config
	var sim := GameSimulation.new()
	sim.setup(config, db.enemies, db.weapons, db.waves, 21, 1)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.players[0].weapon_id = ""
	var queue: Array[String] = ["regular_zombie", "heavy_zombie", "fast_skeleton"]
	sim.spawn_queue = queue
	sim.spawn_timer = 0.0
	sim.house_hp = config.house_max_hp
	var arrived := 0
	var guard := 0
	while arrived < 3 and guard < 3600:
		sim.tick(STEP)
		for event in sim.consume_events():
			if str(event.get("kind", "")) != "house_hit":
				continue
			var pos: Vector2 = event["pos"]
			if pos.x < config.house_front_x_min - 1.0 or pos.x > config.house_front_x_max + 1.0:
				return "house hit off the facade at x=%.1f" % pos.x
		arrived = 0
		for enemy in sim.enemies:
			if enemy.attacking:
				arrived += 1
		guard += 1
	if sim.enemies.size() != 3 or arrived != 3:
		return "expected 3 attackers at the house, found %d attacking of %d" % [arrived, sim.enemies.size()]
	var xs: Array[float] = []
	for enemy in sim.enemies:
		var data: EnemyData = db.enemies[enemy.type_id]
		var goal_y := config.house_contact_y(enemy.slot_x) + data.attack_range
		if enemy.slot_x < config.house_front_x_min or enemy.slot_x > config.house_front_x_max:
			return "%s slot %.1f is not on the house" % [enemy.type_id, enemy.slot_x]
		if absf(enemy.x - enemy.slot_x) > 1.5 or absf(enemy.y - goal_y) > 1.5:
			return "%s stopped at (%.1f, %.1f), house contact is (%.1f, %.1f)" % [enemy.type_id, enemy.x, enemy.y, enemy.slot_x, goal_y]
		xs.append(enemy.x)
	xs.sort()
	if xs[xs.size() - 1] - xs[0] < 80.0:
		return "attackers piled up (x %.1f..%.1f)" % [xs[0], xs[xs.size() - 1]]
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < 36.0:
			return "two attackers share a spot (%.1f and %.1f)" % [xs[i], xs[i + 1]]
	sim.house_hp = 300.0
	for enemy in sim.enemies:
		enemy.hp = 5000.0
		enemy.attack_timer = 0.05
	var steps := 120
	var expected := 0.0
	for enemy in sim.enemies:
		var data: EnemyData = db.enemies[enemy.type_id]
		expected += float(_hits_for(0.05, data.attack_interval, steps)) * data.attack_damage
	for _i in steps:
		sim.tick(STEP)
		sim.consume_events()
		if sim.phase == GameSimulation.Phase.LOST:
			return "rate check ended the match early"
	var dealt := 300.0 - sim.house_hp
	if absf(dealt - expected) > 0.05:
		return "standing attackers dealt %.1f, expected %.1f from their attack fields" % [dealt, expected]
	if dealt <= 0.0:
		return "enemies standing at the house did not reduce house HP"
	var ranged_error := _check_ranged_bite(db)
	if ranged_error != "":
		return ranged_error
	return ""

func _check_ranged_bite(db: ContentDB) -> String:
	# A type that does not exist in the content folder. It has to obey the same
	# attack fields, and attack_range must stop it short of the wall.
	var config := db.config
	var spitter := (db.enemies["regular_zombie"] as EnemyData).duplicate() as EnemyData
	spitter.id = "test_spitter"
	spitter.display_name = "Test Spitter"
	spitter.attack_range = 150.0
	spitter.attack_damage = 6.0
	spitter.attack_interval = 0.45
	spitter.attack_windup = 0.08
	spitter.move_speed = 220.0
	var enemies := db.enemies.duplicate()
	enemies[spitter.id] = spitter
	var sim := GameSimulation.new()
	sim.setup(config, enemies, db.weapons, db.waves, 4, 1)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.players[0].weapon_id = ""
	sim.house_hp = config.house_max_hp
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = spitter.id
	foe.x = 380.0
	foe.y = config.spawn_y
	foe.hp = 5000.0
	foe.attacking = false
	foe.slot_x = 980.0
	sim.enemies.append(foe)
	var guard := 0
	while not foe.attacking and guard < 1800:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if not foe.attacking:
		return "ranged enemy never started attacking"
	var contact := config.house_contact_y(foe.slot_x)
	if absf(foe.x - foe.slot_x) > 1.5:
		return "ranged enemy x %.1f left its slot %.1f" % [foe.x, foe.slot_x]
	if absf(foe.y - (contact + spitter.attack_range)) > 1.5:
		return "ranged enemy stopped at y=%.1f, wanted %.1f (range %.0f)" % [foe.y, contact + spitter.attack_range, spitter.attack_range]
	if foe.y < contact + 100.0:
		return "ranged enemy walked onto the wall instead of using attack_range"
	var timer_at_stop := foe.attack_timer
	var before := sim.house_hp
	for _i in 60:
		sim.tick(STEP)
		sim.consume_events()
	var expected := spitter.attack_damage * float(_hits_for(timer_at_stop, spitter.attack_interval, 60))
	var dealt := before - sim.house_hp
	if dealt <= 0.5:
		return "ranged enemy at range did not reduce house HP (dealt %.1f)" % dealt
	if absf(dealt - expected) > 0.05:
		return "ranged enemy dealt %.1f, expected %.1f from attack_damage %.0f" % [dealt, expected, spitter.attack_damage]
	return ""

func _hits_for(timer: float, interval: float, steps: int) -> int:
	var hits := 0
	var t := timer
	for _i in steps:
		t -= STEP
		if t > 0.0:
			continue
		hits += 1
		t = interval if interval > 0.0 else 0.0
	return hits

func _check_loss(db: ContentDB) -> String:
	# Starts beside the path end, not already flagged as attacking. Arrival has
	# to carry it onto the house before the bite can destroy the building.
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 1, 1, db.upgrades, db.progression)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.players[0].weapon_id = ""
	sim.house_hp = 8.0
	var foe := EnemyState.new()
	foe.id = 1
	foe.type_id = "regular_zombie"
	foe.x = 400.0
	foe.y = db.config.spawn_y
	foe.hp = 9999.0
	foe.attacking = false
	foe.attack_timer = 0.0
	foe.slot_x = 960.0
	sim.enemies.append(foe)
	for _i in 1200:
		sim.tick(STEP)
		for event in sim.consume_events():
			if str(event.get("kind", "")) != "house_hit":
				continue
			var pos: Vector2 = event["pos"]
			if pos.x < db.config.house_front_x_min - 1.0 or pos.x > db.config.house_front_x_max + 1.0:
				return "loss hit was not on the house (x=%.1f)" % pos.x
		if sim.phase == GameSimulation.Phase.LOST:
			break
	if sim.phase != GameSimulation.Phase.LOST:
		return "house was not destroyed by an enemy that walked to it (hp=%.1f x=%.1f y=%.1f attacking=%s)" % [sim.house_hp, foe.x, foe.y, foe.attacking]
	if sim.house_hp > 0.0:
		return "loss left house hp above zero"
	return ""

func _check_level_up(db: ContentDB) -> String:
	var sim := _fresh(db, 21)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.xp = sim.progression.xp_to_reach(2) - 1.0
	var player := sim.players[0]
	player.cooldown = 0.0
	var victim := EnemyState.new()
	victim.id = 1
	victim.type_id = "regular_zombie"
	victim.x = player.x
	victim.y = db.config.attack_line_y + 40.0
	victim.hp = 1.0
	var walker := EnemyState.new()
	walker.id = 2
	walker.type_id = "heavy_zombie"
	walker.x = player.x + 40.0
	walker.y = db.config.spawn_y
	walker.hp = 5000.0
	sim.enemies.append(victim)
	sim.enemies.append(walker)
	var steps := 0
	while sim.phase != GameSimulation.Phase.LEVEL_UP and steps < 400:
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "a killing blow did not pause for a level-up"
	var picker := sim.players[0]
	if picker.offer_ids.size() != 3:
		return "level-up offered %d cards" % picker.offer_ids.size()
	var frozen_y := _enemy_y(sim, 2)
	var frozen_x := sim.players[0].x
	for _i in 40:
		sim.tick(STEP)
		sim.consume_events()
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "the match left the level-up pause on its own"
	if not is_equal_approx(_enemy_y(sim, 2), frozen_y):
		return "enemies kept walking during the level-up pause"
	if not is_equal_approx(sim.players[0].x, frozen_x):
		return "the defender kept walking during the level-up pause"
	picker = sim.players[0]
	if not picker.reroll_available:
		return "the free reroll was missing"
	var first := "|".join(picker.offer_ids)
	if not sim.command_reroll(picker.id):
		return "reroll was rejected"
	picker = sim.players[0]
	if picker.reroll_available:
		return "reroll stayed available"
	var second := "|".join(picker.offer_ids)
	if second == first:
		return "reroll drew the same three cards"
	if picker.offer_ids.size() >= 2 and first.split("|")[0] != picker.offer_ids[0]:
		return "reroll dropped the gun rank"
	var locked := "|".join(picker.offer_ids)
	if sim.command_reroll(picker.id):
		return "a second reroll was accepted"
	picker = sim.players[0]
	if "|".join(picker.offer_ids) != locked:
		return "the spent reroll changed the cards"
	if sim.command_choose(picker.id, 9):
		return "an empty card slot was accepted"
	var snap := sim.snapshot()
	var picked := picker.offer_ids[0]
	if not sim.command_choose(picker.id, 0):
		return "picking a card failed"
	var gained := int(sim.players[0].stacks.get(picked, 0))
	if gained == 0:
		gained = int(sim.players[0].gun_ranks.get(picked, 0))
	if gained != 1:
		return "the picked upgrade did not gain a stack"
	sim.apply_snapshot(snap)
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "snapshot dropped the level-up pause"
	if "|".join(sim.players[0].offer_ids) != locked:
		return "snapshot changed the offered cards"
	if int(sim.players[0].stacks.get(picked, 0)) != 0 or int(sim.players[0].gun_ranks.get(picked, 0)) != 0:
		return "snapshot kept a stack from after the pick"
	if not sim.command_choose(sim.players[0].id, 0):
		return "pick after restore failed"
	if sim.phase == GameSimulation.Phase.LEVEL_UP:
		return "the match stayed paused after the pick"
	var before := _enemy_y(sim, 2)
	sim.tick(STEP)
	sim.consume_events()
	if not (_enemy_y(sim, 2) < before):
		return "combat did not resume after the pick"
	return ""

func _check_max_stack(db: ContentDB) -> String:
	var sim := _fresh(db, 22)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.wave_index = 17
	sim.spawn_queue.clear()
	var kept := "damage"
	for id in sim.upgrades.keys():
		var data: UpgradeData = sim.upgrades[id]
		sim.players[0].stacks[id] = data.max_stacks if str(id) != kept else data.max_stacks - 1
	for id in sim.weapon_upgrades.keys():
		var rank: WeaponUpgradeData = sim.weapon_upgrades[id]
		if rank != null and sim.players[0].owned_weapons.has(rank.weapon_id):
			sim.players[0].gun_ranks[id] = rank.max_stacks
	var blocker := EnemyState.new()
	blocker.id = 7
	blocker.type_id = "heavy_zombie"
	blocker.x = 1000.0
	blocker.y = 900.0
	blocker.hp = 9000.0
	sim.enemies.append(blocker)
	sim.players[0].cooldown = 50.0
	sim.pending_level_ups = 1
	sim.tick(STEP)
	sim.consume_events()
	if sim.phase != GameSimulation.Phase.LEVEL_UP:
		return "a level-up with one upgrade left did not open"
	if sim.players[0].offer_ids.size() != 1 or sim.players[0].offer_ids[0] != kept:
		return "a maxed upgrade was still offered (%s)" % "|".join(sim.players[0].offer_ids)
	if not sim.command_choose(sim.players[0].id, 0):
		return "could not take the last stack"
	var data: UpgradeData = sim.upgrades[kept]
	if int(sim.players[0].stacks.get(kept, 0)) != data.max_stacks:
		return "the last stack did not reach the cap"
	sim.pending_level_ups = 1
	sim.players[0].cooldown = 50.0
	sim.tick(STEP)
	sim.consume_events()
	if sim.phase != GameSimulation.Phase.LEVEL_UP or sim.players[0].offer_ids != ["fallback_coins"]:
		return "a fully maxed pool did not offer the coin fallback (%s)" % "|".join(sim.players[0].offer_ids)
	if not sim.command_choose(sim.players[0].id, 0):
		return "could not take the coin fallback"
	return ""

func _check_reload(db: ContentDB) -> String:
	var pistol: WeaponData = db.weapons.get("starter_pistol")
	if pistol == null:
		return "pistol resource missing"
	if pistol.magazine_size < 6 or pistol.magazine_size > 16:
		return "pistol magazine %d is outside the tuned range" % pistol.magazine_size
	if pistol.reload_seconds < 2.2 or pistol.reload_seconds > 2.4:
		return "pistol reload %.2f is outside 2.2-2.4s" % pistol.reload_seconds
	if pistol.far_interval_penalty < 0.49 or pistol.far_interval_penalty > 0.51:
		return "pistol far interval penalty is %.2f, wanted 0.50s" % pistol.far_interval_penalty
	var far_interval := Gunfire.base_shot_interval(pistol, 1.0)
	if absf(far_interval - 1.085) > 0.02:
		return "pistol far interval %.3fs, wanted about 1.085s" % far_interval
	var far_rate := Gunfire.far_shots_per_second(pistol)
	if absf(far_rate - 0.92) > 0.02:
		return "pistol far rate %.3f, wanted about 0.92 shots/s" % far_rate
	if not Gunfire.rate_blurb(pistol).contains("0.92"):
		return "weapons text hid the far pistol rate (%s)" % Gunfire.rate_blurb(pistol)
	var sim := _fresh(db, 31)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.cooldown = 0.0
	player.ammo = 1
	var foe := EnemyState.new()
	foe.id = 4
	foe.type_id = "heavy_zombie"
	foe.x = player.x
	foe.y = db.config.attack_line_y + 30.0
	foe.hp = 9000.0
	foe.attacking = true
	foe.attack_timer = 30.0
	sim.enemies.append(foe)
	sim.tick(STEP)
	sim.consume_events()
	if player.ammo != 0:
		return "the last round did not empty the magazine"
	if player.reload_left <= 0.0:
		return "an empty magazine did not start a reload"
	var extra_shots := 0
	for _i in 24:
		sim.tick(STEP)
		for event in sim.consume_events():
			if str(event["kind"]) == "shot":
				extra_shots += 1
	if extra_shots > 0:
		return "the defender fired during a reload"
	if player.reload_left <= 0.0:
		return "reload finished too quickly"
	var saved_ammo := player.ammo
	var saved_left := player.reload_left
	var mid := sim.snapshot()
	player.ammo = 99
	player.reload_left = 0.0
	sim.apply_snapshot(mid)
	if sim.players[0].ammo != saved_ammo or not is_equal_approx(sim.players[0].reload_left, saved_left):
		return "snapshot did not restore magazine and reload"
	player = sim.players[0]
	# Drop the target so the tick that finishes the reload does not spend the first new round.
	sim.enemies.clear()
	var guard := 0
	while player.reload_left > 0.0 and guard < 200:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if player.ammo != pistol.magazine_size:
		return "reload filled %d rounds, magazine is %d" % [player.ammo, pistol.magazine_size]
	var before_rate := player.cooldown
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	foe.hp = 9000.0
	foe.attack_timer = 30.0
	sim.enemies = [foe]
	sim.players[0].stacks["fire_rate"] = 4
	player.cooldown = 0.0
	player.ammo = pistol.magazine_size
	sim.tick(STEP)
	sim.consume_events()
	var boosted := player.cooldown
	sim.players[0].stacks.erase("fire_rate")
	var base_cooldown := 1.0 / pistol.shots_per_second
	if boosted <= 0.0 or boosted >= base_cooldown - 0.005:
		return "fire rate upgrade did not shorten the shot cooldown (%.3f vs %.3f, was %.3f)" % [boosted, base_cooldown, before_rate]
	# Partial magazine reloads on its own once the hill is empty.
	sim.enemies.clear()
	sim.projectiles.clear()
	player.ammo = 3
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.no_target_time = 0.0
	var idle_steps := int(pistol.idle_reload_seconds / STEP) - 2
	for _i in idle_steps:
		sim.tick(STEP)
		sim.consume_events()
	if player.reload_left > 0.0:
		return "idle reload started before %.2fs" % pistol.idle_reload_seconds
	for _i in 8:
		sim.tick(STEP)
		sim.consume_events()
	if player.reload_left <= 0.0:
		return "a partial magazine did not reload after the idle delay"
	var snap := sim.snapshot()
	var ammo := player.ammo
	var left := player.reload_left
	player.ammo = 99
	player.reload_left = 0.0
	sim.apply_snapshot(snap)
	if sim.players[0].ammo != ammo or not is_equal_approx(sim.players[0].reload_left, left):
		return "snapshot did not restore magazine and reload"
	return ""

func _choose_upgrade(sim: GameSimulation) -> bool:
	var player: PlayerState = null
	for candidate in sim.players:
		if candidate.choosing:
			player = candidate
			break
	if player == null:
		return false
	# The first ten waves want the same character cards as before. After that,
	# a carried gun's next rank replaces a leftover stat.
	var carried := {}
	for slot in player.loadout:
		carried[str(slot)] = true
	if player.weapon_id != "":
		carried[player.weapon_id] = true
	if player.focus_gun != "":
		carried[player.focus_gun] = true
	var best := 0
	var best_rank := 99
	for i in player.offer_ids.size():
		var id := str(player.offer_ids[i])
		var data: WeaponUpgradeData = sim.weapon_upgrades.get(id)
		var rank := PICK_ORDER.find(id)
		if data != null:
			var focus := player.focus_gun if player.focus_gun != "" else player.weapon_id
			if data.weapon_id == focus and data.path_id in ["assault_specialist", "heavy_caliber"]:
				rank = 3
			elif data.weapon_id == focus:
				rank = 4
			else:
				var carried_late := sim.wave_index >= 10 and carried.has(data.weapon_id)
				var early_stat := data.weapon_id == player.weapon_id and data.behavior != "magnum" and data.effect in [WeaponUpgradeData.Effect.DAMAGE, WeaponUpgradeData.Effect.FIRE_RATE, WeaponUpgradeData.Effect.PIERCE, WeaponUpgradeData.Effect.MAGAZINE]
				rank = 29 if carried_late or early_stat else 70
		elif rank < 0:
			rank = 50
		if rank < best_rank:
			best_rank = rank
			best = i
	return sim.command_choose(player.id, best)

## The aim cone follows the Testing switch, and the switch round-trips through settings.cfg.
## Quiet tracers are shorter than the loud ones and pick up the shooter's coat.
func _check_testing_visuals(db: ContentDB) -> String:
	var net := root.get_node_or_null("Net")
	if net == null:
		return "Net autoload is missing"
	var style = load("res://scripts/view/shot_style.gd")
	if style == null:
		return "shot style did not load"
	var saved_testing := bool(net.get("testing"))
	var file := ConfigFile.new()
	var settings_path := "user://settings.cfg"
	file.load(settings_path)
	if file.has_section_key("video", "testing"):
		file.erase_section_key("video", "testing")
		file.save(settings_path)
	net.set("testing", true)
	style.enabled = true
	net.call("load_settings")
	if bool(net.get("testing")) or style.testing():
		_restore_testing(net, style, saved_testing)
		return "testing defaults on when settings.cfg has no testing key"
	net.call("set_testing", true)
	net.set("testing", false)
	style.enabled = false
	net.call("load_settings")
	if not bool(net.get("testing")) or not style.testing():
		_restore_testing(net, style, saved_testing)
		return "turning testing on did not persist"
	net.call("set_testing", false)
	net.set("testing", true)
	style.enabled = true
	net.call("load_settings")
	if bool(net.get("testing")) or style.testing():
		_restore_testing(net, style, saved_testing)
		return "turning testing off did not persist"
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 2, 2, db.upgrades, db.progression, db.weapon_upgrades, db.defenses)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.players[0].coat = 0
	sim.players[1].coat = 1
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.goal_x = player.x
	player.active = true
	var foe := EnemyState.new()
	foe.id = 41
	foe.type_id = "regular_zombie"
	foe.x = player.x + 12.0
	foe.y = sim.config.attack_line_y + 220.0
	foe.hp = 9000.0
	foe.slot_x = foe.x
	sim.enemies = [foe]
	player.priority_enemy_id = foe.id
	player.priority_time = 2.0
	if sim.current_target(player) == null:
		_restore_testing(net, style, saved_testing)
		return "testing check had no target to aim at"
	var idle := load("res://assets/art/characters/player_idle.png") as Texture2D
	var shoot := load("res://assets/art/characters/player_shoot.png") as Texture2D
	if idle == null or shoot == null:
		_restore_testing(net, style, saved_testing)
		return "testing check is missing the defender sprites"
	var view_script = load("res://scripts/view/player_view.gd")
	var view = view_script.new()
	view.setup(player.id, {"idle": [idle], "walk": [idle], "attack": [shoot]})
	root.add_child(view)
	net.call("set_testing", false)
	view.sync(player, sim)
	if bool(view.get("_show_reticle")):
		view.free()
		_restore_testing(net, style, saved_testing)
		return "the aim cone draws while testing is off"
	net.call("set_testing", true)
	view.sync(player, sim)
	if not bool(view.get("_show_reticle")):
		view.free()
		_restore_testing(net, style, saved_testing)
		return "the aim cone hides while testing is on"
	view.free()
	var layer = ProjectileLayerScript.new()
	var shot := ProjectileState.new()
	shot.kind = "smg"
	shot.owner_id = 1
	shot.vx = 10.0
	shot.vy = 720.0
	var look: Dictionary = layer._look(shot)
	if float(look["length"]) < 30.0 or float(look["trail"]) < 100.0:
		layer.free()
		_restore_testing(net, style, saved_testing)
		return "the loud SMG streak changed"
	var quiet: Dictionary = style.quiet_metrics(look, "smg", false, 1, sim)
	if float(quiet["length"]) >= float(look["length"]) or float(quiet["length"]) > 34.0 or float(quiet["width"]) > 2.4 or float(quiet["length"]) < 18.0:
		layer.free()
		_restore_testing(net, style, saved_testing)
		return "the quiet SMG streak is not a short visible dash (%.1f x %.1f)" % [float(quiet["length"]), float(quiet["width"])]
	var other: Dictionary = style.quiet_metrics(look, "smg", false, 2, sim)
	var mine: Color = quiet["color"]
	var theirs: Color = other["color"]
	if is_equal_approx(mine.r, theirs.r) and is_equal_approx(mine.g, theirs.g) and is_equal_approx(mine.b, theirs.b):
		layer.free()
		_restore_testing(net, style, saved_testing)
		return "two coats share one tracer tint"
	var pellet_look := {"length": 16.0, "width": 3.5, "color": Color("E8C070"), "tip": Color.WHITE}
	var pellet: Dictionary = style.quiet_metrics(pellet_look, "pellet", false, 1, sim)
	if float(pellet["length"]) > 16.5:
		layer.free()
		_restore_testing(net, style, saved_testing)
		return "a pellet streak stayed long enough to smear a volley"
	layer.free()
	_restore_testing(net, style, saved_testing)
	return ""


func _restore_testing(net: Node, style, saved: bool) -> void:
	net.call("set_testing", saved)
	style.enabled = saved


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses)
	return sim

func _check_squad(db: ContentDB) -> String:
	var solo := GameSimulation.new()
	solo.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression)
	solo.phase_time = solo.config.prep_seconds
	solo.tick(STEP)
	solo.tick(STEP)
	var wave1 := int(db.waves[0].enemy_counts[0])
	if solo.wave_size != wave1:
		return "solo wave size %d drifted from %d" % [solo.wave_size, wave1]
	var trio := GameSimulation.new()
	trio.setup(db.config, db.enemies, db.weapons, db.waves, 3, 3, db.upgrades, db.progression)
	trio.phase_time = trio.config.prep_seconds
	trio.tick(STEP)
	trio.tick(STEP)
	var qty := 1.0 + 2.0 * db.config.quantity_scale_per_extra_player
	var hp_mult := 1.0 + 2.0 * db.config.health_scale_per_extra_player
	if hp_mult >= qty:
		return "health scaling %.2f is not below quantity scaling %.2f" % [hp_mult, qty]
	var expected := maxi(int(round(float(wave1) * qty)), 1)
	if trio.wave_size != expected:
		return "3-player wave size %d != %d" % [trio.wave_size, expected]
	if trio.enemies.is_empty():
		return "3-player wave spawned nothing"
	var spawned: EnemyData = db.enemies[trio.enemies[0].type_id]
	if absf(trio.enemies[0].hp - spawned.max_health * hp_mult) > 0.05:
		return "enemy health did not scale (%.1f vs %.1f)" % [trio.enemies[0].hp, spawned.max_health * hp_mult]
	var homes: Array[float] = []
	for player in trio.players:
		homes.append(player.x)
	homes.sort()
	if homes[homes.size() - 1] - homes[0] < 200.0:
		return "defenders spawned on top of each other"
	trio.phase = GameSimulation.Phase.COMBAT
	trio.spawn_queue.clear()
	var pinned := EnemyState.new()
	pinned.id = 50
	pinned.type_id = "heavy_zombie"
	pinned.x = trio.config.walk_center()
	pinned.y = trio.config.attack_line_y
	pinned.hp = 9000.0
	pinned.attacking = true
	pinned.attack_timer = 30.0
	trio.enemies.clear()
	trio.enemies.append(pinned)
	for player in trio.players:
		player.cooldown = 100.0
		player.priority_enemy_id = -1
		player.priority_time = 0.0
	for _i in 120:
		trio.tick(STEP)
		trio.consume_events()
	var stood: Array[float] = []
	for player in trio.players:
		stood.append(player.x)
	stood.sort()
	if stood[1] - stood[0] < 60.0 or stood[2] - stood[1] < 60.0:
		return "defenders stacked on one target (%.0f %.0f %.0f)" % [stood[0], stood[1], stood[2]]
	trio.pending_level_ups = 1
	for player in trio.players:
		player.cooldown = 50.0
	trio.tick(STEP)
	trio.consume_events()
	if trio.phase != GameSimulation.Phase.LEVEL_UP:
		return "a shared level-up did not pause the squad"
	for player in trio.players:
		if not player.choosing or player.offer_ids.size() != 3 or not player.reroll_available:
			return "defender %d did not get their own 3 cards and reroll" % player.id
	if not trio.command_choose(trio.players[0].id, 0):
		return "the first defender's pick failed"
	if trio.phase != GameSimulation.Phase.LEVEL_UP:
		return "the match resumed before every defender picked"
	if not trio.command_choose(trio.players[1].id, 0):
		return "the second defender's pick failed"
	if trio.phase != GameSimulation.Phase.LEVEL_UP:
		return "the match resumed while a defender was still choosing"
	var first_stack := trio.players[0].stacks.duplicate()
	if not trio.command_choose(trio.players[2].id, 1 if trio.players[2].offer_ids.size() > 1 else 0):
		return "the third defender's pick failed"
	if trio.phase == GameSimulation.Phase.LEVEL_UP:
		return "the match stayed paused after every defender picked"
	if trio.players[2].stacks == first_stack and trio.players[2].offer_ids.is_empty():
		# Stacks can match if the cards happened to be the same upgrade. That is
		# still per-defender storage; the pick itself already landed on player 3.
		pass
	var quiet := GameSimulation.new()
	quiet.setup(db.config, db.enemies, db.weapons, db.waves, 9, 2, db.upgrades, db.progression)
	quiet.phase = GameSimulation.Phase.COMBAT
	quiet.spawn_queue.clear()
	quiet.players[1].active = false
	quiet.players[0].cooldown = 100.0
	quiet.players[1].cooldown = 0.0
	quiet.players[1].ammo = 8
	var bait := EnemyState.new()
	bait.id = 3
	bait.type_id = "regular_zombie"
	bait.x = quiet.players[1].x
	bait.y = db.config.attack_line_y + 20.0
	bait.hp = 9000.0
	bait.attacking = true
	bait.attack_timer = 30.0
	quiet.enemies.clear()
	quiet.enemies.append(bait)
	var stray := 0
	for _i in 30:
		quiet.tick(STEP)
		for event in quiet.consume_events():
			if str(event.get("kind", "")) == "shot" and int(event.get("player_id", -1)) == quiet.players[1].id:
				stray += 1
	if stray != 0:
		return "an inactive defender fired %d times" % stray
	quiet.players[0].active = true
	quiet.players[0].stacks["damage"] = 5
	quiet.players[1].active = true
	quiet.players[1].stacks.clear()
	quiet.players[0].cooldown = 0.0
	quiet.players[1].cooldown = 0.0
	quiet.players[0].ammo = 8
	quiet.players[1].ammo = 8
	quiet.players[0].reload_left = 0.0
	quiet.players[1].reload_left = 0.0
	quiet.tick(STEP)
	quiet.consume_events()
	var boosted := 0.0
	var plain := 0.0
	for shot in quiet.projectiles:
		if shot.owner_id == quiet.players[0].id:
			boosted = shot.damage
		elif shot.owner_id == quiet.players[1].id:
			plain = shot.damage
	if boosted <= plain or plain <= 0.0:
		return "damage upgrade was shared or did not fire (%.1f vs %.1f)" % [boosted, plain]
	return ""

func _enemy_y(sim: GameSimulation, enemy_id: int) -> float:
	var enemy := sim.enemy_by_id(enemy_id)
	if enemy == null:
		return -1.0
	return enemy.y

func _check_aim_rate(db: ContentDB, pistol: WeaponData) -> String:
	var sim := _fresh(db, 1)
	var player := sim.players[0]
	var near := _aim_foe(player.x, db.config.attack_line_y)
	var far := _aim_foe(player.x, db.config.spawn_y)
	var mid := _aim_foe(player.x, (db.config.attack_line_y + db.config.spawn_y) * 0.5)
	if sim.aim_distance_t(player, near) > 0.02:
		return "a target at the house was not the close end of the curve"
	if sim.aim_distance_t(player, far) < 0.98:
		return "a target at the spawn was not the far end of the curve"
	var close_rate := sim.aimed_shots_per_second(player, pistol, near)
	var far_rate := sim.aimed_shots_per_second(player, pistol, far)
	var mid_rate := sim.aimed_shots_per_second(player, pistol, mid)
	if absf(close_rate - pistol.shots_per_second) > 0.02:
		return "close pistol rate %.3f, wanted %.2f" % [close_rate, pistol.shots_per_second]
	var expected_far := 1.0 / (1.0 / (pistol.shots_per_second * GameSimulation.AIM_FAR_SCALE) + pistol.far_interval_penalty)
	if absf(far_rate - expected_far) > 0.02:
		return "far pistol rate %.3f, wanted %.3f" % [far_rate, expected_far]
	if mid_rate <= far_rate + 0.01 or mid_rate >= close_rate - 0.01:
		return "mid pistol rate %.3f is not between close %.3f and far %.3f" % [mid_rate, close_rate, far_rate]
	player.stacks["fire_rate"] = 5
	var boosted := 1.0 + 0.06 * 5.0
	close_rate = sim.aimed_shots_per_second(player, pistol, near)
	far_rate = sim.aimed_shots_per_second(player, pistol, far)
	if absf(close_rate - pistol.shots_per_second * boosted) > 0.05:
		return "fire rate upgrade did not multiply the close end (%.3f)" % close_rate
	if absf(far_rate - expected_far * boosted) > 0.05:
		return "fire rate upgrade did not multiply the new far base (%.3f)" % far_rate
	return ""

func _aim_foe(x: float, y: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.type_id = "regular_zombie"
	foe.x = x
	foe.y = y
	foe.hp = 10.0
	return foe

func _check_double_speed(db: ContentDB) -> String:
	var slow := _fresh(db, 4)
	var fast := _fresh(db, 4)
	var ticks := 300
	for _i in ticks:
		slow.tick(STEP)
		slow.consume_events()
	var accum := 0.0
	var frames := ticks / 2
	for _frame in frames:
		accum += STEP * 2.0
		var guard := 0
		while accum >= STEP and guard < 8:
			fast.tick(STEP)
			fast.consume_events()
			accum -= STEP
			guard += 1
	if slow.phase != fast.phase:
		return "2x phase %s differs from 1x %s" % [str(fast.phase), str(slow.phase)]
	if not is_equal_approx(slow.phase_time, fast.phase_time):
		return "2x phase_time %.4f differs from 1x %.4f" % [fast.phase_time, slow.phase_time]
	if not is_equal_approx(slow.house_hp, fast.house_hp):
		return "2x house HP drifted"
	if slow.kills != fast.kills or slow.wave_index != fast.wave_index:
		return "2x kills or wave drifted"
	if slow.enemies.size() != fast.enemies.size():
		return "2x enemy count drifted (%d vs %d)" % [fast.enemies.size(), slow.enemies.size()]
	for i in slow.enemies.size():
		if not is_equal_approx(slow.enemies[i].x, fast.enemies[i].x) or not is_equal_approx(slow.enemies[i].y, fast.enemies[i].y):
			return "2x enemy position drifted"
	return ""

func _check_abilities(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 2, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	if sim.phase != GameSimulation.Phase.PICK:
		return "a match with abilities did not open the picker"
	if sim.command_pick_ready(sim.players[0].id):
		return "ready was accepted before a card was chosen"
	if not sim.command_pick(sim.players[0].id, "salt"):
		return "the first defender could not pick salt"
	sim.command_pick_ready(sim.players[0].id)
	sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.PICK:
		return "one ready player closed the picker"
	sim.players[0].pick_ready = false
	var held := sim.pick_time
	sim.set_menu_hold(true)
	sim.tick(0.5)
	if not is_equal_approx(sim.pick_time, held):
		return "a menu pause advanced the ability picker"
	sim.set_menu_hold(false)
	sim.command_pick(sim.players[1].id, "flask")
	sim.command_pick_ready(sim.players[0].id)
	sim.command_pick_ready(sim.players[1].id)
	if sim.phase != GameSimulation.Phase.PREP:
		return "the picker stayed open after both players were ready"
	var solo := GameSimulation.new()
	solo.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	for _i in int(AbilityRules.PICK_TIMEOUT / STEP) + 2:
		solo.tick(STEP)
	if solo.phase == GameSimulation.Phase.PICK or solo.players[0].ability_id != "flask":
		return "the picker timeout did not equip the flask"
	var fighter := solo.players[0]
	var flask_cost := AbilityRules.charge_cost(solo, fighter)
	fighter.ability_charge = flask_cost - 1
	if solo.command_cast(fighter.id):
		return "a short meter cast the flask"
	var regular := EnemyState.new()
	regular.id = 1
	regular.type_id = "regular_zombie"
	regular.hp = 0.0
	var heavy := EnemyState.new()
	heavy.id = 2
	heavy.type_id = "heavy_zombie"
	heavy.hp = 0.0
	var other := solo.players[0]
	AbilityRules.grant_charge(solo, regular, other.id)
	if other.ability_charge != flask_cost:
		return "a regular kill did not add 1 charge (got %d)" % other.ability_charge
	AbilityRules.grant_charge(solo, heavy, other.id)
	if other.ability_charge != flask_cost:
		return "charge grew past a full meter"
	other.ability_charge = flask_cost - 2
	AbilityRules.grant_charge(solo, heavy, other.id)
	if other.ability_charge != flask_cost:
		return "a heavy kill did not add 2 charge (got %d)" % other.ability_charge
	var bystander := PlayerState.new()
	bystander.id = 9
	bystander.ability_id = "flask"
	bystander.ability_charge = 0
	solo.players.append(bystander)
	AbilityRules.grant_charge(solo, heavy, other.id)
	if bystander.ability_charge != 0:
		return "a bystander was credited for someone else's kill"
	solo.players.pop_back()
	solo.phase = GameSimulation.Phase.COMBAT
	other.ability_charge = AbilityRules.charge_cost(solo, other)
	var crowd: Array[EnemyState] = []
	for i in 3:
		var foe := EnemyState.new()
		foe.id = 10 + i
		foe.type_id = "regular_zombie"
		foe.x = other.x + float(i) * 12.0
		foe.y = solo.config.attack_line_y + 180.0
		foe.hp = 40.0
		foe.slot_x = foe.x
		crowd.append(foe)
	solo.enemies = crowd
	var before := crowd[0].hp
	if not solo.command_cast(other.id):
		return "a full flask did not throw"
	if other.ability_charge != 0:
		return "casting did not spend the meter"
	for _i in 40:
		solo.tick(STEP)
	var slowed := false
	var hurt := false
	for foe in crowd:
		if foe.hp < before:
			hurt = true
		if foe.slow_left > 0.0 and foe.slow_amount >= 0.39:
			slowed = true
	if not hurt or not slowed:
		return "the flask splash did not damage and slow"
	var frozen := other.ability_left
	solo.flasks.clear()
	other.ability_id = "spectral"
	other.ability_left = 3.0
	other.ammo = 3
	solo.set_menu_hold(true)
	solo.tick(0.4)
	if not is_equal_approx(other.ability_left, 3.0):
		return "a menu pause drained spectral time"
	solo.set_menu_hold(false)
	other.ability_left = frozen
	var salt := GameSimulation.new()
	salt.setup(db.config, db.enemies, db.weapons, db.waves, 2, 1, {}, db.progression, {}, {}, db.abilities, db.ability_upgrades)
	salt.phase = GameSimulation.Phase.COMBAT
	var blocker := salt.players[0]
	blocker.ability_id = "salt"
	blocker.ability_charge = AbilityRules.charge_cost(salt, blocker)
	var walker := EnemyState.new()
	walker.id = 3
	walker.type_id = "regular_zombie"
	walker.hp = 80.0
	walker.x = blocker.x
	walker.y = salt.config.attack_line_y + AbilityRules.SALT_AHEAD + 40.0
	walker.slot_x = walker.x
	salt.enemies = [walker]
	if not salt.command_cast(blocker.id):
		return "salt did not cast"
	var line_y := float(salt.salts[0]["y"]) + 12.0
	for _i in 80:
		salt.tick(STEP)
	if walker.y < line_y - 1.0:
		return "an enemy crossed the salt line (y %.1f, line %.1f)" % [walker.y, line_y]
	if walker.hp >= 80.0:
		return "salt did not hurt an enemy held on the line"
	var ghost := GameSimulation.new()
	ghost.setup(db.config, db.enemies, db.weapons, db.waves, 2, 1, {}, db.progression, {}, {}, db.abilities, db.ability_upgrades)
	ghost.phase = GameSimulation.Phase.COMBAT
	var shooter := ghost.players[0]
	shooter.ability_id = "spectral"
	shooter.ability_charge = AbilityRules.charge_cost(ghost, shooter)
	shooter.ammo = 1
	shooter.reload_left = 1.2
	shooter.reload_duration = 1.2
	var target := EnemyState.new()
	target.id = 4
	target.type_id = "regular_zombie"
	target.hp = 500.0
	target.x = shooter.x
	target.y = ghost.config.attack_line_y + 40.0
	target.attacking = true
	target.attack_timer = 9.0
	target.slot_x = target.x
	ghost.enemies = [target]
	if not ghost.command_cast(shooter.id):
		return "spectral rounds did not start"
	if shooter.reload_left > 0.0 or shooter.ammo < 2:
		return "spectral rounds left the gun reloading"
	var ammo_before := shooter.ammo
	shooter.cooldown = 0.0
	ghost.tick(STEP)
	if shooter.ammo != ammo_before:
		return "spectral rounds spent ammo"
	if ghost.projectiles.is_empty() or not ghost.projectiles[0].spectral or ghost.projectiles[0].pierce < 1:
		return "the ghost round did not pierce"
	var pistol_data: WeaponData = db.weapons["starter_pistol"]
	var plain := pistol_data.damage
	if ghost.projectiles[0].damage < plain * 1.24:
		return "ghost damage was not raised"
	var lamp := GameSimulation.new()
	lamp.setup(db.config, db.enemies, db.weapons, db.waves, 2, 1, {}, db.progression, {}, {}, db.abilities, db.ability_upgrades)
	lamp.phase = GameSimulation.Phase.COMBAT
	var caster := lamp.players[0]
	caster.ability_id = "prayer"
	caster.ability_charge = AbilityRules.charge_cost(lamp, caster)
	lamp.house_hp = lamp.house_max()
	if not lamp.command_cast(caster.id):
		return "holy prayer did not raise the ward"
	var want_shield := lamp.house_max() * 0.13
	if absf(lamp.house_shield - want_shield) > 0.2 or lamp.house_shield_left < 7.8:
		return "holy prayer shield %.1f / %.2fs, wanted %.1f / 8.0s" % [lamp.house_shield, lamp.house_shield_left, want_shield]
	var bite := EnemyState.new()
	bite.id = 5
	bite.type_id = "regular_zombie"
	bite.hp = 40.0
	bite.x = lamp.config.mansion_center_x
	bite.y = lamp.config.attack_line_y + 8.0
	bite.attacking = true
	bite.attack_timer = 0.0
	bite.slot_x = bite.x
	lamp.enemies = [bite]
	var hp_before := lamp.house_hp
	var shield_before := lamp.house_shield
	lamp.tick(STEP)
	if lamp.house_hp < hp_before - 0.01:
		return "the ward let a bite through while shield remained"
	if lamp.house_shield > shield_before - 7.5:
		return "the ward did not absorb the house bite"
	var snap := lamp.snapshot()
	if absf(float(snap.get("house_shield", 0.0)) - lamp.house_shield) > 0.05:
		return "snapshot dropped the house shield amount"
	if absf(float(snap.get("house_shield_left", 0.0)) - lamp.house_shield_left) > 0.05:
		return "snapshot dropped the house shield duration"
	lamp.house_shield = 0.0
	lamp.house_shield_left = 0.0
	lamp.apply_snapshot(snap)
	caster = lamp.players[0]
	if absf(lamp.house_shield - float(snap["house_shield"])) > 0.05:
		return "snapshot restore lost the house shield"
	if absf(lamp.house_shield_left - float(snap["house_shield_left"])) > 0.05:
		return "snapshot restore lost the shield timer"
	lamp.enemies = [_prayer_anchor(lamp, 6)]
	var expire := 0
	while (lamp.house_shield > 0.05 or lamp.house_shield_left > 0.0) and expire < 700:
		lamp.tick(STEP)
		expire += 1
	if lamp.house_shield_on() or lamp.house_shield > 0.05 or lamp.house_shield_left > 0.0:
		return "the ward did not expire and clear"
	caster.coins = 200
	lamp.phase = GameSimulation.Phase.SHOP
	if not lamp.command_buy_ability(caster.id, "prayer_vow"):
		return "the prayer upgrade did not buy"
	var upgraded: Dictionary = AbilityRules.stats_for(lamp, caster)
	if int(upgraded["cost"]) != 14 or float(upgraded["shield"]) < 0.159 or float(upgraded["duration"]) < 8.6:
		return "tier 1 did not cut the charge cost and grow the ward"
	if float(upgraded["slow"]) < 0.11 or float(upgraded["repair"]) < 5.5:
		return "tier 1 did not add recoil and held repair"
	lamp.phase = GameSimulation.Phase.COMBAT
	lamp.house_hp = lamp.house_max() - 20.0
	caster.ability_charge = AbilityRules.charge_cost(lamp, caster)
	if not lamp.command_cast(caster.id):
		return "the upgraded prayer did not cast"
	var recoil := EnemyState.new()
	recoil.id = 7
	recoil.type_id = "regular_zombie"
	recoil.hp = 40.0
	recoil.x = lamp.config.mansion_center_x + 20.0
	recoil.y = lamp.config.attack_line_y + 8.0
	recoil.attacking = true
	recoil.attack_timer = 0.0
	recoil.slot_x = recoil.x
	lamp.enemies = [recoil]
	lamp.tick(STEP)
	if recoil.slow_left < 1.0 or recoil.stun_left < 0.1:
		return "radiant recoil did not slow and stun the attacker"
	lamp.enemies = [_prayer_anchor(lamp, 9)]
	var held_hp := lamp.house_hp
	expire = 0
	while (lamp.house_shield > 0.05 or lamp.house_shield_left > 0.0) and expire < 800:
		lamp.tick(STEP)
		expire += 1
	if lamp.house_hp < held_hp + 5.5:
		return "a held ward did not repair the house"
	lamp.phase = GameSimulation.Phase.COMBAT
	lamp.house_hp = lamp.house_max()
	caster.ability_charge = AbilityRules.charge_cost(lamp, caster)
	if not lamp.command_cast(caster.id):
		return "could not recast prayer for the break check"
	lamp.house_shield = 5.0
	var breaker := EnemyState.new()
	breaker.id = 8
	breaker.type_id = "regular_zombie"
	breaker.hp = 40.0
	breaker.x = lamp.config.mansion_center_x
	breaker.y = lamp.config.attack_line_y + 8.0
	breaker.attacking = true
	breaker.attack_timer = 0.0
	breaker.slot_x = breaker.x
	lamp.enemies = [breaker]
	var break_hp := lamp.house_hp
	lamp.tick(STEP)
	if lamp.house_shield_on():
		return "a leftover bite did not break the ward"
	if lamp.house_hp > break_hp - 2.5:
		return "damage past the broken ward did not reach the house"
	var spent := caster.coins
	lamp.phase = GameSimulation.Phase.SHOP
	if not lamp.command_switch_ability(caster.id, "flask"):
		return "switching abilities failed"
	if caster.ability_id != "flask" or caster.ability_charge != 0:
		return "a switch did not equip the flask and clear the meter"
	if int(caster.ability_ranks.get("prayer_vow", 0)) != 1:
		return "switching wiped the prayer tiers"
	var refund := 26 / 2
	if caster.coins != spent - AbilityRules.SWITCH_COST + refund:
		return "switching cost %d, wanted %d after the half-tier refund" % [spent - caster.coins, AbilityRules.SWITCH_COST - refund]
	lamp.phase = GameSimulation.Phase.SHOP
	caster.ability_id = "prayer"
	if not lamp.command_buy_ability(caster.id, "prayer_vow"):
		return "could not buy the kept prayer tier"
	if int(caster.ability_ranks.get("prayer_vow", 0)) != 2:
		return "kept tiers did not continue from where they were"
	return ""


func _prayer_anchor(sim: GameSimulation, enemy_id: int) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = enemy_id
	foe.type_id = "regular_zombie"
	foe.hp = 400.0
	foe.x = sim.config.mansion_center_x
	foe.y = sim.config.spawn_y - 12.0
	foe.attacking = false
	foe.attack_timer = 9.0
	foe.stun_left = 999.0
	foe.slot_x = foe.x
	return foe


func _check_accuracy(db: ContentDB) -> String:
	var pistol: WeaponData = db.weapons["starter_pistol"]
	var rifle: WeaponData = db.weapons["rifle"]
	var smg: WeaponData = db.weapons["smg"]
	if not pistol.range_slowdown:
		return "the pistol should keep range fire-rate slowdown"
	if pistol.spread_degrees < 1.0 or pistol.spread_degrees > 2.2:
		return "pistol close cone %.2f should start a bit loose" % pistol.spread_degrees
	if rifle.spread_degrees >= pistol.spread_degrees * 0.6:
		return "rifle close cone %.2f should be tight next to the pistol" % rifle.spread_degrees
	if smg.spread_degrees <= pistol.spread_degrees:
		return "SMG close cone should be wider than the pistol"
	for weapon in [pistol, rifle, smg]:
		if weapon.spread_far_degrees <= weapon.spread_degrees + 0.2:
			return "%s far cone should open past the close cone" % weapon.id
		if weapon.bloom_per_shot <= 0.0 or weapon.bloom_max <= 0.0 or weapon.bloom_recover <= 0.0:
			return "%s is missing bloom" % weapon.id
	var track: WeaponUpgradeData = db.weapon_upgrades.get("rifle_a1_sights")
	if track == null or track.effect != WeaponUpgradeData.Effect.ACCURACY:
		return "rifle sights are not an accuracy upgrade"
	if track.amount <= 0.0 or track.bloom_amount <= 0.0 or track.recovery_amount <= 0.0:
		return "rifle sights do not tighten the cone, cut bloom, and recover faster"
	var lines := []
	for index in track.max_stacks:
		lines.append(Gunfire.upgrade_rank_text(track, index))
	if lines.is_empty():
		return "rifle sights hid their rank text"
	if absf(Gunfire.far_rate_scale(pistol) - GameSimulation.AIM_FAR_SCALE) > 0.001:
		return "pistol far scale drifted from the shared slowdown"
	var sim := _fresh(db, 11)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.cooldown = 0.0
	player.ammo = 8
	player.reload_left = 0.0
	var near := _aim_foe(player.x, db.config.attack_line_y)
	var far := _aim_foe(player.x, db.config.spawn_y)
	sim.enemies = [near]
	var close_cone := sim.cone_degrees(player, near)
	var far_cone := sim.cone_degrees(player, far)
	if far_cone <= close_cone + 0.4:
		return "distance did not open the pistol cone (close %.2f far %.2f)" % [close_cone, far_cone]
	if close_cone > 2.4:
		return "close pistol cone %.2f is too wide to be reliable" % close_cone
	var stand := _plant(player.x, db.config.attack_line_y, 8000.0)
	sim.enemies = [stand]
	var before := stand.hp
	var steps := 0
	while steps < 500 and player.ammo > 0 and player.reload_left <= 0.0:
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	var peaked := player.bloom
	if peaked < pistol.bloom_max * 0.85:
		return "a pistol magazine did not bloom (%.2f / %.2f)" % [peaked, pistol.bloom_max]
	for _i in 90:
		sim.tick(STEP)
		sim.consume_events()
	var dealt := before - stand.hp
	if dealt < pistol.damage * 8.0 - 1.0:
		return "close pistol missed (dealt %.1f of %.1f)" % [dealt, pistol.damage * 8.0]
	player.cooldown = 10.0
	if player.bloom > 0.05:
		sim.enemies.clear()
		for _i in int(3.0 / STEP):
			sim.tick(STEP)
			sim.consume_events()
	if player.bloom > 0.05:
		return "bloom did not recover after a pause (%.2f from %.2f)" % [player.bloom, peaked]
	if not player.owned_weapons.has("smg"):
		player.owned_weapons.append("smg")
	player.ammo_by_gun["smg"] = 28
	if not sim.command_equip(player.id, "smg") or player.weapon_id != "smg":
		return "could not equip the SMG for the far cone"
	player.ammo = 28
	player.reload_left = 0.0
	player.cooldown = 0.0
	player.bloom = 0.0
	var distant := _plant(player.x, db.config.spawn_y, 8000.0)
	sim.enemies = [distant]
	var far_before := distant.hp
	steps = 0
	while steps < 700 and player.ammo > 0 and player.reload_left <= 0.0:
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	for _i in 120:
		sim.tick(STEP)
		sim.consume_events()
	var far_dealt := far_before - distant.hp
	var far_hits := int(round(far_dealt / smg.damage))
	if far_hits <= 0 or far_hits >= 28:
		return "far SMG should spray, hits %d of 28 (dealt %.1f)" % [far_hits, far_dealt]
	if not player.owned_weapons.has("rifle"):
		player.owned_weapons.append("rifle")
	player.ammo_by_gun["rifle"] = 5
	player.swap_left = 0.0
	if not sim.command_equip(player.id, "rifle", 0) or player.weapon_id != "rifle":
		return "could not equip the rifle for sights"
	player.bloom = 0.0
	var bare := sim.cone_degrees(player, distant)
	sim.phase = GameSimulation.Phase.SHOP
	player.coins = 400
	if not sim.grant_rank(player.id, "rifle_a1_sights"):
		return "could not grant rifle sights"
	sim.phase = GameSimulation.Phase.COMBAT
	player.bloom = 0.0
	var tightened := sim.cone_degrees(player, distant)
	if tightened >= bare - 0.5:
		return "accuracy ranks did not tighten the cone (%.2f to %.2f)" % [bare, tightened]
	var totals: Dictionary = Gunfire.accuracy_totals(player, "rifle", sim.weapon_upgrades)
	if float(totals["bloom_cut"]) <= 0.0 or float(totals["recover"]) <= 0.0:
		return "accuracy ranks did not cut bloom and speed recovery"
	var left := _one_shot(db, 4)
	var right := _one_shot(db, 4)
	if left == null or right == null:
		return "determinism fixture did not fire"
	if not is_equal_approx(left.vx, right.vx) or not is_equal_approx(left.vy, right.vy):
		return "the same seed produced different cones"
	return host_sim_snapshot(db)


## One magazine at the house should still land. The same magazine at the
## spawn line should miss most of its shots. Fire rate stays flat.
func _check_smg_range(db: ContentDB) -> String:
	var smg: WeaponData = db.weapons["smg"]
	if smg.range_slowdown or absf(Gunfire.aimed_rate(smg, 1.0, 0.0) - Gunfire.aimed_rate(smg, 1.0, 1.0)) > 0.001:
		return "the SMG fire rate changed with range"
	if absf(smg.shots_per_second - 7.5) > 0.001:
		return "SMG fire rate drifted from 7.5"
	if smg.spread_degrees < 1.9 or smg.spread_degrees > 2.4:
		return "SMG close cone %.2f should stay near today's 2.15°" % smg.spread_degrees
	if smg.spread_far_degrees < smg.spread_degrees + 6.0:
		return "SMG far cone %.2f is not wide enough to miss down the hill" % smg.spread_far_degrees
	if smg.bloom_max <= 0.4 or smg.bloom_max >= (smg.spread_far_degrees - smg.spread_degrees) * 0.45:
		return "SMG bloom %.2f should stack a little on the distance cone" % smg.bloom_max
	var previous := 0.0
	for step in 5:
		var cone := Gunfire.cone_degrees(smg, 0.0, 0.0, 0.0, float(step) / 4.0)
		if step > 0 and cone <= previous + 0.35:
			return "SMG spread did not grow smoothly (t %.2f cone %.2f after %.2f)" % [float(step) / 4.0, cone, previous]
		previous = cone
	var stacked := Gunfire.cone_degrees(smg, 0.0, 0.0, smg.bloom_max, 1.0)
	if stacked < previous + 0.8 or stacked > previous + smg.bloom_max + 0.01:
		return "bloom did not stack on the far cone (%.2f on %.2f)" % [stacked, previous]
	var preview := _fresh(db, 1)
	preview.weapon_upgrades = db.weapon_upgrades
	var card: Dictionary = ArmoryOffers.gun(preview, null, smg)
	var summary := str(card.get("summary", ""))
	if summary == "" or summary.contains("any range") or not summary.to_lower().contains("close"):
		return "SMG card short line should say it is a close-range gun (%s)" % summary
	var spread_line := ""
	for line in card.get("stats", []):
		if str(line).begins_with("Spread "):
			spread_line = str(line)
	if spread_line == "" or not spread_line.contains("near") or not spread_line.contains("far"):
		return "SMG tooltip is missing the near to far spread line (%s)" % spread_line
	if smg.tagline == "" or not smg.tagline.to_lower().contains("close"):
		return "SMG codex tagline should say it is a close-range gun"
	var near_hits := 0
	var far_hits := 0
	var near_shots := 0
	var far_shots := 0
	for seed_value in [1, 2, 3, 4, 5, 6, 7, 8]:
		var near := _smg_magazine(db, seed_value, db.config.attack_line_y)
		var far := _smg_magazine(db, seed_value, db.config.spawn_y)
		near_hits += int(near["hits"])
		far_hits += int(far["hits"])
		near_shots += int(near["shots"])
		far_shots += int(far["shots"])
		if absf(float(near["rate"]) - float(far["rate"])) > 0.02:
			return "seed %d SMG rate changed from %.2f to %.2f" % [seed_value, float(near["rate"]), float(far["rate"])]
	if near_shots < 28 * 8 or far_shots < 28 * 8:
		return "SMG magazine check fired %d near and %d far, wanted 224 each" % [near_shots, far_shots]
	var near_rate := float(near_hits) / float(near_shots)
	var far_rate := float(far_hits) / float(far_shots)
	print("SMG hit rate near %.1f%% (%d/%d) far %.1f%% (%d/%d)" % [
		near_rate * 100.0, near_hits, near_shots, far_rate * 100.0, far_hits, far_shots
	])
	if near_rate < 0.90:
		return "near SMG should still land (%.1f%%)" % (near_rate * 100.0)
	if far_rate > 0.32 or far_rate > near_rate - 0.50:
		return "far SMG hit rate %.1f%% is not clearly below near %.1f%%" % [far_rate * 100.0, near_rate * 100.0]
	return ""


func _smg_magazine(db: ContentDB, seed_value: int, feet_y: float) -> Dictionary:
	var sim := _fresh(db, seed_value)
	sim.weapon_upgrades = db.weapon_upgrades
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	if not player.owned_weapons.has("smg"):
		player.owned_weapons.append("smg")
	player.ammo_by_gun["smg"] = 28
	if not sim.command_equip(player.id, "smg") or player.weapon_id != "smg":
		return {"hits": 0, "shots": 0, "rate": 0.0}
	player.ammo = 28
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.0
	player.bloom = 0.0
	player.stat_shots = 0
	player.stat_hits = 0
	var foe := _plant(player.x, feet_y, 8000.0)
	sim.enemies = [foe]
	var weapon: WeaponData = db.weapons["smg"]
	var rate := sim.aimed_shots_per_second(player, weapon, foe)
	var steps := 0
	while steps < 900 and player.ammo > 0 and player.reload_left <= 0.0:
		sim.tick(STEP)
		sim.consume_events()
		steps += 1
	var shots := player.stat_shots
	player.reload_left = 30.0
	player.cooldown = 30.0
	for _i in 160:
		sim.tick(STEP)
		sim.consume_events()
	return {"hits": player.stat_hits, "shots": shots, "rate": rate}


func host_sim_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.ammo = 8
	player.reload_left = 0.0
	player.cooldown = 0.0
	var foe := _plant(player.x, db.config.attack_line_y + 80.0, 8000.0)
	sim.enemies = [foe]
	for _i in 20:
		player.cooldown = 0.0
		if player.ammo < 2:
			player.ammo = 8
		sim.tick(STEP)
		sim.consume_events()
	var snap := sim.snapshot()
	var bloom := player.bloom
	player.cooldown = 0.0
	sim.tick(STEP)
	sim.consume_events()
	if sim.projectiles.is_empty():
		return "snapshot fixture fired into an empty list"
	var vx := sim.projectiles[sim.projectiles.size() - 1].vx
	var vy := sim.projectiles[sim.projectiles.size() - 1].vy
	sim.apply_snapshot(snap)
	if absf(sim.players[0].bloom - bloom) > 0.001:
		return "snapshot dropped bloom"
	sim.players[0].cooldown = 0.0
	sim.tick(STEP)
	sim.consume_events()
	if sim.projectiles.is_empty():
		return "restored sim did not fire"
	var again := sim.projectiles[sim.projectiles.size() - 1]
	if not is_equal_approx(again.vx, vx) or not is_equal_approx(again.vy, vy):
		return "restored aim rng diverged"
	return ""


func _one_shot(db: ContentDB, seed_value: int) -> ProjectileState:
	var sim := _fresh(db, seed_value)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.ammo = 8
	player.reload_left = 0.0
	player.cooldown = 0.0
	sim.enemies = [_plant(player.x, db.config.attack_line_y + 40.0, 500.0)]
	sim.tick(STEP)
	sim.consume_events()
	if sim.projectiles.is_empty():
		return null
	return sim.projectiles[0]


func _plant(x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = 77
	foe.type_id = "regular_zombie"
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.attacking = true
	foe.attack_timer = 30.0
	foe.slot_x = x
	return foe


func _check_survivors(db: ContentDB) -> String:
	if SurvivorLayout.slot_count() != 3:
		return "expected 3 upper windows, found %d" % SurvivorLayout.slot_count()
	if SurvivorLayout.PRICES.size() != 3:
		return "survivor prices are not one per window"
	var sim := _fresh(db, 12)
	sim.abilities = db.abilities
	sim.ability_upgrades = db.ability_upgrades
	if sim.survivors.size() != 3 or sim.survivor_count() != 0:
		return "a new match did not start with three empty windows"
	sim.phase = GameSimulation.Phase.SHOP
	var buyer := sim.players[0]
	buyer.coins = 40
	if not sim.command_buy_survivor(buyer.id):
		return "a partial survivor pledge was rejected"
	if sim.survivor_count() != 0 or buyer.coins != 0:
		return "a short wallet filled a window or kept its coins"
	HouseWorks.refund_open(sim)
	if buyer.coins != 40:
		return "closing the shop did not refund the unfinished pledge"
	buyer.coins = 400
	buyer.stacks["damage"] = 5
	buyer.gun_ranks["pistol_damage"] = 3
	buyer.gun_ranks["pistol_fire_rate"] = 3
	buyer.gun_ranks["pistol_reload"] = 2
	if not sim.command_buy_survivor(buyer.id):
		return "could not buy the first survivor"
	if buyer.coins != 400 - SurvivorLayout.PRICES[0]:
		return "first survivor cost %d, wanted %d" % [400 - buyer.coins, SurvivorLayout.PRICES[0]]
	if not sim.survivors[0].owned or sim.survivors[1].owned:
		return "the first purchase did not fill the left window only"
	if not sim.command_buy_survivor(buyer.id):
		return "could not buy the second survivor"
	if buyer.coins != 400 - SurvivorLayout.PRICES[0] - SurvivorLayout.PRICES[1]:
		return "second survivor did not use the next price"
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.enemies.clear()
	sim.projectiles.clear()
	var weapon: WeaponData = db.weapons["starter_pistol"]
	var foe := _plant(SurvivorLayout.feet_position(db.config, 0).x, db.config.spawn_y - 40.0, 8000.0)
	foe.id = 61
	sim.enemies = [foe]
	buyer.cooldown = 50.0
	buyer.ammo = 8
	for survivor in sim.survivors:
		if survivor.owned:
			survivor.cooldown = 0.0
			survivor.ammo = 1
			survivor.reload_left = 0.0
			survivor.bloom = 0.0
	var before := buyer.ability_charge
	var coins_before := buyer.coins
	buyer.ability_id = "flask"
	sim.tick(STEP)
	sim.consume_events()
	var survivor_shot: ProjectileState = null
	for shot in sim.projectiles:
		if shot.owner_id == SurvivorState.owner_id_for(0):
			survivor_shot = shot
	if survivor_shot == null:
		return "the window survivor did not fire"
	if absf(survivor_shot.damage - weapon.damage) > 0.01:
		return "survivor damage %.1f used a pistol upgrade" % survivor_shot.damage
	if survivor_shot.pierce != 0:
		return "survivor pistol gained pierce"
	if absf(sim.survivors[0].reload_left - (weapon.reload_seconds - STEP)) > 0.02:
		return "survivor reload %.2f is not the base %.2fs" % [sim.survivors[0].reload_left, weapon.reload_seconds]
	foe.hp = 1.0
	var guard := 0
	while foe.hp > 0.0 and guard < 200:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if foe.hp > 0.0:
		return "the survivor's shot never landed"
	if buyer.coins <= coins_before:
		return "the buyer was not paid for the survivor's kill"
	if buyer.ability_charge != before:
		return "a survivor kill charged the buyer's ability"
	var snap := sim.snapshot()
	sim.survivors[0].bloom = 9.0
	sim.survivors[0].owned = false
	sim.apply_snapshot(snap)
	if not sim.survivors[0].owned or absf(sim.survivors[0].bloom - snap_bloom(snap, 0)) > 0.001:
		return "snapshot did not restore the survivor"
	var again := _fresh(db, 12)
	again.phase = GameSimulation.Phase.COMBAT
	again.spawn_queue.clear()
	again.pending_level_ups = 0
	again.phase = GameSimulation.Phase.SHOP
	again.players[0].coins = 400
	again.command_buy_survivor(again.players[0].id)
	again.phase = GameSimulation.Phase.COMBAT
	again.enemies = [_plant(foe.x, foe.y, 8000.0)]
	again.enemies[0].id = 61
	again.players[0].cooldown = 50.0
	again.tick(STEP)
	if again.projectiles.is_empty() or not is_equal_approx(again.projectiles[0].vx, survivor_shot.vx):
		return "survivor aim rng was not deterministic"
	again.enemies.clear()
	again.projectiles.clear()
	again.spawn_queue.clear()
	again.pending_level_ups = 0
	again.wave_index = 0
	again.phase = GameSimulation.Phase.COMBAT
	again.tick(STEP)
	if not again.survivors[0].owned:
		return "clearing a wave removed the survivor"
	return ""


## Boards stay a defense: empty windows are fully planked, and a neighbour's
## window is left open. No plank crosses the sprite, the pistol, or the muzzle,
## and tracers and flashes draw in front of every other board. Board HP is
## untouched by the purchase.
func _check_boards_spare_survivors(db: ContentDB) -> String:
	var config := db.config
	var defenses = DefenseViewScript.new()
	defenses.build(config)
	var boards: Node2D = defenses.get_node("Boards")
	var shoot := load("res://assets/art/characters/player_shoot.png") as Texture2D
	var idle := load("res://assets/art/characters/player_idle.png") as Texture2D
	if shoot == null or idle == null:
		return "missing the neighbour sprites"
	var neighbours = SurvivorViewScript.new()
	neighbours.setup({"idle": [idle], "attack": [shoot]})
	var shots = ProjectileLayerScript.new()
	# Loaded here, not as a const: this script is the headless entry point, and a
	# preload of a view that names the Net autoload compiles before that autoload exists.
	var flash_script = load("res://scripts/view/fx_layer.gd") as GDScript
	if flash_script == null:
		return "muzzle flash layer did not compile"
	var flashes = flash_script.new()
	if neighbours.z_index <= boards.z_index or neighbours.z_index != SurvivorViewScript.LAYER_Z:
		return "a neighbour draws behind the boards"
	if shots.z_index <= boards.z_index or shots.z_index != ProjectileLayerScript.LAYER_Z:
		return "shots do not draw in front of the boards"
	if flashes.z_index <= shots.z_index or flashes.z_index != flash_script.LAYER_Z:
		return "muzzle flashes do not draw in front of the shots"
	var sim := _fresh(db, 4)
	sim.phase = GameSimulation.Phase.SHOP
	var buyer := sim.players[0]
	buyer.coins = 500
	if not sim.command_buy_defense(buyer.id, "boards"):
		return "could not buy boards while checking the windows"
	var board_hp := sim.defense_hp("boards")
	var board_max := sim.defense_max("boards")
	for _i in SurvivorLayout.slot_count():
		if not sim.command_buy_survivor(buyer.id):
			return "could not buy every neighbour beside the boards"
	if not is_equal_approx(sim.defense_hp("boards"), board_hp) or not is_equal_approx(sim.defense_max("boards"), board_max):
		return "buying neighbours changed board health"
	if sim.survivor_count() != SurvivorLayout.slot_count() or not sim.defense_owned("boards"):
		return "boards and neighbours did not stay owned together"
	var full: Array = DefenseViewScript.drawn_planks(config, [])
	if full.size() != DefenseViewScript.WINDOWS.size() * DefenseViewScript.PLANK_COUNT:
		return "an empty house boarded %d planks" % full.size()
	for tex in DefenseViewScript.WINDOWS:
		var screen: Rect2 = DefenseViewScript.window_screen(config, tex)
		var hits := 0
		for plank in full:
			if (plank as Rect2).intersects(screen):
				hits += 1
		if hits != DefenseViewScript.PLANK_COUNT:
			return "an empty window has %d planks" % hits
	var one: Array = [0]
	for job in DefenseViewScript.window_jobs(config, one):
		var count := DefenseViewScript.planks_on(job["screen"], int(job["first"])).size()
		var slot := int(job["slot"])
		var expect := 0 if slot == 0 else DefenseViewScript.PLANK_COUNT
		if count != expect:
			return "window slot %d has %d planks, wanted %d" % [slot, count, expect]
	var owned: Array = [0, 1, 2]
	var planks: Array = DefenseViewScript.drawn_planks(config, owned)
	var want := (DefenseViewScript.WINDOWS.size() - SurvivorLayout.slot_count()) * DefenseViewScript.PLANK_COUNT
	if planks.size() != want:
		return "three neighbours left %d planks, wanted %d" % [planks.size(), want]
	var shoot_error := _sprite_clear_of_boards(config, shoot, planks, boards.z_index, neighbours.z_index, true)
	if shoot_error != "":
		return shoot_error
	var idle_error := _sprite_clear_of_boards(config, idle, planks, boards.z_index, neighbours.z_index, false)
	if idle_error != "":
		return idle_error
	for job in DefenseViewScript.window_jobs(config, owned):
		if int(job["slot"]) < 0:
			continue
		if int(job["first"]) < DefenseViewScript.PLANK_COUNT:
			return "window %d is still boarded with a neighbour in it" % int(job["slot"])
		var glass := SurvivorLayout.glass_world(config, int(job["slot"]))
		for plank in planks:
			if (plank as Rect2).grow(DefenseViewScript.PLANK_OUTLINE).intersects(glass):
				return "a plank crosses the glass of window %d" % int(job["slot"])
	defenses.free()
	neighbours.free()
	shots.free()
	flashes.free()
	return ""


func _sprite_clear_of_boards(config: MatchConfig, tex: Texture2D, planks: Array, board_z: int, sprite_z: int, firing: bool) -> String:
	var image := tex.get_image()
	if image == null:
		return "could not read a neighbour sprite"
	var tex_size := Vector2(tex.get_width(), tex.get_height())
	var pose := "firing" if firing else "idle"
	for slot in SurvivorLayout.slot_count():
		var visible := SurvivorLayout.visible_sprite(config, slot, tex_size)
		var dest := SurvivorLayout.sprite_dest(config, slot, tex_size)
		var scale := SurvivorLayout.sprite_scale(tex_size.y)
		if visible.size.x < 1.0 or visible.size.y < 1.0:
			return "neighbour %d has no visible sprite" % slot
		var opaque := 0
		var covered := 0
		var y := visible.position.y + 0.5
		while y < visible.end.y:
			var x := visible.position.x + 0.5
			while x < visible.end.x:
				var sx := clampi(int((x - dest.position.x) / scale), 0, image.get_width() - 1)
				var sy := clampi(int((y - dest.position.y) / scale), 0, image.get_height() - 1)
				if image.get_pixel(sx, sy).a > 0.25:
					opaque += 1
					if _point_on_plank(Vector2(x, y), planks):
						covered += 1
				x += 2.0
			y += 2.0
		if opaque < 20:
			return "neighbour %d %s sprite is not in the window" % [slot, pose]
		if covered > 0:
			return "boards cover %d pixels of neighbour %d (%s)" % [covered, slot, pose]
		if sprite_z <= board_z:
			return "neighbour %d draws behind the boards" % slot
		if not firing:
			continue
		var muzzle := SurvivorLayout.muzzle_position(config, slot)
		if not visible.grow(2.0).has_point(muzzle):
			return "neighbour %d muzzle left the window" % slot
		var gun := 0
		var gun_hidden := 0
		var py := muzzle.y - 8.0
		while py <= muzzle.y + 4.0:
			var px := muzzle.x - 12.0
			while px <= muzzle.x + 2.0:
				var point := Vector2(px, py)
				if visible.has_point(point):
					var sx2 := clampi(int((px - dest.position.x) / scale), 0, image.get_width() - 1)
					var sy2 := clampi(int((py - dest.position.y) / scale), 0, image.get_height() - 1)
					if image.get_pixel(sx2, sy2).a > 0.25:
						gun += 1
						if _point_on_plank(point, planks):
							gun_hidden += 1
				px += 1.5
			py += 1.5
		if gun < 3:
			return "neighbour %d gun is not at the muzzle" % slot
		if gun_hidden > 0:
			return "boards cover the gun of neighbour %d" % slot
		var cleared := false
		for step in 14:
			if not _point_on_plank(muzzle + Vector2(0, float(step) * 2.0), planks):
				cleared = true
				break
		if not cleared:
			return "neighbour %d shot stays on a board" % slot
	return ""


func _point_on_plank(point: Vector2, planks: Array) -> bool:
	for plank in planks:
		if (plank as Rect2).grow(DefenseViewScript.PLANK_OUTLINE).has_point(point):
			return true
	return false


func snap_bloom(snap: Dictionary, slot: int) -> float:
	for row in snap.get("survivors", []):
		if int(row.get("slot", -1)) == slot:
			return float(row.get("bloom", -1.0))
	return -1.0


func _check_loadout(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var player := sim.players[0]
	if player.loadout.size() != 2 or player.loadout[0] != "starter_pistol" or player.loadout[1] != "":
		return "a new defender does not start with the pistol and an empty slot"
	if player.active_slot != 0 or player.weapon_id != "starter_pistol":
		return "the pistol did not start in slot 1"
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	if sim.command_swap(player.id):
		return "swapped into an empty slot"
	sim.phase = GameSimulation.Phase.SHOP
	player.coins = 400
	player.gun_offers = ["rifle", "smg", "tesla", "starter_pistol"]
	if not sim.command_buy_weapon(player.id, "rifle") or player.weapon_id != "rifle":
		return "the rifle did not fill the empty slot"
	if player.loadout[0] != "starter_pistol" or player.loadout[1] != "rifle" or player.active_slot != 1:
		return "the rifle did not take slot 2 (%s)" % ",".join(player.loadout)
	if int(player.ammo_by_gun.get("starter_pistol", -1)) != 8:
		return "the holstered pistol lost its magazine"
	player.ammo = 2
	player.ammo_by_gun["rifle"] = 2
	player.ammo_by_gun["starter_pistol"] = 5
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies.clear()
	sim.projectiles.clear()
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	if not sim.command_swap(player.id) or player.weapon_id != "starter_pistol" or player.ammo != 5:
		return "swap did not restore the pistol magazine (ammo %d)" % player.ammo
	if int(player.ammo_by_gun.get("rifle", -1)) != 2:
		return "the rifle magazine was not kept on swap"
	if player.swap_left < 0.3:
		return "swap lock is %.3f, wanted about 0.35s" % player.swap_left
	var foe := _plant(player.x, db.config.attack_line_y + 40.0, 8000.0)
	sim.enemies = [foe]
	for _i in 20:
		sim.tick(STEP)
		sim.consume_events()
	if not sim.projectiles.is_empty() or player.ammo != 5:
		return "the defender fired during the swap"
	var fired := false
	for _i in 20:
		sim.tick(STEP)
		sim.consume_events()
		if not sim.projectiles.is_empty():
			fired = true
			break
	if not fired:
		return "the defender did not fire after the swap lock"
	sim.projectiles.clear()
	sim.enemies.clear()
	player.cooldown = 0.0
	player.swap_left = 0.0
	player.ammo = 4
	player.reload_left = 1.2
	player.reload_duration = 2.3
	if not sim.command_swap(player.id) or player.weapon_id != "rifle":
		return "could not swap away from a reload"
	if player.reload_left > 0.0 or player.reload_duration > 0.0:
		return "the drawn gun came out reloading"
	if int(player.ammo_by_gun.get("starter_pistol", -1)) != 4:
		return "cancelling the reload changed the pistol magazine"
	sim.phase = GameSimulation.Phase.SHOP
	var coins := player.coins
	if sim.command_buy_weapon(player.id, "smg"):
		return "the SMG replaced a gun without a chosen slot"
	if player.coins != coins:
		return "a refused buy spent coins"
	player.gun_ranks["rifle_pierce"] = 1
	if not sim.command_buy_weapon(player.id, "smg", 0):
		return "could not replace slot 1 with the SMG"
	if player.loadout[0] != "smg" or player.loadout[1] != "rifle":
		return "replace did not leave the rifle in slot 2 (%s)" % ",".join(player.loadout)
	if not player.owned_weapons.has("starter_pistol"):
		return "the replaced pistol was deleted"
	if int(player.gun_ranks.get("rifle_pierce", 0)) != 1:
		return "the rifle lost its upgrade when another slot changed"
	coins = player.coins
	if not sim.command_equip(player.id, "starter_pistol", 1):
		return "could not re-equip the owned pistol"
	if player.coins != coins:
		return "re-equipping an owned pistol cost coins"
	if player.loadout[1] != "starter_pistol" or player.weapon_id != "starter_pistol":
		return "the pistol did not return to slot 2"
	if not player.owned_weapons.has("rifle") or int(player.gun_ranks.get("rifle_pierce", 0)) != 1:
		return "the holstered rifle lost its upgrade"
	var kept_rifle := int(player.ammo_by_gun.get("rifle", -1))
	var snap := sim.snapshot()
	player.loadout = ["", ""]
	player.weapon_id = ""
	player.ammo = 0
	sim.apply_snapshot(snap)
	var restored := sim.players[0]
	if restored.loadout.size() < 2 or restored.loadout[0] != "smg" or restored.loadout[1] != "starter_pistol":
		return "snapshot did not restore the loadout"
	if restored.weapon_id != "starter_pistol":
		return "snapshot did not restore the gun in hand"
	if int(restored.ammo_by_gun.get("rifle", -1)) != kept_rifle:
		return "snapshot dropped the rifle magazine"
	if not restored.owned_weapons.has("rifle") or int(restored.gun_ranks.get("rifle_pierce", 0)) != 1:
		return "snapshot dropped an owned gun or its upgrade"
	return ""


func _check_gun_offers(db: ContentDB) -> String:
	var sim := _open_shop_at(db, 3, 1, 4)
	if sim.phase != GameSimulation.Phase.SHOP:
		return "clearing wave 5 did not open the shop for offers"
	var player := sim.players[0]
	if player.gun_offers.size() != 3:
		return "shop offered %d guns, wanted 3 (%s)" % [player.gun_offers.size(), ",".join(player.gun_offers)]
	if not player.gun_offers.has("rifle"):
		return "wave 5 offers were %s" % ",".join(player.gun_offers)
	for locked in ["crossbow", "censer", "pumpkin", "organ", "tesla", "chandelier", "phonograph", "toaster"]:
		if player.gun_offers.has(locked):
			return "wave 5 offered locked %s" % locked
	if player.gun_offers.has("starter_pistol"):
		return "today's offers included the pistol in hand"
	var again := _open_shop_at(db, 3, 1, 4)
	if again.players[0].gun_offers != player.gun_offers:
		return "the same seed rolled different offers"
	var frozen: Array[String] = player.gun_offers.duplicate()
	player.coins = 80
	if not sim.command_buy_defense(player.id, "boards"):
		return "could not buy boards while checking that offers stay put"
	if player.gun_offers != frozen:
		return "offers changed during the shop visit"
	var snap := sim.snapshot()
	var rng_state := sim.offer_rng.state
	player.gun_offers = ["rifle"]
	sim.offer_rng.state = 1
	sim.apply_snapshot(snap)
	player = sim.players[0]
	if player.gun_offers != frozen:
		return "snapshot dropped the gun offers"
	if sim.offer_rng.state != rng_state:
		return "snapshot dropped the offer rng"
	var rolled := sim.offer_rng.state
	sim.command_shop_ready(player.id, true)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.wave_index = 9
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.pending_level_ups = 0
	player.cooldown = 100.0
	sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.SHOP:
		return "the next shop phase did not open"
	if sim.offer_rng.state == rolled:
		return "the next shop did not roll new offers"
	if player.gun_offers.size() != 3 or player.gun_offers.has(player.weapon_id):
		return "the next shop offered %s" % ",".join(player.gun_offers)
	var thin := _open_shop_at(db, 5, 1, 4)
	var holder := thin.players[0]
	holder.loadout = ["starter_pistol", "rifle"]
	holder.owned_weapons = ["starter_pistol", "rifle"]
	holder.weapon_id = "starter_pistol"
	holder.active_slot = 0
	thin._roll_gun_offers(holder)
	if holder.gun_offers.size() != 3:
		return "two held guns left %d offers (%s)" % [holder.gun_offers.size(), ",".join(holder.gun_offers)]
	if holder.gun_offers.has("starter_pistol") or holder.gun_offers.has("rifle"):
		return "offers included a gun that was already held"
	for locked_id in ["crossbow", "censer", "pumpkin", "organ", "tesla", "chandelier", "phonograph", "toaster"]:
		if holder.gun_offers.has(locked_id):
			return "wave 5 shop offered a locked gun (%s)" % ",".join(holder.gun_offers)
	var coop := _open_shop_at(db, 11, 2, 4)
	if coop.players.size() < 2:
		return "co-op shop did not seat two defenders"
	var left: Array[String] = coop.players[0].gun_offers
	var right: Array[String] = coop.players[1].gun_offers
	if left.size() != 3 or right.size() != 3:
		return "co-op offers were %d and %d" % [left.size(), right.size()]
	if left == right:
		return "co-op offers did not differ (%s)" % ",".join(left)
	for defender in coop.players:
		for carried in defender.loadout:
			if carried != "" and defender.gun_offers.has(carried):
				return "player %d was offered a held gun" % defender.id
	var back := _fresh(db, 6)
	back.phase = GameSimulation.Phase.SHOP
	var buyer := back.players[0]
	buyer.coins = 300
	buyer.gun_ranks["rifle_pierce"] = 1
	buyer.gun_offers = ["rifle", "smg", "starter_pistol"]
	if not back.command_buy_weapon(buyer.id, "rifle") or not back.command_buy_weapon(buyer.id, "smg", 0):
		return "could not fill both slots before taking a gun back"
	buyer.gun_offers = ["starter_pistol"]
	var wallet := buyer.coins
	if not back.command_equip(buyer.id, "starter_pistol", 1):
		return "an owned gun on offer could not be equipped"
	if buyer.coins != wallet:
		return "equipping an owned gun spent coins"
	if buyer.loadout[1] != "starter_pistol" or int(buyer.gun_ranks.get("rifle_pierce", 0)) != 1:
		return "taking the pistol back dropped the rifle upgrade or the slot"
	wallet = buyer.coins
	if back.command_buy_weapon(buyer.id, "tesla"):
		return "bought a gun that was not offered"
	if buyer.coins != wallet:
		return "a gun outside the offers spent coins"
	var bot_sim := _fresh(db, 8)
	bot_sim.phase = GameSimulation.Phase.SHOP
	bot_sim.wave_index = 4
	bot_sim.house_hp = bot_sim.house_max()
	var bot := bot_sim.players[0]
	bot.coins = 200
	bot.gun_offers = ["rifle"]
	if not ShopAI._buy_one(bot_sim, bot) or not bot.owned_weapons.has("rifle") or bot.owned_weapons.has("smg"):
		return "the AI did not stay inside its offers (%s)" % ",".join(bot.owned_weapons)
	var late := _fresh(db, 8)
	late.phase = GameSimulation.Phase.SHOP
	late.wave_index = 14
	late.house_hp = late.house_max()
	var pilot := late.players[0]
	pilot.coins = 400
	pilot.owned_weapons = ["starter_pistol", "rifle", "smg"]
	pilot.loadout = ["rifle", "smg"]
	pilot.weapon_id = "rifle"
	pilot.gun_offers = ["starter_pistol"]
	if ShopAI._buy_tesla(late, pilot):
		return "the AI bought the tesla when it was not offered"
	var ui := _check_replace_prompt(db)
	if ui != "":
		return ui
	return ""


func _open_shop_at(db: ContentDB, seed_value: int, players: int, wave_index: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, players, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.pending_level_ups = 0
	sim.wave_index = wave_index
	for defender in sim.players:
		defender.cooldown = 100.0
	sim.tick(STEP)
	return sim


func _check_replace_prompt(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	sim.phase = GameSimulation.Phase.SHOP
	sim.wave_index = 14
	var player := sim.players[0]
	player.coins = 200
	player.gun_ranks["rifle_pierce"] = 1
	player.gun_offers = ["rifle", "smg", "tesla"]
	var panel = load("res://scripts/view/shop_panel.gd").new()
	panel.on_action = func(action: String, id: String, full: bool, slot: int) -> void:
		sim.command_shop(player.id, action, id, full, slot)
	root.add_child(panel)
	panel.refresh(sim, player.id)
	if _has_label(panel, "Replace which gun?"):
		panel.free()
		return "the replace prompt was open before Buy"
	if panel.find_card("Rifle") == null or panel.find_card("SMG") == null or panel.find_card("Tesla Coil") == null:
		panel.free()
		return "the armory did not show three offers"
	if not _has_label(panel, "Today's offers") or not _has_label(panel, "Space or Y swaps"):
		panel.free()
		return "the offers heading or the swap hint is missing"
	var rifle = panel.find_card("Rifle")
	rifle.chosen.emit()
	if _has_label(panel, "Replace which gun?"):
		panel.free()
		return "an empty slot still asked which gun to replace"
	if player.loadout[1] != "rifle" or player.coins != 154:
		panel.free()
		return "Buy did not fill the empty slot (loadout %s, coins %d)" % [",".join(player.loadout), player.coins]
	panel.refresh(sim, player.id)
	var smg = panel.find_card("SMG")
	if smg == null:
		panel.free()
		return "the SMG left the offers after the rifle purchase"
	var coins := player.coins
	smg.chosen.emit()
	if not _has_label(panel, "Replace which gun?"):
		panel.free()
		return "Buy did not open the replace prompt"
	if player.coins != coins:
		panel.free()
		return "opening the prompt spent coins"
	var cancel := _live_button(panel, "ReplaceCancel")
	var slot1 := _live_button(panel, "ReplaceSlot1")
	var slot0 := _live_button(panel, "ReplaceSlot0")
	if cancel == null or slot0 == null or slot1 == null:
		panel.free()
		return "the replace prompt is missing a gun or Cancel"
	if slot0.text != "Pistol" or slot1.text != "Rifle" or cancel.text != "Cancel":
		panel.free()
		return "replace buttons read %s / %s / %s" % [slot0.text, slot1.text, cancel.text]
	if slot1.get_theme_font_size("font_size") < 20 or cancel.get_theme_font_size("font_size") < 20:
		panel.free()
		return "replace text is under 20px"
	if slot1.focus_mode != Control.FOCUS_ALL or slot1.focus_neighbor_left == NodePath(""):
		panel.free()
		return "replace buttons are outside the gamepad focus chain"
	if not slot0.has_focus():
		panel.free()
		return "the replace prompt did not take gamepad focus"
	cancel.pressed.emit()
	if player.coins != coins or player.loadout[1] != "rifle":
		panel.free()
		return "Cancel spent coins or changed a slot"
	if _has_label(panel, "Replace which gun?"):
		panel.free()
		return "Cancel left the prompt open"
	smg = panel.find_card("SMG")
	smg.chosen.emit()
	var dim := panel.find_child("Dim", true, false) as Control
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	dim.gui_input.emit(click)
	if player.coins != coins or player.loadout[1] != "rifle":
		panel.free()
		return "clicking elsewhere spent coins or changed a slot"
	if _has_label(panel, "Replace which gun?"):
		panel.free()
		return "clicking elsewhere left the prompt open"
	smg = panel.find_card("SMG")
	smg.chosen.emit()
	slot1 = _live_button(panel, "ReplaceSlot1")
	slot1.pressed.emit()
	if player.loadout[0] != "starter_pistol" or player.loadout[1] != "smg":
		panel.free()
		return "replace did not land in the chosen slot (%s)" % ",".join(player.loadout)
	if player.coins != coins - 46:
		panel.free()
		return "replace spent %d, wanted 46" % (coins - player.coins)
	if int(player.gun_ranks.get("rifle_pierce", 0)) != 1 or not player.owned_weapons.has("rifle"):
		panel.free()
		return "replacing the rifle deleted it or its upgrade"
	if _has_label(panel, "Replace which gun?"):
		panel.free()
		return "the prompt stayed open after the purchase"
	panel.free()
	return ""


func _live_button(node: Node, node_name: String) -> Button:
	if node == null or node.is_queued_for_deletion():
		return null
	if node is Button and str(node.name) == node_name:
		return node as Button
	for child in node.get_children():
		var found := _live_button(child, node_name)
		if found != null:
			return found
	return null


func _has_label(node: Node, text: String) -> bool:
	if node == null or node.is_queued_for_deletion():
		return false
	if node is Label and (node as Label).text == text:
		return true
	for child in node.get_children():
		if _has_label(child, text):
			return true
	return false


func _check_shop(db: ContentDB) -> String:
	if not db.weapons.has("rifle") or not db.weapons.has("smg"):
		return "rifle or SMG is missing"
	var rifle: WeaponData = db.weapons["rifle"]
	var smg: WeaponData = db.weapons["smg"]
	if not rifle.range_slowdown or rifle.far_rate_scale <= GameSimulation.AIM_FAR_SCALE:
		return "the rifle should keep a shallower long-range fire-rate falloff than the pistol"
	if smg.range_slowdown or Gunfire.far_rate_scale(smg) < 0.999:
		return "the SMG should not slow its fire rate at range"
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 9, 2, db.upgrades, db.progression, db.weapon_upgrades, db.defenses)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	var killer := sim.players[0]
	var other := sim.players[1]
	killer.cooldown = 0.0
	other.cooldown = 100.0
	var victim := EnemyState.new()
	victim.id = 3
	victim.type_id = "heavy_zombie"
	victim.x = killer.x
	victim.y = db.config.attack_line_y + 20.0
	victim.hp = 1.0
	sim.enemies = [victim]
	for _i in 180:
		sim.tick(STEP)
		sim.consume_events()
		if killer.coins > 0:
			break
	if killer.coin_cents <= 0 or other.coin_cents <= 0:
		return "coins were not split (killer %d, other %d)" % [killer.coin_cents, other.coin_cents]
	if killer.coin_cents <= other.coin_cents:
		return "the killer did not keep the 30 percent share"
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.wave_index = 19
	sim.phase = GameSimulation.Phase.COMBAT
	sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.SHOP:
		return "clearing wave 20 did not open the shop (phase %s)" % str(sim.phase)
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.wave_index = 24
	sim.phase = GameSimulation.Phase.COMBAT
	sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.SHOP:
		return "clearing wave 25 did not open the shop (phase %s)" % str(sim.phase)
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.wave_index = 29
	sim.phase = GameSimulation.Phase.COMBAT
	sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.WON:
		return "clearing wave 30 did not win (phase %s)" % str(sim.phase)
	sim = _fresh(db, 3)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim.pending_level_ups = 0
	sim.wave_index = 4
	sim.players[0].cooldown = 100.0
	sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.SHOP:
		return "clearing wave 5 did not open the shop"
	sim.set_menu_hold(true)
	var held := sim.shop_time
	for _i in 30:
		sim.tick(STEP)
	if sim.phase != GameSimulation.Phase.SHOP or not is_equal_approx(sim.shop_time, held):
		return "a menu pause advanced the shop"
	sim.set_menu_hold(false)
	var buyer := sim.players[0]
	buyer.coins = 400
	if not buyer.gun_offers.has("rifle"):
		buyer.gun_offers.append("rifle")
	if not buyer.gun_offers.has("smg"):
		buyer.gun_offers.append("smg")
	if not sim.command_buy_weapon(buyer.id, "rifle") or buyer.weapon_id != "rifle":
		return "buying the rifle did not equip it"
	if buyer.loadout.size() < 2 or buyer.loadout[1] != "rifle" or buyer.loadout[0] != "starter_pistol":
		return "the rifle did not take the empty slot"
	if sim.command_buy_weapon(buyer.id, "smg"):
		return "the SMG replaced a gun without a chosen slot"
	if not sim.command_buy_weapon(buyer.id, "smg", 0) or buyer.loadout[0] != "smg" or not buyer.owned_weapons.has("starter_pistol"):
		return "could not replace slot 1 with the SMG"
	sim.wave_index = 9
	if int(buyer.gun_ranks.get("rifle_a1_sights", 0)) <= 0 and not sim.grant_rank(buyer.id, "rifle_a1_sights"):
		buyer.gun_ranks.clear()
		if not sim.grant_rank(buyer.id, "rifle_b1_recoil"):
			return "could not grant a rifle rank"
	if WeaponPaths.locked_path(buyer, "rifle", sim.weapon_upgrades) == "marksman":
		if int(buyer.gun_ranks.get("rifle_a2_acquire", 0)) <= 0:
			sim.grant_rank(buyer.id, "rifle_a2_acquire")
		if int(buyer.gun_ranks.get("rifle_a3_precision", 0)) <= 0:
			sim.grant_rank(buyer.id, "rifle_a3_precision")
		if int(buyer.gun_ranks.get("rifle_a4_ap", 0)) <= 0 and not sim.grant_rank(buyer.id, "rifle_a4_ap"):
			return "could not grant rifle armor piercing"
	var pierce := Gunfire.pierce_count(rifle, 0.0, Gunfire.rank_sum(buyer, "rifle", WeaponUpgradeData.Effect.PIERCE, sim.weapon_upgrades))
	if pierce < 2:
		return "rifle pierce upgrade did not add a hit"
	if not sim.command_buy_defense(buyer.id, "boards") or not sim.defense_owned("boards"):
		return "boards did not unlock"
	sim.defense_state["boards"]["hp"] = 5.0
	var house_before := sim.house_hp
	var biter := EnemyState.new()
	biter.id = 8
	biter.type_id = "regular_zombie"
	biter.x = 980.0
	biter.y = db.config.attack_line_y
	biter.hp = 500.0
	biter.attacking = true
	biter.attack_timer = 0.0
	biter.slot_x = 980.0
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies = [biter]
	sim.tick(STEP)
	sim.consume_events()
	if sim.defense_hp("boards") > 0.0:
		return "a bite did not chew the boards"
	if sim.house_hp >= house_before - 0.1:
		return "overflow board damage did not reach the house"
	sim.phase = GameSimulation.Phase.SHOP
	buyer = sim.players[0]
	if not sim.command_buy_defense(buyer.id, "gate"):
		return "could not buy the gate"
	sim.enemies.clear()
	var walker := EnemyState.new()
	walker.id = 9
	walker.type_id = "regular_zombie"
	walker.x = DefenseLayout.gate_left(db.config) + 40.0
	walker.y = DefenseLayout.gate_feet_y(db.config) + 180.0
	walker.hp = 500.0
	walker.slot_x = 980.0
	walker.attacking = false
	sim.phase = GameSimulation.Phase.COMBAT
	sim.house_hp = db.config.house_max_hp
	sim.enemies = [walker]
	sim.players[0].weapon_id = ""
	var blocked := false
	for _i in 400:
		sim.tick(STEP)
		sim.consume_events()
		if walker.attacking and walker.y > db.config.attack_line_y + 20.0:
			blocked = true
			break
	if not blocked:
		return "the gate did not stop the walker (y=%.1f attacking=%s)" % [walker.y, walker.attacking]
	var house_held := sim.house_hp
	sim.defense_state["gate"]["hp"] = 8.0
	walker.attack_timer = 0.0
	sim.tick(STEP)
	sim.consume_events()
	if sim.defense_hp("gate") > 0.0:
		return "the gate did not break"
	if sim.house_hp < house_held - 0.1:
		return "the breaking bite also hit the house"
	sim.players[0].weapon_id = "smg"
	sim.players[0].owned_weapons = ["starter_pistol", "rifle", "smg"]
	sim.players[0].focus_gun = "smg"
	sim.pending_level_ups = 1
	sim.enemies = [walker]
	walker.hp = 500.0
	walker.attack_timer = 30.0
	sim.players[0].cooldown = 50.0
	sim.tick(STEP)
	var saw_rifle := false
	for id in sim.players[0].offer_ids:
		var rank: WeaponUpgradeData = sim.weapon_upgrades.get(id)
		if rank != null and rank.weapon_id == "smg":
			saw_rifle = true
	if sim.phase != GameSimulation.Phase.LEVEL_UP or not saw_rifle:
		return "the focused gun rank was missing from the offer (%s)" % "|".join(sim.players[0].offer_ids)
	var pistol_sim := _fresh(db, 2)
	pistol_sim.phase = GameSimulation.Phase.COMBAT
	pistol_sim.spawn_queue.clear()
	pistol_sim.pending_level_ups = 1
	pistol_sim.players[0].cooldown = 50.0
	var standin := EnemyState.new()
	standin.id = 13
	standin.type_id = "regular_zombie"
	standin.x = pistol_sim.players[0].x
	standin.y = db.config.attack_line_y
	standin.hp = 500.0
	standin.attack_timer = 30.0
	pistol_sim.enemies.append(standin)
	pistol_sim.tick(STEP)
	for id in pistol_sim.players[0].offer_ids:
		var rank: WeaponUpgradeData = pistol_sim.weapon_upgrades.get(id)
		if rank != null and rank.weapon_id != "starter_pistol":
			return "a pistol offer included another gun's card"
	var lanes := {"left": 0, "right": 0, "center": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for _i in 48:
		var spot := SpawnLanes.pick(db.config, rng, [])
		if spot.y < SpawnLanes.VIEW_H + SpawnLanes.SPRITE_ABOVE_FEET:
			return "a spawn is inside the frame (y=%.1f)" % spot.y
		if spot.x < 0.0 and spot.x > SpawnLanes.LEFT_X:
			return "left spawn is not clear of the frame (x=%.1f)" % spot.x
		if spot.x > SpawnLanes.VIEW_W and spot.x < SpawnLanes.RIGHT_X:
			return "right spawn is not clear of the frame (x=%.1f)" % spot.x
		if spot.x < 0.0:
			lanes["left"] = int(lanes["left"]) + 1
		elif spot.x > 1920.0:
			lanes["right"] = int(lanes["right"]) + 1
		else:
			lanes["center"] = int(lanes["center"]) + 1
	if int(lanes["left"]) < 1 or int(lanes["right"]) < 1 or int(lanes["center"]) < 1:
		return "side lanes did not both appear (%s)" % str(lanes)
	var climb := _fresh(db, 6)
	climb.phase = GameSimulation.Phase.COMBAT
	climb.spawn_queue.clear()
	climb.players[0].weapon_id = ""
	var flank := EnemyState.new()
	flank.id = 12
	flank.type_id = "regular_zombie"
	flank.x = SpawnLanes.LEFT_X
	flank.y = SpawnLanes.FEET_Y
	flank.hp = 40.0
	flank.slot_x = 1000.0
	climb.enemies = [flank]
	var start_y := flank.y
	var start_x := flank.x
	for _i in 20:
		climb.tick(STEP)
	if flank.y >= start_y - 5.0:
		return "a side spawn did not walk up the hill"
	if flank.x <= start_x + 2.0:
		return "a left spawn did not walk inward"
	return ""


func _check_new_mobs(db: ContentDB) -> String:
	var banshee: EnemyData = db.enemies.get("banshee")
	var coffin: EnemyData = db.enemies.get("coffin_bearer")
	if banshee == null or coffin == null:
		return "banshee or coffin bearer data is missing"
	if not banshee.is_spirit or not banshee.floats:
		return "the banshee should be a floating spirit"
	if coffin.is_spirit or coffin.floats:
		return "the coffin bearer should walk and not count as a spirit"
	var sim := _fresh(db, 2)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	var player := sim.players[0]
	player.weapon_id = ""
	player.cooldown = 100.0
	var ghost := EnemyState.new()
	ghost.id = 4
	ghost.type_id = "banshee"
	ghost.x = player.x
	ghost.y = db.config.attack_line_y + 220.0
	ghost.hp = banshee.max_health
	ghost.phase_gap = STEP
	ghost.attacking = false
	sim.enemies = [ghost]
	sim.tick(STEP)
	if ghost.phase_left < 0.7:
		return "banshee did not phase out (left %.2f)" % ghost.phase_left
	if sim.nearest_enemy(player) != null:
		return "a phased banshee was still a target"
	var before := ghost.hp
	sim.hurt_enemy(ghost, 12.0, player.id, Vector2(ghost.x, ghost.y))
	if ghost.hp < before - 0.01:
		return "a phased banshee took damage"
	var shot := ProjectileState.new()
	shot.id = 1
	shot.owner_id = player.id
	shot.x = ghost.x
	shot.y = ghost.y - 20.0
	shot.vx = 0.0
	shot.vy = 200.0
	shot.damage = 20.0
	shot.origin_x = shot.x
	shot.origin_y = shot.y - 40.0
	shot.weapon_id = "starter_pistol"
	sim.projectiles = [shot]
	sim.tick(STEP)
	if ghost.hp < before - 0.01:
		return "a shot hit a phased banshee"
	sim.projectiles.clear()
	var steps := 0
	while ghost.phase_left > 0.0 and steps < 90:
		sim.tick(STEP)
		steps += 1
	if ghost.phase_left > 0.0:
		return "banshee phase did not end"
	if ghost.phase_gap < 4.0:
		return "banshee did not wait before phasing again"
	sim.hurt_enemy(ghost, 8.0, player.id, Vector2(ghost.x, ghost.y))
	if ghost.hp > before - 7.0:
		return "a solid banshee ignored a hit"
	sim.enemies.clear()
	sim.projectiles.clear()
	var screamer := EnemyState.new()
	screamer.id = 5
	screamer.type_id = "banshee"
	screamer.x = 1000.0
	screamer.y = db.config.attack_line_y
	screamer.hp = 40.0
	screamer.attacking = true
	screamer.attack_timer = STEP * 0.5
	screamer.slot_x = 1000.0
	screamer.phase_gap = 4.0
	sim.enemies = [screamer]
	player.weapon_id = ""
	player.cooldown = 100.0
	var weapon: WeaponData = db.weapons["starter_pistol"]
	var open_rate := sim.aimed_shots_per_second(player, weapon, screamer)
	sim.tick(STEP)
	if player.fire_slow_left < 1.5:
		return "a scream did not slow the defender's fire"
	var slowed := sim.aimed_shots_per_second(player, weapon, screamer)
	if absf(slowed - open_rate * 0.75) > 0.08:
		return "scream rate %.2f is not 75%% of %.2f" % [slowed, open_rate]
	screamer.attack_timer = STEP * 0.5
	sim.tick(STEP)
	if player.fire_slow_amount > 0.26:
		return "screams stacked the fire-rate slow"
	sim.enemies.clear()
	sim.projectiles.clear()
	player.weapon_id = ""
	var bearer := EnemyState.new()
	bearer.id = 6
	bearer.type_id = "coffin_bearer"
	bearer.x = 900.0
	bearer.y = db.config.attack_line_y + 80.0
	bearer.hp = 30.0
	bearer.attacking = false
	bearer.slot_x = 900.0
	sim.enemies = [bearer]
	sim.hurt_enemy(bearer, 40.0, player.id, Vector2(bearer.x, bearer.y))
	if player.stat_kills_coffin != 1:
		return "coffin kill was not counted"
	var before_size := sim.wave_size
	sim.tick(STEP)
	var spilled := 0
	for enemy in sim.enemies:
		if enemy.hp > 0.0 and (enemy.type_id == "fast_skeleton" or enemy.type_id == "crawler"):
			spilled += 1
	if spilled != 0:
		return "a downrange coffin kill spilled %d bodies" % spilled
	if sim.wave_size != before_size:
		return "a downrange coffin kill grew the wave"
	var shattered := false
	for event in sim.events:
		if str(event.get("kind", "")) == "coffin_shatter":
			shattered = true
	if not shattered:
		return "a downrange coffin kill did not shatter"
	return ""


func _check_seed_stats(sim: GameSimulation, seed_value: int) -> String:
	var credited := 0
	var shots := 0
	var hits := 0
	for player in sim.players:
		if player.stat_hits > player.stat_shots:
			return "seed %d player %d hits %d exceed shots %d" % [seed_value, player.id, player.stat_hits, player.stat_shots]
		var parts := player.stat_kills_regular + player.stat_kills_heavy + player.stat_kills_skeleton + player.stat_kills_banshee + player.stat_kills_coffin + player.stat_kills_troll + player.stat_kills_crawler + player.stat_kills_ghoul + player.stat_kills_brute + player.stat_kills_colossus + player.stat_kills_rindwalker
		if parts != player.stat_kills:
			return "seed %d player %d kill breakdown %d != %d" % [seed_value, player.id, parts, player.stat_kills]
		if player.stat_coins_earned - player.stat_coins_spent != player.coins:
			return "seed %d player %d coin ledger earned %d spent %d wallet %d" % [seed_value, player.id, player.stat_coins_earned, player.stat_coins_spent, player.coins]
		if player.stat_best_streak > player.stat_kills:
			return "seed %d streak %d exceeds kills %d" % [seed_value, player.stat_best_streak, player.stat_kills]
		credited += player.stat_kills
		shots += player.stat_shots
		hits += player.stat_hits
	if shots < hits:
		return "seed %d hits %d exceed shots %d" % [seed_value, hits, shots]
	if shots <= 0:
		return "seed %d recorded no shots" % seed_value
	if credited + sim.survivor_kills + sim.uncredited_kills != sim.kills:
		return "seed %d kill counters %d + %d survivor + %d burst != sim %d" % [seed_value, credited, sim.survivor_kills, sim.uncredited_kills, sim.kills]
	if sim.match_time <= 1.0:
		return "seed %d match time did not advance" % seed_value
	return ""


func _check_match_stats(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue = ["regular_zombie"]
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	var player := sim.players[0]
	if not player.owned_weapons.has("rifle"):
		player.owned_weapons.append("rifle")
	if not sim.command_equip(player.id, "rifle"):
		return "could not equip the rifle for the stats fixture"
	player.ammo = 5
	player.reload_left = 0.0
	player.cooldown = 0.0
	player.bloom = 0.0
	var regular := _plant(player.x, db.config.attack_line_y, 20.0)
	regular.id = 41
	var heavy := _plant(player.x + 12.0, db.config.attack_line_y, 20.0)
	heavy.id = 42
	heavy.type_id = "heavy_zombie"
	sim.enemies = [regular, heavy]
	var steps := 0
	while steps < 120 and (regular.hp > 0.0 or heavy.hp > 0.0 or player.stat_shots < 1):
		sim.tick(STEP)
		sim.consume_events()
		if player.stat_shots >= 1:
			player.cooldown = 30.0
		steps += 1
	if player.stat_shots != 1:
		return "pierce fixture fired %d shots" % player.stat_shots
	if player.stat_hits != 1:
		return "a pierce counted %d hits for one shot" % player.stat_hits
	if regular.hp > 0.0 or heavy.hp > 0.0:
		return "pierce shot left hp %.1f and %.1f" % [regular.hp, heavy.hp]
	if player.stat_kills != 2 or sim.kills != 2:
		return "pierce kills player %d sim %d" % [player.stat_kills, sim.kills]
	if player.stat_kills_regular != 1 or player.stat_kills_heavy != 1:
		return "breakdown regular %d heavy %d" % [player.stat_kills_regular, player.stat_kills_heavy]
	if int(player.stat_weapon_kills.get("rifle", 0)) != 2:
		return "rifle did not take both kills"
	if player.stat_best_streak != 2:
		return "streak %d after two kills" % player.stat_best_streak
	if player.stat_hits > player.stat_shots:
		return "hits exceed shots in the pierce fixture"
	if player.stat_damage < 40.0:
		return "damage dealt %.1f is below both hits" % player.stat_damage
	if player.stat_coins_earned != player.coins or player.stat_coins_spent != 0:
		return "coins earned %d spent %d wallet %d" % [player.stat_coins_earned, player.stat_coins_spent, player.coins]
	var spent_before := player.stat_coins_spent
	var earned_before := player.stat_coins_earned
	sim.phase = GameSimulation.Phase.SHOP
	player.coins = 200
	if not sim.command_buy_defense(player.id, "boards"):
		return "could not buy boards"
	if sim.defenses_bought != 1:
		return "defenses bought %d" % sim.defenses_bought
	if not sim.command_buy_survivor(player.id):
		return "could not buy a window survivor"
	if player.stat_coins_spent != spent_before + 36 + SurvivorLayout.PRICES[0]:
		return "coins spent %d after boards and a window" % player.stat_coins_spent
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue = ["regular_zombie"]
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.enemies.clear()
	sim.projectiles.clear()
	var foe := _plant(SurvivorLayout.feet_position(db.config, 0).x, db.config.spawn_y - 40.0, 1.0)
	foe.id = 61
	sim.enemies = [foe]
	player.cooldown = 50.0
	var kills_before := player.stat_kills
	var steps_left := 0
	while foe.hp > 0.0 and steps_left < 240:
		sim.tick(STEP)
		sim.consume_events()
		steps_left += 1
	if foe.hp > 0.0:
		return "the survivor shot never landed"
	if player.stat_kills != kills_before:
		return "a survivor kill was credited to the defender"
	if sim.survivor_kills != 1:
		return "survivor kills %d" % sim.survivor_kills
	if kills_before + sim.survivor_kills != sim.kills:
		return "kill counters %d + %d != sim %d" % [kills_before, sim.survivor_kills, sim.kills]
	if player.stat_coins_earned <= earned_before:
		return "the survivor kill did not pay the buyer"
	if player.stat_best_streak != 2:
		return "a survivor kill changed the best streak"
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.abilities = db.abilities
	sim.ability_upgrades = db.ability_upgrades
	player.ability_id = "flask"
	player.ability_charge = 40
	if not sim.command_cast(player.id):
		return "the flask cast did not count"
	if player.stat_abilities != 1:
		return "ability uses %d" % player.stat_abilities
	var snap := sim.snapshot()
	var saved_time := sim.match_time
	player.stat_kills = 0
	player.stat_shots = 0
	player.stat_hits = 9
	sim.survivor_kills = 0
	sim.defenses_bought = 0
	sim.match_time = 0.0
	sim.apply_snapshot(snap)
	var restored := sim.players[0]
	if restored.stat_kills != 2 or restored.stat_shots != 1 or restored.stat_hits != 1:
		return "snapshot dropped shot and kill counters"
	if restored.stat_kills_regular != 1 or int(restored.stat_weapon_kills.get("rifle", 0)) != 2:
		return "snapshot dropped the kill breakdown"
	if restored.stat_abilities != 1 or restored.stat_coins_spent != spent_before + 36 + SurvivorLayout.PRICES[0]:
		return "snapshot dropped ability uses or coins spent"
	if sim.survivor_kills != 1 or sim.defenses_bought != 1:
		return "snapshot dropped team stats"
	if absf(sim.match_time - saved_time) > 0.001:
		return "snapshot dropped match time"
	if restored.stat_hits > restored.stat_shots:
		return "restored hits exceed shots"
	if restored.stat_kills + sim.survivor_kills != sim.kills:
		return "restored kills do not match the sim"
	# A shot already in the air keeps the gun that fired it, even if the defender swaps.
	sim.phase = GameSimulation.Phase.COMBAT
	sim.enemies.clear()
	sim.projectiles.clear()
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	player = sim.players[0]
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = 8
	if not sim.command_swap(player.id) or player.weapon_id != "starter_pistol":
		return "could not draw the pistol before a credited swap"
	player.swap_left = 0.0
	player.cooldown = 0.0
	var far := _plant(player.x, db.config.spawn_y - 80.0, 20.0)
	far.id = 77
	sim.enemies = [far]
	sim.tick(STEP)
	sim.consume_events()
	if sim.projectiles.is_empty() or str(sim.projectiles[0].weapon_id) != "starter_pistol":
		return "the pistol did not stamp the shot that was still in flight"
	player.swap_left = 0.0
	player.cooldown = 0.0
	if not sim.command_swap(player.id) or player.weapon_id != "rifle":
		return "could not swap while a pistol shot was in flight"
	var guard := 0
	while far.hp > 0.0 and guard < 200:
		sim.tick(STEP)
		sim.consume_events()
		guard += 1
	if far.hp > 0.0:
		return "the in-flight pistol shot never landed"
	if int(player.stat_weapon_kills.get("starter_pistol", 0)) != 1:
		return "a swapped-away pistol shot was credited to %s" % player.favourite_weapon_id()
	if int(player.stat_weapon_kills.get("rifle", 0)) != 2:
		return "swapping moved a rifle kill onto another gun"
	if player.favourite_weapon_id() != "rifle":
		return "favourite gun became %s after one pistol kill" % player.favourite_weapon_id()
	return ""
func _note_gun_use(sim: GameSimulation) -> void:
	# Buys for the guns this seed actually took. Damage is recorded once in
	# _note_gun_share, from the per-player totals.
	for line in sim.purchase_log:
		if not str(line).begins_with("buy "):
			continue
		var bought := str(line).trim_prefix("buy ")
		if _gun_buys.has(bought):
			_gun_buys[bought] = int(_gun_buys[bought]) + 1


func _print_gun_use() -> void:
	var total := 0.0
	for id in _gun_damage.keys():
		total += float(_gun_damage[id])
	var parts: PackedStringArray = PackedStringArray()
	for id in ["starter_pistol", "rifle", "smg", "tesla", "censer", "pumpkin", "organ", "shotgun", "revolver", "blunderbuss", "crossbow"]:
		var dealt := float(_gun_damage[id])
		var share := 0.0 if total <= 0.0 else dealt / total * 100.0
		var buys := int(_gun_buys.get(id, 0))
		parts.append("%s dmg=%.0f share=%.1f%% buys=%d" % [id, dealt, share, buys])
	print("GUN USE ", " | ".join(parts))


func _check_batch2(db: ContentDB) -> String:
	var content := _check_batch2_content(db)
	if content != "":
		return content
	var rules := _check_batch2_rules(db)
	if rules != "":
		return rules
	return ""


func _check_batch2_content(db: ContentDB) -> String:
	var expected := {
		"censer": [12.0, 5.0, 60, 2.0, 80, 8, 5],
		"pumpkin": [150.0, 0.8, 3, 1.75, 90, 10, 6],
		"organ": [55.0, 1.0, 5, 2.5, 110, 14, 7],
	}
	for id in expected.keys():
		var data: WeaponData = db.weapons.get(id)
		if data == null:
			return "%s weapon missing" % id
		var row: Array = expected[id]
		if not is_equal_approx(data.damage, float(row[0])) or not is_equal_approx(data.shots_per_second, float(row[1])):
			return "%s damage or rate drifted" % id
		if data.magazine_size != int(row[2]) or not is_equal_approx(data.reload_seconds, float(row[3])):
			return "%s magazine or reload drifted" % id
		if data.shop_price != int(row[4]) or data.unlock_wave != int(row[5]) or data.slot != int(row[6]):
			return "%s price, unlock, or slot drifted" % id
		if data.respec_price != 25 or data.range_slowdown:
			return "%s respec or range slowdown drifted" % id
		if not WeaponPaths.has_paths(db.weapon_upgrades, id):
			return "%s paths did not load" % id
		if WeaponPaths.path_ids(db.weapon_upgrades, id).size() != 2:
			return "%s does not have two paths" % id
	if not is_equal_approx(db.weapons["censer"].max_range, 260.0):
		return "censer reach drifted"
	if not is_equal_approx(db.weapons["pumpkin"].damage, 150.0):
		return "pumpkin splash drifted"
	var tesla: WeaponData = db.weapons["tesla"]
	if tesla.damage != 52.0 or tesla.magazine_size != 5 or not is_equal_approx(tesla.reload_seconds, 3.5):
		return "tesla comparison stats drifted"
	return ""


func _check_batch2_rules(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	sim.phase = GameSimulation.Phase.SHOP
	sim.wave_index = 14
	var player := sim.players[0]
	player.coins = 800
	player.gun_offers = ["censer", "pumpkin", "organ", "rifle"]
	if not sim.command_buy_weapon(player.id, "censer") or player.weapon_id != "censer":
		return "censer did not unlock into a slot"
	if WeaponPaths.locked_path(player, "censer", sim.weapon_upgrades) == "":
		if not sim.grant_rank(player.id, "censer_a1_coals"):
			return "censer path rank did not grant"
	if sim.grant_rank(player.id, "censer_b1_haze"):
		return "censer granted a second path"
	if not sim.command_respec(player.id, "censer"):
		return "censer respec failed"
	if int(player.gun_ranks.get("censer_a1_coals", 0)) != 0:
		return "censer respec left the path"
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.ammo = 60
	var muzzle := sim.muzzle_position(player)
	var near := _foe(1, muzzle.x, sim.config.attack_line_y, 240.0)
	var far := _foe(2, muzzle.x, sim.config.spawn_y - 8.0, 240.0)
	if muzzle.distance_to(sim._body_center(near)) > HordeGuns.censer_reach(sim, player):
		return "the porch is outside the censer"
	if muzzle.distance_to(sim._body_center(far)) <= HordeGuns.censer_reach(sim, player):
		return "the spawn line is inside the censer"
	sim.enemies = [near, far]
	var fired := false
	for _i in 40:
		sim.tick(STEP)
		if player.stat_shots > 0:
			fired = true
			break
	if not fired or near.hp >= 240.0 or far.hp < 240.0:
		return "censer hit the wrong body (near %.1f far %.1f shots %d)" % [near.hp, far.hp, player.stat_shots]
	var burn: Dictionary = sim.horde_state["burn"].get(str(near.id), {})
	if not is_equal_approx(float(burn.get("dps", 0.0)), 4.0) or float(burn.get("t", 0.0)) < 1.0:
		return "censer burn was %s" % str(burn)
	if int(player.stat_weapon_kills.get("censer", 0)) != 0:
		return "censer credited a kill early"
	near.hp = 6.0
	for _i in 20:
		sim.tick(STEP)
		if near.hp <= 0.0:
			break
	if int(player.stat_weapon_kills.get("censer", 0)) != 1:
		return "censer kill was not credited"
	player.gun_ranks["censer_a4_holy"] = 1
	var holy := _foe(3, muzzle.x, sim.config.attack_line_y, 240.0)
	sim.enemies = [holy]
	player.ammo = 60
	player.reload_left = 0.0
	player.stat_shots = 0
	var holy_before := holy.hp
	for _i in 40:
		sim.tick(STEP)
		if player.stat_shots > 0:
			break
	if holy.hp >= holy_before:
		return "pillar of fire did not burn the locked target"
	sim.phase = GameSimulation.Phase.SHOP
	player.gun_offers = ["pumpkin"]
	player.coins = 200
	if not sim.command_buy_weapon(player.id, "pumpkin", 0) or player.weapon_id != "pumpkin":
		return "pumpkin did not replace a slot"
	sim.phase = GameSimulation.Phase.COMBAT
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.ammo = 3
	muzzle = sim.muzzle_position(player)
	var center := _foe(11, muzzle.x, muzzle.y + 460.0, 200.0)
	var beside := _foe(12, muzzle.x + 50.0, muzzle.y + 460.0, 200.0)
	var outside := _foe(13, muzzle.x + 180.0, muzzle.y + 460.0, 200.0)
	sim.enemies = [center, beside, outside]
	sim.tick(STEP)
	sim.tick(STEP)
	if center.hp < 200.0 or sim.horde_state["pumpkins"].is_empty():
		return "pumpkin burst before it landed"
	for _i in 70:
		sim.tick(STEP)
		if center.hp < 200.0:
			break
	if absf(200.0 - center.hp - 168.0) > 0.2 or absf(200.0 - beside.hp - 168.0) > 0.2 or outside.hp < 200.0:
		return "pumpkin splash was %.1f / %.1f / %.1f" % [200.0 - center.hp, 200.0 - beside.hp, 200.0 - outside.hp]
	if int(player.gun_ranks.get("pumpkin_a1_gourds", 0)) <= 0 and not sim.grant_rank(player.id, "pumpkin_a1_gourds"):
		return "bigger gourds did not grant"
	player.cooldown = 0.0
	player.ammo = 3
	var bigger := _foe(14, muzzle.x, muzzle.y + 460.0, 200.0)
	sim.enemies = [bigger]
	for _i in 80:
		sim.tick(STEP)
		if bigger.hp < 200.0:
			break
	if absf(200.0 - bigger.hp - 168.0) > 0.2:
		return "bigger gourds dealt %.2f" % (200.0 - bigger.hp)
	sim.phase = GameSimulation.Phase.SHOP
	player.gun_offers = ["organ"]
	player.coins = 200
	if not sim.command_buy_weapon(player.id, "organ", 0) or player.weapon_id != "organ":
		return "organ did not replace a slot"
	sim.phase = GameSimulation.Phase.COMBAT
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.ammo = 5
	muzzle = sim.muzzle_position(player)
	var front := _foe(21, muzzle.x, muzzle.y + 420.0, 200.0)
	var y0 := front.y
	var wide := _foe(22, muzzle.x + 220.0, muzzle.y + 420.0, 200.0)
	sim.enemies = [front, wide]
	sim.tick(STEP)
	if absf(200.0 - front.hp - 61.6) > 0.3 or wide.hp < 200.0:
		return "organ wave was %.1f and the miss was %.1f" % [200.0 - front.hp, 200.0 - wide.hp]
	if absf(front.y - y0 - 36.0) > 0.6:
		return "organ push was %.1f" % (front.y - y0)
	player.gun_ranks["organ_a2_bass"] = 1
	player.cooldown = 0.0
	player.ammo = 5
	var bass := _foe(23, muzzle.x, muzzle.y + 420.0, 200.0)
	var bass_y := bass.y
	sim.enemies = [bass]
	sim.tick(STEP)
	if absf(bass.y - bass_y - 52.0) > 0.6:
		return "deep bass push was %.1f" % (bass.y - bass_y)
	player.gun_ranks["organ_b3_dance"] = 1
	player.cooldown = 0.0
	player.ammo = 5
	var skeleton := _foe(24, muzzle.x, muzzle.y + 420.0, 200.0)
	skeleton.type_id = "fast_skeleton"
	sim.enemies = [skeleton]
	sim.tick(STEP)
	if skeleton.stun_left < 0.7 or not HordeGuns.dancing(sim, skeleton):
		return "dancing dead missed the skeleton a coffin releases"
	var early := _fresh(db, 2)
	early.wave_index = 4
	if early._gun_offerable(early.players[0], db.weapons["censer"]):
		return "censer was offerable before its wave"
	early.wave_index = 9
	if not early._gun_offerable(early.players[0], db.weapons["censer"]):
		return "censer was locked on wave 10"
	if not early._gun_offerable(early.players[0], db.weapons["pumpkin"]):
		return "pumpkin was locked on wave 10"
	if early._gun_offerable(early.players[0], db.weapons["organ"]):
		return "organ was offerable before wave 14"
	return ""


func _foe(id: int, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = "regular_zombie"
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	foe.attacking = true
	foe.attack_timer = 30.0
	return foe


func _check_tesla(db: ContentDB) -> String:
	if not db.weapons.has("tesla"):
		return "tesla weapon missing"
	var weapon: WeaponData = db.weapons["tesla"]
	var saved_spread := weapon.spread_degrees
	var saved_far := weapon.spread_far_degrees
	var message := _check_tesla_rules(db, weapon)
	weapon.spread_degrees = saved_spread
	weapon.spread_far_degrees = saved_far
	return message


func _check_tesla_rules(db: ContentDB, weapon: WeaponData) -> String:
	if weapon.shop_price != 100 or weapon.unlock_wave != 12 or weapon.respec_price != 25:
		return "tesla price, unlock, or respec drifted"
	if weapon.range_slowdown:
		return "tesla should keep its close fire rate at range"
	if not is_equal_approx(weapon.damage, 52.0) or not is_equal_approx(weapon.shots_per_second, 2.0):
		return "tesla damage or fire rate drifted"
	if weapon.magazine_size != 5 or not is_equal_approx(weapon.reload_seconds, 3.5) or not is_equal_approx(weapon.idle_reload_seconds, 3.2):
		return "tesla magazine or recharge drifted"
	if weapon.slot != 4:
		return "tesla should sort after the SMG"
	for id in ["tesla_a1_welder", "tesla_a2_capacitor", "tesla_a3_fork_conductive", "tesla_a4_super", "tesla_b1_hair", "tesla_b2_ball", "tesla_b3_frank", "tesla_b4_alive"]:
		if not db.weapon_upgrades.has(id):
			return "missing upgrade %s" % id
	if not WeaponPaths.has_paths(db.weapon_upgrades, "tesla"):
		return "tesla paths did not load"
	if not WeaponPaths.has_paths(db.weapon_upgrades, "rifle"):
		return "rifle paths did not load"
	var shop := _fresh(db, 4)
	shop.phase = GameSimulation.Phase.SHOP
	var buyer := shop.players[0]
	buyer.coins = 500
	buyer.gun_offers = ["rifle", "smg", "tesla"]
	shop.wave_index = 9
	if shop.command_buy_weapon(buyer.id, "tesla"):
		return "tesla sold at the wave 10 shop"
	shop.wave_index = 10
	if shop.weapon_unlocked(weapon):
		return "tesla unlocked before wave 12"
	shop.wave_index = 11
	if not shop.weapon_unlocked(weapon):
		return "tesla stayed locked on wave 12"
	shop.wave_index = 14
	if not shop.command_buy_weapon(buyer.id, "tesla") or buyer.weapon_id != "tesla":
		return "tesla did not unlock at the wave 15 shop"
	if buyer.loadout.find("tesla") < 0:
		return "tesla did not land in an empty slot"
	var full := _fresh(db, 5)
	full.phase = GameSimulation.Phase.SHOP
	full.wave_index = 14
	var holder := full.players[0]
	holder.coins = 500
	holder.gun_offers = ["rifle", "smg", "tesla"]
	if not full.command_buy_weapon(holder.id, "rifle") or not full.command_buy_weapon(holder.id, "smg", 0):
		return "could not fill both gun slots"
	if full.command_buy_weapon(holder.id, "tesla"):
		return "tesla bought while both slots were full"
	if not full.command_buy_weapon(holder.id, "tesla", 1) or holder.loadout[1] != "tesla":
		return "replace slot did not take the tesla"
	if WeaponPaths.locked_path(buyer, "tesla", shop.weapon_upgrades) == "":
		if shop.grant_rank(buyer.id, "tesla_a2_capacitor"):
			return "capacitor skipped rank 1"
		if not shop.grant_rank(buyer.id, "tesla_a1_welder"):
			return "could not grant Arc Welder"
	elif shop.grant_rank(buyer.id, "tesla_a2_capacitor") == false and int(buyer.gun_ranks.get("tesla_a1_welder", 0)) <= 0:
		return "field training did not grant Arc Welder"
	if WeaponPaths.locked_path(buyer, "tesla", shop.weapon_upgrades) != "overcharge":
		return "rank 1 did not lock Overcharge"
	if shop.grant_rank(buyer.id, "tesla_b1_hair"):
		return "Mad Science stayed open after Overcharge"
	var before := buyer.coins
	buyer.coins = 20
	if shop.command_respec(buyer.id, "tesla"):
		return "respec succeeded without the 25 coin price"
	buyer.coins = before
	if not shop.command_respec(buyer.id, "tesla"):
		return "respec failed"
	if buyer.coins != before - 25:
		return "respec cost was %d, wanted %d" % [buyer.coins, before - 25]
	if WeaponPaths.locked_path(buyer, "tesla", shop.weapon_upgrades) != "":
		return "respec left a path lock"
	if not shop.grant_rank(buyer.id, "tesla_b1_hair"):
		return "could not grant the other path after respec"
	if shop.grant_rank(buyer.id, "tesla_a1_welder"):
		return "Overcharge stayed open after Mad Science"
	if not shop.command_respec(buyer.id, "tesla"):
		return "could not respec back to Overcharge"
	if not shop.grant_rank(buyer.id, "tesla_a1_welder"):
		return "could not regrant Arc Welder"
	if not shop.grant_rank(buyer.id, "tesla_a2_capacitor"):
		return "could not grant Capacitor Dump"
	if shop.grant_rank(buyer.id, "tesla_a4_super"):
		return "Superconductor skipped rank 3"
	if not shop.grant_rank(buyer.id, "tesla_a3_fork_conductive"):
		return "could not grant Conductive"
	if not shop.grant_rank(buyer.id, "tesla_a4_super"):
		return "masterwork rank stayed locked after Conductive"
	before = buyer.coins
	if not shop.command_respec(buyer.id, "tesla"):
		return "could not respec a finished path"
	var refund := RunRules.masterwork_price("tesla", maxi(buyer.masterworks_forged, 0)) / 2
	if buyer.coins != before - 25 + refund:
		return "full respec cost was %d, wanted %d" % [buyer.coins, before - 25 + refund]
	var ai := _fresh(db, 2)
	ai.phase = GameSimulation.Phase.SHOP
	ai.wave_index = 13
	ai.house_hp = ai.house_max()
	var pilot := ai.players[0]
	pilot.coins = 400
	pilot.owned_weapons = ["starter_pistol", "rifle", "smg"]
	pilot.gun_offers = ["tesla", "starter_pistol"]
	if ShopAI._buy_tesla(ai, pilot):
		return "shop AI bought the tesla before the wave 15 shop"
	ai.wave_index = 14
	if not ShopAI._buy_tesla(ai, pilot) or not pilot.owned_weapons.has("tesla"):
		return "shop AI refused the tesla at the wave 15 shop"
	if ShopAI._buy_tesla(ai, pilot):
		return "shop AI bought a tesla path from the shop"
	if WeaponPaths.locked_path(pilot, "tesla", ai.weapon_upgrades) == "":
		return "field training did not lock a tesla path at the wave 15 shop"
	var chain := _check_tesla_arcs(db, weapon)
	if chain != "":
		return chain
	return ""


func _check_tesla_arcs(db: ContentDB, weapon: WeaponData) -> String:
	weapon.spread_degrees = 0.0
	weapon.spread_far_degrees = 0.0
	var sim := _fresh(db, 1)
	var player := _arm_tesla(sim)
	var muzzle := sim.muzzle_position(player)
	var foes: Array[EnemyState] = []
	for i in 3:
		foes.append(_tesla_foe(i + 1, muzzle.x, 740.0 + 100.0 * float(i), "regular_zombie", 100.0))
	foes.append(_tesla_foe(4, muzzle.x + 460.0, 740.0, "regular_zombie", 100.0))
	var spare := _tesla_foe(5, muzzle.x + 8.0, 790.0, "regular_zombie", 100.0)
	foes.append(spare)
	sim.enemies = foes
	var hop_a := sim._body_center(foes[0]).distance_to(sim._body_center(foes[1]))
	var hop_b := sim._body_center(foes[1]).distance_to(sim._body_center(foes[2]))
	var span := sim._body_center(foes[0]).distance_to(sim._body_center(foes[2]))
	if hop_a > TeslaGun.CHAIN_RANGE or hop_b > TeslaGun.CHAIN_RANGE or span <= TeslaGun.CHAIN_RANGE:
		return "chain fixture distances are %.1f %.1f %.1f" % [hop_a, hop_b, span]
	TeslaGun.spare(sim, spare.id)
	var ammo := player.ammo
	TeslaGun._fire_arc(sim, player, weapon, foes[0], 0.0, false)
	if player.ammo != ammo - 1:
		return "an arc did not spend 1 charge"
	var hits := _tesla_hits(sim)
	var base := weapon.damage
	if not _tesla_near(float(hits.get(1, -1.0)), base * TeslaGun.FALLOFF[0]):
		return "first target took %.2f, wanted %.1f" % [float(hits.get(1, -1.0)), base]
	if not _tesla_near(float(hits.get(2, -1.0)), base * TeslaGun.FALLOFF[1]):
		return "second chain took %.2f, wanted %.1f" % [float(hits.get(2, -1.0)), base * TeslaGun.FALLOFF[1]]
	if not _tesla_near(float(hits.get(3, -1.0)), base * TeslaGun.FALLOFF[2]):
		return "third chain took %.2f, wanted %.1f" % [float(hits.get(3, -1.0)), base * TeslaGun.FALLOFF[2]]
	if hits.has(4) or hits.has(5) or spare.hp < 99.0:
		return "a far body or a friendly took a chain hit"
	var arc_event := _tesla_event(sim, "tesla_arc")
	if arc_event.is_empty() or int(arc_event.get("hits", 0)) != 3:
		return "arc event did not report 3 hits"
	if str(arc_event.get("sound", "")) != "zap":
		return "a normal arc did not zap"
	var frames: Array = arc_event.get("frames", [])
	if frames.size() != TeslaGun.BOLT_VARIANTS:
		return "bolt frames were not baked into the event"
	_tesla_clean(sim, player)
	TeslaGun.spare(sim, spare.id)
	player.gun_ranks["tesla_a1_welder"] = 1
	for foe in foes:
		foe.hp = 100.0
	var fourth := _tesla_foe(6, muzzle.x, 740.0 + 300.0, "regular_zombie", 100.0)
	sim.enemies.append(fourth)
	TeslaGun._fire_arc(sim, player, weapon, foes[0], 0.0, false)
	hits = _tesla_hits(sim)
	if not hits.has(6) or not _tesla_near(float(hits.get(6, -1.0)), weapon.damage * TeslaGun.FALLOFF[3]):
		return "Arc Welder did not add the fourth hop (%.2f)" % float(hits.get(6, -1.0))
	_tesla_clean(sim, player)
	sim.enemies = [_tesla_foe(1, muzzle.x, 760.0, "regular_zombie", 100.0)]
	player.gun_ranks["tesla_a3_fork_conductive"] = 1
	TeslaGun._fire_arc(sim, player, weapon, sim.enemies[0], 0.0, false)
	hits = _tesla_hits(sim)
	if not _tesla_near(float(hits.get(1, -1.0)), weapon.damage * 1.08):
		return "conductive zap took %.2f, wanted %.1f" % [float(hits.get(1, -1.0)), weapon.damage * 1.08]
	var marked: EnemyState = sim.enemies[0]
	var before_hp := marked.hp
	sim.hurt_enemy(marked, 10.0, player.id, sim._body_center(marked))
	if not _tesla_near(before_hp - marked.hp, 10.8):
		return "conductive follow-up was %.2f, wanted 10.8" % (before_hp - marked.hp)
	_tesla_clean(sim, player)
	var heavy := _tesla_foe(1, muzzle.x, 760.0, "heavy_zombie", 200.0)
	sim.enemies = [heavy]
	player.gun_ranks["tesla_b1_hair"] = 1
	TeslaGun._fire_arc(sim, player, weapon, heavy, 0.0, false)
	if heavy.stun_left < 0.4 - 0.001:
		return "Grounded stun was %.2f" % heavy.stun_left
	_tesla_clean(sim, player)
	var hairy := _tesla_foe(1, muzzle.x, 760.0, "regular_zombie", 100.0)
	sim.enemies = [hairy]
	player.gun_ranks["tesla_b1_hair"] = 1
	TeslaGun._fire_arc(sim, player, weapon, hairy, 0.0, false)
	if TeslaGun.frazzle_left(sim, hairy) < 0.19 or hairy.stun_left < 0.19:
		return "Static Hair did not pause the target"
	_tesla_clean(sim, player)
	var dumped := _tesla_foe(1, muzzle.x, 760.0, "regular_zombie", 200.0)
	var close := _tesla_foe(2, muzzle.x, 850.0, "regular_zombie", 200.0)
	var outside := _tesla_foe(3, muzzle.x, 1100.0, "regular_zombie", 200.0)
	sim.enemies = [dumped, close, outside]
	player.gun_ranks["tesla_a2_capacitor"] = 1
	player.ammo = weapon.magazine_size
	TeslaGun._fire_arc(sim, player, weapon, dumped, 1.0, true)
	hits = _tesla_hits(sim)
	var dumped_hit := weapon.damage * TeslaGun.DUMP_MULT
	if not _tesla_near(float(hits.get(1, -1.0)), dumped_hit):
		return "dump hit was %.2f, wanted %.1f" % [float(hits.get(1, -1.0)), dumped_hit]
	if not _tesla_near(float(hits.get(2, -1.0)), dumped_hit * TeslaGun.DUMP_HOP):
		return "dump chain was %.2f, wanted %.1f" % [float(hits.get(2, -1.0)), dumped_hit * TeslaGun.DUMP_HOP]
	if hits.has(3) or player.ammo != weapon.magazine_size - TeslaGun.DUMP_COST:
		return "dump hit the outer body or spent the wrong charge"
	if not bool(_tesla_event(sim, "tesla_arc").get("thick", false)):
		return "dump bolt was not marked thick"
	_tesla_clean(sim, player)
	var crowd: Array[EnemyState] = []
	for i in 6:
		crowd.append(_tesla_foe(20 + i, muzzle.x, 700.0 + float(i) * 80.0, "regular_zombie", 80.0))
	sim.enemies = crowd
	player.gun_ranks["tesla_a4_super"] = 1
	TeslaGun.set_arcs(sim, player.id, TeslaGun.OVERLOAD_EVERY - 1)
	TeslaGun._fire_arc(sim, player, weapon, crowd[0], 0.0, false)
	if int(TeslaGun.snapshot(sim)["arcs"].get(str(player.id), 0)) != TeslaGun.OVERLOAD_EVERY:
		return "overload counter did not land on arc %d" % TeslaGun.OVERLOAD_EVERY
	var overloaded: Dictionary = _tesla_event(sim, "tesla_arc")
	if not bool(overloaded.get("overload", false)) or str(overloaded.get("sound", "")) != "thunder":
		return "the overload arc did not overload"
	hits = _tesla_hits(sim)
	if hits.size() != 6:
		return "overload reached %d of 6 clustered enemies" % hits.size()
	for id in hits.keys():
		if not _tesla_near(float(hits[id]), weapon.damage):
			return "overload falloff still dropped (enemy %s took %.2f)" % [str(id), float(hits[id])]
	_tesla_clean(sim, player)
	sim.enemies = [_tesla_foe(1, muzzle.x, 780.0, "regular_zombie", 100.0)]
	player.gun_ranks["tesla_b2_ball"] = 1
	TeslaGun.set_arcs(sim, player.id, TeslaGun.BALL_EVERY - 1)
	TeslaGun._fire_arc(sim, player, weapon, sim.enemies[0], 0.0, false)
	if TeslaGun.balls(sim).size() != 1:
		return "arc %d did not leave ball lightning" % TeslaGun.BALL_EVERY
	var snap := TeslaGun.snapshot(sim)
	var copy := _fresh(db, 1)
	TeslaGun.apply(copy, snap)
	if TeslaGun.balls(copy).size() != 1:
		return "snapshot dropped the ball"
	_tesla_clean(sim, player)
	var home := _tesla_foe(1, muzzle.x, 560.0, "regular_zombie", 200.0)
	var neighbor := _tesla_foe(2, muzzle.x + 28.0, 590.0, "regular_zombie", 200.0)
	var distant := _tesla_foe(3, muzzle.x, 980.0, "regular_zombie", 200.0)
	sim.enemies = [distant, home, neighbor]
	player.gun_ranks["tesla_b4_alive"] = 1
	TeslaGun.on_recharged(sim, player, weapon)
	hits = _tesla_hits(sim)
	if not _tesla_near(float(hits.get(1, -1.0)), 60.0) or not _tesla_near(float(hits.get(2, -1.0)), 60.0):
		return "It's Alive missed the house or the neighbor"
	if hits.has(3) or str(_tesla_event(sim, "tesla_sky").get("sound", "")) != "thunder":
		return "It's Alive hit a far body or skipped the thunder"
	player.gun_ranks.clear()
	player.gun_ranks["tesla_b3_frank"] = 1
	var raised := 0
	for i in 50:
		var corpse := _tesla_foe(100 + i, muzzle.x, 800.0, "regular_zombie", 0.0)
		TeslaGun._state(sim)["arc_owner"] = player.id
		TeslaGun.on_kill(sim, corpse, player.id)
		raised = TeslaGun.pals(sim).size()
	if raised < 4 or raised > 20:
		return "Frankenstein raised %d of 50, wanted about 20 percent" % raised
	var pal: Dictionary = TeslaGun.pals(sim)[0]
	if float(pal.get("life", 0.0)) < 2.9:
		return "Frankenstein life drifted"
	_tesla_clean(sim, player)
	var victim := _tesla_foe(1, muzzle.x, 780.0, "regular_zombie", 10.0)
	sim.enemies = [victim]
	TeslaGun._fire_arc(sim, player, weapon, victim, 0.0, false)
	if victim.hp > 0.0 or int(player.stat_weapon_kills.get("tesla", 0)) != 1:
		return "tesla kill was not credited to the coil"
	return ""


func _tesla_clean(sim: GameSimulation, player: PlayerState) -> void:
	TeslaGun.reset(sim)
	StatusRules.reset(sim)
	player.gun_ranks.clear()
	player.ammo = 5
	player.cooldown = 0.0
	sim.events.clear()


func _arm_tesla(sim: GameSimulation) -> PlayerState:
	var player := sim.players[0]
	player.owned_weapons = ["starter_pistol", "tesla"]
	player.ammo_by_gun["tesla"] = 5
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	sim.command_equip(player.id, "tesla")
	player.ammo = 5
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.bloom = 0.0
	return player


func _tesla_foe(id: int, x: float, y: float, type_id: String, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	return foe


func _tesla_hits(sim: GameSimulation) -> Dictionary:
	var out := {}
	for event in sim.events:
		if str(event.get("kind", "")) != "hit":
			continue
		var id := int(event.get("enemy_id", -1))
		out[id] = float(out.get(id, 0.0)) + float(event.get("amount", 0.0))
	return out


func _tesla_event(sim: GameSimulation, kind: String) -> Dictionary:
	for event in sim.events:
		if str(event.get("kind", "")) == kind:
			return event
	return {}


func _tesla_near(got: float, want: float) -> bool:
	return absf(got - want) < 0.2


func _note_gun_share(sim: GameSimulation) -> void:
	for player in sim.players:
		for weapon_id in player.stat_weapon_damage.keys():
			_gun_damage[str(weapon_id)] = float(_gun_damage.get(weapon_id, 0.0)) + float(player.stat_weapon_damage[weapon_id])


func _print_gun_share() -> void:
	var total := 0.0
	for weapon_id in _gun_damage.keys():
		total += float(_gun_damage[weapon_id])
	var ids: Array[String] = ["starter_pistol", "rifle", "smg", "tesla", "censer", "pumpkin", "organ", "shotgun", "revolver", "blunderbuss", "crossbow"]
	var parts: PackedStringArray = PackedStringArray()
	for id in ids:
		var bought := int(_gun_buys.get(id, 0))
		var dealt := float(_gun_damage.get(id, 0.0))
		var share := 0.0
		if total > 0.0:
			share = 100.0 * dealt / total
		parts.append("%s buys=%d dmg=%.0f (%.1f%%)" % [id, bought, dealt, share])
	print("GUN SHARE ", " | ".join(parts))


func _check_batch_guns(db: ContentDB) -> String:
	var shotgun: WeaponData = db.weapons.get("shotgun")
	var revolver: WeaponData = db.weapons.get("revolver")
	var blunder: WeaponData = db.weapons.get("blunderbuss")
	var crossbow: WeaponData = db.weapons.get("crossbow")
	if shotgun == null or revolver == null or blunder == null or crossbow == null:
		return "a batch gun resource did not load"
	if shotgun.shop_price != 55 or shotgun.unlock_wave != 3 or shotgun.magazine_size != 2 or shotgun.respec_price != 25:
		return "shotgun price, unlock, magazine, or respec drifted"
	if not is_equal_approx(shotgun.damage, 20.0) or not is_equal_approx(shotgun.shots_per_second, 0.9):
		return "shotgun damage or rate drifted"
	if not is_equal_approx(shotgun.spread_degrees, 8.0) or not is_equal_approx(shotgun.spread_far_degrees, 16.0):
		return "shotgun cone drifted"
	if shotgun.max_range < 1800.0:
		return "shotgun still drops before the far hill"
	if shotgun.spread_far_degrees < shotgun.spread_degrees + 6.0:
		return "shotgun far fan is not wide enough to miss down the hill"
	if shotgun.range_slowdown:
		return "shotgun should not slow down at range"
	if revolver.shop_price != 60 or revolver.unlock_wave != 4 or revolver.magazine_size != 6:
		return "revolver price, unlock, or cylinder drifted"
	if not is_equal_approx(revolver.damage, 54.0) or not is_equal_approx(revolver.shots_per_second, 1.6):
		return "revolver damage or rate drifted"
	if not is_equal_approx(revolver.reload_seconds, 2.2) or not is_equal_approx(revolver.far_rate_scale, 0.8125):
		return "revolver reload or far rate drifted"
	if blunder.shop_price != 65 or blunder.unlock_wave != 5 or blunder.magazine_size != 1:
		return "blunderbuss price, unlock, or shell drifted"
	if not is_equal_approx(blunder.damage, 64.0) or not is_equal_approx(blunder.shots_per_second, 0.7):
		return "blunderbuss damage or rate drifted"
	if blunder.max_range < 1800.0 or not is_equal_approx(blunder.spread_degrees, 18.0):
		return "blunderbuss card range or cone drifted"
	if blunder.spread_far_degrees < blunder.spread_degrees + 6.0:
		return "blunderbuss far cone should open past the close cone"
	if crossbow.shop_price != 70 or crossbow.unlock_wave != 6 or crossbow.magazine_size != 1 or crossbow.base_pierce != 2:
		return "crossbow price, unlock, magazine, or pierce drifted"
	if not is_equal_approx(crossbow.damage, 150.0) or not is_equal_approx(crossbow.shots_per_second, 0.6) or not is_equal_approx(crossbow.reload_seconds, 1.6):
		return "crossbow damage, rate, or reload drifted"
	for weapon_id in ["shotgun", "revolver", "blunderbuss", "crossbow"]:
		var paths := {}
		var count := 0
		var wanted := 10 if weapon_id == "shotgun" or weapon_id == "crossbow" else 8
		var rank_count := 5 if wanted == 10 else 4
		for upgrade in db.weapon_upgrades.values():
			var data: WeaponUpgradeData = upgrade
			if data.weapon_id != weapon_id:
				continue
			count += 1
			paths[data.path_id] = int(paths.get(data.path_id, 0)) + 1
		if count != wanted:
			return "%s has %d upgrades, wanted %d" % [weapon_id, count, wanted]
		if paths.size() != 2:
			return "%s has %d paths, wanted 2" % [weapon_id, paths.size()]
		for ranks in paths.values():
			if int(ranks) != rank_count:
				return "%s path is not %d ranks" % [weapon_id, rank_count]
	var gate := _fresh(db, 1)
	var buyer := gate.players[0]
	gate.wave_index = 1
	if gate._gun_offerable(buyer, shotgun):
		return "shotgun was offered before wave 3"
	gate.wave_index = 2
	if not gate._gun_offerable(buyer, shotgun):
		return "shotgun stayed locked on its unlock wave"
	gate.wave_index = 4
	if gate._gun_offerable(buyer, crossbow) or gate._gun_offerable(buyer, db.weapons["tesla"]):
		return "a locked gun was offerable at the wave 5 shop"
	var shop := _fresh(db, 4)
	shop.phase = GameSimulation.Phase.SHOP
	shop.wave_index = 4
	var owner := shop.players[0]
	owner.coins = 400
	owner.gun_offers = ["shotgun", "revolver", "blunderbuss", "crossbow"]
	if not shop.command_buy_weapon(owner.id, "shotgun", 0):
		return "could not buy the shotgun"
	if not shop.grant_rank(owner.id, "shotgun_a1_buck"):
		return "could not buy Buckshot"
	if shop.grant_rank(owner.id, "shotgun_b1_wide"):
		return "Wide Load sold after Breacher locked the path"
	if not shop.command_respec(owner.id, "shotgun"):
		return "shotgun respec failed"
	if WeaponPaths.locked_path(owner, "shotgun", shop.weapon_upgrades) != "":
		return "respec left the shotgun path locked"
	if not shop.grant_rank(owner.id, "shotgun_b1_wide"):
		return "Wide Load would not buy after respec"
	var sim := _fresh(db, 8)
	sim.phase = GameSimulation.Phase.COMBAT
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	player.owned_weapons = ["starter_pistol", "shotgun"]
	player.loadout = ["starter_pistol", "shotgun"]
	if not sim.command_equip(player.id, "shotgun"):
		return "could not equip the shotgun"
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.ammo = 2
	var muzzle := sim.muzzle_position(player)
	sim.enemies = _batch_line(muzzle, 1, 200.0)
	sim.tick(STEP)
	if _count_kind(sim, "shotgun") != 7:
		return "shotgun fired %d pellets, wanted 7" % _count_kind(sim, "shotgun")
	if player.stat_shots != 7:
		return "shotgun counted %d shots, wanted 7 pellets" % player.stat_shots
	var snap := sim.snapshot()
	sim.projectiles.clear()
	sim.apply_snapshot(snap)
	if _count_kind(sim, "shotgun") != 7:
		return "snapshot dropped shotgun pellets"
	player = sim.players[0]
	player.gun_ranks["shotgun_b1_wide"] = 1
	player.gun_ranks["shotgun_b2_pellets"] = 1
	player.cooldown = 0.0
	player.ammo = 2
	sim.projectiles.clear()
	sim.tick(STEP)
	if _count_kind(sim, "shotgun") != 9:
		return "Extra Pellets fired %d, wanted 9" % _count_kind(sim, "shotgun")
	player.owned_weapons.append("revolver")
	player.loadout = ["revolver", "shotgun"]
	player.gun_ranks["revolver_a4_sixth"] = 1
	if not sim.command_equip(player.id, "revolver"):
		return "could not equip the revolver"
	player = sim.players[0]
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.ammo = 6
	sim.projectiles.clear()
	sim.enemies = _batch_line(sim.muzzle_position(player), 1, 500.0)
	sim.enemies[0].type_id = "banshee"
	var spirit := sim.enemies[0]
	var before_sixth := spirit.hp
	var fifth_dealt := 0.0
	for n in 6:
		player.cooldown = 0.0
		player.ammo = 6 - n
		sim.projectiles.clear()
		var hp_before := spirit.hp
		sim.tick(STEP)
		for _i in 90:
			if sim.projectiles.is_empty():
				break
			sim.tick(STEP)
		if n == 4:
			fifth_dealt = hp_before - spirit.hp
		if n == 5:
			before_sixth = hp_before
	var sixth_dealt := before_sixth - spirit.hp
	if sixth_dealt <= fifth_dealt:
		return "silver duel sixth shot %.1f did not beat the fifth %.1f" % [sixth_dealt, fifth_dealt]
	if spirit.hp >= 500.0:
		return "silver duel did not damage the banshee"
	player.owned_weapons.append("blunderbuss")
	player.loadout = ["blunderbuss", "shotgun"]
	if not sim.command_equip(player.id, "blunderbuss"):
		return "could not equip the blunderbuss"
	player = sim.players[0]
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = 1
	player.stat_shots = 0
	player.stat_hits = 0
	sim.projectiles.clear()
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var blast := sim.muzzle_position(player)
	var near := _batch_line(blast, 2, 80.0)
	for foe in near:
		foe.y = sim.config.attack_line_y + 30.0
		foe.hp = 80.0
	var far := EnemyState.new()
	far.id = 90
	far.type_id = "regular_zombie"
	far.x = blast.x
	far.y = sim.config.spawn_y - 20.0
	far.hp = 80.0
	far.slot_x = far.x
	near.append(far)
	sim.enemies = near
	sim.tick(STEP)
	var stunned := 0
	var close_hurt := 0.0
	for foe in sim.enemies:
		if foe.id == 90:
			if foe.hp >= 80.0:
				return "the salt blast did not reach the bottom of the hill"
			if 80.0 - foe.hp >= blunder.damage - 4.0:
				return "far salt still hit for close damage (%.1f)" % (80.0 - foe.hp)
			continue
		if foe.stun_left > 0.0 and foe.hp < 80.0:
			stunned += 1
			close_hurt = maxf(close_hurt, 80.0 - foe.hp)
	if stunned != 2:
		return "salt blast staggered %d enemies, wanted 2" % stunned
	if close_hurt < blunder.damage - 4.0:
		return "close salt damage %.1f should stay full" % close_hurt
	if player.stat_shots != 1 or player.stat_hits != 1:
		return "salt blast counted shots=%d hits=%d" % [player.stat_shots, player.stat_hits]
	player.owned_weapons.append("crossbow")
	player.loadout = ["crossbow", "shotgun"]
	player.gun_ranks["crossbow_b2_volatile"] = 1
	if not sim.command_equip(player.id, "crossbow"):
		return "could not equip the crossbow"
	player = sim.players[0]
	player.swap_left = 0.0
	player.cooldown = 0.0
	player.ammo = 1
	sim.projectiles.clear()
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var mouth := sim.muzzle_position(player)
	sim.enemies = _batch_line(mouth, 1, 500.0)
	var neighbor := EnemyState.new()
	neighbor.id = 91
	neighbor.type_id = "regular_zombie"
	neighbor.x = sim.enemies[0].x + 60.0
	neighbor.y = sim.enemies[0].y
	neighbor.hp = 500.0
	neighbor.slot_x = neighbor.x
	sim.enemies.append(neighbor)
	sim.tick(STEP)
	if _count_kind(sim, "crossbow") != 1:
		return "crossbow did not loose a stake"
	for _i in 120:
		if sim.projectiles.is_empty():
			break
		sim.tick(STEP)
	if neighbor.hp >= 500.0 - 1.0:
		return "volatile bolt did not splash the neighbor (hp %.1f)" % neighbor.hp
	return ""


func _check_shotgun_range(db: ContentDB) -> String:
	var shotgun: WeaponData = db.weapons["shotgun"]
	var close_cone := Gunfire.cone_degrees(shotgun, 0.0, 0.0, 0.0, 0.0)
	var far_cone := Gunfire.cone_degrees(shotgun, 0.0, 0.0, 0.0, 1.0)
	if far_cone < close_cone + 6.0:
		return "shotgun far cone %.2f is not clearly wider than close %.2f" % [far_cone, close_cone]
	var close_scale := BatchGuns.falloff_scale(400.0, BatchGuns.PELLET_FULL, BatchGuns.PELLET_FALL, BatchGuns.PELLET_FLOOR)
	var mid_scale := BatchGuns.falloff_scale(960.0, BatchGuns.PELLET_FULL, BatchGuns.PELLET_FALL, BatchGuns.PELLET_FLOOR)
	var far_scale := BatchGuns.falloff_scale(1200.0, BatchGuns.PELLET_FULL, BatchGuns.PELLET_FALL, BatchGuns.PELLET_FLOOR)
	if close_scale < 0.999:
		return "close pellets should keep full damage"
	if mid_scale >= close_scale - 0.05:
		return "mid-hill pellet damage %.2f did not fall off from close" % mid_scale
	if far_scale >= mid_scale - 0.05:
		return "far pellet damage %.2f did not fall off from mid %.2f" % [far_scale, mid_scale]
	if far_scale < BatchGuns.PELLET_FLOOR - 0.001 or far_scale > BatchGuns.PELLET_FLOOR + 0.001:
		return "far pellet floor drifted to %.2f" % far_scale
	var choke_mid := BatchGuns.falloff_scale(960.0, BatchGuns.PELLET_FULL + BatchGuns.PELLET_CHOKE_FULL, BatchGuns.PELLET_FALL + BatchGuns.PELLET_CHOKE_FALL, BatchGuns.PELLET_CHOKE_FLOOR)
	if choke_mid <= mid_scale:
		return "tight choke did not soften medium-range falloff"
	var card_sim := _fresh(db, 2)
	card_sim.weapon_upgrades = db.weapon_upgrades
	var card: Dictionary = ArmoryOffers.gun(card_sim, null, shotgun)
	var card_text := str(card.get("stats", [])).to_lower()
	if card_text.contains("fades past") or card_text.contains("mid-lane"):
		return "shotgun card still implies a hard range cutoff (%s)" % card_text
	if not card_text.contains("any range"):
		return "shotgun card should say it fires at any range (%s)" % card_text
	var near_hits := 0
	var far_hits := 0
	var near_shots := 0
	var far_shots := 0
	var near_chip := 0.0
	var far_chip := 0.0
	var far_reached := false
	for seed_value in [1, 2, 3, 4, 5, 6]:
		var near := _shotgun_volley(db, seed_value, db.config.attack_line_y)
		var far := _shotgun_volley(db, seed_value, db.config.spawn_y)
		near_hits += int(near["hits"])
		far_hits += int(far["hits"])
		near_shots += int(near["shots"])
		far_shots += int(far["shots"])
		near_chip += float(near["damage"])
		far_chip += float(far["damage"])
		if bool(far["reached"]):
			far_reached = true
		if float(far["traveled"]) < 980.0 and not bool(far["hit"]):
			return "seed %d shotgun pellets died before the old fade line (%.0f px)" % [seed_value, float(far["traveled"])]
	if near_shots < 7 * 6 or far_shots < 7 * 6:
		return "shotgun range check fired %d near and %d far pellets" % [near_shots, far_shots]
	if not far_reached:
		return "shotgun pellets never reached a spawn-line target"
	var near_rate := float(near_hits) / float(near_shots)
	var far_rate := float(far_hits) / float(far_shots)
	print("SHOTGUN hit rate near %.1f%% (%d/%d) far %.1f%% (%d/%d)" % [
		near_rate * 100.0, near_hits, near_shots, far_rate * 100.0, far_hits, far_shots
	])
	if near_rate < 0.55:
		return "near shotgun should still land most pellets (%.1f%%)" % (near_rate * 100.0)
	if far_rate > near_rate - 0.20:
		return "far shotgun hit rate %.1f%% is not clearly below near %.1f%%" % [far_rate * 100.0, near_rate * 100.0]
	if far_hits <= 0:
		return "far shotgun pellets never dealt damage"
	var near_each := near_chip / float(near_hits)
	var far_each := far_chip / float(far_hits)
	if far_each > near_each + 0.05:
		return "far pellet hits %.1f dealt more than close hits %.1f" % [far_each, near_each]
	if far_each < shotgun.damage * BatchGuns.PELLET_FLOOR * 0.85:
		return "far pellet hits %.1f dropped below the chip floor" % far_each
	var fade_probe := ProjectileState.new()
	fade_probe.damage = shotgun.damage
	fade_probe.origin_x = 0.0
	fade_probe.origin_y = 0.0
	fade_probe.x = 0.0
	fade_probe.y = 1100.0
	fade_probe.extra = {
		"role": "pellet",
		"fade_start": BatchGuns.PELLET_FULL,
		"fade_end": BatchGuns.PELLET_FALL,
		"fade_floor": BatchGuns.PELLET_FLOOR,
	}
	var faded := BatchGuns.outgoing_damage(card_sim, fade_probe, card_sim.enemies[0] if not card_sim.enemies.is_empty() else _plant(0.0, 1100.0, 80.0))
	if faded >= shotgun.damage - 0.5:
		return "a pellet past the full-damage band still dealt %.1f" % faded
	return ""


func _shotgun_volley(db: ContentDB, seed_value: int, feet_y: float) -> Dictionary:
	var sim := _fresh(db, seed_value)
	sim.weapon_upgrades = db.weapon_upgrades
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	var player := sim.players[0]
	player.x = sim.config.walk_center()
	if not player.owned_weapons.has("shotgun"):
		player.owned_weapons.append("shotgun")
	player.loadout = ["starter_pistol", "shotgun"]
	player.ammo_by_gun["shotgun"] = 2
	if not sim.command_equip(player.id, "shotgun") or player.weapon_id != "shotgun":
		return {"hits": 0, "shots": 0, "damage": 0.0, "reached": false, "traveled": 0.0, "hit": false}
	player.swap_left = 0.0
	player.ammo = 2
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.cooldown = 0.0
	player.bloom = 0.0
	player.stat_shots = 0
	player.stat_hits = 0
	var foe := _plant(player.x, feet_y, 8000.0)
	sim.enemies = [foe]
	var muzzle := sim.muzzle_position(player)
	var before := foe.hp
	var traveled := 0.0
	var reached := false
	var shells := 0
	while shells < 2:
		player.cooldown = 0.0
		player.ammo = 2
		player.reload_left = 0.0
		sim.tick(STEP)
		sim.consume_events()
		shells += 1
		player.cooldown = 30.0
		player.ammo = 0
		player.reload_left = 30.0
		for _i in 220:
			for shot in sim.projectiles:
				if shot.weapon_id != "shotgun":
					continue
				var dist := Vector2(shot.x - shot.origin_x, shot.y - shot.origin_y).length()
				traveled = maxf(traveled, dist)
				if dist >= muzzle.distance_to(sim._body_center(foe)) - 40.0:
					reached = true
			if sim.projectiles.is_empty():
				break
			sim.tick(STEP)
			sim.consume_events()
	var hits := player.stat_hits
	var shots := player.stat_shots
	var damage := before - foe.hp
	return {
		"hits": hits,
		"shots": shots,
		"damage": damage,
		"reached": reached or damage > 0.0,
		"traveled": traveled,
		"hit": damage > 0.0,
	}


func _batch_line(muzzle: Vector2, count: int, hp: float) -> Array[EnemyState]:
	var foes: Array[EnemyState] = []
	for i in count:
		var foe := EnemyState.new()
		foe.id = 70 + i
		foe.type_id = "regular_zombie"
		foe.x = muzzle.x
		foe.y = 700.0
		foe.hp = hp
		foe.slot_x = foe.x
		foes.append(foe)
	return foes


func _count_kind(sim: GameSimulation, weapon_id: String) -> int:
	var count := 0
	for shot in sim.projectiles:
		if shot.weapon_id == weapon_id:
			count += 1
	return count
