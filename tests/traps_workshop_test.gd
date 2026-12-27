extends SceneTree

## Catalog completeness, upgrade/refund math, scrap guard, JSON save/load,
## and test-trigger simulation for the yard trap workshop.
##   godot --headless --path . -s res://tests/traps_workshop_test.gd

const Catalog := preload("res://scripts/traps_workshop/trap_workshop_catalog.gd")
const StoreScript := preload("res://scripts/traps_workshop/trap_workshop_store.gd")
const Trigger := preload("res://scripts/traps_workshop/trap_workshop_trigger.gd")
const WorkshopScene := preload("res://scenes/traps_workshop/trap_workshop_scene.tscn")

const STORE := "user://trap_workshop_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe()
	var checks := [
		["catalog", _check_catalog()],
		["upgrade_refund", _check_upgrade_refund()],
		["scrap_guard", _check_scrap_guard()],
		["json", _check_json()],
		["trigger", _check_trigger()],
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
	print("TRAPS WORKSHOP PASS")
	quit(0)


func _wipe() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists("user://trap_workshop.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://trap_workshop.json"))


func _check_catalog() -> String:
	var completeness := Catalog.completeness_error()
	if completeness != "":
		return completeness
	if Catalog.IDS.size() != 4:
		return "expected four trap ids"
	var names := {
		Catalog.SPRING_COFFIN: "Spring-Loaded Coffin",
		Catalog.GARLIC_FAN: "Garlic Fan Turret",
		Catalog.PUMPKIN_COIL: "Electrified Pumpkin Coil",
		Catalog.MOLASSES_PIT: "Molasses Tar Pit",
	}
	for trap_id in Catalog.IDS:
		if Catalog.display_name(trap_id) != str(names[trap_id]):
			return "%s display name mismatch" % trap_id
		for tier in range(1, 4):
			var row := Catalog.tier_row(trap_id, tier)
			if row.is_empty():
				return "%s missing tier %d" % [trap_id, tier]
			if float(row.get("damage", 0.0)) <= 0.0:
				return "%s tier %d damage should be positive" % [trap_id, tier]
	if Catalog.tier_row("nope", 1).size() != 0:
		return "unknown trap should return empty stats"
	if str(Catalog.trap_row(Catalog.SPRING_COFFIN).get("kind", "")) != "launch":
		return "coffin should be a launch trap"
	if str(Catalog.trap_row(Catalog.GARLIC_FAN).get("kind", "")) != "cone":
		return "garlic fan should be a cone trap"
	if str(Catalog.trap_row(Catalog.PUMPKIN_COIL).get("kind", "")) != "chain":
		return "pumpkin coil should be a chain trap"
	if str(Catalog.trap_row(Catalog.MOLASSES_PIT).get("kind", "")) != "slow":
		return "molasses pit should be a slow trap"
	if float(Catalog.tier_row(Catalog.MOLASSES_PIT, 1).get("fire_mult", 0.0)) != 2.0:
		return "molasses should double fire/explosion damage"
	return ""


