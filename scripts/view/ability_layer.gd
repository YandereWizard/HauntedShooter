extends Node2D

## World drawing for flasks, salt, and the Holy Prayer ward. Ground sits in the
## hill's depth. Air sits above the defenders so the throw and the ward read.

var sim: GameSimulation
var ground := true
var ward_pulse := 0.0
var ward_fade := 0.0
var _ward_was_on := false

func pulse_ward() -> void:
	ward_pulse = 1.0


func break_ward() -> void:
	ward_fade = 1.0
	ward_pulse = 0.0


func _process(delta: float) -> void:
	queue_redraw()
	var step := delta
	if ward_pulse > 0.0:
		ward_pulse = maxf(ward_pulse - step * 3.4, 0.0)
	if ward_fade > 0.0:
		ward_fade = maxf(ward_fade - step * 1.8, 0.0)
	if sim != null:
		var on := sim.house_shield_on()
		if _ward_was_on and not on and ward_fade <= 0.0:
			ward_fade = 1.0
		_ward_was_on = on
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
			_salt_embers(line)
		for briar in sim.briars:
			_briar(briar)
		return
	for player in sim.players:
		if player.ability_id == "spectral" and player.ability_left > 0.02:
			_aura(player)
	for flask in sim.flasks:
		_flask(flask)
	for bell in sim.bells:
		_bell(bell)
	_ward()


func _salt(line: Dictionary) -> void:
	var origin := Vector2(float(line["x"]), float(line["y"]))
	var half := float(line["half_width"])
	var left := origin + Vector2(-half, 0)
	var right := origin + Vector2(half, 0)
	var duration := maxf(float(line["duration"]), 0.05)
	var life := clampf(float(line["time_left"]) / duration, 0.0, 1.0)
	var age := duration - float(line["time_left"])
	if age < 0.48:
		_salt_pour(left, right, age)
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


func _salt_pour(left: Vector2, right: Vector2, age: float) -> void:
	var fall := clampf(age / 0.48, 0.0, 1.0)
	var grains := 16
	for i in grains:
		var t := float(i) / float(grains - 1)
		var drop := lerpf(-62.0, 0.0, fall) + float(i % 3) * 4.0
		var at := left.lerp(right, t) + Vector2(sin(float(i) * 1.7) * 6.0, drop)
		draw_circle(at, 2.6 + float(i % 3) * 0.6, Color(1.0, 0.98, 0.9, 0.85 * (1.0 - fall * 0.35)))
		draw_line(at + Vector2(0, -10.0), at, Color(1.0, 0.95, 0.75, 0.35), 1.4, true)


func _salt_embers(line: Dictionary) -> void:
	if sim == null:
		return
	var half := float(line["half_width"])
	var gate_y := float(line["y"]) + 12.0
	var twinkle := Time.get_ticks_msec() / 70.0
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		if enemy.x < float(line["x"]) - half or enemy.x > float(line["x"]) + half:
			continue
		if enemy.y > gate_y + 10.0 or enemy.y < gate_y - 8.0:
			continue
		var at := Vector2(enemy.x, enemy.y - 8.0)
		for i in 5:
			var spark := at + Vector2(sin(twinkle + float(i) * 1.3) * 12.0, -6.0 - float(i) * 5.0 - fmod(twinkle * 8.0 + float(i) * 3.0, 10.0))
			draw_circle(spark, 2.2, Color(1.0, 0.86, 0.42, 0.85))
			draw_circle(spark, 1.1, Color(1.0, 0.98, 0.9, 0.95))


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
	# Two tumbles across the flight, plus a glass glint that rides the spin.
	var spin := t * TAU * 2.0
	draw_set_transform(pos, spin, Vector2.ONE)
	_flask_sprite()
	var glint := 0.55 + 0.45 * sin(t * TAU * 6.0)
	draw_circle(Vector2(-6.0, 1.0), 3.6, Color(1, 1, 1, 0.55 + 0.4 * glint))
	draw_line(Vector2(-10.0, -4.0), Vector2(-2.0, 6.0), Color(1, 1, 1, 0.35 + 0.45 * glint), 1.8, true)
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
	# Pale-blue wisps keep rising while the puddle sizzles.
	var wisp_clock := Time.get_ticks_msec() / 1000.0
	for i in 7:
		var drift := sin(wisp_clock * 1.6 + float(i) * 0.9) * rx * 0.28
		var rise := fmod(wisp_clock * 28.0 + float(i) * 11.0, 46.0)
		var wisp := ground + Vector2(-rx * 0.45 + float(i) * rx * 0.15 + drift, -8.0 - rise)
		var fade := (1.0 - rise / 46.0) * life
		draw_circle(wisp, 5.5 + float(i % 3), Color(0.72, 0.9, 1.0, 0.28 * fade))
		draw_circle(wisp + Vector2(0, -6.0), 3.2, Color(0.88, 0.97, 1.0, 0.34 * fade))
	if burst <= 0.02:
		return
	for i in 8:
		var angle := -2.6 + float(i) / 7.0 * 5.2
		var drop := ground + Vector2(cos(angle) * rx * (0.35 + 0.55 * (1.0 - burst)), -absf(sin(angle)) * 36.0 * burst - 8.0)
		draw_circle(drop, 5.0 + 4.0 * burst, Color(0.75, 0.95, 1.0, 0.95 * burst))
		draw_circle(drop, 2.4, Color(1, 1, 1, 0.9 * burst))


