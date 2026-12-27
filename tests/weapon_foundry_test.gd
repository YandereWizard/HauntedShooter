extends SceneTree

## Mod stacking, soul deductions, save/load, weapon stat math, attachment
## scale, between-wave flow, and the foundry scene.
##   godot --headless --path . -s res://tests/weapon_foundry_test.gd

const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")
const Math := preload("res://scripts/weapon_foundry/weapon_foundry_math.gd")
const StoreScript := preload("res://scripts/weapon_foundry/weapon_foundry_store.gd")
const Wave := preload("res://scripts/weapon_foundry/weapon_foundry_wave.gd")
const Art := preload("res://scripts/weapon_foundry/weapon_foundry_art.gd")
const FoundryScene := preload("res://scenes/weapon_foundry/weapon_foundry_scene.tscn")

const STORE := "user://weapon_foundry_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe()
	var checks := [
		["catalog", _check_catalog()],
		["stat_math", _check_stat_math()],
		["mod_stacking", _check_mod_stacking()],
		["souls", _check_souls()],
		["persist", _check_persist()],
		["sizzle", _check_sizzle()],
		["scale", _check_scale()],
		["between_wave", _check_between_wave()],
		["scene", await _check_scene()],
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
	_wipe()
	if failed:
		quit(1)
		return
	print("WEAPON FOUNDRY PASS")
	quit(0)


func _wipe() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists("user://weapon_foundry.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://weapon_foundry.json"))


func _fresh() -> WeaponFoundryStore:
	_wipe()
	var store: WeaponFoundryStore = StoreScript.new(STORE)
	store.reset_defaults()
	return store


func _check_catalog() -> String:
	var completeness := Catalog.completeness_error()
	if completeness != "":
		return completeness
	if Catalog.SLOT_IDS.size() != 4:
		return "expected four mod slots"
	var names := {
		Catalog.SLOT_BAYONET: "Silver Bayonet",
		Catalog.SLOT_SALT: "Holy Salt Shells",
		Catalog.SLOT_SCOPE: "Ghost-Sight Scope",
		Catalog.SLOT_DRUM: "Extended Drum",
	}
	for slot_id in Catalog.SLOT_IDS:
		if Catalog.mod_name(slot_id) != str(names[slot_id]):
			return "%s display name mismatch" % slot_id
	if Catalog.display_name(Catalog.PISTOL) != "Pistol":
		return "pistol display name mismatch"
	if Catalog.display_name(Catalog.RIFLE) != "Rifle":
		return "rifle display name mismatch"
	if Catalog.rank_row("nope", 1).size() != 0:
		return "unknown mod should return empty rank"
	if str(Catalog.mod_row(Catalog.SLOT_SALT).get("burst", "")) != "SIZZLE!":
		return "salt shells should burst SIZZLE!"
	return ""


func _check_stat_math() -> String:
	var pistol := Math.base_stats(Catalog.PISTOL)
	if pistol.is_empty():
		return "pistol base stats missing"
	if float(pistol.get("damage", 0.0)) != 24.0:
		return "pistol damage should be 24"
	if int(pistol.get("magazine", 0)) != 8:
		return "pistol magazine should be 8"
	if absf(float(pistol.get("reload", 0.0)) - 2.3) > 0.001:
		return "pistol reload should be 2.3"
	var rifle := Math.fitted_stats(Catalog.RIFLE, Catalog.empty_mods())
	if int(rifle.get("pierce", 0)) != 1:
		return "rifle should keep base pierce 1"
	if float(rifle.get("shot_damage", 0.0)) != 42.0:
		return "unmodded rifle shot damage should be 42"
	var unknown := Math.fitted_stats("nope", Catalog.empty_mods())
	if not unknown.is_empty():
		return "unknown weapon should return empty stats"
	return ""


