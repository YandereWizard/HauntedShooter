extends SceneTree

## Account XP, weapon unlocks, gold upgrades, persistence, and in-run meta stats.
##   godot --headless --path . -s res://tests/meta_progression_test.gd

const STEP := 1.0 / 60.0
const STORE := "user://meta_profile_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	MetaProgression.begin_test_store(STORE)
	var db := ContentDB.load_default()
	var message := _check_xp_and_unlocks()
	if message == "":
		message = _check_gold_and_upgrades()
	if message == "":
		message = _check_persistence()
	if message == "":
		message = _check_run_stats(db)
	if message == "":
		message = _check_locked_shop(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("META PROGRESSION PASS")
	quit(0)


func _fresh(db: ContentDB) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], "northgate")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	return sim


func _check_xp_and_unlocks() -> String:
	if MetaProgression.level_for_xp(0) != 1:
		return "a new account should start at level 1"
	if MetaProgression.level_for_xp(79) != 1:
		return "79 XP should still be level 1"
	if MetaProgression.level_for_xp(80) != 2:
		return "80 XP should reach level 2"
	if MetaProgression.level_for_xp(180) != 3:
		return "180 XP should reach level 3"
	if not MetaProgression.weapon_unlocked_at("starter_pistol", 1) or not MetaProgression.weapon_unlocked_at("rifle", 1):
		return "pistol and rifle should be starter unlocks"
	if MetaProgression.weapon_unlocked_at("smg", 1):
		return "SMG should stay locked at account level 1"
	if not MetaProgression.weapon_unlocked_at("smg", 2):
		return "SMG should unlock at account level 2"
	if MetaProgression.weapon_unlocked_at("organ", 9):
		return "organ should stay locked before account level 10"
	if not MetaProgression.weapon_unlocked_at("organ", 10):
		return "organ should unlock at account level 10"
	if MetaProgression.weapon_unlocked_at("chandelier", 10):
		return "chandelier should stay locked before account level 11"
	if not MetaProgression.weapon_unlocked_at("chandelier", 11):
		return "chandelier should unlock at account level 11"
	if MetaProgression.weapon_unlocked_at("phonograph", 11):
		return "phonograph should stay locked before account level 12"
	if not MetaProgression.weapon_unlocked_at("phonograph", 12):
		return "phonograph should unlock at account level 12"
	if MetaProgression.weapon_unlocked_at("toaster", 12):
		return "toaster should stay locked before account level 13"
	if not MetaProgression.weapon_unlocked_at("toaster", 13):
		return "toaster should unlock at account level 13"
	if MetaProgression.weapon_unlocked_at("cuckoo", 13):
		return "cuckoo should stay locked before account level 14"
	if not MetaProgression.weapon_unlocked_at("cuckoo", 14):
		return "cuckoo should unlock at account level 14"
	if MetaProgression.weapon_unlocked_at("vacuum", 14):
		return "vacuum should stay locked before account level 15"
	if not MetaProgression.weapon_unlocked_at("vacuum", 15):
		return "vacuum should unlock at account level 15"
	var late := MetaProgression.unlocked_weapons_for_level(13)
	if not late.has("chandelier") or not late.has("phonograph") or not late.has("toaster"):
		return "level 13 should list the three late guns"
	if late.has("cuckoo") or late.has("vacuum"):
		return "level 13 should still hide the cuckoo and vacuum"
	if MetaProgression.WEAPON_ORDER.size() != 16:
		return "weapon unlock order should include the five late guns"
	var xp := MetaProgression.run_xp(12, 80, 1, false)
	if xp < 12 * 12:
		return "run XP ignored waves cleared"
	MetaProgression.reset()
	var award := MetaProgression.award_run({
		"waves_cleared": 20,
		"kills": 200,
		"bosses": 1,
		"coins": 180,
		"won": false,
	})
	if int(award["xp_gain"]) <= 0 or int(award["gold_gain"]) <= 0:
		return "run award paid no XP or gold"
	if int(award["level_after"]) < 2:
		return "a long run should raise the account level"
	if not (award["new_unlocks"] as Array).has("smg"):
		return "reaching level 2 should unlock the SMG"
	return ""


func _check_gold_and_upgrades() -> String:
	MetaProgression.reset()
	var broke := MetaProgression.buy_upgrade("foundations")
	if bool(broke["ok"]) or str(broke["reason"]) != "gold":
		return "buying with no gold should fail"
	var profile := MetaProgression.load_profile()
	profile["gold"] = 1000
	MetaProgression.save_profile(profile)
	var bought := MetaProgression.buy_upgrade("foundations")
	if not bool(bought["ok"]) or int(bought["rank"]) != 1:
		return "foundations rank 1 did not buy"
	if int(bought["profile"]["gold"]) != 1000 - MetaProgression.upgrade_cost("foundations", 0):
		return "gold was not spent on the foundations rank"
	for _i in 4:
		var step := MetaProgression.buy_upgrade("foundations")
		if not bool(step["ok"]):
			return "foundations should buy through rank 5"
	var maxed := MetaProgression.buy_upgrade("foundations")
	if bool(maxed["ok"]) or str(maxed["reason"]) != "max":
		return "rank 6 should be rejected"
	if MetaProgression.upgrade_rank(MetaProgression.load_profile(), "foundations") != 5:
		return "foundations rank drifted past the cap"
	var unknown := MetaProgression.buy_upgrade("not_a_track")
	if bool(unknown["ok"]):
		return "unknown upgrades should be rejected"
	return ""


