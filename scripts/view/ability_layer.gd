extends Node2D

## World drawing for flasks, salt, and the lantern. Ground sits in the hill's
## depth. Air sits above the defenders so the throw and the flare read.

var sim: GameSimulation
var ground := true

## The top bar is translucent, so a full ring ghosts through the wave readout.
const HUD_FLOOR := 180.0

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
	draw_line(left + Vector2(0, 6), right + Vector2(0, 6), Color(0.15, 0.12, 0.08, 0.45), 10.0, true)
	draw_line(left, right, Color("FFF1C2"), 16.0, true)
	draw_line(left, right, Color("FFFFFF"), 6.0, true)
	var grains := maxi(int(half / 14.0), 4)
	for i in grains:
		var t := float(i) / float(grains - 1)
		var at := left.lerp(right, t) + Vector2(0, -4.0 if i % 2 == 0 else 3.0)
		draw_circle(at, 4.5, Color("FFFBEA"))
		draw_arc(at, 4.5, 0.0, TAU, 10, Color("C9B89A"), 1.5, true)
	_post(left)
	_post(right)


func _post(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-5, -16), Vector2(10, 28)), Color("5C4030"))
	draw_rect(Rect2(at + Vector2(-7, -20), Vector2(14, 6)), Color("E7C48A"))


func _flask(row: Dictionary) -> void:
	var pos := Vector2(float(row["x"]), float(row["y"]))
	var flight := maxf(float(row["flight"]), 0.05)
	var t := clampf(float(row["age"]) / flight, 0.0, 1.0)
	var points := PackedVector2Array()
	var steps := 14
	for i in steps + 1:
		var u := t * float(i) / float(steps)
		points.append(_along(row, u))
	if points.size() >= 2:
		draw_polyline(points, Color(0.55, 0.86, 1.0, 0.9), 8.0, true)
	for i in steps:
		var alpha := 0.25 + 0.55 * float(i) / float(steps)
		draw_circle(points[i], 7.0, Color(0.75, 0.92, 1.0, alpha))
	draw_rect(Rect2(pos + Vector2(-16, -8), Vector2(32, 42)), Color("143A66"))
	draw_rect(Rect2(pos + Vector2(-12, 4), Vector2(24, 22)), Color("7EC8F0"))
	draw_rect(Rect2(pos + Vector2(-8, -22), Vector2(16, 14)), Color("E7C48A"))
	draw_rect(Rect2(pos + Vector2(-16, -8), Vector2(32, 42)), Color("F4FEFF"), false, 3.0)


func _splash(row: Dictionary) -> void:
	var pos := Vector2(float(row["x"]), float(row["y"]))
	var duration := maxf(float(row["duration"]), 0.05)
	var life := clampf(float(row["time_left"]) / duration, 0.0, 1.0)
	var radius := float(row["radius"]) * (1.05 - 0.15 * life)
	draw_arc(pos, radius, 0.0, TAU, 40, Color(0.75, 0.92, 1.0, 0.35 + 0.45 * life), 8.0, true)
	draw_arc(pos, radius * 0.62, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.45 * life), 4.0, true)
	for i in 8:
		var angle := float(i) / 8.0 * TAU
		var drop := pos + Vector2(cos(angle), sin(angle)) * radius * 0.82
		draw_circle(drop, 6.0, Color(0.62, 0.88, 1.0, 0.8 * life))


func _flare(row: Dictionary) -> void:
	var pos := Vector2(float(row["x"]), float(row["y"]))
	var duration := maxf(float(row["duration"]), 0.05)
	var life := clampf(float(row["time_left"]) / duration, 0.0, 1.0)
	var radius := float(row["radius"])
	draw_arc(pos, 52.0, 0.0, TAU, 28, Color(1.0, 0.9, 0.55, 0.9 * life), 5.0, true)
	var ring := Color(1.0, 0.78, 0.28, 0.55 + 0.35 * life)
	var inner := Color(1.0, 0.95, 0.75, 0.45 * life)
	var spoke := Color(1.0, 0.9, 0.55, 0.65 * life)
	_arc_below_hud(pos, radius, ring, 14.0)
	_arc_below_hud(pos, radius * 0.72, inner, 6.0)
	for i in 12:
		var angle := float(i) / 12.0 * TAU
		var dir := Vector2(cos(angle), sin(angle))
		_line_below_hud(pos + dir * 70.0, pos + dir * radius, spoke, 5.0)


func _aura(player: PlayerState) -> void:
	if sim == null:
		return
	var pos := Vector2(player.x, sim.config.player_feet_y - sim.config.player_height * 0.42)
	draw_arc(pos, 36.0, 0.0, TAU, 24, Color(0.7, 0.92, 1.0, 0.85), 4.0, true)
	draw_circle(pos, 8.0, Color(0.9, 0.98, 1.0, 0.8))


func _arc_below_hud(center: Vector2, radius: float, color: Color, width: float) -> void:
	if radius <= 1.0:
		return
	var dy := (HUD_FLOOR - center.y) / radius
	if dy <= -1.0:
		draw_arc(center, radius, 0.0, TAU, 64, color, width, true)
		return
	if dy >= 1.0:
		return
	var cut := asin(clampf(dy, -1.0, 1.0))
	draw_arc(center, radius, cut, PI - cut, 48, color, width, true)


func _line_below_hud(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	if a.y < HUD_FLOOR and b.y < HUD_FLOOR:
		return
	if a.y < HUD_FLOOR or b.y < HUD_FLOOR:
		var high := a if a.y < b.y else b
		var low := b if a.y < b.y else a
		var span := low.y - high.y
		if span <= 0.001:
			return
		var clipped := high.lerp(low, (HUD_FLOOR - high.y) / span)
		if a.y < HUD_FLOOR:
			a = clipped
		else:
			b = clipped
	draw_line(a, b, color, width, true)


func _along(row: Dictionary, t: float) -> Vector2:
	var x := lerpf(float(row["sx"]), float(row["tx"]), t)
	var y := lerpf(float(row["sy"]), float(row["ty"]), t)
	y -= sin(t * PI) * float(row["arc"])
	return Vector2(x, y)
