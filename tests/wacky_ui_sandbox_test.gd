extends SceneTree

## Sandbox Mode, Estate Ledger weapon previews, and Armory icon loading.
##   godot --headless --path . -s res://tests/wacky_ui_sandbox_test.gd

const STORE := "user://meta_profile_sandbox_test.json"
const SANDBOX := "user://sandbox_test.cfg"
const WACKY: Array[String] = ["chandelier", "phonograph", "toaster"]
const LedgerScript := preload("res://scripts/view/meta_ledger.gd")
const ShopPanelScript := preload("res://scripts/view/shop_panel.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	MetaProgression.begin_test_store(STORE)
	MetaProgression.begin_test_sandbox(SANDBOX)
	var db := ContentDB.load_default()
	var checks := [
		["icons", _check_icons()],
		["sandbox", _check_sandbox(db)],
		["preview", _check_preview()],
		["armory", _check_armory(db)],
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
	_cleanup()
	if failed:
		quit(1)
		return
	print("WACKY UI SANDBOX PASS")
	quit(0)


func _cleanup() -> void:
	MetaProgression.set_sandbox(false)
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists(SANDBOX):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SANDBOX))
	MetaProgression.store_path = MetaProgression.PATH
	MetaProgression.sandbox_path = MetaProgression.SANDBOX_PATH


func _fresh(db: ContentDB) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 3, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], "northgate")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	return sim


func _check_icons() -> String:
	for id in MetaProgression.WEAPON_ORDER:
		var tex := WeaponIcons.texture(id)
		if tex == null:
			return "%s armory icon did not load" % id
		if tex.get_width() < 32 or tex.get_height() < 32:
			return "%s armory icon is too small (%dx%d)" % [id, tex.get_width(), tex.get_height()]
	for id in WACKY:
		var tex := WeaponIcons.texture(id)
		if tex.get_width() != 256 or tex.get_height() != 256:
			return "%s custom icon should be a 256 square, got %dx%d" % [id, tex.get_width(), tex.get_height()]
		if not FileAccess.file_exists(WeaponIcons.path_for(id)):
			return "%s icon file missing" % id
	return ""


func _seed_profile() -> Dictionary:
	var profile := MetaProgression.default_profile()
	profile["account_xp"] = 180
	profile["gold"] = 77
	profile["upgrades"]["powder"] = 2
	profile["upgrades"]["foundations"] = 1
	MetaProgression.save_profile(profile)
	return MetaProgression.load_profile()


func _profile_bytes() -> String:
	if not FileAccess.file_exists(STORE):
		return ""
	return FileAccess.get_file_as_string(STORE)


