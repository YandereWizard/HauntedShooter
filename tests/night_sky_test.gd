extends SceneTree

## The night sky twinkles, breathes, and crosses on a clock that can be seeked.
## The moon glides toward the edge across each shop cycle, then resets.
## A kill or a burst of kills eases the disc onward without a single-frame jump.
##   godot --headless --path . -s res://tests/night_sky_test.gd


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var why := _check()
	if why != "":
		push_error(why)
		quit(1)
		return
	print("NIGHT SKY PASS")
	quit(0)


func _check() -> String:
	var db := ContentDB.load_default()
	var script: GDScript = load("res://scripts/view/environment_view.gd")
	if script == null or not script.can_instantiate():
		return "environment script did not compile"
	var env = script.new()
	root.add_child(env)
	env.build(db.config)
	if env._stars.size() != 70 or env._star_phase.size() != 70 or env._star_span.size() != 70:
		return "the star field should stay 70 stars"
	for i in env._stars.size():
		var at: Vector2 = env._stars[i]
		if at.y < 12.0 or at.y > 380.0 or at.x < 10.0 or at.x > 1910.0:
			return "a star left the night sky (%s)" % at
	var times: PackedFloat32Array = env.sky_shot_times()
	if times.size() != 4:
		return "expected four sky marks, got %d" % times.size()
	var previous := -1.0
	for stamp in times:
		if float(stamp) <= previous + 0.4:
			return "sky marks are not distinct (%s)" % times
		previous = float(stamp)
	env.seek_sky(0.0)
	var start: Array[float] = []
	for i in env._stars.size():
		start.append(env.sky_star_alpha(i))
	var previous_alpha := start.duplicate()
	for _frame in 180:
		env._advance_sky(1.0 / 60.0)
		for i in env._stars.size():
			var alpha: float = env.sky_star_alpha(i)
			if alpha < 0.45 or alpha > 0.97:
				return "star %d alpha %s left the calm range" % [i, alpha]
			if absf(alpha - float(previous_alpha[i])) > 0.03:
				return "star %d jumped by %s in one frame" % [i, absf(alpha - float(previous_alpha[i]))]
			previous_alpha[i] = alpha
	var moved := 0.0
	for i in env._stars.size():
		moved = maxf(moved, absf(env.sky_star_alpha(i) - float(start[i])))
	if moved < 0.12:
		return "stars did not twinkle over three seconds (max change %s)" % moved
	env.seek_sky(2.6)
	var dim := 1.0
	var bright := 0.0
	for i in env._stars.size():
		var alpha: float = env.sky_star_alpha(i)
		dim = minf(dim, alpha)
		bright = maxf(bright, alpha)
	if bright - dim < 0.2:
		return "stars twinkled together (spread %s)" % (bright - dim)
	env.seek_sky(0.0)
	var glow_a: float = env.sky_glow()
	var wisp_a: float = env.sky_wisp_x(0)
	env.seek_sky(5.6)
	if absf(env.sky_glow() - glow_a) < 0.008:
		return "the moon glow did not breathe"
	if absf(env.sky_wisp_x(0) - wisp_a) < 15.0:
		return "wisps did not drift"
	if env.sky_glow() < 0.04 or env.sky_glow() > 0.09:
		return "moon glow %s is outside the faint range" % env.sky_glow()
	var saw_meteor := false
	var saw_bat := false
	for stamp in times:
		env.seek_sky(float(stamp))
		if env.sky_meteor_count() > 1 or env.sky_bat_count() > 2:
			return "too many sky crossings at %s" % stamp
		if env.sky_meteor_count() == 1:
			saw_meteor = true
			var head: Vector2 = env.sky_meteor_head()
			if head.y < 6.0 or head.y > 78.0 or head.x < 420.0 or head.x > 1700.0:
				return "meteor left the open upper sky (%s)" % head
		if env.sky_bat_count() == 2:
			saw_bat = true
			var bat_at: Vector2 = env.sky_bat_anchor()
			# The mansion spire is the only opaque pixels in this high band.
			if bat_at.y < 30.0 or bat_at.y > 80.0 or bat_at.x < 80.0 or bat_at.x > 1800.0:
				return "bats left the high sky (%s)" % bat_at
			if bat_at.x > 700.0 and bat_at.x < 860.0:
				return "bats crossed the spire (%s)" % bat_at
	if not saw_meteor:
		return "no shooting star on the sky marks"
	if not saw_bat:
		return "no distant bats on the sky marks"
	env.seek_sky(0.0)
	var peak_meteors := 0
	var peak_bats := 0
	for _step in 240:
		env._advance_sky(0.25)
		peak_meteors = maxi(peak_meteors, env.sky_meteor_count())
		peak_bats = maxi(peak_bats, env.sky_bat_count())
		if env.sky_meteor_count() > 1 or env.sky_bat_count() > 2:
			return "a crossing overlapped at t=%s" % env.sky_time()
	if peak_meteors < 1 or peak_bats < 2:
		return "sixty seconds of sky never crossed (meteors %d bats %d)" % [peak_meteors, peak_bats]
	# Two drawn frames, a few seconds apart, so a script error in _draw fails the run.
	env.seek_sky(float(times[0]))
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)
	env.seek_sky(float(times[1]))
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)
	for _frame in 30:
		env._process(1.0 / 60.0)
	return _check_moon(db, env)


