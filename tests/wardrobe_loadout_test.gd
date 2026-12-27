extends SceneTree

## Wardrobe catalog, unlocks, persistence, and bench UI.
##   godot --headless --path . -s res://tests/wardrobe_loadout_test.gd

const Catalog := preload("res://scripts/wardrobe/wardrobe_catalog.gd")
const StoreScript := preload("res://scripts/wardrobe/wardrobe_store.gd")
const BenchScene := preload("res://scenes/wardrobe/wardrobe_bench.tscn")
const STORE := "user://wardrobe_loadout_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	StoreScript.store_path = STORE
	_wipe()
	var checks := [
		["catalog", _check_catalog()],
		["unlocks", _check_unlocks()],
		["defaults", _check_defaults()],
		["equip", _check_equip()],
		["randomize", _check_randomize()],
		["persist", _check_persist()],
		["corrupt", _check_corrupt_and_fallback()],
		["preview_unlock_all", _check_preview_unlock_all()],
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
	var ui_message := await _check_ui()
	if ui_message != "":
		push_error(ui_message)
		print("FAIL ui: ", ui_message)
		failed = true
	else:
		print("PASS ui")
	_wipe()
	StoreScript.store_path = StoreScript.PATH
	if failed:
		quit(1)
		return
	print("WARDROBE LOADOUT PASS")
	quit(0)


func _wipe() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


func _fresh() -> WardrobeStore:
	_wipe()
	var store: WardrobeStore = StoreScript.new()
	store.reset_defaults()
	return store


func _check_catalog() -> String:
	var counts: Dictionary = Catalog.catalog_counts()
	if int(counts.get("defenders", 0)) != 3:
		return "catalog should list 3 defenders"
	if int(counts.get("slots", 0)) != 3:
		return "catalog should list 3 slots"
	if Catalog.defender_ids() != ["barnaby", "agnes", "goth"]:
		return "defender ids should be barnaby, agnes, goth"
	if Catalog.defender_name("barnaby") != "Barnaby Wick":
		return "barnaby display name mismatch"
	if Catalog.defender_name("agnes") != "Agnes":
		return "agnes display name mismatch"
	if Catalog.defender_name("goth") != "Goth":
		return "goth display name mismatch"
	for slot in Catalog.SLOTS:
		if Catalog.item_ids(slot).size() != 4:
			return "%s should have 4 options" % slot
		for item_id in Catalog.item_ids(slot):
			var row: Dictionary = Catalog.item(slot, item_id)
			if str(row.get("id", "")) != item_id:
				return "%s/%s id mismatch" % [slot, item_id]
			if str(row.get("unlock", "")) not in Catalog.UNLOCK_KINDS:
				return "%s/%s has unknown unlock kind" % [slot, item_id]
	if Catalog.item_name("hat", "classic_brim") != "Classic Brim":
		return "Classic Brim missing"
	if Catalog.item_name("hat", "tinfoil_witch_cone") != "Tin-Foil Witch Cone":
		return "Tin-Foil Witch Cone missing"
	if Catalog.item_name("hat", "pumpkin_crown") != "Pumpkin Crown":
		return "Pumpkin Crown missing"
	if Catalog.item_name("hat", "brass_goggles") != "Brass Goggles":
		return "Brass Goggles missing"
	if Catalog.item_name("charm", "lucky_skull") != "Lucky Skull":
		return "Lucky Skull missing"
	if Catalog.item_name("charm", "candy_corn") != "Candy Corn":
		return "Candy Corn missing"
	if Catalog.item_name("charm", "silver_bell") != "Silver Bell":
		return "Silver Bell missing"
	if Catalog.item_name("charm", "tiny_ghost") != "Tiny Ghost":
		return "Tiny Ghost missing"
	var cloak_ids: Array[String] = Catalog.item_ids("cloak")
	if cloak_ids.size() != 4:
		return "cloak palettes should have 4 schemes"
	return ""


func _check_unlocks() -> String:
	var progress := Catalog.empty_progress()
	if not Catalog.is_unlocked("hat", "classic_brim", progress, false):
		return "classic brim should be default unlocked"
	if Catalog.is_unlocked("hat", "tinfoil_witch_cone", progress, false):
		return "tin-foil cone should start locked"
	if Catalog.is_unlocked("hat", "pumpkin_crown", progress, false):
		return "pumpkin crown should start locked"
	if Catalog.is_unlocked("hat", "brass_goggles", progress, false):
		return "brass goggles should start locked"
	progress["waves_cleared"] = 5
	if not Catalog.is_unlocked("hat", "tinfoil_witch_cone", progress, false):
		return "tin-foil cone should unlock at 5 waves"
	if not Catalog.is_unlocked("charm", "candy_corn", progress, false):
		return "candy corn should unlock at 3 waves"
	if Catalog.is_unlocked("cloak", "pumpkin_punch", progress, false):
		return "pumpkin punch needs 8 waves"
	progress["waves_cleared"] = 8
	if not Catalog.is_unlocked("cloak", "pumpkin_punch", progress, false):
		return "pumpkin punch should unlock at 8 waves"
	progress["bosses_defeated"] = 1
	if not Catalog.is_unlocked("hat", "pumpkin_crown", progress, false):
		return "pumpkin crown should unlock after 1 boss"
	if Catalog.is_unlocked("cloak", "violet_chapel", progress, false):
		return "violet chapel needs 2 bosses"
	progress["bosses_defeated"] = 3
	if not Catalog.is_unlocked("cloak", "violet_chapel", progress, false):
		return "violet chapel should unlock after 2 bosses"
	if not Catalog.is_unlocked("charm", "silver_bell", progress, false):
		return "silver bell should unlock after 3 bosses"
	progress["endless_wave"] = 8
	if not Catalog.is_unlocked("hat", "brass_goggles", progress, false):
		return "brass goggles should unlock at endless wave 8"
	if Catalog.is_unlocked("cloak", "teal_moon", progress, false):
		return "teal moon needs endless wave 12"
	progress["endless_wave"] = 16
	if not Catalog.is_unlocked("cloak", "teal_moon", progress, false):
		return "teal moon should unlock at endless wave 12"
	if not Catalog.is_unlocked("charm", "tiny_ghost", progress, false):
		return "tiny ghost should unlock at endless wave 16"
	if Catalog.unlock_label("hat", "classic_brim") != "Starter kit":
		return "default unlock label mismatch"
	if Catalog.unlock_label("hat", "pumpkin_crown") != "Defeat 1 boss":
		return "boss unlock label mismatch"
	if not Catalog.is_unlocked("charm", "tiny_ghost", Catalog.empty_progress(), true):
		return "preview_unlock_all should open every charm"
	return ""


func _check_defaults() -> String:
	var store := _fresh()
	for defender_id in Catalog.defender_ids():
		var loadout: Dictionary = store.equipped_for(defender_id)
		if str(loadout.get("hat", "")) != "classic_brim":
			return "%s default hat should be classic_brim" % defender_id
		if str(loadout.get("cloak", "")) != "parchment_ink":
			return "%s default cloak should be parchment_ink" % defender_id
		if str(loadout.get("charm", "")) != "lucky_skull":
			return "%s default charm should be lucky_skull" % defender_id
	if store.preview_unlock_all:
		return "preview_unlock_all should start off"
	return ""


func _check_equip() -> String:
	var store := _fresh()
	if store.equip_item("barnaby", "hat", "pumpkin_crown"):
		return "locked pumpkin crown should not equip"
	if store.equipped_item("barnaby", "hat") != "classic_brim":
		return "failed equip should keep the default hat"
	store.set_progress(8, 1, 0)
	if not store.equip_item("barnaby", "hat", "pumpkin_crown"):
		return "pumpkin crown should equip after 1 boss"
	if not store.equip_item("barnaby", "cloak", "pumpkin_punch"):
		return "pumpkin punch should equip after 8 waves"
	if not store.equip_item("agnes", "hat", "tinfoil_witch_cone"):
		return "agnes should equip the tin-foil cone"
	if store.equipped_item("barnaby", "hat") != "pumpkin_crown":
		return "barnaby hat did not stick"
	if store.equipped_item("agnes", "hat") != "tinfoil_witch_cone":
		return "agnes hat did not stick"
	if store.equipped_item("goth", "hat") != "classic_brim":
		return "goth hat should stay default"
	if store.equip_loadout("goth", {"hat": "brass_goggles", "cloak": "parchment_ink", "charm": "lucky_skull"}):
		return "goggles should stay locked without endless progress"
	if store.equip_item("nobody", "hat", "classic_brim"):
		return "unknown defender should not equip"
	return ""


func _check_randomize() -> String:
	var store := _fresh()
	store.set_progress(5, 1, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var seen_hats := {}
	for _i in 24:
		var loadout: Dictionary = store.randomize_loadout("goth", rng)
		for slot in Catalog.SLOTS:
			var item_id := str(loadout.get(slot, ""))
			if not store.is_unlocked(slot, item_id):
				return "randomize picked locked %s/%s" % [slot, item_id]
		seen_hats[str(loadout.get("hat", ""))] = true
	if seen_hats.has("brass_goggles"):
		return "randomize should not pick locked goggles"
	if not seen_hats.has("classic_brim") and not seen_hats.has("tinfoil_witch_cone") and not seen_hats.has("pumpkin_crown"):
		return "randomize never picked an unlocked hat"
	return ""


func _check_persist() -> String:
	var store := _fresh()
	store.set_progress(8, 3, 16)
	store.set_preview_unlock_all(false)
	if not store.equip_loadout("barnaby", {"hat": "brass_goggles", "cloak": "teal_moon", "charm": "tiny_ghost"}):
		return "fully unlocked barnaby look should equip"
	if not store.equip_loadout("agnes", {"hat": "pumpkin_crown", "cloak": "violet_chapel", "charm": "silver_bell"}):
		return "fully unlocked agnes look should equip"
	if not store.equip_item("goth", "charm", "candy_corn"):
		return "goth candy corn should equip"
	if not store.save_to_disk():
		return "wardrobe save failed"
	var loaded: WardrobeStore = StoreScript.new()
	if not loaded.load_from_disk():
		return "wardrobe load failed"
	if loaded.equipped_item("barnaby", "hat") != "brass_goggles":
		return "barnaby hat did not persist"
	if loaded.equipped_item("barnaby", "cloak") != "teal_moon":
		return "barnaby cloak did not persist"
	if loaded.equipped_item("agnes", "charm") != "silver_bell":
		return "agnes charm did not persist"
	if loaded.equipped_item("goth", "charm") != "candy_corn":
		return "goth charm did not persist"
	if int(loaded.progress.get("endless_wave", 0)) != 16:
		return "endless progress did not persist"
	return ""


func _check_corrupt_and_fallback() -> String:
	_wipe()
	var file := FileAccess.open(STORE, FileAccess.WRITE)
	file.store_string("{ this is not json")
	file.close()
	var store: WardrobeStore = StoreScript.new()
	if store.load_from_disk():
		return "corrupt json should fail load"
	if store.equipped_item("barnaby", "hat") != "classic_brim":
		return "corrupt json should restore default hat"

	_wipe()
	file = FileAccess.open(STORE, FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"schema": 1,
		"preview_unlock_all": false,
		"progress": {"waves_cleared": 0, "bosses_defeated": 0, "endless_wave": 0},
		"equipped": {
			"barnaby": {"hat": "not_a_hat", "cloak": "teal_moon", "charm": "tiny_ghost"},
			"agnes": {"hat": "pumpkin_crown", "cloak": 12, "charm": "candy_corn"},
			"goth": "nope",
			"stranger": {"hat": "classic_brim"},
		},
	}))
	file.close()
	store = StoreScript.new()
	if not store.load_from_disk():
		return "partial wardrobe json should still load"
	if store.equipped_item("barnaby", "hat") != "classic_brim":
		return "unknown hat should fall back to classic_brim"
	if store.equipped_item("barnaby", "cloak") != "parchment_ink":
		return "locked teal moon should fall back to parchment_ink"
	if store.equipped_item("barnaby", "charm") != "lucky_skull":
		return "locked tiny ghost should fall back to lucky_skull"
	if store.equipped_item("agnes", "hat") != "classic_brim":
		return "locked pumpkin crown should fall back"
	if store.equipped_item("agnes", "cloak") != "parchment_ink":
		return "invalid cloak type should fall back"
	if store.equipped_item("goth", "charm") != "lucky_skull":
		return "invalid goth payload should restore defaults"
	if store.equipped_for("stranger").get("hat", "") != "classic_brim":
		return "unknown defender lookup should fall back to barnaby defaults"
	return ""


