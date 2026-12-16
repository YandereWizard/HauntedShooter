extends Node2D

## Fire, lobs, and sound waves for the censer, pumpkin launcher, and organ.
## The simulation owns the positions. This node only draws them.

var sim: GameSimulation


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null or sim.horde_state.is_empty():
		return
	var state := sim.horde_state
	for row in state.get("haze", []):
		_blob(row, Color(0.62, 0.6, 0.58, 0.22), 0.9)
	for row in state.get("grins", []):
		_grin(row)
	for row in state.get("ghosts", []):
		_ghost(row)
	for id in state.get("stream", {}):
		_stream(state["stream"][id])
	for row in state.get("flashes", []):
		_flash(row)
	for row in state.get("pumpkins", []):
		_pumpkin_flight(row)
	for row in state.get("rollers", []):
		_pumpkin(Vector2(float(row["x"]), float(row["y"])), 48.0, true)
	for row in state.get("seeds", []):
		var at := Vector2(float(row["x"]), float(row["y"]))
		draw_circle(at, 4.0, Color("3A2414"))
		draw_circle(at, 2.4, Color("C4A15A"))
	for row in state.get("embers", []):
		var at := Vector2(float(row["x"]), float(row["y"]))
		draw_circle(at, 7.0, Color("8A2A10"))
		draw_circle(at, 4.0, Color("FFB03A"))


func _stream(row: Dictionary) -> void:
	var origin := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var dir := Vector2(float(row.get("dx", 0.0)), float(row.get("dy", 1.0)))
	if dir.length_squared() < 0.01:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var reach := minf(float(row.get("reach", 260.0)), 820.0)
	var end := float(row.get("end", reach))
	if end < 24.0:
		end = reach
	end = minf(end, reach)
	var side := Vector2(-dir.y, dir.x)
	var half := deg_to_rad(HordeGuns.CENSER_CONE)
	var dist := 8.0
	while dist < end:
		var t := clampf(dist / end, 0.0, 1.0)
		var fade := 1.0
		if t > 0.7:
			fade = clampf((1.0 - t) / 0.3, 0.0, 1.0)
		var half_w := tan(half) * dist + 4.0
		for lane in 3:
			var across := (float(lane) - 1.0) * half_w * 0.7
			across += sin(dist * 0.17 + float(lane) * 2.2) * half_w * 0.28
			var at := origin + dir * dist + side * across
			var puff := lerpf(7.0, 24.0, t) * (0.72 + 0.28 * absf(sin(dist * 0.21 + float(lane) * 1.7)))
			var alpha := fade * (0.72 if lane == 1 else 0.48)
			draw_circle(at, puff * 1.45, Color(0.42, 0.16, 0.05, alpha * 0.28))
			draw_circle(at, puff, Color(0.92, 0.34, 0.06, alpha * 0.82))
			draw_circle(at + Vector2(-puff * 0.12, -puff * 0.22), puff * 0.4, Color(1.0, 0.84, 0.38, alpha * 0.75))
		if int(dist / 11.0) % 2 == 0:
			var smoke := origin + dir * dist + side * sin(dist * 0.08) * half_w + Vector2(0.0, -6.0 - t * 14.0)
			draw_circle(smoke, lerpf(5.0, 16.0, t), Color(0.55, 0.52, 0.5, fade * 0.22))
		if int(dist / 13.0) % 2 == 1:
			var ember := origin + dir * (dist + 6.0) + side * sin(dist * 0.33) * half_w * 1.15
			draw_circle(ember, 2.6, Color(1.0, 0.72, 0.22, fade * 0.9))
		dist += 8.0


func _flash(row: Dictionary) -> void:
	var kind := str(row.get("kind", ""))
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	if kind == "burst":
		_burst(row, at)
	elif kind == "wave" or kind == "chord":
		_waves(row, at, kind)


func _burst(row: Dictionary, at: Vector2) -> void:
	_lob_trail(row.get("trail", []), true)
	var radius := float(row.get("r", 70.0))
	if bool(row.get("giant", false)):
		radius = maxf(radius, 56.0)
	draw_circle(at, radius * 0.92, Color(1.0, 0.42, 0.08, 0.32))
	draw_arc(at, radius, 0.0, TAU, 36, Color("4A1808"), 12.0, true)
	draw_arc(at, radius * 0.74, 0.0, TAU, 32, Color("FF7A16"), 8.0, true)
	draw_arc(at, radius * 0.46, 0.0, TAU, 24, Color("FFD24A"), 5.0, true)
	draw_circle(at, 18.0, Color("FFF1C2"))
	for i in 8:
		var ang := float(i) * TAU / 8.0 + 0.35
		var seed := at + Vector2(cos(ang), sin(ang)) * radius * 0.84
		draw_circle(seed, 6.0, Color("3A2414"))
		draw_circle(seed + Vector2(-1.0, -1.0), 3.4, Color("E8C56A"))