func _check_mod_stacking() -> String:
	var mods := Catalog.empty_mods()
	mods[Catalog.SLOT_BAYONET] = 2
	mods[Catalog.SLOT_SALT] = 3
	mods[Catalog.SLOT_SCOPE] = 1
	mods[Catalog.SLOT_DRUM] = 2
	var stats := Math.fitted_stats(Catalog.PISTOL, mods)
	if float(stats.get("melee", 0.0)) != 14.0:
		return "bayonet rank 2 melee should be 14"
	if absf(float(stats.get("close_bonus", 0.0)) - 0.20) > 0.001:
		return "bayonet rank 2 close bonus should be 0.20"
	if int(stats.get("cleave", 0)) != 2:
		return "bayonet rank 2 cleave should be 2"
	if float(stats.get("salt_damage", 0.0)) != 20.0:
		return "salt rank 3 should add 20 salt damage"
	if absf(float(stats.get("sizzle_chance", 0.0)) - 0.40) > 0.001:
		return "salt rank 3 sizzle chance should be 0.40"
	if int(stats.get("pierce", 0)) != 1:
		return "scope rank 1 should add 1 pierce to the pistol"
	if absf(float(stats.get("crit_chance", 0.0)) - 0.13) > 0.001:
		return "pistol crit should stack 0.05 + 0.08"
	if int(stats.get("magazine", 0)) != 16:
		return "drum rank 2 should raise pistol mag from 8 to 16"
	if absf(float(stats.get("reload", 0.0)) - 2.3 * 0.86) > 0.001:
		return "drum rank 2 should cut reload by 14%"
	if float(stats.get("shot_damage", 0.0)) != 44.0:
		return "stacked shot damage should be 24 + 20 salt"
	var close := Math.close_hit(stats, 80.0)
	if absf(close - (44.0 * 1.20 + 14.0)) > 0.01:
		return "close hit should apply close bonus and melee"
	var far := Math.close_hit(stats, 400.0)
	if absf(far - 44.0) > 0.01:
		return "far hit should skip bayonet bonuses"
	# Rank replacement: rank 3 bayonet should not also keep rank 2 melee.
	mods[Catalog.SLOT_BAYONET] = 3
	var maxed := Math.fitted_stats(Catalog.PISTOL, mods)
	if float(maxed.get("melee", 0.0)) != 22.0:
		return "bayonet rank 3 should replace rank 2 melee"
	return ""


func _check_souls() -> String:
	var store := _fresh()
	if store.souls != Catalog.STARTING_SOULS:
		return "starting souls mismatch"
	if store.ectoplasm() != store.souls:
		return "ectoplasm should alias souls"
	var cost := store.upgrade_cost(Catalog.PISTOL, Catalog.SLOT_BAYONET)
	if cost != 8:
		return "first bayonet rank should cost 8"
	if not store.buy_mod(Catalog.PISTOL, Catalog.SLOT_BAYONET):
		return "bayonet purchase should succeed"
	if store.souls != Catalog.STARTING_SOULS - 8:
		return "souls should drop by the bayonet cost"
	if store.rank_of(Catalog.PISTOL, Catalog.SLOT_BAYONET) != 1:
		return "bayonet rank should be 1 after purchase"
	store.souls = 3
	if store.buy_mod(Catalog.PISTOL, Catalog.SLOT_SCOPE):
		return "scope purchase should fail without souls"
	if store.last_error != "insufficient souls":
		return "failed purchase should report insufficient souls"
	if store.souls != 3:
		return "failed purchase should not deduct souls"
	if store.rank_of(Catalog.PISTOL, Catalog.SLOT_SCOPE) != 0:
		return "failed purchase should leave scope rank at 0"
	store.grant_souls(40)
	if not store.buy_mod(Catalog.PISTOL, Catalog.SLOT_DRUM):
		return "drum purchase should succeed after grant"
	if store.stats_of(Catalog.PISTOL).get("magazine", 0) != 12:
		return "drum rank 1 should raise pistol magazine to 12"
	return ""


