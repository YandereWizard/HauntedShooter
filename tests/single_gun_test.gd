extends SceneTree

## Single-gun loadout: one active slot, shop replace, HUD, and snapshots.
##   godot --headless --path . -s res://tests/single_gun_test.gd

const STEP := 1.0 / 60.0
const ShopPanelScript := preload("res://scripts/view/shop_panel.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["loadout", _check_loadout(db)],
		["shop", _check_shop(db)],
		["hud", _check_hud(db)],
		["snapshot", _check_snapshot(db)],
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
	if failed:
		quit(1)
		return
	print("SINGLE GUN PASS")
	quit(0)


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	return sim


func _check_loadout(db: ContentDB) -> String:
	var sim := _fresh(db, 4)
	var player := sim.players[0]
	if player.weapon_id != "starter_pistol" or player.active_slot != 0:
		return "a new defender did not start with the pistol in slot 0"
	if player.loadout.size() != 1 or str(player.loadout[0]) != "starter_pistol":
		return "a new defender carried %s" % ",".join(player.loadout)
	sim.phase = GameSimulation.Phase.COMBAT
	if sim.command_swap(player.id) or sim.command_weapon_slot(player.id, 1):
		return "a mid-wave swap command succeeded"
	if sim.command_equip(player.id, "starter_pistol"):
		return "combat allowed a gun equip"
	if player.swap_left > 0.0:
		return "swap_left was %.3f after a refused swap" % player.swap_left
	return ""


func _check_shop(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	sim.phase = GameSimulation.Phase.SHOP
	sim.wave_index = 4
	var player := sim.players[0]
	player.coins = 400
	player.gun_offers = ["rifle", "smg", "starter_pistol"]
	if not sim.command_buy_weapon(player.id, "rifle") or player.weapon_id != "rifle":
		return "buying the rifle did not put it in hand"
	if player.loadout.size() != 1 or player.active_slot != 0:
		return "buying the rifle left loadout %s slot %d" % [",".join(player.loadout), player.active_slot]
	if not player.owned_weapons.has("starter_pistol") or not player.owned_weapons.has("rifle"):
		return "the replaced pistol was not kept as owned"
	if not sim.command_buy_weapon(player.id, "smg") or player.weapon_id != "smg":
		return "buying the SMG did not replace the rifle"
	if not player.owned_weapons.has("rifle"):
		return "replacing the rifle deleted it"
	var coins := player.coins
	if not sim.command_equip(player.id, "rifle") or player.weapon_id != "rifle":
		return "an owned rifle could not be equipped from the shop"
	if player.coins != coins:
		return "equipping an owned rifle spent coins"
	var panel: Control = ShopPanelScript.new()
	root.add_child(panel)
	panel.refresh(sim, player.id)
	var text := _labels(panel)
	if not text.contains("In hand"):
		panel.queue_free()
		return "the shop did not show the gun in hand"
	if text.contains("Holster") or text.contains("Space or Y swaps") or text.contains("Replace which gun?"):
		panel.queue_free()
		return "the shop still showed a second slot or a swap hint"
	panel.queue_free()
	return ""


func _check_hud(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	sim.phase = GameSimulation.Phase.COMBAT
	var hud_script = load("res://scripts/view/hud.gd")
	if hud_script == null:
		return "the HUD script did not load"
	var hud: CanvasLayer = hud_script.new()
	if hud == null:
		return "the HUD did not instantiate"
	root.add_child(hud)
	hud.build()
	hud.refresh(sim)
	var text := _labels(hud)
	if text.contains("Empty") or text.contains("Holster") or text.contains("swaps guns"):
		hud.queue_free()
		return "the HUD still showed a holster or a swap hint"
	if not text.contains("Pistol") or not text.contains("8 / 8"):
		hud.queue_free()
		return "the HUD did not show the pistol magazine (%s)" % text
	hud.queue_free()
	return ""


func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	sim.phase = GameSimulation.Phase.SHOP
	var player := sim.players[0]
	player.coins = 200
	player.gun_offers = ["rifle"]
	if not sim.command_buy_weapon(player.id, "rifle"):
		return "could not buy the rifle for the snapshot"
	player.gun_ranks["rifle_pierce"] = 1
	var snap := sim.snapshot()
	player.take_gun("starter_pistol")
	player.owned_weapons = ["starter_pistol"]
	sim.apply_snapshot(snap)
	var restored := sim.players[0]
	if restored.weapon_id != "rifle" or restored.loadout.size() != 1 or restored.active_slot != 0:
		return "snapshot did not restore the single rifle"
	if not restored.owned_weapons.has("starter_pistol") or int(restored.gun_ranks.get("rifle_pierce", 0)) != 1:
		return "snapshot dropped an owned gun or its upgrade"
	var old := restored.to_dict()
	old["loadout"] = ["starter_pistol", "rifle"]
	old["active_slot"] = 1
	old["weapon_id"] = "rifle"
	old["swap_left"] = 0.35
	var migrated := PlayerState.from_dict(old)
	if migrated.weapon_id != "rifle" or migrated.loadout.size() != 1 or migrated.loadout[0] != "rifle":
		return "from_dict did not collapse an old two-slot loadout"
	if migrated.active_slot != 0 or migrated.swap_left > 0.0:
		return "from_dict kept a second slot or a swap lock"
	return ""


func _labels(node: Node) -> String:
	var bits: PackedStringArray = PackedStringArray()
	_collect_labels(node, bits)
	return " ".join(bits)


func _collect_labels(node: Node, bits: PackedStringArray) -> void:
	if node is Label:
		bits.append((node as Label).text)
	elif node is Button:
		bits.append((node as Button).text)
	for child in node.get_children():
		_collect_labels(child, bits)
