extends SceneTree

## Comic HUD layout bounds, damage popup pooling, and kill-streak banners.
##   godot --headless --path . -s res://tests/hud_popups_test.gd

const ROOF := Rect2(700.0, 168.0, 520.0, 168.0)


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["layout 1080", await _check_layout(db, Vector2i(1920, 1080))],
		["layout 720", await _check_layout(db, Vector2i(1280, 720))],
		["popups", _check_popups()],
		["streaks", await _check_streaks(db)],
		["headless pool", await _check_pool_cleanup()],
	]
	var failed := false
	for row in checks:
		if row[1] == null:
			push_error("%s returned no result" % str(row[0]))
			print("FAIL ", row[0], ": no result")
			failed = true
			continue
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
	print("HUD POPUPS PASS")
	quit(0)


func _fresh(db: ContentDB) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run([], "northgate")
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 2
	sim.wave_size = 10
	sim.wave_killed = 4
	return sim


func _check_layout(db: ContentDB, window: Vector2i) -> String:
	root.size = window
	DisplayServer.window_set_size(window)
	var sim := _fresh(db)
	sim.house_hp = sim.house_max() * 0.24
	if sim.players.size() > 0:
		sim.players[0].reload_left = 1.0
		sim.players[0].reload_duration = 2.2
		sim.players[0].coins = 22
	var hud_script = load("res://scripts/view/hud.gd")
	if hud_script == null:
		return "the HUD script did not load"
	var hud: CanvasLayer = hud_script.new()
	if hud == null:
		return "the HUD did not instantiate"
	root.add_child(hud)
	hud.build()
	hud.refresh(sim)
	await process_frame
	await process_frame
	if not hud.has_method("layout_bounds"):
		hud.queue_free()
		return "HUD is missing layout_bounds"
	var bounds: Dictionary = hud.layout_bounds()
	var left: Rect2 = bounds.get("left", Rect2())
	var right: Rect2 = bounds.get("right", Rect2())
	var view := Rect2(Vector2.ZERO, Vector2(1920, 1080))
	if left.size.x < 180.0 or left.size.y < 80.0:
		hud.queue_free()
		return "left HUD plate is too small at %s: %s" % [str(window), str(left)]
	if right.size.x < 160.0 or right.size.y < 70.0:
		hud.queue_free()
		return "right HUD plate is too small at %s: %s" % [str(window), str(right)]
	if not view.encloses(left) or not view.encloses(right):
		hud.queue_free()
		return "HUD plates left the 1920x1080 canvas (%s / %s)" % [str(left), str(right)]
	if left.intersects(ROOF) or right.intersects(ROOF):
		hud.queue_free()
		return "HUD plates cover the rooftop defender (%s / %s)" % [str(left), str(right)]
	if left.end.x > 520.0:
		hud.queue_free()
		return "left HUD plate reaches too far into the hill (%.1f)" % left.end.x
	if right.position.x < 1400.0:
		hud.queue_free()
		return "right HUD plate reaches too far into the hill (%.1f)" % right.position.x
	var text := _labels(hud)
	if not text.contains("Pistol") or not text.contains("8 / 8"):
		hud.queue_free()
		return "HUD lost the pistol magazine readout (%s)" % text
	if not text.contains("Wave"):
		hud.queue_free()
		return "HUD lost the wave readout"
	if hud.has_method("low_hp_pulsing") and not bool(hud.low_hp_pulsing()):
		hud.queue_free()
		return "low house HP did not arm the pulse"
	if hud.has_method("reload_pulsing") and not bool(hud.reload_pulsing()):
		hud.queue_free()
		return "reload did not arm the pulse"
	hud.queue_free()
	await process_frame
	return ""


func _net() -> Node:
	return root.get_node_or_null("Net")


func _set_damage(on: bool) -> void:
	var net := _net()
	if net != null:
		net.set("show_damage", on)