func _check_upgrade_refund() -> String:
	var store: TrapWorkshopStore = StoreScript.new(STORE)
	store.reset_defaults()
	if store.scrap != Catalog.STARTING_SCRAP:
		return "fresh store should start with %d scrap" % Catalog.STARTING_SCRAP
	for trap_id in Catalog.IDS:
		if store.tier_of(trap_id) != 1:
			return "%s should start at tier 1" % trap_id
	var coffin_t1 := Catalog.tier_row(Catalog.SPRING_COFFIN, 1)
	var coffin_t2 := Catalog.tier_row(Catalog.SPRING_COFFIN, 2)
	var cost := Catalog.next_upgrade_cost(Catalog.SPRING_COFFIN, 1)
	if cost != int(coffin_t2.get("upgrade_cost", -1)):
		return "tier 2 cost should match catalog"
	var before := store.scrap
	if not store.upgrade(Catalog.SPRING_COFFIN):
		return "coffin upgrade to tier 2 should succeed"
	if store.tier_of(Catalog.SPRING_COFFIN) != 2:
		return "coffin should be tier 2 after upgrade"
	if store.scrap != before - cost:
		return "upgrade should spend %d scrap" % cost
	var live := store.stats_of(Catalog.SPRING_COFFIN)
	if float(live.get("damage", 0.0)) != float(coffin_t2.get("damage", 0.0)):
		return "tier 2 damage should apply after upgrade"
	if float(live.get("damage", 0.0)) <= float(coffin_t1.get("damage", 0.0)):
		return "tier 2 damage should beat tier 1"
	if not store.upgrade(Catalog.SPRING_COFFIN):
		return "coffin upgrade to tier 3 should succeed"
	if store.tier_of(Catalog.SPRING_COFFIN) != 3:
		return "coffin should reach tier 3"
	if store.upgrade(Catalog.SPRING_COFFIN):
		return "tier 3 should refuse another upgrade"
	var t3_cost := Catalog.refund_value(Catalog.SPRING_COFFIN, 3)
	var scrap_at_max := store.scrap
	if not store.refund(Catalog.SPRING_COFFIN):
		return "refund from tier 3 should succeed"
	if store.tier_of(Catalog.SPRING_COFFIN) != 2:
		return "refund should drop to tier 2"
	if store.scrap != scrap_at_max + t3_cost:
		return "refund should return the tier 3 upgrade cost"
	if not store.refund(Catalog.SPRING_COFFIN):
		return "refund from tier 2 should succeed"
	if store.tier_of(Catalog.SPRING_COFFIN) != 1:
		return "refund should return to tier 1"
	if store.scrap != before:
		return "full upgrade/refund cycle should restore starting scrap"
	if store.refund(Catalog.SPRING_COFFIN):
		return "tier 1 should refuse refund"
	return ""


func _check_scrap_guard() -> String:
	var store: TrapWorkshopStore = StoreScript.new(STORE)
	store.reset_defaults()
	store.scrap = 3
	var cost := store.upgrade_cost(Catalog.PUMPKIN_COIL)
	if cost <= 3:
		return "pumpkin coil upgrade should cost more than 3 scrap"
	if store.can_upgrade(Catalog.PUMPKIN_COIL):
		return "can_upgrade should fail when scrap is short"
	if store.upgrade(Catalog.PUMPKIN_COIL):
		return "upgrade should fail with insufficient scrap"
	if store.last_error != "insufficient scrap":
		return "insufficient scrap should set last_error"
	if store.scrap != 3:
		return "failed upgrade should not spend scrap"
	if store.tier_of(Catalog.PUMPKIN_COIL) != 1:
		return "failed upgrade should leave tier unchanged"
	store.scrap = cost
	if not store.upgrade(Catalog.PUMPKIN_COIL):
		return "upgrade should succeed once scrap matches cost"
	if store.scrap != 0:
		return "exact scrap payment should empty the wallet"
	return ""


