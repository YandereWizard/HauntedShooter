extends SceneTree

## Blood Moon atmosphere, smooth moon compatibility, and repairable house scars.
##   godot --headless --path . -s res://tests/blood_moon_fx_test.gd

const EnvironmentScript := preload("res://scripts/view/environment_view.gd")
const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_atmosphere_rules()
	if message == "":
		message = _check_atmosphere_triggers(db)
	if message == "":
		message = _check_moon_compat(db)
	if message == "":
		message = _check_house_scars(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("BLOOD MOON FX PASS")
	quit(0)


func _check_atmosphere_rules() -> String:
	if BloodMoon.atmosphere_on([], 1):
		return "wave 1 classic night turned the Blood Moon atmosphere on"
	if BloodMoon.atmosphere_on([], 6):
		return "wave 6 classic night turned the Blood Moon atmosphere on"
	if not BloodMoon.atmosphere_on([BloodMoon.CRIMSON_TIDE], 1):
		return "a Blood Moon mutator did not arm the atmosphere"
	if not BloodMoon.atmosphere_on([BloodMoon.ENDLESS_FOG], 3):
		return "Endless Fog did not arm the Blood Moon atmosphere"
	if not BloodMoon.atmosphere_on([], 20):
		return "wave 20 climax did not arm the Blood Moon atmosphere"
	if not BloodMoon.atmosphere_on([], 25, "choir"):
		return "wave 25 choir did not arm the Blood Moon atmosphere"
	if not BloodMoon.atmosphere_on([], 30, "finale"):
		return "wave 30 finale did not arm the Blood Moon atmosphere"
	if BloodMoon.atmosphere_on([], 21):
		return "wave 21 kept the climax atmosphere after the boss shop"
	return ""


func _fresh_env(db: ContentDB):
	var env = EnvironmentScript.new()
	root.add_child(env)
	env.build(db.config)
	return env


func _fresh_sim(db: ContentDB, mutators = []) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.configure_run(mutators, "northgate")
	sim.phase = GameSimulation.Phase.COMBAT
	return sim


func _check_atmosphere_triggers(db: ContentDB) -> String:
	var env = _fresh_env(db)
	var plain := _fresh_sim(db)
	plain.wave_index = 0
	env.sync_blood_moon(plain)
	if env.blood_moon:
		env.queue_free()
		return "classic wave 1 armed Blood Moon atmosphere"
	env.snap_blood_moon()
	if env.blood_moon_mix() > 0.001:
		env.queue_free()
		return "classic night Blood Moon mix stayed at %s" % env.blood_moon_mix()
	var cream: Color = env.moon_look()
	if cream.r < 0.9 or cream.g < 0.9:
		env.queue_free()
		return "classic moon lost its cream modulate (%s)" % cream

	var tide := _fresh_sim(db, [BloodMoon.CRIMSON_TIDE])
	tide.wave_index = 0
	env.sync_blood_moon(tide)
	if not env.blood_moon:
		env.queue_free()
		return "Crimson Tide did not trigger Blood Moon atmosphere"
	var mix_before: float = env.blood_moon_mix()
	for _i in 20:
		env._process(STEP)
	var mix_mid: float = env.blood_moon_mix()
	if mix_mid <= mix_before + 0.05:
		env.queue_free()
		return "Blood Moon sky did not ease in (mix %s -> %s)" % [mix_before, mix_mid]
	if mix_mid >= 0.99:
		env.queue_free()
		return "Blood Moon sky snapped instead of easing (mix %s)" % mix_mid
	for _i in 90:
		env._process(STEP)
	if env.blood_moon_mix() < 0.98:
		env.queue_free()
		return "Blood Moon mix lagged at %s" % env.blood_moon_mix()
	var blood: Color = env.moon_look()
	if blood.r < 0.85 or blood.g > 0.62 or blood.b > 0.48:
		env.queue_free()
		return "Blood Moon modulate was not crimson-amber (%s)" % blood

	env.cue_lightning()
	env._advance_sky(0.04)
	if env.lightning_flash() <= 0.2:
		env.queue_free()
		return "cued lightning did not flash the sky"
	if env.lightning_flash() > 1.0:
		env.queue_free()
		return "lightning flash %s left the readable range" % env.lightning_flash()
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)

	var climax := _fresh_sim(db)
	climax.wave_index = 19
	env.sync_blood_moon(climax)
	if not env.blood_moon:
		env.queue_free()
		return "wave 20 did not keep Blood Moon atmosphere on"
	climax.wave_index = 24
	env.sync_blood_moon(climax)
	if not env.blood_moon:
		env.queue_free()
		return "wave 25 choir did not keep Blood Moon atmosphere on"
	climax.wave_index = 29
	env.sync_blood_moon(climax)
	if not env.blood_moon:
		env.queue_free()
		return "wave 30 finale did not keep Blood Moon atmosphere on"
	climax.wave_index = 20
	env.sync_blood_moon(climax)
	if env.blood_moon:
		env.queue_free()
		return "wave 21 classic night kept Blood Moon atmosphere on"
	for _i in 90:
		env._process(STEP)
	if env.blood_moon_mix() > 0.04:
		env.queue_free()
		return "Blood Moon mix did not ease back out (%s)" % env.blood_moon_mix()
	env.queue_free()
	return ""


