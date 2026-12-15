extends Node2D

## World drawing for flasks, salt, and the lantern. Ground sits in the hill's
## depth. Air sits above the defenders so the throw and the flare read.

var sim: GameSimulation
var ground := true

func _process(_delta: float) -> void:
	queue_redraw()
	if sim == null or not ground:
		return
	var depth := 820
	if not sim.salts.is_empty():
		depth = int(float(sim.salts[0]["y"])) - 6
	z_index = depth


func _draw() -> void:
	if sim == null:
		return
	if ground:
		for splash in sim.splashes:
			_splash(splash)
		for line in sim.salts:
			_salt(line)
		return
	for player in sim.players:
		if player.ability_id == "spectral" and player.ability_left > 0.02:
			_aura(player)
	for flask in sim.flasks:
		_flask(flask)
	for flare in sim.flares:
		_flare(flare)


func _salt(line: Dictionary) -> void:
	var origin := Vector2(float(line["x"]), float(line["y"]))
	var half := float(line["half_width"])
	var left := origin + Vector2(-half, 0)
	var right := origin + Vector2(half, 0)
	var life := clampf(float(line["time_left"]) / maxf(float(line["duration"]), 0.05), 0.0, 1.0)
	# A wide warm glow so the barrier reads at 1080p, then the salt itself.
	draw_line(left + Vector2(0, 4), right + Vector2(0, 4), Color(1.0, 0.9, 0.55, 0.28 * life), 34.0, true)
	draw_line(left, right, Color(1.0, 0.97, 0.82, 0.55 * life), 16.0, true)
	var grains := maxi(int(half / 6.0), 8)
	var twinkle := int(Time.get_ticks_msec() / 140)
	for i in grains:
		var t := float(i) / float(grains - 1)
		var bob := -7.0 if i % 2 == 0 else 5.0
		if i % 3 == 0:
			bob = -2.0
		var at := left.lerp(right, t) + Vector2(0, bob)
		var crystal := 3.2 + float(i % 4) * 1.15
		var bright := Color("FFFDF4") if (i + twinkle) % 4 != 0 else Color("FFE08A")
		draw_circle(at, crystal, bright)
		if i % 2 == 0:
			_sparkle(at, 6.0 + float(i % 3), Color(1, 1, 1, 0.85))
	_stake(left)
	_stake(right)


func _sparkle(at: Vector2, arm: float, color: Color) -> void:
	draw_line(at + Vector2(-arm, 0), at + Vector2(arm, 0), color, 1.6, true)
	draw_line(at + Vector2(0, -arm), at + Vector2(0, arm), color, 1.6, true)


func _stake(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-4, -18), Vector2(8, 30)), Color("6B4A32"))
	draw_rect(Rect2(at + Vector2(-4, -18), Vector2(8, 30)), Color("2A1C16"), false, 2.0)
	draw_rect(Rect2(at + Vector2(-6, -22), Vector2(12, 6)), Color("E7C48A"))
	draw_circle(at + Vector2(0, -8), 3.0, Color("FFFBEA"))


func _flask(row: Dictionary) -> void:
	var pos := Vector2(float(row["x"]), float(row["y"]))
	var flight := maxf(float(row["flight"]), 0.05)
	var t := clampf(float(row["age"]) / flight, 0.0, 1.0)
	var points := PackedVector2Array()
	var steps := 10
	for i in steps + 1:
		points.append(_along(row, t * float(i) / float(steps)))
	if points.size() >= 2:
		draw_polyline(points, Color(0.62, 0.88, 1.0, 0.45), 4.0, true)
	for i in range(0, steps, 2):
		draw_circle(points[i], 4.0, Color(0.75, 0.94, 1.0, 0.35 + 0.4 * float(i) / float(steps)))
	# One tumble across the flight, so the cork and the glass read as a thrown bottle.
	var spin := t * TAU
	draw_set_transform(pos, spin, Vector2.ONE)
	_flask_sprite()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _flask_sprite() -> void:
	# Cork and neck.
	draw_rect(Rect2(-5, -24, 10, 8), Color("C4894A"))
	draw_rect(Rect2(-5, -24, 10, 8), Color("3A2418"), false, 2.0)
	draw_rect(Rect2(-4, -17, 8, 7), Color(0.82, 0.94, 1.0, 0.7))
	draw_rect(Rect2(-4, -17, 8, 7), Color("143A66"), false, 2.0)
	# Glass bulb. The liquid sits in the bottom so the bottle is not a square.
	draw_circle(Vector2(0, 6), 15.0, Color(0.78, 0.92, 1.0, 0.42))
	draw_circle(Vector2(0, 10), 12.0, Color("1C6FA8"))
	draw_circle(Vector2(0, 11), 9.0, Color("3EC6FF"))
	draw_circle(Vector2(-5, 2), 3.2, Color(1, 1, 1, 0.9))
	draw_arc(Vector2(0, 6), 15.0, 0.0, TAU, 28, Color("0E2A4A"), 2.5, true)
	draw_arc(Vector2(0, 4), 15.0, -2.4, -0.8, 8, Color(1, 1, 1, 0.8), 2.0, true)


