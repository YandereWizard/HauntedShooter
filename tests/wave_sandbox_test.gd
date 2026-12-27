extends SceneTree

## Custom wave builder: presets, difficulty math, share codes, JSON, mutators.
##   godot --headless --path . -s res://tests/wave_sandbox_test.gd

const ConfigScript := preload("res://scripts/sandbox/wave_sandbox_config.gd")
const StoreScript := preload("res://scripts/sandbox/wave_sandbox_store.gd")
const ScenePacked := preload("res://scenes/sandbox/wave_sandbox_scene.tscn")
const STORE := "user://custom_waves_sandbox_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe_store()
	var checks := [
		["presets", _check_presets()],
		["difficulty", _check_difficulty()],
		["share_code", _check_share_codes()],
		["json", _check_json()],
		["mutators", _check_mutators()],
		["timeline", _check_timeline()],
		["ui", await _check_ui()],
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
	print("WAVE SANDBOX PASS")
	quit(0)


func _wipe_store() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists(ConfigScript.STORE_DEFAULT):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ConfigScript.STORE_DEFAULT))


func _check_presets() -> String:
	if ConfigScript.PRESET_IDS.size() != 3:
		return "expected three built-in presets"
	var names := {}
	for preset_id in ConfigScript.PRESET_IDS:
		var wave: WaveSandboxConfig = ConfigScript.preset(preset_id)
		if wave.wave_id != preset_id:
			return "%s preset id mismatch" % preset_id
		if wave.total_count() <= 0:
			return "%s preset is empty" % preset_id
		if wave.difficulty_rating() < 1 or wave.difficulty_rating() > 10:
			return "%s preset rating out of range" % preset_id
		names[wave.wave_name] = true
		var code := wave.export_share_code()
		if not code.begins_with("HSW-"):
			return "%s share code should start with HSW-" % preset_id
	if not names.has("Pumpkin Panic") or not names.has("Boss Rush") or not names.has("Ghost Town"):
		return "preset display names missing"
	var panic: WaveSandboxConfig = ConfigScript.preset("pumpkin_panic")
	if panic.pacing != ConfigScript.PACING_FRENZY:
		return "Pumpkin Panic should use FRENZY pacing"
	if panic.count_of("pumpkin_brute") < 8:
		return "Pumpkin Panic should pack pumpkin brutes"
	var rush: WaveSandboxConfig = ConfigScript.preset("boss_rush")
	if rush.count_of("choirless_bishop") < 1:
		return "Boss Rush should include The Choirless Bishop"
	var town: WaveSandboxConfig = ConfigScript.preset("ghost_town")
	if town.count_of("chapel_ghost") < 1 or town.pacing != ConfigScript.PACING_CALM:
		return "Ghost Town should be a calm chapel-ghost night"
	var store: WaveSandboxStore = StoreScript.new(STORE)
	if store.playlist.size() < 3:
		return "store should boot with the three presets"
	return ""


func _check_difficulty() -> String:
	var empty: WaveSandboxConfig = ConfigScript.new()
	if empty.difficulty_rating() != 1:
		return "empty wave should rate 1 skull"
	var small: WaveSandboxConfig = ConfigScript.new()
	small.set_count("shambler", 2)
	small.set_pacing(ConfigScript.PACING_CALM)
	var medium: WaveSandboxConfig = ConfigScript.new()
	medium.set_count("shambler", 8)
	medium.set_count("runner", 4)
	medium.set_pacing(ConfigScript.PACING_NORMAL)
	var huge: WaveSandboxConfig = ConfigScript.new()
	huge.set_count("choirless_bishop", 4)
	huge.set_count("rindwalker", 8)
	huge.set_pacing(ConfigScript.PACING_FRENZY)
	huge.set_mutator("turbo_speed", true)
	if small.difficulty_rating() > medium.difficulty_rating():
		return "a bigger pack should not rate easier than a tiny pack"
	if medium.difficulty_rating() > huge.difficulty_rating():
		return "boss frenzy should outrank a modest shambler pack"
	if huge.difficulty_rating() != 10:
		return "stacked bishops on frenzy turbo should hit 10 skulls, got %d" % huge.difficulty_rating()
	var calm: WaveSandboxConfig = medium.duplicate_config()
	calm.set_pacing(ConfigScript.PACING_CALM)
	var frenzy: WaveSandboxConfig = medium.duplicate_config()
	frenzy.set_pacing(ConfigScript.PACING_FRENZY)
	if calm.threat_score() >= medium.threat_score():
		return "CALM pacing should lower threat versus NORMAL"
	if frenzy.threat_score() <= medium.threat_score():
		return "FRENZY pacing should raise threat versus NORMAL"
	if calm.difficulty_rating() > frenzy.difficulty_rating():
		return "CALM rating should not exceed FRENZY for the same roster"
	# Formula lock: 1 + round(threat / 8), clamped 1-10.
	var locked: WaveSandboxConfig = ConfigScript.new()
	locked.set_count("shambler", 8)
	locked.set_pacing(ConfigScript.PACING_NORMAL)
	var expected := clampi(1 + int(round(locked.threat_score() / 8.0)), 1, 10)
	if locked.difficulty_rating() != expected:
		return "difficulty formula drifted: got %d expected %d" % [locked.difficulty_rating(), expected]
	for preset_id in ConfigScript.PRESET_IDS:
		var wave: WaveSandboxConfig = ConfigScript.preset(preset_id)
		var rating := wave.difficulty_rating()
		if rating < 1 or rating > 10:
			return "%s rating %d outside 1-10" % [preset_id, rating]
	var panic: WaveSandboxConfig = ConfigScript.preset("pumpkin_panic")
	var town: WaveSandboxConfig = ConfigScript.preset("ghost_town")
	if town.difficulty_rating() >= panic.difficulty_rating():
		return "Ghost Town should rate easier than Pumpkin Panic"
	return ""


