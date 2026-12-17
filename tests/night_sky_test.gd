extends SceneTree

## The night sky twinkles, breathes, and crosses on a clock that can be seeked.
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
	return ""