func _check_persist() -> String:
	var store := _fresh()
	store.grant_souls(50)
	store.own_weapon(Catalog.RIFLE)
	store.equip_weapon(Catalog.RIFLE)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SCOPE)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SCOPE)
	store.buy_mod(Catalog.PISTOL, Catalog.SLOT_SALT)
	store.wave = 6
	store.between_wave = true
	if not store.save():
		return "save should succeed"
	var loaded: WeaponFoundryStore = StoreScript.new(STORE)
	if not loaded.load_from_disk():
		return "load should succeed"
	if loaded.souls != store.souls:
		return "loaded souls mismatch"
	if loaded.equipped != Catalog.RIFLE:
		return "loaded equipped weapon mismatch"
	if loaded.rank_of(Catalog.RIFLE, Catalog.SLOT_SCOPE) != 2:
		return "loaded rifle scope rank mismatch"
	if loaded.rank_of(Catalog.PISTOL, Catalog.SLOT_SALT) != 1:
		return "loaded pistol salt rank mismatch"
	if loaded.wave != 6 or not loaded.between_wave:
		return "loaded between-wave flags mismatch"
	if int(loaded.stats_of(Catalog.RIFLE).get("pierce", 0)) != 2:
		return "loaded rifle pierce should include scope ranks"
	# Corrupt file falls back to defaults.
	var file := FileAccess.open(STORE, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var broken: WeaponFoundryStore = StoreScript.new(STORE)
	if broken.load_from_disk():
		return "corrupt save should fail load"
	if broken.souls != Catalog.STARTING_SOULS:
		return "corrupt save should reset souls"
	return ""


func _check_sizzle() -> String:
	var mods := Catalog.empty_mods()
	mods[Catalog.SLOT_SALT] = 3
	var stats := Math.fitted_stats(Catalog.SHOTGUN, mods)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var hits := 0
	var procs := 0
	for _i in 40:
		var roll := Math.roll_sizzle(stats, rng)
		hits += 1
		if bool(roll.get("proc", false)):
			procs += 1
			if str(roll.get("burst", "")) != "SIZZLE!":
				return "sizzle proc should shout SIZZLE!"
			if float(roll.get("bonus", 0.0)) != 18.0:
				return "rank 3 sizzle bonus should be 18"
	if procs <= 0:
		return "rank 3 salt should proc SIZZLE at least once in 40 seeded rolls"
	if hits != 40:
		return "sizzle loop missed rolls"
	var dry := Math.fitted_stats(Catalog.SHOTGUN, Catalog.empty_mods())
	rng.seed = 4
	var dry_roll := Math.roll_sizzle(dry, rng)
	if bool(dry_roll.get("proc", false)):
		return "unmodded gun should never sizzle"
	return ""


func _check_scale() -> String:
	for weapon_id in Catalog.WEAPON_IDS:
		for height in [168.0, 220.0, 248.0, 320.0]:
			var metrics := Art.preview_metrics(height, weapon_id)
			if not bool(metrics.get("readable", false)):
				return "%s at height %.0f is undersized" % [weapon_id, height]
			if float(metrics.get("ratio", 0.0)) + 0.001 < Art.MIN_WEAPON_RATIO:
				return "%s ratio fell below the readable floor" % weapon_id
			if float(metrics.get("weapon_length", 0.0)) < 70.0:
				return "%s weapon length is tiny" % weapon_id
	return ""


func _check_between_wave() -> String:
	var store := _fresh()
	if Wave.should_open(30):
		return "foundry should stay shut after wave 30"
	if not Wave.should_open(4):
		return "foundry should open after wave 4"
	if not Wave.is_shop_wave(5):
		return "wave 5 should still count as a shop wave"
	var opened := Wave.open_after_wave(store, 4)
	if not bool(opened.get("ok", false)):
		return "open_after_wave should succeed"
	if int(opened.get("souls_granted", 0)) != Catalog.souls_for_wave(4):
		return "wave 4 soul grant mismatch"
	if store.souls != Catalog.STARTING_SOULS + Catalog.souls_for_wave(4):
		return "souls should include the wave grant"
	if not store.between_wave:
		return "store should be between waves"
	if Wave.banner_text(4).find("WAVE 4 CLEARED") < 0:
		return "banner should name the cleared wave"
	var ready := Wave.ready_for_next_wave(store)
	if not bool(ready.get("ok", false)):
		return "ready_for_next_wave should succeed"
	if store.between_wave:
		return "ready should close the foundry"
	if store.wave != 5:
		return "ready should advance to wave 5"
	var shut := Wave.open_after_wave(store, 30)
	if bool(shut.get("ok", true)):
		return "wave 30 should not open the foundry"
	return ""


func _check_scene() -> String:
	root.size = Vector2i(1280, 720)
	var packed := FoundryScene.instantiate() as Control
	if packed == null:
		return "foundry scene did not instantiate"
	if packed.get_script() == null:
		return "foundry scene script failed to load"
	root.add_child(packed)
	await process_frame
	await process_frame
	if not packed.has_method("slot_card_count"):
		packed.queue_free()
		return "foundry panel methods missing"
	if int(packed.call("slot_card_count")) != 4:
		packed.queue_free()
		return "foundry should show four mod slots"
	var store: WeaponFoundryStore = packed.get("store")
	if store == null:
		packed.queue_free()
		return "scene should own a foundry store"
	store.reset_defaults()
	store.grant_souls(40)
	store.own_weapon(Catalog.RIFLE)
	packed.call("select_weapon", Catalog.RIFLE)
	packed.call("select_slot", Catalog.SLOT_SCOPE)
	await process_frame
	if str(packed.call("selected_weapon")) != Catalog.RIFLE:
		packed.queue_free()
		return "select_weapon should equip the rifle"
	var before := store.souls
	if not bool(packed.call("fit_selected")):
		packed.queue_free()
		return "scene fit should succeed with souls"
	if store.rank_of(Catalog.RIFLE, Catalog.SLOT_SCOPE) != 1:
		packed.queue_free()
		return "scene fit should raise ghost-sight scope to rank 1"
	if store.souls >= before:
		packed.queue_free()
		return "scene fit should deduct souls"
	var preview: WeaponFoundryPreview = packed.get("_preview")
	if preview == null:
		packed.queue_free()
		return "scene should own a weapon preview"
	var metrics: Dictionary = preview.metrics()
	if not bool(metrics.get("readable", false)):
		packed.queue_free()
		return "scene preview weapon should stay readable"
	packed.queue_free()
	await process_frame
	await process_frame
	return ""