func _check_moon(db: ContentDB, env) -> String:
	var idle: Vector2 = env.sky_moon_at()
	if absf(idle.x - db.config.moon_x) > 1.0:
		return "the idle moon left its painted spot (%s)" % idle
	var half: Vector2 = env.moon_half_size()
	if half.x < 80.0 or half.y < 80.0:
		return "moon half-size %s is too small to judge clipping" % half
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 1, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	var samples: Array[Dictionary] = []
	var marks: Array = [
		{"wave": 1, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP, "label": "wave 1"},
		{"wave": 2, "killed": 4, "size": 12, "phase": GameSimulation.Phase.COMBAT, "label": "wave 2"},
		{"wave": 3, "killed": 6, "size": 14, "phase": GameSimulation.Phase.COMBAT, "label": "wave 3"},
		{"wave": 4, "killed": 8, "size": 16, "phase": GameSimulation.Phase.COMBAT, "label": "wave 4"},
		{"wave": 5, "killed": 0, "size": 18, "phase": GameSimulation.Phase.PREP, "label": "wave 5 start"},
		{"wave": 5, "killed": 17, "size": 18, "phase": GameSimulation.Phase.COMBAT, "label": "wave 5 late"},
		{"wave": 5, "killed": 18, "size": 18, "phase": GameSimulation.Phase.SHOP, "label": "shop after 5"},
	]
	var previous_x := -INF
	var previous_progress := -INF
	for mark in marks:
		_pose_wave(sim, mark)
		env.sync_moon(sim)
		env.snap_moon()
		var at: Vector2 = env.sky_moon_at()
		var progress: float = env.sky_moon_progress()
		var bound := _moon_bound_error(env, at, half, str(mark["label"]))
		if bound != "":
			return bound
		if progress + 0.0001 < previous_progress:
			return "moon progress went backward toward the shop (%s then %s)" % [previous_progress, progress]
		if at.x + 0.5 < previous_x:
			return "moon moved away from the edge toward the shop (%s then %s)" % [previous_x, at.x]
		previous_x = at.x
		previous_progress = progress
		samples.append({"at": at, "progress": progress, "label": mark["label"]})
	var start_at: Vector2 = samples[0]["at"]
	var late_at: Vector2 = samples[5]["at"]
	var shop_at: Vector2 = samples[6]["at"]
	if start_at.x > db.config.mansion_center_x - 280.0:
		return "wave 1 moon is not cleanly on the left sky (%s)" % start_at
	if late_at.x < start_at.x + 700.0:
		return "wave 5 moon did not travel toward the edge (%s -> %s)" % [start_at, late_at]
	if shop_at.x < late_at.x - 1.0:
		return "the shop moon sat farther from the edge than late wave 5"
	if shop_at.x < 1920.0 - half.x - 80.0:
		return "shop moon %s is not near the right edge" % shop_at
	if float(samples[4]["progress"]) <= float(samples[3]["progress"]):
		return "wave 5 did not continue the moon past wave 4"
	if float(samples[5]["progress"]) <= float(samples[4]["progress"]) + 0.08:
		return "kills inside wave 5 did not carry the moon onward"
	# Intra-wave motion stays smooth: one kill cannot jump the disc.
	_pose_wave(sim, {"wave": 5, "killed": 8, "size": 18, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var mid: Vector2 = env.sky_moon_at()
	_pose_wave(sim, {"wave": 5, "killed": 9, "size": 18, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	var before_lerp: Vector2 = env.sky_moon_at()
	if before_lerp.distance_to(mid) > 2.0:
		return "a single kill teleported the moon (%s -> %s)" % [mid, before_lerp]
	var last := before_lerp
	for _frame in 150:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		if now.distance_to(last) > 2.0:
			return "moon jumped %s px in one frame" % now.distance_to(last)
		var bound_step := _moon_bound_error(env, now, half, "wave 5 lerp")
		if bound_step != "":
			return bound_step
		last = now
	if last.x <= mid.x + 4.0:
		return "the moon did not ease onward after a wave 5 kill"
	var glide_why := _check_moon_kill_glide(env, sim, half)
	if glide_why != "":
		return glide_why
	# Next cycle after the shop: rise/reset toward the left sky again.
	_pose_wave(sim, {"wave": 5, "killed": 18, "size": 18, "phase": GameSimulation.Phase.SHOP})
	env.sync_moon(sim)
	env.snap_moon()
	var shop_hold: Vector2 = env.sky_moon_at()
	_pose_wave(sim, {"wave": 6, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	var reset_start: Vector2 = env.sky_moon_at()
	if reset_start.distance_to(shop_hold) > 2.0:
		return "closing the shop teleported the moon (%s -> %s)" % [shop_hold, reset_start]
	last = reset_start
	var rose := false
	for _frame in 360:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		if now.y + 1.0 < shop_hold.y:
			rose = true
		if now.distance_to(last) > 14.0:
			return "moon reset jumped %s px in one frame" % now.distance_to(last)
		var bound_reset := _moon_bound_error(env, now, half, "cycle reset")
		if bound_reset != "":
			return bound_reset
		last = now
	if last.x > start_at.x + 40.0:
		return "moon did not reset for wave 6 (%s, start %s)" % [last, start_at]
	if absf(env.sky_moon_progress() - 0.0) > 0.03:
		return "wave 6 moon progress stayed at %s" % env.sky_moon_progress()
	if not rose:
		return "the moon did not rise while resetting for the next shop cycle"
	# Later cycles reuse the same path: wave 11 starts left, wave 15 ends near the edge.
	_pose_wave(sim, {"wave": 11, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	env.snap_moon()
	var cycle_three: Vector2 = env.sky_moon_at()
	if absf(cycle_three.x - start_at.x) > 8.0:
		return "wave 11 moon did not restart on the left (%s vs %s)" % [cycle_three, start_at]
	_pose_wave(sim, {"wave": 15, "killed": 20, "size": 20, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var cycle_three_end: Vector2 = env.sky_moon_at()
	if cycle_three_end.x < shop_at.x - 12.0:
		return "wave 15 moon stopped short of the edge (%s)" % cycle_three_end
	var bound_end := _moon_bound_error(env, cycle_three_end, half, "wave 15")
	if bound_end != "":
		return bound_end
	env.sync_moon(null)
	var restored: Vector2 = env.sky_moon_at()
	if absf(restored.x - db.config.moon_x) > 1.0:
		return "clearing the match moon did not restore the idle spot (%s)" % restored
	return _check_moon_on_cemetery(db, sim)


func _check_moon_on_cemetery(db: ContentDB, sim: GameSimulation) -> String:
	var cemetery := StageCatalog.by_id("cemetery")
	if cemetery == null:
		return "cemetery stage missing for the moon glide"
	var script: GDScript = load("res://scripts/view/environment_view.gd")
	var env = script.new()
	root.add_child(env)
	env.build(db.config, cemetery)
	if env.stage == null or str(env.stage.id) != "cemetery":
		env.queue_free()
		return "cemetery moon check did not load Level 2"
	var idle: Vector2 = env.sky_moon_at()
	if absf(idle.x - db.config.moon_x) > 1.0:
		env.queue_free()
		return "cemetery idle moon left its painted spot (%s)" % idle
	var half: Vector2 = env.moon_half_size()
	_pose_wave(sim, {"wave": 1, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	env.snap_moon()
	var start_at: Vector2 = env.sky_moon_at()
	var start_bound := _moon_bound_error(env, start_at, half, "cemetery wave 1")
	if start_bound != "":
		env.queue_free()
		return start_bound
	if start_at.x > db.config.mansion_center_x - 280.0:
		env.queue_free()
		return "cemetery wave 1 moon is not cleanly on the left sky (%s)" % start_at
	_pose_wave(sim, {"wave": 5, "killed": 17, "size": 18, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var late_at: Vector2 = env.sky_moon_at()
	var late_bound := _moon_bound_error(env, late_at, half, "cemetery wave 5")
	if late_bound != "":
		env.queue_free()
		return late_bound
	if late_at.x < start_at.x + 700.0:
		env.queue_free()
		return "cemetery wave 5 moon did not travel toward the edge (%s -> %s)" % [start_at, late_at]
	_pose_wave(sim, {"wave": 5, "killed": 18, "size": 18, "phase": GameSimulation.Phase.SHOP})
	env.sync_moon(sim)
	env.snap_moon()
	var shop_at: Vector2 = env.sky_moon_at()
	if shop_at.x < 1920.0 - half.x - 80.0:
		env.queue_free()
		return "cemetery shop moon %s is not near the right edge" % shop_at
	_pose_wave(sim, {"wave": 6, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	for _frame in 360:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		var bound_reset := _moon_bound_error(env, now, half, "cemetery cycle reset")
		if bound_reset != "":
			env.queue_free()
			return bound_reset
	var reset_at: Vector2 = env.sky_moon_at()
	if reset_at.x > start_at.x + 40.0:
		env.queue_free()
		return "cemetery moon did not reset for wave 6 (%s, start %s)" % [reset_at, start_at]
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)
	env.queue_free()
	return _check_moon_on_orchard(db, sim)


func _check_moon_on_orchard(db: ContentDB, sim: GameSimulation) -> String:
	var orchard := StageCatalog.by_id("orchard")
	if orchard == null:
		return "orchard stage missing for the moon glide"
	var script: GDScript = load("res://scripts/view/environment_view.gd")
	var env = script.new()
	root.add_child(env)
	env.build(db.config, orchard)
	if env.stage == null or str(env.stage.id) != "orchard":
		env.queue_free()
		return "orchard moon check did not load Level 3"
	var idle: Vector2 = env.sky_moon_at()
	if absf(idle.x - db.config.moon_x) > 1.0:
		env.queue_free()
		return "orchard idle moon left its painted spot (%s)" % idle
	var half: Vector2 = env.moon_half_size()
	_pose_wave(sim, {"wave": 1, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	env.snap_moon()
	var start_at: Vector2 = env.sky_moon_at()
	var start_bound := _moon_bound_error(env, start_at, half, "orchard wave 1")
	if start_bound != "":
		env.queue_free()
		return start_bound
	if start_at.x > db.config.mansion_center_x - 280.0:
		env.queue_free()
		return "orchard wave 1 moon is not cleanly on the left sky (%s)" % start_at
	_pose_wave(sim, {"wave": 5, "killed": 17, "size": 18, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var late_at: Vector2 = env.sky_moon_at()
	var late_bound := _moon_bound_error(env, late_at, half, "orchard wave 5")
	if late_bound != "":
		env.queue_free()
		return late_bound
	if late_at.x < start_at.x + 700.0:
		env.queue_free()
		return "orchard wave 5 moon did not travel toward the edge (%s -> %s)" % [start_at, late_at]
	_pose_wave(sim, {"wave": 5, "killed": 18, "size": 18, "phase": GameSimulation.Phase.SHOP})
	env.sync_moon(sim)
	env.snap_moon()
	var shop_at: Vector2 = env.sky_moon_at()
	if shop_at.x < 1920.0 - half.x - 80.0:
		env.queue_free()
		return "orchard shop moon %s is not near the right edge" % shop_at
	_pose_wave(sim, {"wave": 6, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	for _frame in 360:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		var bound_reset := _moon_bound_error(env, now, half, "orchard cycle reset")
		if bound_reset != "":
			env.queue_free()
			return bound_reset
	var reset_at: Vector2 = env.sky_moon_at()
	if reset_at.x > start_at.x + 40.0:
		env.queue_free()
		return "orchard moon did not reset for wave 6 (%s, start %s)" % [reset_at, start_at]
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)
	env.queue_free()
	return _check_moon_on_clocktower(db, sim)


func _check_moon_on_clocktower(db: ContentDB, sim: GameSimulation) -> String:
	var clocktower := StageCatalog.by_id("clocktower")
	if clocktower == null:
		return "clocktower stage missing for the moon glide"
	var script: GDScript = load("res://scripts/view/environment_view.gd")
	var env = script.new()
	root.add_child(env)
	env.build(db.config, clocktower)
	if env.stage == null or str(env.stage.id) != "clocktower":
		env.queue_free()
		return "clocktower moon check did not load Level 4"
	var idle: Vector2 = env.sky_moon_at()
	if absf(idle.x - db.config.moon_x) > 1.0:
		env.queue_free()
		return "clocktower idle moon left its painted spot (%s)" % idle
	var half: Vector2 = env.moon_half_size()
	_pose_wave(sim, {"wave": 1, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	env.snap_moon()
	var start_at: Vector2 = env.sky_moon_at()
	var start_bound := _moon_bound_error(env, start_at, half, "clocktower wave 1")
	if start_bound != "":
		env.queue_free()
		return start_bound
	if start_at.x > db.config.mansion_center_x - 280.0:
		env.queue_free()
		return "clocktower wave 1 moon is not cleanly on the left sky (%s)" % start_at
	_pose_wave(sim, {"wave": 5, "killed": 17, "size": 18, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var late_at: Vector2 = env.sky_moon_at()
	var late_bound := _moon_bound_error(env, late_at, half, "clocktower wave 5")
	if late_bound != "":
		env.queue_free()
		return late_bound
	if late_at.x < start_at.x + 700.0:
		env.queue_free()
		return "clocktower wave 5 moon did not travel toward the edge (%s -> %s)" % [start_at, late_at]
	_pose_wave(sim, {"wave": 5, "killed": 18, "size": 18, "phase": GameSimulation.Phase.SHOP})
	env.sync_moon(sim)
	env.snap_moon()
	var shop_at: Vector2 = env.sky_moon_at()
	if shop_at.x < 1920.0 - half.x - 80.0:
		env.queue_free()
		return "clocktower shop moon %s is not near the right edge" % shop_at
	_pose_wave(sim, {"wave": 6, "killed": 0, "size": 12, "phase": GameSimulation.Phase.PREP})
	env.sync_moon(sim)
	for _frame in 360:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		var bound_reset := _moon_bound_error(env, now, half, "clocktower cycle reset")
		if bound_reset != "":
			env.queue_free()
			return bound_reset
	var reset_at: Vector2 = env.sky_moon_at()
	if reset_at.x > start_at.x + 40.0:
		env.queue_free()
		return "clocktower moon did not reset for wave 6 (%s, start %s)" % [reset_at, start_at]
	env.queue_redraw()
	RenderingServer.force_draw(false, 0.0)
	env.queue_free()
	return ""


func _check_moon_kill_glide(env, sim: GameSimulation, half: Vector2) -> String:
	# Real wave 1 is five bodies, so each kill is a large slice of the arc.
	_pose_wave(sim, {"wave": 1, "killed": 0, "size": 5, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var start: Vector2 = env.sky_moon_at()
	var start_progress: float = env.sky_moon_progress()
	_pose_wave(sim, {"wave": 1, "killed": 1, "size": 5, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	var after_kill: Vector2 = env.sky_moon_at()
	if after_kill.distance_to(start) > 1.0:
		return "a wave 1 kill snapped the moon (%s -> %s)" % [start, after_kill]
	if env.sky_moon_target() <= start_progress + 0.02:
		return "a wave 1 kill did not raise the moon target"
	var last := after_kill
	var first_progress: float = env.sky_moon_progress()
	var saw_mid := false
	for frame in 240:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		var progress: float = env.sky_moon_progress()
		if now.distance_to(last) > 2.0:
			return "wave 1 kill jumped the moon %s px in one frame" % now.distance_to(last)
		if progress + 0.0001 < first_progress:
			return "wave 1 kill moon progress went backward (%s then %s)" % [first_progress, progress]
		if frame == 20 and progress > start_progress + 0.002 and progress < env.sky_moon_target() - 0.004:
			saw_mid = true
		var bound := _moon_bound_error(env, now, half, "wave 1 kill glide")
		if bound != "":
			return bound
		first_progress = progress
		last = now
	if not saw_mid:
		return "wave 1 kill moon did not ease through an in-between pose"
	if absf(env.sky_moon_progress() - env.sky_moon_target()) > 0.01:
		return "wave 1 kill moon lagged at %s, target %s" % [env.sky_moon_progress(), env.sky_moon_target()]
	if last.x <= start.x + 2.0:
		return "wave 1 kill moon did not glide onward (%s -> %s)" % [start, last]
	# A burst of kills must stay on the same calm cap, then still finish the step.
	_pose_wave(sim, {"wave": 3, "killed": 2, "size": 7, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var burst_start: Vector2 = env.sky_moon_at()
	_pose_wave(sim, {"wave": 3, "killed": 5, "size": 7, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	if env.sky_moon_at().distance_to(burst_start) > 1.0:
		return "a three-kill burst snapped the moon"
	last = burst_start
	var burst_peak := 0.0
	for _frame in 360:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		burst_peak = maxf(burst_peak, now.distance_to(last))
		if now.distance_to(last) > 2.0:
			return "kill burst jumped the moon %s px in one frame" % now.distance_to(last)
		var burst_bound := _moon_bound_error(env, now, half, "wave 3 burst glide")
		if burst_bound != "":
			return burst_bound
		last = now
	if burst_peak < 0.04:
		return "kill burst moon never started gliding"
	if absf(env.sky_moon_progress() - env.sky_moon_target()) > 0.012:
		return "kill burst moon lagged at %s, target %s" % [env.sky_moon_progress(), env.sky_moon_target()]
	if last.x <= burst_start.x + 20.0:
		return "kill burst moon did not travel onward (%s -> %s)" % [burst_start, last]
	# Wave end / shop: even if the disc is behind, it still reaches the right edge.
	_pose_wave(sim, {"wave": 5, "killed": 4, "size": 9, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	_pose_wave(sim, {"wave": 5, "killed": 9, "size": 9, "phase": GameSimulation.Phase.SHOP})
	env.sync_moon(sim)
	last = env.sky_moon_at()
	for _frame in 720:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
		var now: Vector2 = env.sky_moon_at()
		if now.distance_to(last) > 2.0:
			return "shop catch-up jumped the moon %s px in one frame" % now.distance_to(last)
		var shop_bound := _moon_bound_error(env, now, half, "shop catch-up")
		if shop_bound != "":
			return shop_bound
		last = now
	if env.sky_moon_progress() < 0.98:
		return "shop moon stayed behind at progress %s" % env.sky_moon_progress()
	if last.x < 1920.0 - half.x - 80.0:
		return "shop moon did not finish its arc (%s)" % last
	# A coffin spill that inflates the wave must not tug the moon backward.
	_pose_wave(sim, {"wave": 4, "killed": 6, "size": 8, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	env.snap_moon()
	var held: float = env.sky_moon_progress()
	var held_at: Vector2 = env.sky_moon_at()
	_pose_wave(sim, {"wave": 4, "killed": 6, "size": 11, "phase": GameSimulation.Phase.COMBAT})
	env.sync_moon(sim)
	for _frame in 45:
		env.sync_moon(sim)
		env._process(1.0 / 60.0)
	if env.sky_moon_progress() + 0.002 < held:
		return "a coffin spill pulled the moon backward (%s -> %s)" % [held, env.sky_moon_progress()]
	if env.sky_moon_at().x + 1.0 < held_at.x:
		return "a coffin spill slid the moon left (%s -> %s)" % [held_at, env.sky_moon_at()]
	return ""


func _pose_wave(sim: GameSimulation, mark: Dictionary) -> void:
	sim.wave_index = int(mark["wave"]) - 1
	sim.wave_killed = int(mark["killed"])
	sim.wave_size = int(mark["size"])
	sim.phase = mark["phase"]


func _moon_bound_error(env, at: Vector2, half: Vector2, label: String) -> String:
	if at.x - half.x < 8.0 or at.x + half.x > 1912.0:
		return "%s moon clipped the screen edge (%s)" % [label, at]
	if at.y - half.y < 4.0 or at.y + half.y > 430.0:
		return "%s moon left the open sky (%s)" % [label, at]
	if env.sky_moon_progress() < -0.001 or env.sky_moon_progress() > 1.001:
		return "%s moon progress %s left 0..1" % [label, env.sky_moon_progress()]
	return ""