func _check_preview_unlock_all() -> String:
	var store := _fresh()
	store.set_preview_unlock_all(true)
	if not store.is_unlocked("hat", "brass_goggles"):
		return "preview unlock all should open brass goggles"
	if not store.equip_item("goth", "hat", "brass_goggles"):
		return "preview unlock all should allow equipping goggles"
	store.set_preview_unlock_all(false)
	if store.equipped_item("goth", "hat") != "classic_brim":
		return "turning preview unlock all off should drop still-locked gear"
	store.set_preview_unlock_all(true)
	store.save_to_disk()
	var loaded: WardrobeStore = StoreScript.new()
	loaded.load_from_disk()
	if not loaded.preview_unlock_all:
		return "preview_unlock_all should persist"
	return ""


func _check_ui() -> String:
	root.size = Vector2i(1280, 720)
	var store := _fresh()
	store.set_progress(6, 1, 0)
	var bench := BenchScene.instantiate() as WardrobeBench
	if bench == null:
		return "wardrobe bench scene did not instantiate"
	root.add_child(bench)
	await process_frame
	bench.open(store)
	await process_frame
	if not bench.visible:
		bench.queue_free()
		return "wardrobe bench should be visible after open"
	if bench.current_defender() != "barnaby":
		bench.queue_free()
		return "bench should open on Barnaby Wick"
	if bench.is_item_locked("hat", "classic_brim"):
		bench.queue_free()
		return "classic brim should show unlocked"
	if not bench.is_item_locked("hat", "brass_goggles"):
		bench.queue_free()
		return "brass goggles should show locked"
	if bench.lock_badge_text("hat", "brass_goggles") != "LOCKED":
		bench.queue_free()
		return "locked hat should read LOCKED"
	if bench.select_item("hat", "brass_goggles"):
		bench.queue_free()
		return "selecting a locked hat should fail"
	if not bench.select_item("hat", "pumpkin_crown"):
		bench.queue_free()
		return "pumpkin crown should preview after 1 boss"
	if str(bench.preview_loadout().get("hat", "")) != "pumpkin_crown":
		bench.queue_free()
		return "preview hat should be pumpkin crown"
	if str(bench.paperdoll_look().get("hat", "")) != "pumpkin_crown":
		bench.queue_free()
		return "paperdoll should wear the preview hat"
	if str(bench.equipped_loadout().get("hat", "")) != "classic_brim":
		bench.queue_free()
		return "preview should not save until Equip"
	if not bench.confirm_equip():
		bench.queue_free()
		return "equip confirmation failed"
	if store.equipped_item("barnaby", "hat") != "pumpkin_crown":
		bench.queue_free()
		return "equip should write barnaby pumpkin crown"
	bench.select_defender("agnes")
	await process_frame
	if bench.current_defender() != "agnes":
		bench.queue_free()
		return "agnes tab did not select"
	if not bench.select_item("hat", "tinfoil_witch_cone"):
		bench.queue_free()
		return "tin-foil cone should preview after 6 waves"
	bench.randomize_preview(7)
	await process_frame
	var rolled: Dictionary = bench.preview_loadout()
	for slot in Catalog.SLOTS:
		if bench.is_item_locked(slot, str(rolled.get(slot, ""))):
			bench.queue_free()
			return "randomize preview included a locked %s" % slot
	bench.select_defender("goth")
	await process_frame
	if bench.current_defender() != "goth":
		bench.queue_free()
		return "goth tab did not select"
	bench.set_preview_unlock_all(true)
	await process_frame
	if bench.is_item_locked("charm", "tiny_ghost"):
		bench.queue_free()
		return "preview unlock all should clear tiny ghost lock"
	if not bench.select_item("charm", "tiny_ghost"):
		bench.queue_free()
		return "tiny ghost should preview with unlock all"
	if str(bench.paperdoll_look().get("defender", "")) != "goth":
		bench.queue_free()
		return "paperdoll should switch to Goth"
	bench.queue_free()
	await process_frame
	return ""