func _waves(row: Dictionary, at: Vector2, kind: String) -> void:
	var tip := Vector2(float(row.get("tx", at.x)), float(row.get("ty", at.y + 200.0)))
	var dir := Vector2(float(row.get("dx", 0.0)), float(row.get("dy", 1.0)))
	if dir.length_squared() < 0.01:
		dir = tip - at
	if dir.length_squared() < 0.01:
		return
	dir = dir.normalized()
	var side := Vector2(-dir.y, dir.x)
	var chord := kind == "chord"
	var count := 6 if chord else 4
	var ink := Color("F4E4FF") if chord else Color("F6E7C4")
	var shadow := Color(0.12, 0.05, 0.22, 0.9)
	for i in count:
		var along := 48.0 + float(i) * (72.0 if chord else 64.0)
		var span := (70.0 if chord else 42.0) + float(i) * 18.0
		var bow := 16.0 + float(i) * 9.0
		var center := at + dir * along
		var pts := PackedVector2Array()
		var steps := 9
		for s in steps + 1:
			var u := float(s) / float(steps)
			var across := lerpf(-span, span, u)
			var bulge := sin(u * PI) * bow
			pts.append(center + side * across - dir * bulge)
		draw_polyline(pts, shadow, 8.0, true)
		draw_polyline(pts, ink, 3.5, true)
		if i % 2 == 0:
			_note(center - dir * (bow + 8.0) + side * span * 0.42, ink)
	draw_circle(tip, 22.0, Color(1.0, 0.9, 0.72, 0.32))
	draw_circle(tip, 9.0, Color(1.0, 0.96, 0.86, 0.85))
	for k in 4:
		var puff := dir.rotated(deg_to_rad(-24.0 + float(k) * 16.0))
		draw_line(tip, tip + puff * 26.0, Color(1.0, 0.92, 0.75, 0.75), 3.0, true)


func _note(at: Vector2, ink: Color) -> void:
	draw_circle(at, 6.5, Color(0.16, 0.08, 0.24, 0.95))
	draw_circle(at + Vector2(-1.0, -1.0), 4.4, ink)
	var stem := at + Vector2(4.5, -1.0)
	draw_line(stem, stem + Vector2(0.0, -16.0), ink, 2.4, true)
	draw_line(stem + Vector2(0.0, -16.0), stem + Vector2(8.0, -11.0), ink, 2.4, true)


func _pumpkin_flight(row: Dictionary) -> void:
	var ghost: Dictionary = row.duplicate()
	var age := float(row.get("age", 0.0))
	for back in [0.16, 0.09, 0.04]:
		ghost["age"] = maxf(age - float(back), 0.0)
		var puff := HordeGuns.arc_point(ghost)
		var alpha := 0.16 + float(back) * 0.4
		draw_circle(puff, 10.0, Color(1.0, 0.45, 0.1, alpha))
	var giant := bool(row.get("giant", false))
	_pumpkin(HordeGuns.arc_point(row), 46.0 if giant else 32.0, giant)


func _lob_trail(pts: Array, faces: bool) -> void:
	if pts.size() < 4:
		return
	var count := pts.size() / 2
	for i in count - 1:
		var at := Vector2(float(pts[i * 2]), float(pts[i * 2 + 1]))
		var t := float(i) / float(maxi(count - 1, 1))
		draw_circle(at, lerpf(6.0, 14.0, t), Color(1.0, 0.5, 0.12, 0.12 + t * 0.2))
		if faces and t > 0.35:
			_pumpkin(at, lerpf(12.0, 22.0, t), false)


func _pumpkin(at: Vector2, radius: float, giant: bool) -> void:
	draw_circle(at, radius * 1.55, Color(1.0, 0.55, 0.12, 0.22))
	draw_circle(at + Vector2(0.0, 4.0), radius + 4.0, Color("3A1808"))
	draw_circle(at, radius, Color("FF8E22") if giant else Color("E86A14"))
	draw_circle(at + Vector2(-radius * 0.08, -radius * 0.08), radius * 0.62, Color(1.0, 0.62, 0.18, 0.35))
	var eye := maxf(radius * 0.16, 3.0)
	var glow := Color("FFE38A")
	var socket := Color("2A1208")
	draw_circle(at + Vector2(-radius * 0.3, -radius * 0.12), eye, socket)
	draw_circle(at + Vector2(radius * 0.3, -radius * 0.12), eye, socket)
	draw_circle(at + Vector2(-radius * 0.3, -radius * 0.14), eye * 0.55, glow)
	draw_circle(at + Vector2(radius * 0.3, -radius * 0.14), eye * 0.55, glow)
	draw_arc(at + Vector2(0.0, radius * 0.16), radius * 0.42, 0.2, PI - 0.2, 10, glow, maxf(radius * 0.12, 2.5), true)
	var stem := at + Vector2(0.0, -radius * 0.95)
	draw_line(at + Vector2(0.0, -radius * 0.62), stem, Color("3E7A28"), maxf(radius * 0.16, 3.0), true)


func _grin(row: Dictionary) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]))
	var radius := float(row.get("r", 70.0))
	draw_arc(at, radius, 0.2, PI - 0.2, 16, Color("FFB03A"), 4.0, true)
	draw_circle(at + Vector2(-radius * 0.28, -radius * 0.15), 5.0, Color("FFE7A8"))
	draw_circle(at + Vector2(radius * 0.28, -radius * 0.15), 5.0, Color("FFE7A8"))


func _ghost(row: Dictionary) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]) - 36.0)
	draw_circle(at, 16.0, Color(0.82, 0.9, 1.0, 0.82))
	draw_circle(at + Vector2(0.0, 14.0), 11.0, Color(0.82, 0.9, 1.0, 0.7))
	draw_circle(at + Vector2(-5.0, -2.0), 2.2, Color("243044"))
	draw_circle(at + Vector2(5.0, -2.0), 2.2, Color("243044"))


func _blob(row: Dictionary, color: Color, scale: float) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]))
	draw_circle(at, float(row.get("r", 40.0)) * scale, color)