func _check_json() -> String:
	var store: TrapWorkshopStore = StoreScript.new(STORE)
	store.reset_defaults()
	store.grant_scrap(30)
	if not store.upgrade(Catalog.GARLIC_FAN):
		return "garlic fan upgrade should succeed before save"
	if not store.upgrade(Catalog.MOLASSES_PIT):
		return "molasses upgrade should succeed before save"
	var scrap_now := store.scrap
	if not store.save():
		return "save should write workshop JSON"
	if not FileAccess.file_exists(STORE):
		return "workshop JSON file missing after save"
	var loaded: TrapWorkshopStore = StoreScript.new(STORE)
	loaded.reset_defaults()
	if not loaded.load_from_disk():
		return "load should read workshop JSON"
	if loaded.scrap != scrap_now:
		return "loaded scrap mismatch"
	if loaded.tier_of(Catalog.GARLIC_FAN) != 2:
		return "loaded garlic fan tier mismatch"
	if loaded.tier_of(Catalog.MOLASSES_PIT) != 2:
		return "loaded molasses tier mismatch"
	if loaded.tier_of(Catalog.SPRING_COFFIN) != 1:
		return "untouched coffin should stay tier 1"
	var file := FileAccess.open(STORE, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return "saved file should be a JSON object"
	if int((parsed as Dictionary).get("scrap", -1)) != scrap_now:
		return "JSON scrap field mismatch"
	return ""


func _check_trigger() -> String:
	var dummy := Trigger.make_dummy()
	var coffin := Trigger.fire(Catalog.SPRING_COFFIN, 2, dummy)
	if not bool(coffin.get("ok", false)):
		return "coffin trigger should succeed"
	if not bool(coffin.get("launched", false)):
		return "coffin should launch the dummy"
	if float(coffin.get("dummy_hp", 120.0)) >= 120.0:
		return "coffin should damage the dummy"
	if str(coffin.get("burst", "")) != "BOING!":
		return "coffin burst should read BOING!"
	var garlic := Trigger.fire(Catalog.GARLIC_FAN, 3, dummy)
	if float(garlic.get("pushed", 0.0)) <= 0.0:
		return "garlic fan should push the dummy"
	if not bool(garlic.get("weakened", false)):
		return "garlic fan should weaken vampire/ghost dummy"
	var extras: Array = [{"id": "a"}, {"id": "b"}, {"id": "c"}, {"id": "d"}]
	var coil := Trigger.fire(Catalog.PUMPKIN_COIL, 3, dummy, extras)
	if int(coil.get("chained", 0)) != 5:
		return "tier 3 coil should chain 5 hops, got %s" % coil.get("chained", 0)
	var pit := Trigger.fire(Catalog.MOLASSES_PIT, 1, dummy)
	if not bool(pit.get("slowed", false)):
		return "molasses should slow the dummy"
	if float(pit.get("fire_mult", 0.0)) != 2.0:
		return "molasses should report fire multiplier 2"
	var store: TrapWorkshopStore = StoreScript.new(STORE)
	store.reset_defaults()
	store.grant_scrap(40)
	store.upgrade(Catalog.SPRING_COFFIN)
	var from_store := Trigger.fire_from_store(store, Catalog.SPRING_COFFIN, dummy)
	if int(from_store.get("tier", 0)) != 2:
		return "store trigger should use the owned tier"
	var zombie := Trigger.make_dummy("plain")
	zombie["tags"] = ["zombie"]
	var garlic_zombie := Trigger.fire(Catalog.GARLIC_FAN, 1, zombie)
	if bool(garlic_zombie.get("weakened", false)):
		return "garlic weaken should skip plain zombies"
	if float(garlic_zombie.get("pushed", 0.0)) <= 0.0:
		return "garlic should still push plain zombies"
	return ""


func _check_scene() -> String:
	root.size = Vector2i(1280, 720)
	var packed := WorkshopScene.instantiate() as Control
	if packed == null:
		return "workshop scene did not instantiate"
	root.add_child(packed)
	await process_frame
	await process_frame
	if int(packed.call("card_count")) != 4:
		packed.queue_free()
		return "workshop should show four trap cards"
	packed.call("select_trap", Catalog.PUMPKIN_COIL)
	await process_frame
	if str(packed.call("selected_trap")) != Catalog.PUMPKIN_COIL:
		packed.queue_free()
		return "select_trap should focus the pumpkin coil"
	var store: TrapWorkshopStore = packed.get("store")
	if store == null:
		packed.queue_free()
		return "scene should own a workshop store"
	store.reset_defaults()
	store.grant_scrap(40)
	packed.call("_refresh")
	if not bool(packed.call("upgrade_selected")):
		packed.queue_free()
		return "scene upgrade should succeed with scrap"
	if store.tier_of(Catalog.PUMPKIN_COIL) != 2:
		packed.queue_free()
		return "scene upgrade should raise pumpkin coil to tier 2"
	var result: Dictionary = packed.call("test_trigger")
	if not bool(result.get("ok", false)):
		packed.queue_free()
		return "scene test trigger should fire"
	if str(result.get("trap_id", "")) != Catalog.PUMPKIN_COIL:
		packed.queue_free()
		return "scene test trigger should use the selected trap"
	if float(result.get("dummy_hp", 120.0)) >= 120.0:
		packed.queue_free()
		return "scene test trigger should damage the dummy"
	if not bool(packed.call("refund_selected")):
		packed.queue_free()
		return "scene refund should succeed after upgrade"
	if store.tier_of(Catalog.PUMPKIN_COIL) != 1:
		packed.queue_free()
		return "scene refund should restore tier 1"
	packed.queue_free()
	await process_frame
	return ""
