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
		_pumpkin(HordeGuns.arc_point(row), 18.0, bool(row.get("giant", false)))
	for row in state.get("rollers", []):
		_pumpkin(Vector2(float(row["x"]), float(row["y"])), 34.0, true)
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
	var step := 16.0
	var dist := 18.0
	while dist < reach:
		var at := origin + dir * dist
		var radius := 9.0 + sin(dist * 0.08) * 3.0
		draw_circle(at, radius + 3.0, Color("5A1E08"))
		draw_circle(at, radius, Color("E25A12"))
		draw_circle(at + Vector2(-2.0, -2.0), radius * 0.45, Color("FFD56A"))
		dist += step


func _flash(row: Dictionary) -> void:
	var kind := str(row.get("kind", ""))
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	if kind == "burst":
		var radius := float(row.get("r", 40.0))
		var ink := Color("FF8A1E")
		if bool(row.get("giant", false)):
			ink = Color("FFD24A")
			radius = maxf(radius, 48.0)
		draw_arc(at, radius, 0.0, TAU, 28, Color("4A1808"), 8.0, true)
		draw_arc(at, radius * 0.72, 0.0, TAU, 24, ink, 5.0, true)
		draw_circle(at, 8.0, Color("FFF1C2"))
	elif kind == "wave" or kind == "chord":
		var tip := Vector2(float(row.get("tx", at.x)), float(row.get("ty", at.y + 200.0)))
		var dir := tip - at
		if dir.length_squared() < 4.0:
			dir = Vector2(float(row.get("dx", 0.0)), float(row.get("dy", 1.0)))
		if dir.length_squared() < 0.01:
			return
		dir = dir.normalized()
		var side := Vector2(-dir.y, dir.x)
		var span := 70.0 if kind == "chord" else 36.0
		var ink := Color("E7D6FF") if kind == "chord" else Color("F2E6C8")
		for i in (6 if kind == "chord" else 4):
			var along := 70.0 + float(i) * 90.0
			var center := at + dir * along
			draw_line(center - side * span, center + side * span, Color("2A1848"), 8.0, true)
			draw_line(center - side * span, center + side * span, ink, 4.0, true)
			span += 10.0


func _pumpkin(at: Vector2, radius: float, giant: bool) -> void:
	draw_circle(at + Vector2(0.0, 4.0), radius + 3.0, Color("3A1808"))
	draw_circle(at, radius, Color("E86A14") if not giant else Color("FF8E22"))
	draw_circle(at + Vector2(-radius * 0.28, -radius * 0.1), radius * 0.16, Color("2A1208"))
	draw_circle(at + Vector2(radius * 0.28, -radius * 0.1), radius * 0.16, Color("2A1208"))
	draw_arc(at + Vector2(0.0, radius * 0.22), radius * 0.38, 0.15, PI - 0.15, 8, Color("2A1208"), maxf(radius * 0.1, 2.0), true)
	var stem := at + Vector2(0.0, -radius * 0.85)
	draw_line(at + Vector2(0.0, -radius * 0.55), stem, Color("3E7A28"), maxf(radius * 0.16, 3.0), true)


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