func _ward() -> void:
	if sim == null or sim.config == null:
		return
	var on := sim.house_shield_on()
	var life := 0.0
	if on:
		life = clampf(sim.house_shield_left / maxf(sim.house_shield_duration, 0.05), 0.15, 1.0)
	elif ward_fade > 0.0:
		life = ward_fade
	else:
		return
	var pulse := ward_pulse
	var cx := sim.config.mansion_center_x
	var base := sim.config.mansion_bottom_y
	var glow := 0.22 + 0.18 * life + 0.28 * pulse
	# Sacred barrier around the house front. The rings sit on the porch so the
	# ward reads at 1080p without covering the roof guns.
	DrawUtil.ellipse(self, Vector2(cx, base - 36.0), 292.0 + 18.0 * pulse, 78.0 + 10.0 * pulse, Color(1.0, 0.86, 0.38, 0.16 * glow * 4.0), 28)
	DrawUtil.ellipse(self, Vector2(cx, base - 28.0), 268.0 + 22.0 * pulse, 64.0 + 8.0 * pulse, Color(1.0, 0.93, 0.62, 0.22 + 0.28 * pulse), 28)
	var ring := Color(1.0, 0.84, 0.32, 0.55 * life + 0.35 * pulse)
	var pale := Color(1.0, 0.97, 0.82, 0.42 * life + 0.4 * pulse)
	var twinkle := Time.get_ticks_msec() / 90.0
	draw_arc(Vector2(cx, base - 18.0), 248.0 + 16.0 * pulse, PI + 0.18, TAU - 0.18, 36, ring, 6.0 + 3.0 * pulse, true)
	draw_arc(Vector2(cx, base - 18.0), 214.0 + 10.0 * pulse, PI + 0.28, TAU - 0.28, 32, pale, 3.0, true)
	# Gold gate filigree while the ward holds.
	if on:
		var filigree := Color(1.0, 0.86, 0.38, 0.55 * life + 0.25 * pulse)
		for i in 9:
			var t := float(i) / 8.0
			var ang := lerpf(PI + 0.24, TAU - 0.24, t)
			var origin := Vector2(cx, base - 18.0) + Vector2(cos(ang), sin(ang) * 0.28) * 228.0
			var tip := origin + Vector2(cos(ang), sin(ang) * 0.28) * (16.0 + 6.0 * sin(twinkle * 0.08 + float(i)))
			draw_line(origin, tip, filigree, 2.0, true)
			draw_arc(origin, 7.0, ang - 0.8, ang + 0.8, 8, filigree, 1.6, true)
			draw_circle(tip, 2.2, Color(1.0, 0.96, 0.78, 0.8 * life))
	draw_arc(Vector2(cx, base - 210.0), 168.0 + 12.0 * pulse, -0.35, PI + 0.35, 28, Color(1.0, 0.9, 0.5, 0.28 * life + 0.3 * pulse), 4.0, true)
	for i in 10:
		var t := float(i) / 9.0
		var ang := lerpf(PI + 0.22, TAU - 0.22, t)
		var at := Vector2(cx, base - 18.0) + Vector2(cos(ang), sin(ang) * 0.28) * (236.0 + 8.0 * sin(twinkle + float(i)))
		draw_circle(at, 3.4 + 1.6 * pulse, Color(1.0, 0.96, 0.78, 0.75 * life))
		if i % 2 == 0:
			_sparkle(at, 7.0 + 3.0 * pulse, Color(1, 1, 1, 0.8 * life))
	if pulse > 0.05:
		draw_arc(Vector2(cx, base - 18.0), 270.0 + 40.0 * (1.0 - pulse), PI + 0.1, TAU - 0.1, 36, Color(1.0, 0.95, 0.7, 0.7 * pulse), 8.0, true)
	if not on and ward_fade > 0.0:
		draw_arc(Vector2(cx, base - 40.0), 180.0 + 90.0 * (1.0 - ward_fade), 0.0, TAU, 32, Color(1.0, 0.88, 0.45, 0.55 * ward_fade), 5.0, true)