func _check_share_codes() -> String:
	for preset_id in ConfigScript.PRESET_IDS:
		var wave: WaveSandboxConfig = ConfigScript.preset(preset_id)
		var code := wave.export_share_code()
		if not code.begins_with("HSW-"):
			return "share code missing HSW- prefix"
		if code.length() < 8:
			return "share code is too short to be compact payload"
		var restored: WaveSandboxConfig = ConfigScript.import_share_code(code)
		if restored == null:
			return "failed to import %s" % code
		if restored.pacing != wave.pacing:
			return "share code lost pacing for %s" % preset_id
		for enemy_id in ConfigScript.ENEMY_IDS:
			if restored.count_of(enemy_id) != wave.count_of(enemy_id):
				return "share code lost %s count for %s" % [enemy_id, preset_id]
		for mutator_id in ConfigScript.MUTATOR_IDS:
			if restored.is_mutator_on(mutator_id) != wave.is_mutator_on(mutator_id):
				return "share code lost mutator %s for %s" % [mutator_id, preset_id]
		if restored.export_share_code() != code:
			return "share code was not stable after roundtrip"
	if ConfigScript.import_share_code("HSW-NOTAREALCODE") != null:
		return "garbage share code should fail"
	if ConfigScript.import_share_code("NOPE") != null:
		return "missing prefix payload should fail"
	var wave: WaveSandboxConfig = ConfigScript.preset("ghost_town")
	var lowered := wave.export_share_code().to_lower()
	if ConfigScript.import_share_code(lowered) == null:
		return "share codes should import case-insensitively"
	return ""


func _check_json() -> String:
	var store: WaveSandboxStore = StoreScript.new(STORE)
	store.reset_to_presets()
	var custom: WaveSandboxConfig = ConfigScript.new()
	custom.wave_name = "Porch Party"
	custom.set_count("runner", 7)
	custom.set_count("chapel_ghost", 3)
	custom.set_pacing(ConfigScript.PACING_FRENZY)
	custom.set_mutator("double_drops", true)
	custom.set_mutator("infinite_ammo", true)
	var saved := store.save_current(custom, "Porch Party")
	if saved.is_empty():
		return "save_current returned empty"
	if not store.save_to_disk():
		return "JSON save failed"
	if not FileAccess.file_exists(STORE):
		return "custom_waves.json was not written"
	var loaded: WaveSandboxStore = StoreScript.new(STORE)
	if not loaded.load_from_disk():
		return "JSON load failed"
	if loaded.find_index("pumpkin_panic") < 0 or loaded.find_index("boss_rush") < 0 or loaded.find_index("ghost_town") < 0:
		return "load should keep built-in presets"
	var found := false
	for row in loaded.playlist:
		if row is Dictionary and str(row.get("name", "")) == "Porch Party":
			found = true
			var wave: WaveSandboxConfig = ConfigScript.new()
			wave.from_dict(row)
			if wave.count_of("runner") != 7 or wave.count_of("chapel_ghost") != 3:
				return "JSON load lost custom counts"
			if wave.pacing != ConfigScript.PACING_FRENZY:
				return "JSON load lost pacing"
			if not wave.is_mutator_on("double_drops") or not wave.is_mutator_on("infinite_ammo"):
				return "JSON load lost mutators"
	if not found:
		return "saved custom wave missing after load"
	var imported := loaded.import_share_code(ConfigScript.preset("boss_rush").export_share_code(), "Shared Rush")
	if imported.is_empty():
		return "store share-code import failed"
	if not loaded.save_to_disk():
		return "second JSON save failed"
	return ""


