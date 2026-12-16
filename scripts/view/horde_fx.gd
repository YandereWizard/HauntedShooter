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
	var loud := ShotStyle.testing()
	# A few flame blobs along the cone, not a puff on every step.
	var count := 4 if loud else 3
	for i in count:
		var u := float(i) / float(maxi(count - 1, 1))
		var dist := lerpf(28.0, end * 0.86, u)
		var half_w := tan(half) * dist
		var across := sin(dist * 0.11 + float(i)) * half_w * 0.42
		var at := origin + dir * dist + side * across
		var frame := int(Time.get_ticks_msec() / 90 + i) % 2
		var scale := lerpf(0.1, 0.14, u)
		var tint := Color(1, 1, 1, lerpf(1.0, 0.72, u))
		HoldBank.draw_fx(self, "censer", frame, at, dir.angle(), scale, tint, true)


func _flash(row: Dictionary) -> void:
	var kind := str(row.get("kind", ""))
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	if kind == "burst":
		_burst(row, at)
	elif kind == "wave" or kind == "chord":
		_waves(row, at, kind)


func _burst(row: Dictionary, at: Vector2) -> void:
	var remain := float(row.get("life", 0.2))
	var span := 0.4
	var t := clampf(1.0 - remain / span, 0.0, 0.999)
	var frames: Array = HoldBank.fx_spec("pumpkin").get("impact_frames", [2, 3, 4, 5])
	if frames.is_empty():
		return
	var frame := int(frames[int(t * frames.size())])
	var giant := bool(row.get("giant", false))
	var scale := float(HoldBank.fx_spec("pumpkin").get("impact_scale", 0.22))
	if giant:
		scale *= 1.3
	var alpha := 1.0 if t < 0.78 else clampf((1.0 - t) / 0.22, 0.0, 1.0)
	HoldBank.draw_fx(self, "pumpkin", frame, at, 0.0, scale, Color(1, 1, 1, alpha), false)


func _waves(row: Dictionary, at: Vector2, kind: String) -> void:
	var tip := Vector2(float(row.get("tx", at.x)), float(row.get("ty", at.y + 200.0)))
	var dir := Vector2(float(row.get("dx", 0.0)), float(row.get("dy", 1.0)))
	if dir.length_squared() < 0.01:
		dir = tip - at
	if dir.length_squared() < 0.01:
		return
	dir = dir.normalized()
	var side := Vector2(-dir.y, dir.x)
	var loud := ShotStyle.testing()
	var chord := kind == "chord"
	var count := (6 if chord else 4) if loud else (4 if chord else 4)
	var ink := Color("F4E4FF") if chord else Color("F6E7C4")
	if not loud:
		ink.a = 0.92
	var shadow := Color(0.12, 0.05, 0.22, 0.9 if loud else 0.7)
	var span_scale := 1.0 if loud else 0.88
	_muzzle_bloom(at, Color(0.95, 0.86, 0.7), 16.0 if loud else 8.0)
	for i in count:
		var along := 48.0 + float(i) * (72.0 if chord else 64.0)
		var span := ((70.0 if chord else 42.0) + float(i) * 18.0) * span_scale
		var bow := (16.0 + float(i) * 9.0) * (1.0 if loud else 0.85)
		var center := at + dir * along
		var pts := PackedVector2Array()
		var steps := 9
		for s in steps + 1:
			var u := float(s) / float(steps)
			var across := lerpf(-span, span, u)
			var bulge := sin(u * PI) * bow
			pts.append(center + side * across - dir * bulge)
		draw_polyline(pts, shadow, (8.0 if loud else 5.4), true)
		draw_polyline(pts, ink, (3.5 if loud else 2.6), true)
		if (loud and i % 2 == 0) or (not loud and i == 1):
			_note(center - dir * (bow + 8.0) + side * span * 0.42, ink)
	var spec := HoldBank.fx_spec("organ")
	var organ_frames: Array = spec.get("impact_frames", [2])
	var organ_frame := int(organ_frames[0]) if not organ_frames.is_empty() else 2
	HoldBank.draw_fx(self, "organ", organ_frame, tip, 0.0, float(spec.get("impact_scale", 0.16)), Color.WHITE, false)


func _note(at: Vector2, ink: Color) -> void:
	draw_circle(at, 6.5, Color(0.16, 0.08, 0.24, 0.95))
	draw_circle(at + Vector2(-1.0, -1.0), 4.4, ink)
	var stem := at + Vector2(4.5, -1.0)
	draw_line(stem, stem + Vector2(0.0, -16.0), ink, 2.4, true)
	draw_line(stem + Vector2(0.0, -16.0), stem + Vector2(8.0, -11.0), ink, 2.4, true)


func _pumpkin_flight(row: Dictionary) -> void:
	var age := float(row.get("age", 0.0))
	var at := HordeGuns.arc_point(row)
	var ahead: Dictionary = row.duplicate()
	ahead["age"] = age + 0.05
	var delta := HordeGuns.arc_point(ahead) - at
	var rot := delta.angle() if delta.length_squared() > 4.0 else PI * 0.5
	var frame := int(age / 0.09) % 2
	var giant := bool(row.get("giant", false))
	var scale := float(HoldBank.fx_spec("pumpkin").get("projectile_scale", 0.13))
	if giant:
		scale *= 1.35
	HoldBank.draw_fx(self, "pumpkin", frame, at, rot, scale, Color.WHITE, false)


func _lob_trail(pts: Array, faces: bool) -> void:
	if pts.size() < 4:
		return
	var count := pts.size() / 2
	for i in count - 1:
		var at := Vector2(float(pts[i * 2]), float(pts[i * 2 + 1]))
		var t := float(i) / float(maxi(count - 1, 1))
		var loud := ShotStyle.testing()
		draw_circle(at, lerpf(6.0, (14.0 if loud else 9.0), t), Color(1.0, 0.5, 0.12, (0.12 + t * 0.2) * (1.0 if loud else 0.7)))
		if faces and t > (0.35 if loud else 0.5):
			_pumpkin(at, lerpf(12.0, (22.0 if loud else 16.0), t), false)


func _muzzle_bloom(at: Vector2, color: Color, radius: float) -> void:
	var soft := color
	soft.a = 0.4 if ShotStyle.testing() else 0.22
	draw_circle(at, radius, soft)
	draw_circle(at, radius * 0.4, Color(1.0, 0.97, 0.88, 0.85 if ShotStyle.testing() else 0.5))


func _pumpkin(at: Vector2, radius: float, giant: bool) -> void:
	var glow_a := 0.22 if ShotStyle.testing() else 0.1
	draw_circle(at, radius * 1.55, Color(1.0, 0.55, 0.12, glow_a))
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