func _aura(player: PlayerState) -> void:
	if sim == null:
		return
	var pos := Vector2(player.x, sim.config.player_feet_y - sim.config.player_height * 0.42)
	var barrel := Vector2(player.x + 18.0, sim.config.player_feet_y - sim.config.player_height * 0.52)
	draw_arc(pos, 36.0, 0.0, TAU, 24, Color(0.45, 0.92, 0.96, 0.85), 4.0, true)
	draw_circle(pos, 8.0, Color(0.78, 0.96, 1.0, 0.8))
	draw_circle(barrel, 11.0, Color(0.35, 0.95, 0.98, 0.28))
	draw_arc(barrel, 13.0, 0.0, TAU, 18, Color(0.55, 0.98, 1.0, 0.9), 2.4, true)
	draw_circle(barrel, 4.0, Color(0.86, 0.78, 1.0, 0.75))


func _bell(bell: Dictionary) -> void:
	var at := Vector2(float(bell["x"]), float(bell["y"]))
	var cast := maxf(float(bell.get("cast", 0.3)), 0.05)
	var age := float(bell.get("age", 0.0))
	var drop := clampf(age / cast, 0.0, 1.0)
	var y := at.y - (1.0 - drop) * 110.0
	var iron := Color("8A909C")
	var brass := Color("C89B54")
	draw_circle(Vector2(at.x, y + 8.0), 34.0, Color(0.96, 0.73, 0.32, 0.18))
	draw_colored_polygon(PackedVector2Array([
		Vector2(at.x - 16, y - 28),
		Vector2(at.x + 16, y - 28),
		Vector2(at.x + 28, y + 8),
		Vector2(at.x + 22, y + 28),
		Vector2(at.x - 22, y + 28),
		Vector2(at.x - 28, y + 8),
	]), iron)
	draw_colored_polygon(PackedVector2Array([
		Vector2(at.x - 10, y - 22),
		Vector2(at.x + 8, y - 22),
		Vector2(at.x + 14, y + 4),
		Vector2(at.x - 6, y + 10),
	]), Color("C5CAD3"))
	draw_rect(Rect2(at.x - 6, y - 48, 12, 22), brass)
	draw_rect(Rect2(at.x - 14, y - 52, 28, 8), brass)
	draw_circle(Vector2(at.x, y + 30), 7.0, Color("F5B951"))
	draw_line(Vector2(at.x, y + 22), Vector2(at.x, y + 30), brass, 3.0, true)
	if bool(bell.get("rung", false)):
		var radius := float(bell.get("radius", 140.0))
		var fade := clampf(1.0 - (age - cast) / 0.55, 0.0, 1.0)
		var grow := radius * (0.42 + 0.58 * (1.0 - fade))
		draw_circle(at, grow, Color(0.96, 0.73, 0.32, 0.10 * fade))
		draw_arc(at, grow, 0.0, TAU, 40, Color(0.96, 0.73, 0.32, 0.9 * fade), 7.0, true)
		draw_arc(at, grow * 0.72, 0.0, TAU, 32, Color(0.95, 0.9, 0.78, 0.55 * fade), 3.2, true)
		draw_arc(at, grow * 0.4, 0.0, TAU, 24, Color(1.0, 0.95, 0.8, 0.4 * fade), 2.0, true)


func _briar(briar: Dictionary) -> void:
	var at := Vector2(float(briar["x"]), float(briar["y"]))
	var radius := float(briar.get("radius", 150.0))
	var duration := maxf(float(briar.get("duration", 4.5)), 0.05)
	var life := clampf(float(briar.get("time_left", 0.0)) / duration, 0.0, 1.0)
	draw_circle(at, radius, Color(0.16, 0.38, 0.28, 0.22 * life))
	draw_arc(at, radius, 0.0, TAU, 40, Color(0.36, 0.88, 0.72, 0.9 * life), 4.5, true)
	draw_arc(at, radius * 0.62, 0.0, TAU, 28, Color(0.55, 0.78, 0.42, 0.45 * life), 2.2, true)
	for i in 14:
		var ang := float(i) / 14.0 * TAU + 0.2
		var reach := radius * (0.55 + 0.28 * float(i % 3) / 2.0)
		var tip := at + Vector2(cos(ang), sin(ang) * 0.42) * reach
		var root := at + Vector2(cos(ang), sin(ang) * 0.42) * (radius * 0.12)
		var mid := root.lerp(tip, 0.55) + Vector2(sin(ang * 2.0) * 8.0, -10.0)
		draw_line(root, mid, Color(0.28, 0.34, 0.22, 0.95 * life), 4.0, true)
		draw_line(mid, tip, Color(0.42, 0.32, 0.22, 0.95 * life), 3.0, true)
		draw_circle(tip, 4.2, Color(0.55, 0.88, 0.72, 0.9 * life))
		draw_line(tip, tip + Vector2(cos(ang + 0.7), sin(ang + 0.7) * 0.42) * 10.0, Color(0.72, 0.9, 0.62, 0.85 * life), 2.0, true)


func _along(row: Dictionary, t: float) -> Vector2:
	var x := lerpf(float(row["sx"]), float(row["tx"]), t)
	var y := lerpf(float(row["sy"]), float(row["ty"]), t)
	y -= sin(t * PI) * float(row["arc"])
	return Vector2(x, y)
