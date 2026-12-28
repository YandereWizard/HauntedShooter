extends SceneTree

## Endless scaling, local leaderboards, Daily/Weekly seeds, badges, palettes.
##   godot --headless --path . -s res://tests/progression_test.gd

const ENDLESS_STORE := "user://endless_leaderboard_test.json"
const CHALLENGE_STORE := "user://challenge_records_test.json"
const BADGE_STORE := "user://achievements_test.json"
const PALETTE_STORE := "user://defender_palettes_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	EndlessMode.store_path = ENDLESS_STORE
	ChallengeRuns.store_path = CHALLENGE_STORE
	Achievements.store_path = BADGE_STORE
	DefenderPalettes.store_path = PALETTE_STORE
	EndlessMode.clear_board()
	ChallengeRuns.clear_records()
	Achievements.clear()
	DefenderPalettes.clear()
	var db := ContentDB.load_default()
	var message := _check_endless_curves()
	if message == "":
		message = _check_endless_sim(db)
	if message == "":
		message = _check_leaderboard()
	if message == "":
		message = _check_challenge_seeds()
	if message == "":
		message = _check_challenge_sim(db)
	if message == "":
		message = _check_achievements(db)
	if message == "":
		message = _check_palettes()
	if message == "":
		message = _check_classic_untouched(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("PROGRESSION PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int = 3) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], "northgate")
	return sim


func _check_endless_curves() -> String:
	if EndlessMode.health_scale(30) < 1.53 or EndlessMode.health_scale(30) > 1.55:
		return "wave 30 health should stay on the finale scale"
	var prev_hp := EndlessMode.health_scale(31)
	var prev_speed := EndlessMode.speed_scale(31)
	var prev_budget := EndlessMode.spawn_budget(31)
	var prev_xp := EndlessMode.xp_mult(31)
	var prev_coins := EndlessMode.coin_mult(31)
	if prev_hp <= EndlessMode.health_scale(30):
		return "wave 31 health should rise past the finale"
	for wave in range(32, 61):
		var hp := EndlessMode.health_scale(wave)
		var speed := EndlessMode.speed_scale(wave)
		var budget := EndlessMode.spawn_budget(wave)
		if hp + 0.0001 < prev_hp:
			return "health curve dipped at wave %d" % wave
		if speed + 0.0001 < prev_speed:
			return "speed curve dipped at wave %d" % wave
		if budget < prev_budget:
			return "spawn budget dipped at wave %d" % wave
		if EndlessMode.xp_mult(wave) + 0.0001 < prev_xp:
			return "xp curve dipped at wave %d" % wave
		if EndlessMode.coin_mult(wave) + 0.0001 < prev_coins:
			return "coin curve dipped at wave %d" % wave
		prev_hp = hp
		prev_speed = speed
		prev_budget = budget
		prev_xp = EndlessMode.xp_mult(wave)
		prev_coins = EndlessMode.coin_mult(wave)
	if not EndlessMode.is_mini_boss_wave(35) or EndlessMode.is_dual_boss_wave(35):
		return "wave 35 should be a mini-boss milestone"
	if not EndlessMode.is_dual_boss_wave(40) or EndlessMode.is_mini_boss_wave(40):
		return "wave 40 should be a dual-boss milestone"
	var mini := EndlessMode.generate_wave(35, "northgate")
	if mini.lead_with != "grave_colossus" or mini.set_piece != "mini_boss":
		return "mini-boss wave did not lead with the Grave Colossus"
	var dual := EndlessMode.generate_wave(40, "cemetery")
	if dual.set_piece != "dual_boss":
		return "dual-boss wave missing set piece"
	if not dual.enemy_ids.has("choirless_bishop") or not dual.enemy_ids.has("grave_colossus"):
		return "cemetery dual-boss wave should field both bosses"
	if EndlessMode.spawn_interval(50) >= EndlessMode.spawn_interval(31):
		return "late endless spawn interval should tighten"
	return ""


func _check_endless_sim(db: ContentDB) -> String:
	var classic := _fresh(db)
	if classic.waves.size() != 30:
		return "classic setup mutated the authored wave list"
	if db.waves.size() != 30:
		return "ContentDB waves grew during classic setup"
	classic.wave_index = 29
	classic.phase = GameSimulation.Phase.COMBAT
	classic.spawn_queue.clear()
	classic.enemies.clear()
	classic._advance_after_clear()
	if classic.phase != GameSimulation.Phase.WON:
		return "classic wave 30 should still win"
	var sim := _fresh(db, 7)
	sim.configure_mode(EndlessMode.MODE)
	if not sim.endless_active:
		return "endless mode did not arm"
	if sim.waves.size() < 35:
		return "endless setup should author waves past 30"
	sim.wave_index = 29
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.enemies.clear()
	sim._advance_after_clear()
	if sim.phase == GameSimulation.Phase.WON:
		return "endless should not win on wave 30"
	if sim.phase != GameSimulation.Phase.SHOP:
		return "endless should open the wave-30 shop"
	sim._close_shop(false)
	if sim.wave_index != 30:
		return "endless did not advance to wave 31"
	if sim.reached_wave() != 31:
		return "reached_wave capped endless at 30"
	var wave: WaveData = sim.waves[30]
	if wave.health_scale <= 1.54:
		return "generated wave 31 health did not scale"
	if wave.speed_scale <= 1.10:
		return "generated wave 31 speed did not scale"
	var continued := _fresh(db, 4)
	continued.phase = GameSimulation.Phase.WON
	continued.wave_index = 29
	if not continued.continue_endless():
		return "continue_endless refused a classic win"
	if continued.phase != GameSimulation.Phase.SHOP:
		return "continue_endless should open the wave-30 shop"
	var snap := sim.snapshot()
	var replica := _fresh(db, 7)
	replica.apply_snapshot(snap)
	if not replica.endless_active or replica.wave_index != sim.wave_index:
		return "endless snapshot lost mode or wave"
	if replica.waves.size() < 31:
		return "endless snapshot did not rebuild generated waves"
	if db.waves.size() != 30:
		return "endless generation mutated ContentDB waves"
	return ""


func _check_leaderboard() -> String:
	EndlessMode.clear_board()
	EndlessMode.record_run({"wave": 34, "score": 1200, "kills": 400, "defender": "Pistol Guard", "weapon": "rifle", "date": "2026-12-01"})
	EndlessMode.record_run({"wave": 41, "score": 900, "kills": 520, "defender": "Sister Agnes", "weapon": "toaster", "date": "2026-12-02"})
	EndlessMode.record_run({"wave": 41, "score": 1500, "kills": 530, "defender": "Barnaby Wick", "weapon": "phonograph", "date": "2026-12-03"})
	var board := EndlessMode.load_board()
	var runs: Array = board.get("runs", [])
	if runs.size() != 3:
		return "leaderboard should keep three runs"
	if int(runs[0].get("score", 0)) != 1500 or str(runs[0].get("defender", "")) != "Barnaby Wick":
		return "leaderboard should rank wave first, then score"
	if str(runs[0].get("weapon", "")) != "phonograph" or str(runs[0].get("date", "")) != "2026-12-03":
		return "leaderboard dropped weapon or date"
	if int(board.get("best_wave", 0)) != 41:
		return "best endless wave was not stored"
	for i in 12:
		EndlessMode.record_run({"wave": 31 + i, "score": 100 + i, "kills": 10, "defender": "Defender", "weapon": "starter_pistol", "date": "2026-12-04"})
	if EndlessMode.load_board().get("runs", []).size() != EndlessMode.LEADERBOARD_CAP:
		return "leaderboard should cap at %d" % EndlessMode.LEADERBOARD_CAP
	return ""


func _check_challenge_seeds() -> String:
	var day := {"year": 2026, "month": 12, "day": 27}
	var next := {"year": 2026, "month": 12, "day": 28}
	var a := ChallengeRuns.daily_card(day)
	var b := ChallengeRuns.daily_card(day)
	var c := ChallengeRuns.daily_card(next)
	if int(a["seed"]) != int(b["seed"]):
		return "daily seed was not deterministic"
	if str(a["mutators"]) != str(b["mutators"]):
		return "daily mutators were not deterministic"
	if int(a["seed"]) == int(c["seed"]):
		return "adjacent days should not share a daily seed"
	if (a["mutators"] as Array).size() != 3:
		return "daily card should pick 3 mutators"
	var week_a := ChallengeRuns.weekly_card(day)
	var week_b := ChallengeRuns.weekly_card({"year": 2026, "month": 12, "day": 26})
	if int(week_a["seed"]) != int(week_b["seed"]):
		return "weekly seed should stay stable across the same ISO week"
	if (week_a["mutators"] as Array).size() != 4:
		return "weekly card should pick 4 mutators"
	if str(a["key"]) != "2026-12-27":
		return "daily key drifted"
	ChallengeRuns.record_run(ChallengeRuns.DAILY, str(a["key"]), {"score": 800, "wave": 18, "kills": 90, "won": false, "seed": int(a["seed"])})
	ChallengeRuns.record_run(ChallengeRuns.DAILY, str(a["key"]), {"score": 1400, "wave": 30, "kills": 200, "won": true, "seed": int(a["seed"])})
	var best := ChallengeRuns.best_for(ChallengeRuns.DAILY, str(a["key"]))
	if int(best["score"]) != 1400 or not bool(best["won"]):
		return "daily personal best did not persist"
	ChallengeRuns.record_run(ChallengeRuns.WEEKLY, str(week_a["key"]), {"score": 600, "wave": 12, "kills": 40, "won": false, "seed": int(week_a["seed"])})
	if int(ChallengeRuns.best_for(ChallengeRuns.WEEKLY, str(week_a["key"]))["score"]) != 600:
		return "weekly personal best did not persist"
	return ""


func _check_challenge_sim(db: ContentDB) -> String:
	var sim := _fresh(db, 9)
	var card := {
		"kind": ChallengeRuns.DAILY,
		"key": "2026-12-27",
		"seed": 4242,
		"blood_moon": [BloodMoon.CRIMSON_TIDE],
		"challenge": [ChallengeRuns.GLASS_CANNON, ChallengeRuns.FAST_RELOADS, ChallengeRuns.WACKY_ARSENAL, ChallengeRuns.SKELETON_SWARM, ChallengeRuns.DOUBLE_BOSSES, ChallengeRuns.HEAVY_FOG],
		"mutators": [],
	}
	sim.configure_mode(ChallengeRuns.DAILY, card)
	if sim.challenge_seed != 4242:
		return "challenge seed was not stored on the sim"
	if not BloodMoon.has(sim.mutators, BloodMoon.CRIMSON_TIDE):
		return "daily card dropped its Blood Moon mutator"
	if sim.house_max() >= float(RunRules.house_max_hp(1)):
		return "Glass Cannon should lower house HP"
	if ChallengeRuns.damage_scale(sim) < 1.4:
		return "Glass Cannon damage scale missing"
	if ChallengeRuns.reload_scale(sim) > 0.7:
		return "Fast Reloads scale missing"
	if not ChallengeRuns.fog_on(sim) or sim.shot_range(1000.0) >= 1000.0:
		return "Heavy Fog should shorten range"
	if not sim.sandbox_unlock_all:
		return "Wacky Arsenal should open the odd guns"
	var queue: Array[String] = ["regular_zombie", "regular_zombie", "heavy_zombie", "regular_zombie", "grave_colossus"]
	var mixed := ChallengeRuns.remix_queue(queue, sim)
	var skeletons := 0
	for id in mixed:
		if id == "fast_skeleton":
			skeletons += 1
	if skeletons <= 0:
		return "Skeleton Swarm did not add skeletons"
	if not mixed.has("choirless_bishop") and mixed.count("grave_colossus") < 2:
		return "Double Bosses did not add a second boss"
	return ""


func _check_achievements(db: ContentDB) -> String:
	Achievements.clear()
	DefenderPalettes.clear()
	if Achievements.catalog().size() < 15 or Achievements.catalog().size() > 20:
		return "expected 15-20 badges, got %d" % Achievements.catalog().size()
	var sim := _fresh(db)
	sim.kills = 1
	sim.players[0].stat_kills = 1
	var first := Achievements.consider_run(sim)
	if not first.has("first_blood"):
		return "first kill should unlock First Blood"
	if Achievements.consider_run(sim).has("first_blood"):
		return "First Blood unlocked twice"
	sim.kills = 100
	sim.players[0].stat_kills = 100
	sim.players[0].stat_crits = 25
	sim.players[0].stat_kills_colossus = 1
	sim.players[0].stat_weapon_kills["chandelier"] = 1
	sim.players[0].stat_weapon_kills["phonograph"] = 1
	sim.players[0].stat_weapon_kills["toaster"] = 1
	sim.feat_trap_kills = 1
	sim.feat_trap_triggers = 1
	sim.feat_bosses_this_wave = 2
	sim.wave_index = 10
	sim.house_hp = sim.house_max()
	var mid := Achievements.consider_run(sim)
	for id in ["hundred_graves", "headhunter", "untouched_porch", "colossus_down", "double_feature", "wax_museum", "broken_record", "toast_of_the_town", "gourd_season", "salt_and_circle"]:
		if not mid.has(id) and not Achievements.is_unlocked(id):
			return "badge %s did not unlock" % id
	sim.configure_mode(EndlessMode.MODE)
	sim.wave_index = 30
	var endless := Achievements.consider_run(sim, {"wave": 31, "kills": 100, "won": false})
	if not endless.has("past_the_gate") and not Achievements.is_unlocked("past_the_gate"):
		return "Endless wave 31 badge missing"
	sim.wave_index = 49
	Achievements.consider_run(sim, {"wave": 50, "kills": 200, "won": false})
	if not Achievements.is_unlocked("night_shift") or not Achievements.is_unlocked("unending_hill"):
		return "Endless milestone badges missing"
	sim.configure_run([BloodMoon.CRIMSON_TIDE, BloodMoon.ENDLESS_FOG, BloodMoon.IRON_HARVEST], "northgate")
	sim.configure_mode("classic")
	sim.phase = GameSimulation.Phase.WON
	sim.wave_index = 29
	Achievements.consider_run(sim, {"wave": 30, "won": true, "kills": 200})
	if not Achievements.is_unlocked("blood_moon_rising") or not Achievements.is_unlocked("harvest_moon"):
		return "Blood Moon clear badges missing"
	sim.configure_mode(ChallengeRuns.DAILY, ChallengeRuns.daily_card({"year": 2026, "month": 12, "day": 27}))
	sim.phase = GameSimulation.Phase.WON
	Achievements.consider_run(sim, {"wave": 30, "won": true, "kills": 200})
	if not Achievements.is_unlocked("daily_devotee"):
		return "Daily Devotee did not unlock"
	sim.configure_mode(ChallengeRuns.WEEKLY, ChallengeRuns.weekly_card({"year": 2026, "month": 12, "day": 27}))
	sim.phase = GameSimulation.Phase.WON
	Achievements.consider_run(sim, {"wave": 30, "won": true, "kills": 200})
	if not Achievements.is_unlocked("weekly_encore"):
		return "Weekly Encore did not unlock"
	sim.stage_id = "cemetery"
	sim.players[0].stat_kills_colossus = 1
	Achievements.consider_run(sim)
	if not Achievements.is_unlocked("choir_dismissed"):
		return "Choir Dismissed did not unlock"
	if not Achievements.is_unlocked("first_blood"):
		return "achievement save lost First Blood"
	return ""


func _check_palettes() -> String:
	DefenderPalettes.clear()
	Achievements.clear()
	if DefenderPalettes.for_defender("p1").size() < 2 or DefenderPalettes.for_defender("p5_agnes").size() < 2:
		return "each defender needs 2-3 palettes"
	if DefenderPalettes.catalog().size() < 12:
		return "palette catalog is too small"
	if DefenderPalettes.equip("p1", "p1_crimson_choir"):
		return "locked palette should not equip"
	Achievements.unlock("first_blood")
	if not DefenderPalettes.sync_unlocks_from_achievements():
		return "First Blood should unlock a Pistol Guard palette"
	if not DefenderPalettes.is_unlocked("p1_crimson_choir"):
		return "Crimson Choir stayed locked"
	if not DefenderPalettes.equip("p1", "p1_crimson_choir"):
		return "unlocked palette failed to equip"
	if DefenderPalettes.equipped_for("p1") != "p1_crimson_choir":
		return "equipped palette did not persist"
	var root := Node2D.new()
	var sprite := Sprite2D.new()
	root.add_child(sprite)
	var painted := DefenderPalettes.apply_to_node(root, "p1_crimson_choir")
	if painted < 1:
		root.free()
		return "palette tint did not reach the sprite layer"
	if sprite.material == null or not (sprite.material is ShaderMaterial):
		root.free()
		return "palette application did not install a shader material"
	var mat := sprite.material as ShaderMaterial
	if mat.shader == null:
		root.free()
		return "palette shader missing"
	DefenderPalettes.apply_to_node(root, DefenderPalettes.DEFAULT_ID)
	if sprite.material != null:
		root.free()
		return "classic palette should clear the tint"
	root.free()
	var rig := Node2D.new()
	rig.name = "AgnesRigStandin"
	var body := Sprite2D.new()
	var arm := Sprite2D.new()
	rig.add_child(body)
	rig.add_child(arm)
	Achievements.unlock("wax_museum")
	DefenderPalettes.sync_unlocks_from_achievements()
	var rig_painted := DefenderPalettes.apply_to_node(rig, "p5_spectral_mint")
	if rig_painted < 2 or body.material == null or arm.material == null:
		rig.free()
		return "modular rig parts did not receive the palette tint"
	rig.free()
	return ""


func _check_classic_untouched(db: ContentDB) -> String:
	var sim := _fresh(db)
	if sim.run_mode != "classic" or sim.endless_active:
		return "default run should stay classic"
	if sim.waves.size() != 30:
		return "classic night should keep 30 waves"
	if absf(sim.house_max() - float(RunRules.house_max_hp(1))) > 0.1:
		return "classic house HP drifted"
	if ChallengeRuns.damage_scale(sim) != 1.0 or ChallengeRuns.reload_scale(sim) != 1.0:
		return "classic challenge scales drifted"
	var wave30: WaveData = db.waves[29]
	if wave30.set_piece != "finale":
		return "authored finale wave changed"
	return ""
