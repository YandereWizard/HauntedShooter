extends SceneTree

## Mid-wave haunted weather: state transitions, modifier math, lightning
## zones, acid puddles, banner copy, and clean teardown between waves.
##   godot --headless --path . -s res://tests/haunted_weather_test.gd

const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")
const DirectorScript := preload("res://scripts/haunted_weather/haunted_weather_director.gd")
const BannerScript := preload("res://scripts/haunted_weather/haunted_weather_banner.gd")
const RuntimeScript := preload("res://scripts/haunted_weather/haunted_weather_runtime.gd")
const PreviewScene := preload("res://scenes/haunted_weather/haunted_weather_preview.tscn")
const BannerScene := preload("res://scenes/haunted_weather/haunted_weather_banner.tscn")
const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var checks := [
		["scripts compile", _check_scripts()],
		["catalog math", _check_catalog()],
		["state transitions", _check_transitions()],
		["blood moon modifiers", _check_blood_moon()],
		["lightning zones", _check_lightning()],
		["fog lantern and eyes", _check_fog()],
		["acid puddles", _check_acid()],
		["banner telegraph", await _check_banner()],
		["wave teardown", _check_teardown()],
		["preview scene", await _check_preview()],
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
	print("HAUNTED WEATHER PASS")
	quit(0)


func _fresh_director(seed_value: int = 11):
	var director = DirectorScript.new()
	director.setup(seed_value)
	director.auto_mid_wave = false
	return director


func _fresh_sim(seed_value: int = 7) -> GameSimulation:
	var db := ContentDB.load_default()
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	if sim.players.size() > 0:
		sim.players[0].x = 1100.0
	return sim


func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	sim.enemies.append(foe)
	return foe


func _check_scripts() -> String:
	var paths := [
		"res://scripts/haunted_weather/haunted_weather_catalog.gd",
		"res://scripts/haunted_weather/haunted_weather_ink.gd",
		"res://scripts/haunted_weather/haunted_weather_director.gd",
		"res://scripts/haunted_weather/haunted_weather_fx.gd",
		"res://scripts/haunted_weather/haunted_weather_banner.gd",
		"res://scripts/haunted_weather/haunted_weather_runtime.gd",
		"res://scripts/haunted_weather/haunted_weather_preview.gd",
		"res://scripts/haunted_weather/haunted_weather_qa_capture.gd",
		"res://scenes/haunted_weather/haunted_weather_preview.tscn",
		"res://scenes/haunted_weather/haunted_weather_qa.tscn",
		"res://scenes/haunted_weather/haunted_weather_banner.tscn",
		"res://scenes/haunted_weather/haunted_weather_fx.tscn",
	]
	for path in paths:
		if not ResourceLoader.exists(path):
			return "missing %s" % path
		if load(path) == null:
			return "could not load %s" % path
	var script: GDScript = load("res://scripts/haunted_weather/haunted_weather_director.gd")
	if script == null or not script.can_instantiate():
		return "HauntedWeatherDirector did not compile"
	return ""


func _check_catalog() -> String:
	if Catalog.ids().size() != 4:
		return "expected four haunted shifts, got %d" % Catalog.ids().size()
	if Catalog.banner_for(Catalog.BLOOD_MOON) != "WEATHER ALERT: BLOOD MOON!":
		return "blood moon banner copy drifted"
	if Catalog.shout_for(Catalog.THUNDERBOLT) != "KRACK-OOM!":
		return "thunder shout drifted"
	if Catalog.shout_for(Catalog.ACID_RAIN) != "PITTER-ZAP!":
		return "acid shout drifted"
	if not is_equal_approx(Catalog.speed_scale(Catalog.BLOOD_MOON), 1.15):
		return "blood moon speed scale should be 1.15"
	if not is_equal_approx(Catalog.drop_scale(Catalog.BLOOD_MOON), 1.50):
		return "blood moon drop scale should be 1.50"
	if not is_equal_approx(Catalog.speed_scale(Catalog.BAYOU_FOG), 1.0):
		return "fog should not change move speed"
	if not is_equal_approx(Catalog.scaled_drop(10.0, Catalog.BLOOD_MOON), 15.0):
		return "10 souls under the blood moon should become 15"
	if not is_equal_approx(Catalog.scaled_speed(40.0, Catalog.BLOOD_MOON), 46.0):
		return "40 px/s under the blood moon should become 46"
	var pick := Catalog.pick_for_wave(4, 11)
	if not Catalog.is_shift(pick):
		return "wave pick was not a haunted shift"
	if Catalog.pick_for_wave(4, 11) != pick:
		return "wave pick should stay seeded"
	return ""


func _check_transitions() -> String:
	var director = _fresh_director()
	if director.phase != director.Phase.IDLE:
		return "fresh director should start idle"
	director.begin_wave(3)
	if not director.combat_live:
		return "begin_wave should mark combat live"
	if not director.force_shift(Catalog.BLOOD_MOON):
		return "force_shift rejected blood moon"
	if director.phase != director.Phase.TELEGRAPH:
		return "force_shift should enter telegraph, got %s" % director.phase
	if director.banner_text() != "WEATHER ALERT: BLOOD MOON!":
		return "telegraph banner mismatch: %s" % director.banner_text()
	if not is_equal_approx(director.enemy_speed_scale(), 1.0):
		return "modifiers should stay off during telegraph"
	director.tick(Catalog.TELEGRAPH_SECONDS + 0.01)
	if director.phase != director.Phase.ACTIVE:
		return "telegraph did not advance to active"
	if not is_equal_approx(director.enemy_speed_scale(), 1.15):
		return "active blood moon speed scale drifted"
	if not is_equal_approx(director.drop_scale(), 1.50):
		return "active blood moon drop scale drifted"
	director.tick(Catalog.SHIFT_SECONDS + 0.01)
	if director.phase != director.Phase.TEARDOWN:
		return "expired shift should enter teardown, got %s" % director.phase
	director.tick(0.50)
	if director.phase != director.Phase.IDLE:
		return "teardown did not return to idle"
	if director.shift_id != Catalog.NONE:
		return "idle shift id should clear"
	return ""


func _check_blood_moon() -> String:
	var sim := _fresh_sim()
	var foe := _plant(sim, 21, "regular_zombie", 900.0, 860.0, 80.0)
	var director = _fresh_director()
	director.begin_wave(2, sim)
	director.force_shift(Catalog.BLOOD_MOON, sim)
	director.tick(Catalog.TELEGRAPH_SECONDS + 0.01, sim)
	var before_y := foe.y
	director.tick(0.50, sim)
	var data: EnemyData = sim.enemy_defs.get("regular_zombie")
	var expected := float(data.move_speed) * 0.15 * 0.50
	var moved := before_y - foe.y
	if moved + 0.05 < expected:
		return "blood moon extra climb was %s, expected at least %s" % [moved, expected]
	var xp_before := sim.xp
	sim.xp += 10.0
	sim.kills += 1
	director.tick(STEP, sim)
	if sim.xp + 0.01 < xp_before + 15.0:
		return "blood moon souls bonus missed, xp %s -> %s" % [xp_before, sim.xp]
	director.end_wave(sim)
	director.tick(0.50, sim)
	if not is_equal_approx(director.drop_scale(), 1.0):
		return "drop scale lingered after teardown"
	return ""


func _check_lightning() -> String:
	var sim := _fresh_sim()
	var foe := _plant(sim, 31, "regular_zombie", 800.0, 760.0, 80.0)
	var banshee := _plant(sim, 32, "banshee", 820.0, 770.0, 60.0)
	banshee.phase_left = 1.8
	var outsider := _plant(sim, 33, "fast_skeleton", 1500.0, 980.0, 40.0)
	var director = _fresh_director()
	director.begin_wave(5, sim)
	director.force_shift(Catalog.THUNDERBOLT, sim)
	director.tick(Catalog.TELEGRAPH_SECONDS + 0.01, sim)
	director.lightning_zones.clear()
	foe.stun_left = 0.0
	outsider.stun_left = 0.0
	banshee.phase_left = 1.8
	director.strike_at(810.0, 765.0, sim)
	if foe.stun_left < Catalog.LIGHTNING_STUN - 0.01:
		return "mob inside the lightning zone was not stunned"
	if outsider.stun_left > 0.0:
		return "mob outside the lightning zone was stunned"
	if not director.lightning_hits(800.0, 760.0):
		return "lightning_hits missed a body in the zone"
	if director.lightning_hits(1500.0, 980.0):
		return "lightning_hits claimed a body outside the zone"
	director.tick(STEP, sim)
	if banshee.phase_left > 0.0:
		return "phasing banshee stayed cloaked inside the flash"
	if not director.is_revealed(banshee):
		return "lightning flash did not mark the banshee revealed"
	return ""


func _check_fog() -> String:
	var sim := _fresh_sim()
	var director = _fresh_director()
	director.begin_wave(6, sim)
	director.force_shift(Catalog.BAYOU_FOG, sim)
	director.tick(Catalog.TELEGRAPH_SECONDS + 0.01, sim)
	if not director.fog_on():
		return "bayou fog did not arm"
	if director.lantern_radius() < 200.0:
		return "lantern radius missing, got %s" % director.lantern_radius()
	director.queue_ambush(640.0, 1020.0, 44)
	if director.ambush_marks.is_empty():
		return "ambush telegraph was not queued"
	var late := _plant(sim, 44, "regular_zombie", 640.0, 1020.0, 40.0)
	director.tick(STEP, sim)
	if director.ambush_marks.is_empty():
		return "new fog spawn lost its comic-eye telegraph"
	if late.hp <= 0.0:
		return "fog check accidentally killed the ambusher"
	return ""


func _check_acid() -> String:
	var sim := _fresh_sim()
	var foe := _plant(sim, 51, "regular_zombie", 720.0, 780.0, 80.0)
	var director = _fresh_director()
	director.begin_wave(7, sim)
	director.force_shift(Catalog.ACID_RAIN, sim)
	director.tick(Catalog.TELEGRAPH_SECONDS + 0.01, sim)
	director.puddles.clear()
	director.spawn_puddle(720.0, 780.0)
	director.spawn_puddle(sim.players[0].x, sim.config.player_feet_y, 48.0)
	if not director.puddle_hits(720.0, 780.0):
		return "puddle_hits missed the mob puddle"
	var hp_before := foe.hp
	director.tick(0.40, sim)
	if foe.hp >= hp_before:
		return "mob in an acid puddle took no damage"
	if sim.players[0].fire_slow_left <= 0.0:
		return "careless player in a roof puddle was not sizzled"
	return ""


func _check_banner() -> String:
	var banner = BannerScene.instantiate()
	if banner == null:
		return "banner scene did not instantiate"
	root.add_child(banner)
	await process_frame
	banner.show_alert(Catalog.BLOOD_MOON, 12.4)
	if not banner.is_showing():
		banner.queue_free()
		return "banner did not show"
	if banner.banner_text() != "WEATHER ALERT: BLOOD MOON!":
		banner.queue_free()
		return "banner text mismatch: %s" % banner.banner_text()
	if banner.timer_label() != "12.4s":
		banner.queue_free()
		return "timer pill mismatch: %s" % banner.timer_label()
	banner.advance(0.30)
	banner.set_timer(11.0)
	if banner.timer_label() != "11.0s":
		banner.queue_free()
		return "timer pill did not update"
	var plate: Rect2 = banner.layout_rect()
	if plate.position.y < 36.0:
		banner.queue_free()
		return "banner top margin is too tight (%s)" % plate.position.y
	if plate.end.y > 220.0:
		banner.queue_free()
		return "banner hangs too far down the viewport (%s)" % plate.end.y
	if plate.position.x < 80.0 or plate.end.x > 1840.0:
		banner.queue_free()
		return "banner is not centered inside the viewport (%s)" % plate
	var title_w := 0.0
	var ink = load("res://scripts/haunted_weather/haunted_weather_ink.gd")
	if ink != null:
		title_w = ink.text_width(banner.banner_text(), 36)
	if title_w > 0.0 and title_w + 96.0 > plate.size.x:
		banner.queue_free()
		return "banner plate is narrower than the alert copy (%s < %s)" % [plate.size.x, title_w]
	banner.hide_alert()
	if banner.is_showing():
		banner.queue_free()
		return "banner stayed up after hide"
	banner.queue_free()
	return ""


func _check_teardown() -> String:
	var sim := _fresh_sim()
	_plant(sim, 61, "regular_zombie", 800.0, 760.0, 80.0)
	var director = _fresh_director()
	director.begin_wave(8, sim)
	director.force_shift(Catalog.THUNDERBOLT, sim)
	director.tick(Catalog.TELEGRAPH_SECONDS + 0.01, sim)
	director.strike_at(800.0, 760.0, sim)
	director.spawn_puddle(800.0, 760.0)
	director.queue_ambush(800.0, 760.0, 61)
	if director.lightning_zones.is_empty() or director.puddles.is_empty():
		return "setup hazards missing before teardown"
	director.end_wave(sim)
	if director.phase != director.Phase.TEARDOWN:
		return "end_wave should enter teardown"
	director.tick(0.50, sim)
	if director.phase != director.Phase.IDLE:
		return "wave teardown did not reach idle"
	if not director.lightning_zones.is_empty():
		return "lightning zones survived teardown"
	if not director.puddles.is_empty():
		return "puddles survived teardown"
	if not director.ambush_marks.is_empty():
		return "ambush marks survived teardown"
	if director.fog_on() or director.lantern_radius() > 0.0:
		return "fog modifiers survived teardown"
	if not is_equal_approx(director.enemy_speed_scale(), 1.0):
		return "speed scale survived teardown"
	director.begin_wave(9, sim)
	if director.phase != director.Phase.IDLE:
		return "next wave should start idle until the mid-wave cue"
	if director.wave != 9:
		return "begin_wave did not store the new wave"
	return ""


func _check_preview() -> String:
	var preview = PreviewScene.instantiate()
	if preview == null:
		return "preview scene did not instantiate"
	root.add_child(preview)
	await process_frame
	await process_frame
	if preview.runtime == null or preview.runtime.director == null:
		preview.queue_free()
		return "preview runtime did not boot"
	preview.runtime.force_shift(Catalog.ACID_RAIN)
	preview.runtime.tick(Catalog.TELEGRAPH_SECONDS + 0.02)
	if preview.runtime.director.shift_id != Catalog.ACID_RAIN:
		preview.queue_free()
		return "preview force_shift missed acid rain"
	if preview.runtime.banner == null or not preview.runtime.banner.is_showing():
		preview.queue_free()
		return "preview banner did not slide in"
	preview.queue_free()
	await process_frame
	return ""