func _check_popups() -> String:
	_set_damage(true)
	var popup_script = load("res://scripts/view/combat_popups.gd")
	if popup_script == null:
		return "combat popups script did not load"
	var popups: Node = popup_script.new()
	root.add_child(popups)
	popups.spawn_damage(Vector2(900, 640), 24.0, false)
	popups.spawn_damage(Vector2(918, 636), 18.0, false)
	popups.spawn_damage(Vector2(940, 620), 54.0, true)
	if popups.live_count() != 3:
		var n: int = popups.live_count()
		popups.queue_free()
		return "expected 3 live popups, got %d" % n
	if popups.pool_size() != 36:
		var pool: int = popups.pool_size()
		popups.queue_free()
		return "popup pool drifted to %d" % pool
	var texts: PackedStringArray = popups.live_texts()
	var joined := " ".join(texts)
	if not joined.contains("24") or not joined.contains("18"):
		popups.queue_free()
		return "normal hits did not show comic numbers (%s)" % joined
	if not joined.contains("CRIT!"):
		popups.queue_free()
		return "crit popup missing CRIT! (%s)" % joined
	if not popups.last_crit:
		popups.queue_free()
		return "last popup was not marked crit"
	var first: Label = popups.get_child(0)
	var second: Label = popups.get_child(1)
	if first != null and second != null and first.visible and second.visible:
		if absf(first.position.x - second.position.x) < 8.0:
			popups.queue_free()
			return "shotgun pellets stacked on the same x"
	for i in 50:
		popups.spawn_damage(Vector2(800.0 + float(i), 600.0), 10.0 + float(i), i % 7 == 0)
	if popups.pool_size() != 36:
		popups.queue_free()
		return "burst spawning grew the label pool"
	if popups.live_count() > 36:
		popups.queue_free()
		return "live popups exceeded the pool"
	if popups.get_child_count() != 36:
		var kids := popups.get_child_count()
		popups.queue_free()
		return "popup node leaked extra labels (%d children)" % kids
	popups.tick(2.0)
	if popups.live_count() != 0:
		popups.queue_free()
		return "expired popups stayed live"
	popups.clear()
	if popups.get_child_count() != 36:
		popups.queue_free()
		return "clear leaked popup labels"
	_set_damage(false)
	popups.spawn_damage(Vector2(900, 640), 24.0, false)
	if popups.live_count() != 0:
		popups.queue_free()
		return "damage numbers ignored the settings toggle"
	_set_damage(true)
	popups.queue_free()
	return ""


func _check_streaks(db: ContentDB) -> String:
	var sim := _fresh(db)
	var hud_script = load("res://scripts/view/hud.gd")
	if hud_script == null:
		return "the HUD script did not load"
	var hud: CanvasLayer = hud_script.new()
	if hud == null:
		return "the HUD did not instantiate"
	root.add_child(hud)
	hud.build()
	hud.refresh(sim)
	if HudChrome.streak_title(2) != "Double Kill":
		hud.queue_free()
		return "streak 2 should read Double Kill"
	if HudChrome.streak_title(5) != "Spree":
		hud.queue_free()
		return "streak 5 should read Spree"
	if HudChrome.streak_title(8) != "Rampage":
		hud.queue_free()
		return "streak 8 should read Rampage"
	if HudChrome.streak_title(12) != "Exorcist":
		hud.queue_free()
		return "streak 12 should read Exorcist"
	if HudChrome.streak_title(16) != "Unstoppable!":
		hud.queue_free()
		return "streak 16 should read Unstoppable!"
	hud.note_kill_streak(1)
	if hud.streak_banner_text() != "":
		hud.queue_free()
		return "a single kill should not raise a banner"
	hud.note_kill_streak(2)
	if hud.streak_banner_text() != "Double Kill":
		hud.queue_free()
		return "double kill banner missing (%s)" % hud.streak_banner_text()
	hud.note_kill_streak(8)
	if hud.streak_banner_text() != "Rampage":
		hud.queue_free()
		return "rampage banner missing (%s)" % hud.streak_banner_text()
	await process_frame
	var bounds: Dictionary = hud.layout_bounds()
	var banner: Rect2 = bounds.get("streak", Rect2())
	var left: Rect2 = bounds.get("left", Rect2())
	var right: Rect2 = bounds.get("right", Rect2())
	if banner.size.x < 120.0 or banner.size.y < 28.0:
		hud.queue_free()
		return "streak banner has no readable size (%s)" % str(banner)
	if banner.intersects(left) or banner.intersects(right):
		hud.queue_free()
		return "streak banner covered a HUD plate"
	if banner.intersects(ROOF):
		hud.queue_free()
		return "streak banner covered the rooftop defender"
	if banner.end.y > 160.0:
		hud.queue_free()
		return "streak banner dropped into the aim lane"
	hud.tick_streak(2.0)
	if hud.streak_banner_text() != "":
		hud.queue_free()
		return "streak banner did not expire"
	hud.queue_free()
	await process_frame
	return ""


func _check_pool_cleanup() -> String:
	_set_damage(true)
	var popup_script = load("res://scripts/view/combat_popups.gd")
	if popup_script == null:
		return "combat popups script did not load"
	var popups: Node = popup_script.new()
	root.add_child(popups)
	for i in 12:
		popups.spawn_damage(Vector2(700, 500), 12.0, false)
	var before := popups.get_child_count()
	popups.clear()
	if popups.live_count() != 0:
		popups.queue_free()
		return "clear left live popups"
	if popups.get_child_count() != before:
		popups.queue_free()
		return "clear changed the pooled child count"
	popups.queue_free()
	await process_frame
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
