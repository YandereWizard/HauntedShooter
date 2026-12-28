extends SceneTree

## Weapon mastery tiers, comic skins, boss/crit tracking, JSON round-trip,
## and trophy-wall instantiation.
##   godot --headless --path . -s res://tests/weapon_mastery_test.gd

const TrackerScript := preload("res://scripts/mastery/weapon_mastery_tracker.gd")
const PaletteScript := preload("res://scripts/mastery/comic_mastery_palette.gd")
const WallScene := preload("res://scenes/mastery/weapon_mastery_wall.tscn")
const STORE := "user://weapon_mastery_test.json"

const WACKY := ["chandelier", "phonograph", "toaster", "cuckoo", "vacuum"]
const CLASSIC := ["starter_pistol", "rifle", "smg", "shotgun", "revolver", "blunderbuss", "crossbow", "tesla"]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	TrackerScript.store_path = STORE
	_wipe_store()
	var checks := [
		["roster", _check_roster()],
		["tiers", _check_tiers()],
		["crits_bosses", _check_crits_and_bosses()],
		["waves", _check_waves()],
		["skins", _check_skins()],
		["signals", _check_signals()],
		["json", _check_json_round_trip()],
		["palette", _check_palette()],
		["wall", await _check_wall()],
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
	_wipe_store()
	if failed:
		quit(1)
		return
	print("WEAPON MASTERY PASS")
	quit(0)


func _fresh() -> WeaponMasteryTracker:
	_wipe_store()
	var tracker: WeaponMasteryTracker = TrackerScript.new()
	tracker.auto_save = false
	tracker.clear_persistent()
	tracker.auto_save = true
	return tracker


func _wipe_store() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


func _check_roster() -> String:
	var ids: Array[String] = TrackerScript.discovered_ids()
	if ids.size() < 16:
		return "roster should discover every gun on main, got %d" % ids.size()
	for weapon_id in CLASSIC:
		if not ids.has(weapon_id):
			return "classic gun missing from roster: %s" % weapon_id
	for weapon_id in WACKY:
		if not ids.has(weapon_id):
			return "wacky gun missing from roster: %s" % weapon_id
	for weapon_id in ["censer", "pumpkin", "organ"]:
		if not ids.has(weapon_id):
			return "horde gun missing from roster: %s" % weapon_id
	var db := ContentDB.load_default()
	if ids.size() != db.weapons.size():
		return "discovered roster %d should match ContentDB %d" % [ids.size(), db.weapons.size()]
	var tracker := _fresh()
	if tracker.roster.size() != ids.size():
		return "tracker roster should keep every discovered gun"
	if tracker.display_name("chandelier").find("Chandelier") < 0:
		return "chandelier should keep its comic display name"
	return ""


func _check_tiers() -> String:
	if TrackerScript.tier_for_kills(0) != 0:
		return "zero kills should stay unstamped"
	if TrackerScript.tier_for_kills(14) != 0:
		return "14 kills should stay below Bronze Ink"
	if TrackerScript.tier_for_kills(15) != 1:
		return "15 kills should unlock Bronze Ink"
	if TrackerScript.tier_for_kills(50) != 2:
		return "50 kills should unlock Silver Halftone"
	if TrackerScript.tier_for_kills(125) != 3:
		return "125 kills should unlock Golden Pulp"
	if TrackerScript.tier_for_kills(250) != 4:
		return "250 kills should unlock Cursed Comic Chrome"
	if TrackerScript.tier_name(1) != "Bronze Ink":
		return "tier 1 name mismatch"
	if TrackerScript.tier_name(2) != "Silver Halftone":
		return "tier 2 name mismatch"
	if TrackerScript.tier_name(3) != "Golden Pulp":
		return "tier 3 name mismatch"
	if TrackerScript.tier_name(4) != "Cursed Comic Chrome":
		return "tier 4 name mismatch"
	var tracker := _fresh()
	tracker.add_kills("rifle", 14)
	if tracker.unlocked_tier("rifle") != 0:
		return "rifle should stay unstamped at 14 kills"
	if tracker.progress_ratio("rifle") <= 0.0:
		return "progress should move before the first stamp"
	tracker.add_kills("rifle", 1)
	if tracker.unlocked_tier("rifle") != 1:
		return "rifle should stamp Bronze Ink at 15 kills"
	tracker.add_kills("rifle", 35)
	if tracker.unlocked_tier("rifle") != 2:
		return "rifle should stamp Silver Halftone at 50 kills"
	tracker.add_kills("rifle", 75)
	if tracker.unlocked_tier("rifle") != 3:
		return "rifle should stamp Golden Pulp at 125 kills"
	tracker.add_kills("rifle", 125)
	if tracker.unlocked_tier("rifle") != 4:
		return "rifle should stamp Cursed Comic Chrome at 250 kills"
	if tracker.progress_ratio("rifle") < 0.999:
		return "max tier should fill the progress bar"
	tracker.add_kills("smg", 130)
	if tracker.unlocked_tier("smg") != 3:
		return "a 130-kill jump should unlock every stamp through Golden Pulp"
	return ""


func _check_crits_and_bosses() -> String:
	var tracker := _fresh()
	tracker.record_kill("tesla", true, false)
	tracker.record_kill("tesla", false, true)
	tracker.record_kill("tesla", true, true)
	tracker.record_crit("tesla", 2)
	tracker.record_boss_kill("tesla", 1)
	if tracker.kills_of("tesla") != 4:
		return "tesla kills should count regular, crit, and boss fells"
	if tracker.crits_of("tesla") != 4:
		return "tesla crits should include flagged kills plus extra crit records"
	if tracker.boss_kills_of("tesla") != 3:
		return "tesla boss kills should include flagged kills and record_boss_kill"
	if tracker.kills_of("rifle") != 0:
		return "rifle stats should stay isolated from tesla"
	return ""


func _check_waves() -> String:
	var tracker := _fresh()
	tracker.record_wave_cleared("shotgun", 3)
	tracker.record_wave_cleared("shotgun")
	if tracker.waves_cleared_of("shotgun") != 4:
		return "shotgun waves_cleared should total 4"
	if tracker.waves_cleared_of("organ") != 0:
		return "organ waves should stay at zero"
	return ""


func _check_skins() -> String:
	var tracker := _fresh()
	if tracker.equip_skin("vacuum", 1):
		return "locked Bronze Ink should refuse equip"
	tracker.add_kills("vacuum", 50)
	if not tracker.equip_skin("vacuum", 1):
		return "Bronze Ink should equip after 15 kills"
	if tracker.equipped_skin("vacuum") != 1:
		return "equipped skin should read Bronze Ink"
	if not tracker.equip_skin("vacuum", 2):
		return "Silver Halftone should equip at 50 kills"
	if tracker.equip_skin("vacuum", 3):
		return "Golden Pulp should stay locked at 50 kills"
	if not tracker.unequip_skin("vacuum"):
		return "unequip should restore Factory Ink"
	if tracker.equipped_skin("vacuum") != 0:
		return "unequipped gun should report skin 0"
	var palette: Dictionary = tracker.skin_palette("vacuum")
	if str(palette.get("tier_name", "")) != "Factory Ink":
		return "unequipped palette should be Factory Ink"
	tracker.equip_skin("vacuum", 2)
	palette = tracker.skin_palette("vacuum")
	if str(palette.get("stamp", "")) != "DOT":
		return "Silver Halftone palette stamp mismatch"
	if float(palette.get("halftone", 0.0)) < 0.5:
		return "Silver Halftone should raise the halftone shader param"
	return ""


func _check_signals() -> String:
	var tracker := _fresh()
	var seen := {"kills": 0, "tiers": [], "skins": []}
	tracker.kill_recorded.connect(func(_weapon_id: String, kills: int) -> void:
		seen["kills"] = kills
	)
	tracker.tier_unlocked.connect(func(_weapon_id: String, tier_name: String) -> void:
		seen["tiers"].append(tier_name)
	)
	tracker.skin_equipped.connect(func(_weapon_id: String, tier_index: int) -> void:
		seen["skins"].append(tier_index)
	)
	tracker.add_kills("cuckoo", 15)
	if int(seen["kills"]) != 15:
		return "kill_recorded should emit the new kill total"
	if seen["tiers"] != ["Bronze Ink"]:
		return "tier_unlocked should fire Bronze Ink at 15 kills"
	tracker.add_kills("cuckoo", 110)
	if seen["tiers"] != ["Bronze Ink", "Silver Halftone", "Golden Pulp"]:
		return "a jump to 125 should emit every newly unlocked stamp"
	if not tracker.equip_skin("cuckoo", 3):
		return "Golden Pulp should equip at 125 kills"
	tracker.unequip_skin("cuckoo")
	if seen["skins"] != [3, 0]:
		return "skin_equipped should emit the equipped tier, then 0 on unequip"
	return ""


func _check_json_round_trip() -> String:
	_wipe_store()
	var tracker := _fresh()
	tracker.auto_save = false
	tracker.record_kill("phonograph", true, false, 20)
	tracker.record_boss_kill("phonograph", 2)
	tracker.record_wave_cleared("phonograph", 7)
	tracker.equip_skin("phonograph", 1)
	tracker.record_kill("toaster", false, false, 9)
	var blob := tracker.to_dict()
	var encoded := JSON.stringify(blob)
	var parsed: Variant = JSON.parse_string(encoded)
	if typeof(parsed) != TYPE_DICTIONARY:
		return "mastery JSON should parse as a dictionary"
	tracker.auto_save = true
	if not tracker.save_persistent():
		return "save_persistent should write %s" % STORE
	var loaded: WeaponMasteryTracker = TrackerScript.new()
	if loaded.kills_of("phonograph") != 22:
		return "loaded phonograph kills should survive the JSON round-trip"
	if loaded.crits_of("phonograph") != 20:
		return "loaded phonograph crits should survive the JSON round-trip"
	if loaded.boss_kills_of("phonograph") != 2:
		return "loaded phonograph boss kills should survive the JSON round-trip"
	if loaded.waves_cleared_of("phonograph") != 7:
		return "loaded phonograph waves should survive the JSON round-trip"
	if loaded.equipped_skin("phonograph") != 1:
		return "loaded phonograph skin should survive the JSON round-trip"
	if loaded.kills_of("toaster") != 9:
		return "loaded toaster kills should survive the JSON round-trip"
	if loaded.unlocked_tier("phonograph") != 1:
		return "loaded phonograph should keep Bronze Ink"
	var clone: WeaponMasteryTracker = TrackerScript.new()
	clone.auto_save = false
	clone.from_dict(parsed)
	if clone.kills_of("phonograph") != 22 or clone.equipped_skin("phonograph") != 1:
		return "from_dict should restore the encoded mastery blob"
	return ""


func _check_palette() -> String:
	var bronze := PaletteScript.shader_params(1)
	var chrome := PaletteScript.shader_params(4)
	if float(bronze.get("outline_width", 0.0)) <= 2.0:
		return "Bronze Ink should keep a bold outline"
	if float(chrome.get("chrome", 0.0)) < 0.5:
		return "Cursed Comic Chrome should raise the chrome param"
	if PaletteScript.palettes().size() != 5:
		return "palette table should include Factory Ink plus four mastery skins"
	var shader: Shader = load("res://scripts/mastery/comic_mastery_skin.gdshader")
	if shader == null:
		return "comic mastery shader should load"
	return ""


func _check_wall() -> String:
	var tracker := _fresh()
	tracker.auto_save = false
	tracker.seed_demo()
	var wall: Control = WallScene.instantiate()
	root.add_child(wall)
	await process_frame
	wall.call("bind", tracker)
	wall.call("set_qa_visible", true)
	await process_frame
	var cards := int(wall.call("card_count"))
	if cards != tracker.roster.size():
		wall.queue_free()
		return "trophy wall should pin one card per discovered gun, got %d" % cards
	wall.call("select_weapon", "rifle")
	wall.call("preview_skin", "rifle", 3)
	if not bool(wall.call("equip_preview")):
		wall.queue_free()
		return "seeded rifle should equip Golden Pulp from the wall"
	if tracker.equipped_skin("rifle") != 3:
		wall.queue_free()
		return "wall equip should write Golden Pulp onto the rifle"
	if not bool(wall.call("unequip_selected")):
		wall.queue_free()
		return "wall unequip should succeed"
	if tracker.equipped_skin("rifle") != 0:
		wall.queue_free()
		return "wall unequip should clear the rifle skin"
	var before := tracker.kills_of("rifle")
	wall.call("add_qa_kills", 25)
	if tracker.kills_of("rifle") != before + 25:
		wall.queue_free()
		return "+25 Kills should credit the selected rifle"
	wall.queue_free()
	await process_frame
	return ""