func _check_moon_compat(db: ContentDB) -> String:
	var env = _fresh_env(db)
	var sim := _fresh_sim(db, [BloodMoon.RESTLESS_DEAD])
	sim.wave_index = 0
	sim.wave_killed = 0
	sim.wave_size = 5
	sim.phase = GameSimulation.Phase.COMBAT
	env.sync_moon(sim)
	env.sync_blood_moon(sim)
	env.snap_moon()
	env.snap_blood_moon()
	var start: Vector2 = env.sky_moon_at()
	var start_progress: float = env.sky_moon_progress()
	sim.wave_killed = 1
	env.sync_moon(sim)
	env.sync_blood_moon(sim)
	if env.sky_moon_at().distance_to(start) > 1.0:
		env.queue_free()
		return "a Blood Moon kill snapped the moon (%s -> %s)" % [start, env.sky_moon_at()]
	if env.sky_moon_target() <= start_progress + 0.02:
		env.queue_free()
		return "a Blood Moon kill did not raise the moon target"
	var last: Vector2 = env.sky_moon_at()
	var saw_mid := false
	for frame in 240:
		env.sync_moon(sim)
		env.sync_blood_moon(sim)
		env._process(STEP)
		var now: Vector2 = env.sky_moon_at()
		if now.distance_to(last) > 2.0:
			env.queue_free()
			return "Blood Moon atmosphere jumped the moon %s px in one frame" % now.distance_to(last)
		if frame == 20 and env.sky_moon_progress() > start_progress + 0.002 and env.sky_moon_progress() < env.sky_moon_target() - 0.004:
			saw_mid = true
		last = now
	if not saw_mid:
		env.queue_free()
		return "Blood Moon moon did not ease through an in-between pose"
	if absf(env.sky_moon_progress() - env.sky_moon_target()) > 0.01:
		env.queue_free()
		return "Blood Moon moon lagged at %s, target %s" % [env.sky_moon_progress(), env.sky_moon_target()]
	if last.x <= start.x + 2.0:
		env.queue_free()
		return "Blood Moon moon did not glide onward (%s -> %s)" % [start, last]
	if env.moon_look().g > 0.62:
		env.queue_free()
		return "moon glide restored the cream look during Blood Moon (%s)" % env.moon_look()

	sim.wave_index = 4
	sim.wave_killed = 4
	sim.wave_size = 9
	sim.phase = GameSimulation.Phase.COMBAT
	env.sync_moon(sim)
	env.snap_moon()
	sim.wave_killed = 9
	sim.phase = GameSimulation.Phase.SHOP
	env.sync_moon(sim)
	last = env.sky_moon_at()
	for _frame in 720:
		env.sync_moon(sim)
		env.sync_blood_moon(sim)
		env._process(STEP)
		var now: Vector2 = env.sky_moon_at()
		if now.distance_to(last) > 2.0:
			env.queue_free()
			return "Blood Moon shop catch-up jumped the moon %s px" % now.distance_to(last)
		last = now
	if env.sky_moon_progress() < 0.98:
		env.queue_free()
		return "Blood Moon shop moon stayed behind at %s" % env.sky_moon_progress()
	env.queue_free()
	return ""


func _check_house_scars(db: ContentDB) -> String:
	var max_hp := db.config.house_max_hp
	var env = _fresh_env(db)
	env.sync_house(max_hp, max_hp)
	env.snap_house_scars()
	if env.damage_stage() != 0 or env.house_scar_shown() > 0.01:
		env.queue_free()
		return "pristine house was not scar stage 0"
	if env._scar_layer == null or env._rail_scar_layer == null:
		env.queue_free()
		return "house scar layers were not built"

	env.sync_house(max_hp * 0.74, max_hp)
	if env.damage_stage() != 1:
		env.queue_free()
		return "74% HP should be damage stage 1, got %d" % env.damage_stage()
	var shown_before: float = env.house_scar_shown()
	for _i in 8:
		env._process(STEP)
	if env.house_scar_shown() <= shown_before + 0.05:
		env.queue_free()
		return "stage 1 scars did not ease in"
	env.snap_house_scars()
	if absf(env.house_scar_shown() - 1.0) > 0.01:
		env.queue_free()
		return "stage 1 scars snapped to %s" % env.house_scar_shown()

	env.sync_house(max_hp * 0.49, max_hp)
	if env.damage_stage() != 2:
		env.queue_free()
		return "49% HP should be damage stage 2, got %d" % env.damage_stage()
	env.snap_house_scars()
	env.sync_house(max_hp * 0.24, max_hp)
	if env.damage_stage() != 3:
		env.queue_free()
		return "24% HP should be damage stage 3, got %d" % env.damage_stage()
	env.snap_house_scars()
	if absf(env.house_scar_shown() - 3.0) > 0.01:
		env.queue_free()
		return "urgent scars snapped to %s" % env.house_scar_shown()
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)

	env.sync_house(max_hp * 0.80, max_hp)
	if env.repair_burst_left() <= 0.2:
		env.queue_free()
		return "repairing the house did not start the sparkle burst"
	if env.damage_stage() != 0:
		env.queue_free()
		return "repair to 80% HP did not restore damage stage 0"
	var scar_hurt: float = env.house_scar_shown()
	if scar_hurt < 2.5:
		env.queue_free()
		return "repair snapped the facade instead of easing it (%s)" % scar_hurt
	for _i in 20:
		env._process(STEP)
	if env.house_scar_shown() >= scar_hurt - 0.2:
		env.queue_free()
		return "repair did not ease the scars down (%s -> %s)" % [scar_hurt, env.house_scar_shown()]
	for _i in 90:
		env._process(STEP)
	if env.house_scar_shown() > 0.05:
		env.queue_free()
		return "repaired house scars stayed at %s" % env.house_scar_shown()
	if env.repair_burst_left() > 0.0:
		env.queue_free()
		return "repair sparkle never finished"
	if env.damage_stage() != 0:
		env.queue_free()
		return "repaired house left damage stage %d" % env.damage_stage()
	env.queue_free()
	return ""