func _check_sandbox(db: ContentDB) -> String:
	var seeded := _seed_profile()
	if int(seeded["account_level"]) != 3:
		return "seed profile should stand at account level 3"
	var before := _profile_bytes()
	if before.find("chandelier") >= 0:
		return "a level 3 save should not list the chandelier as unlocked"
	MetaProgression.set_sandbox(true)
	if not MetaProgression.sandbox_on():
		return "sandbox toggle did not stay on"
	if _profile_bytes() != before:
		return "turning sandbox on rewrote meta_profile.json"
	var kept := MetaProgression.load_profile()
	if int(kept["account_xp"]) != 180 or int(kept["gold"]) != 77:
		return "sandbox changed saved XP or gold"
	if int(kept["account_level"]) != 3:
		return "sandbox changed saved account level"
	if MetaProgression.upgrade_rank(kept, "powder") != 2 or MetaProgression.upgrade_rank(kept, "foundations") != 1:
		return "sandbox changed saved upgrade ranks"
	if (kept["unlocked_weapons"] as Array).has("chandelier"):
		return "sandbox wrote wacky unlocks into the saved profile"
	var loadout := MetaProgression.run_loadout()
	if not bool(loadout.get("sandbox_unlock_all", false)):
		return "sandbox loadout did not raise the unlock-all flag"
	if int(loadout.get("account_level", 0)) != 3:
		return "sandbox loadout hid the real account level"
	for id in MetaProgression.WEAPON_ORDER:
		if not (loadout["unlocked_weapons"] as Array).has(id):
			return "sandbox loadout left %s locked" % id
	var sim := _fresh(db)
	sim.apply_meta_loadouts([loadout])
	sim.wave_index = 4
	sim.phase = GameSimulation.Phase.SHOP
	if not sim.sandbox_unlock_all:
		return "sandbox loadout did not reach the simulation"
	for id in WACKY:
		var data: WeaponData = db.weapons[id]
		if not sim.weapon_available(sim.players[0], data):
			return "%s should be shop-available in sandbox at wave 5" % id
	sim.players[0].coins = 400
	sim.players[0].coin_cents = 40000
	sim._roll_gun_offers(sim.players[0])
	for id in WACKY:
		if not sim.players[0].gun_offers.has(id):
			return "sandbox shop offers left out %s" % id
	if not sim.command_buy_weapon(sim.players[0].id, "chandelier"):
		return "sandbox could not buy the chandelier at the wave-5 shop"
	if sim.players[0].weapon_id != "chandelier":
		return "sandbox buy did not put the chandelier in hand"
	MetaProgression.set_sandbox(false)
	if MetaProgression.sandbox_on():
		return "sandbox toggle did not turn off"
	if _profile_bytes() != before:
		return "turning sandbox off rewrote meta_profile.json"
	var restored := MetaProgression.load_profile()
	if int(restored["account_level"]) != 3 or int(restored["gold"]) != 77:
		return "real account state drifted after sandbox off"
	if MetaProgression.upgrade_rank(restored, "powder") != 2:
		return "real powder rank drifted after sandbox off"
	var locked := MetaProgression.run_loadout()
	if bool(locked.get("sandbox_unlock_all", false)):
		return "sandbox flag stayed on after toggle off"
	if (locked["unlocked_weapons"] as Array).has("chandelier"):
		return "chandelier stayed unlocked after sandbox off"
	var closed := _fresh(db)
	closed.apply_meta_loadouts([locked])
	closed.wave_index = 4
	if closed.weapon_meta_unlocked(closed.players[0], db.weapons["chandelier"]):
		return "chandelier should lock again when sandbox is off"
	if closed.weapon_available(closed.players[0], db.weapons["chandelier"]):
		return "chandelier should stay wave-locked at the wave-5 shop when sandbox is off"
	return ""


func _check_preview() -> String:
	_seed_profile()
	MetaProgression.set_sandbox(false)
	var ledger: Control = LedgerScript.new()
	root.add_child(ledger)
	ledger.call("open")
	ledger.call("select_weapon", "chandelier")
	var snap: Dictionary = ledger.call("preview_snapshot")
	if str(snap.get("weapon_id", "")) != "chandelier":
		ledger.queue_free()
		return "ledger preview did not select the chandelier"
	if str(snap.get("name", "")).find("Cursed Chandelier") < 0:
		ledger.queue_free()
		return "preview card missed the chandelier name"
	if str(snap.get("unlock", "")) != "Level 11":
		ledger.queue_free()
		return "locked chandelier should show Level 11, got %s" % str(snap.get("unlock", ""))
	if str(snap.get("blurb", "")).find("wax") < 0:
		ledger.queue_free()
		return "preview card missed the chandelier blurb"
	var paths := str(snap.get("paths", ""))
	if paths.find("Rank 3") < 0 or paths.find("Rank 5") < 0:
		ledger.queue_free()
		return "preview card missed the Rank 3 / Rank 5 highlights"
	if paths.find("Warm Tallow") < 0 or paths.find("Grand Ballroom Drop") < 0:
		ledger.queue_free()
		return "preview card missed the chandelier payoff names"
	if paths.find("R5") < 0:
		ledger.queue_free()
		return "preview card hid the Rank 5 payoff line"
	if not bool(snap.get("icon", false)):
		ledger.queue_free()
		return "preview card did not load the chandelier icon"
	var chip := ledger.find_child("UnlockChip_chandelier", true, false)
	if chip == null:
		ledger.queue_free()
		return "unlock strip is missing the chandelier chip"
	if chip.find_child("GunIcon", true, false) == null:
		ledger.queue_free()
		return "unlock strip chip is missing the chandelier icon"
	ledger.call("select_weapon", "rifle")
	var rifle: Dictionary = ledger.call("preview_snapshot")
	if str(rifle.get("name", "")).find("Rifle") < 0:
		ledger.queue_free()
		return "preview card did not switch to the rifle"
	if str(rifle.get("paths", "")).find("Marksman") < 0:
		ledger.queue_free()
		return "rifle preview missed its path summary"
	MetaProgression.set_sandbox(true)
	ledger.call("refresh")
	ledger.call("select_weapon", "toaster")
	var toasted: Dictionary = ledger.call("preview_snapshot")
	if str(toasted.get("unlock", "")) != "Unlocked":
		ledger.queue_free()
		return "sandbox preview should mark the toaster Unlocked"
	if str(toasted.get("paths", "")).find("Burnt Offering") < 0:
		ledger.queue_free()
		return "toaster preview missed the Rank 5 payoff"
	var toggle := ledger.call("sandbox_toggle") as CheckButton
	if toggle == null or toggle.text.find("Sandbox Mode") < 0:
		ledger.queue_free()
		return "ledger is missing the Sandbox Mode toggle"
	if not toggle.button_pressed:
		ledger.queue_free()
		return "sandbox toggle did not show the on state"
	ledger.queue_free()
	MetaProgression.set_sandbox(false)
	return ""