func _check_mutators() -> String:
	var base: WaveSandboxConfig = ConfigScript.new()
	base.set_count("shambler", 6)
	base.set_count("pumpkin_brute", 3)
	base.set_pacing(ConfigScript.PACING_NORMAL)
	var baseline := base.threat_score()
	var turbo: WaveSandboxConfig = base.duplicate_config()
	turbo.set_mutator("turbo_speed", true)
	if turbo.threat_score() <= baseline:
		return "Turbo Speed should raise threat"
	var ammo: WaveSandboxConfig = base.duplicate_config()
	ammo.set_mutator("infinite_ammo", true)
	if ammo.threat_score() >= baseline:
		return "Infinite Ammo should lower threat"
	# Every combination of the five toggles must stay in 1-10 and roundtrip.
	for mask in 32:
		var wave: WaveSandboxConfig = base.duplicate_config()
		for i in ConfigScript.MUTATOR_IDS.size():
			wave.set_mutator(ConfigScript.MUTATOR_IDS[i], (mask & (1 << i)) != 0)
		var rating := wave.difficulty_rating()
		if rating < 1 or rating > 10:
			return "mutator mask %d produced rating %d" % [mask, rating]
		var restored: WaveSandboxConfig = ConfigScript.import_share_code(wave.export_share_code())
		if restored == null:
			return "mutator mask %d failed share-code import" % mask
		for mutator_id in ConfigScript.MUTATOR_IDS:
			if restored.is_mutator_on(mutator_id) != wave.is_mutator_on(mutator_id):
				return "mutator mask %d lost %s" % [mask, mutator_id]
	var all_on: WaveSandboxConfig = base.duplicate_config()
	for mutator_id in ConfigScript.MUTATOR_IDS:
		all_on.set_mutator(mutator_id, true)
	if all_on.difficulty_rating() < 1:
		return "all mutators on should still rate at least 1"
	return ""


func _check_timeline() -> String:
	var wave: WaveSandboxConfig = ConfigScript.preset("pumpkin_panic")
	var events: Array = wave.spawn_timeline()
	if events.size() != wave.total_count():
		return "timeline event count should match spawn total"
	if events.is_empty():
		return "Pumpkin Panic timeline is empty"
	if float(events[0].get("t", -1.0)) != 0.0:
		return "timeline should start at t=0"
	var last_t := float(events[events.size() - 1].get("t", 0.0))
	if absf(last_t - wave.duration_seconds()) > 0.001:
		return "timeline duration mismatch"
	var calm: WaveSandboxConfig = wave.duplicate_config()
	calm.set_pacing(ConfigScript.PACING_CALM)
	if calm.spawn_interval() <= wave.spawn_interval():
		return "CALM should spawn slower than FRENZY"
	return ""


func _check_ui() -> String:
	root.size = Vector2i(1280, 720)
	var scene := ScenePacked.instantiate() as Control
	if scene == null:
		return "wave sandbox scene did not instantiate"
	root.add_child(scene)
	await process_frame
	await process_frame
	if scene.get("panel") == null:
		scene.queue_free()
		return "sandbox scene is missing its panel"
	var panel: WaveSandboxPanel = scene.panel
	panel.apply_preset("boss_rush")
	await process_frame
	var current: Dictionary = panel.current_wave_dict()
	if str(current.get("name", "")) != "Boss Rush":
		scene.queue_free()
		return "preset picker did not apply Boss Rush"
	panel.bump_enemy("shambler", 2)
	await process_frame
	if int(panel.wave.count_of("shambler")) != 2:
		scene.queue_free()
		return "enemy stepper did not raise Shambler count"
	panel.toggle_mutator("big_heads")
	await process_frame
	if not panel.wave.is_mutator_on("big_heads"):
		scene.queue_free()
		return "mutator pill did not toggle Big Heads"
	var launched := {"got": false, "dict": {}}
	scene.custom_wave_requested.connect(func(wave_dict: Dictionary) -> void:
		launched["got"] = true
		launched["dict"] = wave_dict
	)
	var payload: Dictionary = scene.request_launch()
	await process_frame
	if not bool(launched["got"]):
		scene.queue_free()
		return "Launch Custom Wave did not emit custom_wave_requested"
	if int(payload.get("total", 0)) <= 0:
		scene.queue_free()
		return "launch payload is empty"
	if not str(payload.get("share_code", "")).begins_with("HSW-"):
		scene.queue_free()
		return "launch payload missing share code"
	if int(payload.get("difficulty", 0)) < 1 or int(payload.get("difficulty", 0)) > 10:
		scene.queue_free()
		return "launch payload difficulty out of range"
	var code := panel.export_share_code()
	panel.apply_preset("ghost_town")
	if not panel.import_share_code(code):
		scene.queue_free()
		return "panel share-code import failed"
	panel.store.store_path = STORE
	if not panel.save_playlist():
		scene.queue_free()
		return "panel playlist save failed"
	panel.apply_preset("pumpkin_panic")
	if not panel.load_playlist():
		scene.queue_free()
		return "panel playlist load failed"
	scene.queue_free()
	await process_frame
	return ""