func _splash(row: Dictionary) -> void:
	var pos := Vector2(float(row["x"]), float(row["y"]))
	var duration := maxf(float(row["duration"]), 0.05)
	var life := clampf(float(row["time_left"]) / duration, 0.0, 1.0)
	var age := duration - float(row["time_left"])
	var radius := float(row["radius"])
	# The hit is on the body. Drop the puddle to the shoes so it sits on the hill.
	var ground := pos + Vector2(0, 36)
	var burst := clampf(1.0 - age / 0.4, 0.0, 1.0)
	var rx := radius * 1.45
	var ry := radius * 0.62
	DrawUtil.ellipse(self, ground + Vector2(0, 4), rx * 1.08, ry * 1.15, Color(0.08, 0.28, 0.48, 0.45 * life), 24)
	DrawUtil.ellipse(self, ground, rx, ry, Color(0.25, 0.78, 1.0, 0.62 + 0.2 * life), 24)
	DrawUtil.ellipse(self, ground + Vector2(0, 4), rx * 0.55, ry * 0.5, Color(0.85, 0.97, 1.0, 0.55 * life), 16)
	if burst <= 0.02:
		return
	for i in 8:
		var angle := -2.6 + float(i) / 7.0 * 5.2
		var drop := ground + Vector2(cos(angle) * rx * (0.35 + 0.55 * (1.0 - burst)), -absf(sin(angle)) * 36.0 * burst - 8.0)
		draw_circle(drop, 5.0 + 4.0 * burst, Color(0.75, 0.95, 1.0, 0.95 * burst))
		draw_circle(drop, 2.4, Color(1, 1, 1, 0.9 * burst))


func _flare(row: Dictionary) -> void:
	var pos := Vector2(float(row["x"]), float(row["y"]))
	var duration := maxf(float(row["duration"]), 0.05)
	var life := clampf(float(row["time_left"]) / duration, 0.0, 1.0)
	var radius := float(row["radius"])
	var expand := 1.0 - life
	# Soft glow stays on the player. The rings travel out and fade; they open
	# toward the hill so the pulse is not a wheel cut off by the top bar.
	for i in 5:
		var glow_r := 22.0 + float(i) * 16.0
		var alpha := (0.28 - float(i) * 0.045) * life
		draw_circle(pos, glow_r, Color(1.0, 0.72, 0.28, alpha))
	var outer := lerpf(34.0, radius, expand)
	var inner := lerpf(18.0, radius * 0.62, expand)
	var warm := Color(1.0, 0.78, 0.32, 0.8 * life)
	var pale := Color(1.0, 0.95, 0.75, 0.55 * life)
	draw_arc(pos, outer, -0.45, PI + 0.45, 40, warm, 5.0, true)
	draw_arc(pos, inner, -0.2, PI + 0.2, 32, pale, 3.0, true)
	_lantern_sprite(pos + Vector2(26, 10), life)


func _lantern_sprite(at: Vector2, life: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.35, 1.35))
	var flame := 1.0 + 0.15 * sin(life * 18.0)
	draw_circle(Vector2(0, -22), 10.0 * flame, Color(1.0, 0.82, 0.35, 0.4 * life))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -30 * flame),
		Vector2(6, -16),
		Vector2(-6, -16),
	]), Color("FFE08A"))
	draw_rect(Rect2(-7, -16, 14, 5), Color("E7C48A"))
	draw_rect(Rect2(-11, -12, 22, 5), Color("5C4030"))
	draw_rect(Rect2(-12, -8, 24, 28), Color("F2A63A"))
	draw_rect(Rect2(-8, -4, 16, 20), Color("FFE7A0"))
	draw_rect(Rect2(-8, -4, 16, 20), Color("3A2418"), false, 2.0)
	draw_line(Vector2(0, -4), Vector2(0, 16), Color("3A2418"), 2.0)
	draw_rect(Rect2(-12, -8, 24, 28), Color("3A2418"), false, 2.0)
	draw_rect(Rect2(-9, 20, 18, 5), Color("5C4030"))
	draw_circle(Vector2(-4, 2), 2.2, Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _aura(player: PlayerState) -> void:
	if sim == null:
		return
	var pos := Vector2(player.x, sim.config.player_feet_y - sim.config.player_height * 0.42)
	draw_arc(pos, 36.0, 0.0, TAU, 24, Color(0.7, 0.92, 1.0, 0.85), 4.0, true)
	draw_circle(pos, 8.0, Color(0.9, 0.98, 1.0, 0.8))


func _along(row: Dictionary, t: float) -> Vector2:
	var x := lerpf(float(row["sx"]), float(row["tx"]), t)
	var y := lerpf(float(row["sy"]), float(row["ty"]), t)
	y -= sin(t * PI) * float(row["arc"])
	return Vector2(x, y)