func _check_armory(db: ContentDB) -> String:
	_seed_profile()
	MetaProgression.set_sandbox(true)
	var sim := _fresh(db)
	sim.apply_meta_loadouts([MetaProgression.run_loadout()])
	sim.wave_index = 4
	sim.phase = GameSimulation.Phase.SHOP
	sim.players[0].coins = 400
	sim.players[0].coin_cents = 40000
	sim._roll_gun_offers(sim.players[0])
	var panel: Control = ShopPanelScript.new()
	root.add_child(panel)
	panel.refresh(sim, sim.players[0].id)
	var icons := 0
	for id in WACKY:
		if not _panel_has_gun(panel, id):
			panel.queue_free()
			MetaProgression.set_sandbox(false)
			return "sandbox armory did not show %s" % id
		icons += 1
	if icons != 3:
		panel.queue_free()
		return "sandbox armory missed a wacky gun card"
	var gun_icons := _count_icons(panel)
	if gun_icons < 3:
		panel.queue_free()
		MetaProgression.set_sandbox(false)
		return "armory gun cards did not load custom icons (%d)" % gun_icons
	panel.queue_free()
	MetaProgression.set_sandbox(false)
	return ""


func _panel_has_gun(node: Node, weapon_id: String) -> bool:
	var data_name := ""
	match weapon_id:
		"chandelier":
			data_name = "Cursed Chandelier"
		"phonograph":
			data_name = "Graveyard Phonograph"
		"toaster":
			data_name = "Gargoyle Toaster-Cannon"
	return _labels(node).find(data_name) >= 0 or _has_icon(node, weapon_id)


func _has_icon(node: Node, weapon_id: String) -> bool:
	if node is TextureRect and (node as TextureRect).texture == WeaponIcons.texture(weapon_id):
		return true
	for child in node.get_children():
		if _has_icon(child, weapon_id):
			return true
	return false


func _count_icons(node: Node) -> int:
	var n := 0
	if node is TextureRect and str(node.name) == "GunIcon" and (node as TextureRect).texture != null:
		n += 1
	for child in node.get_children():
		n += _count_icons(child)
	return n


func _labels(node: Node) -> String:
	var bits: PackedStringArray = PackedStringArray()
	if node is Label:
		bits.append((node as Label).text)
	if node is Button:
		bits.append((node as Button).text)
	for child in node.get_children():
		bits.append(_labels(child))
	return " ".join(bits)