func _check_persistence() -> String:
	MetaProgression.reset()
	var profile := MetaProgression.load_profile()
	profile["account_xp"] = 300
	profile["gold"] = 77
	profile["upgrades"]["powder"] = 2
	MetaProgression.save_profile(profile)
	var loaded := MetaProgression.load_profile()
	if int(loaded["account_xp"]) != 300 or int(loaded["gold"]) != 77:
		return "save/reload dropped XP or gold"
	if int(loaded["account_level"]) != 4:
		return "reloaded XP did not restore account level 4"
	if MetaProgression.upgrade_rank(loaded, "powder") != 2:
		return "reloaded powder rank drifted"
	if not (loaded["unlocked_weapons"] as Array).has("revolver"):
		return "level 4 should persist the revolver unlock"
	var file := FileAccess.open(STORE, FileAccess.WRITE)
	file.store_string("{ this is not json")
	file.close()
	var recovered := MetaProgression.load_profile()
	if int(recovered["account_level"]) != 1 or int(recovered["gold"]) != 0:
		return "corrupt save should fall back to a fresh profile"
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	var missing := MetaProgression.load_profile()
	if int(missing["account_level"]) != 1:
		return "missing save should fall back to a fresh profile"
	MetaProgression.reset()
	return ""


func _check_run_stats(db: ContentDB) -> String:
	var baseline := _fresh(db)
	var pistol: WeaponData = db.weapons["starter_pistol"]
	var base_reload := baseline._reload_seconds(baseline.players[0], pistol)
	var base_house := baseline.house_max()
	if absf(base_house - 580.0) > 0.1:
		return "isolated sim house max drifted from 580"
	if baseline.players[0].coins != 0:
		return "isolated sim should still start with 0 coins"

	var sim := _fresh(db)
	var profile := MetaProgression.default_profile()
	profile["account_xp"] = MetaProgression.xp_to_reach(5)
	profile["upgrades"] = {
		"foundations": 2,
		"powder": 2,
		"loader": 2,
		"tithe": 2,
		"lantern": 2,
		"coffers": 3,
	}
	sim.apply_meta_loadouts([MetaProgression.run_loadout(MetaProgression.sanitize(profile))])
	if absf(sim.house_max() - (580.0 + 48.0)) > 0.1:
		return "foundations did not raise house max HP"
	if absf(sim.house_hp - sim.house_max()) > 0.1:
		return "house HP did not refill to the new max"
	if sim.players[0].coins != 30:
		return "starting coffers did not grant 30 coins"
	var boosted_reload := sim._reload_seconds(sim.players[0], pistol)
	if boosted_reload >= base_reload - 0.01:
		return "quick loader did not shorten reload"
	var foe := EnemyState.new()
	foe.id = 9
	foe.type_id = "regular_zombie"
	foe.x = sim.players[0].x
	foe.y = sim.config.attack_line_y
	foe.hp = 54.0
	sim.enemies.append(foe)
	sim._grant_xp(foe, sim.players[0].id)
	var plain := _fresh(db)
	plain._grant_xp(foe, plain.players[0].id)
	if sim.xp <= plain.xp + 0.01:
		return "scholar lantern did not raise in-run XP"
	var coins_before := sim.players[0].coin_cents
	sim._grant_coins(foe, sim.players[0].id)
	var gained := sim.players[0].coin_cents - coins_before
	var plain_coins := _fresh(db)
	plain_coins._grant_coins(foe, plain_coins.players[0].id)
	if gained <= plain_coins.players[0].coin_cents:
		return "estate tithe did not raise coin gain"
	var dmg := pistol.damage * Gunfire.damage_factor(sim._stat_sum(sim.players[0], UpgradeData.Stat.DAMAGE), 0.0)
	var base_dmg := pistol.damage * Gunfire.damage_factor(baseline._stat_sum(baseline.players[0], UpgradeData.Stat.DAMAGE), 0.0)
	if dmg <= base_dmg + 0.01:
		return "powder reserves did not raise weapon damage"
	var snap := sim.snapshot()
	if not bool(snap.get("meta_enforce_unlocks", false)):
		return "snapshot dropped meta unlock enforcement"
	if absf(float(snap.get("meta_house_bonus", 0.0)) - 48.0) > 0.1:
		return "snapshot dropped house meta bonus"
	var restored := _fresh(db)
	restored.apply_snapshot(snap)
	if absf(restored.house_max() - sim.house_max()) > 0.1:
		return "restored snapshot lost house meta HP"
	if restored.players[0].meta_start_coins != 30:
		return "restored snapshot lost starting coffers"
	return ""


func _check_locked_shop(db: ContentDB) -> String:
	var sim := _fresh(db)
	var profile := MetaProgression.default_profile()
	sim.apply_meta_loadouts([MetaProgression.run_loadout(profile)])
	var smg: WeaponData = db.weapons["smg"]
	var rifle: WeaponData = db.weapons["rifle"]
	if not sim.weapon_meta_unlocked(sim.players[0], rifle):
		return "rifle should be available at account level 1"
	if sim.weapon_meta_unlocked(sim.players[0], smg):
		return "SMG should be locked at account level 1"
	var chandelier: WeaponData = db.weapons["chandelier"]
	if sim.weapon_meta_unlocked(sim.players[0], chandelier):
		return "chandelier should be locked at account level 1"
	sim.wave_index = 5
	sim.phase = GameSimulation.Phase.SHOP
	sim.players[0].coins = 200
	sim.players[0].coin_cents = 20000
	sim.players[0].gun_offers = ["smg", "rifle", "shotgun"]
	if sim.command_buy_weapon(sim.players[0].id, "smg"):
		return "locked SMG purchase should fail"
	if not sim.command_buy_weapon(sim.players[0].id, "rifle"):
		return "unlocked rifle purchase should succeed"
	var open := _fresh(db)
	if not open.weapon_meta_unlocked(open.players[0], smg):
		return "isolated sims should keep every gun available"
	return ""
