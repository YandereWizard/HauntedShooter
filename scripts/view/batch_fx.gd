extends Node2D

## Salt patches, stuck stakes, and gravestones. The simulation owns the rows.
## This node only draws them, plus the short salt ring from a blast event.

var sim: GameSimulation
var _rings: Array = []


func _init() -> void:
	z_index = 640


func clear() -> void:
	_rings.clear()
	queue_redraw()


func burst(event: Dictionary) -> void:
	var fx := str(event.get("fx", ""))
	if fx == "ring":
		_rings.append({
			"pos": event.get("pos", Vector2.ZERO),
			"radius": float(event.get("radius", 160.0)),
			"t": 0.0,
			"life": 0.45,
		})
	elif fx == "salt":
		_rings.append({
			"pos": event.get("pos", Vector2.ZERO),
			"radius": 36.0,
			"t": 0.0,
			"life": 0.18,
			"salt": true,
		})
	queue_redraw()


func _process(delta: float) -> void:
	delta *= Net.presentation_scale
	var keep: Array = []
	for ring in _rings:
		ring["t"] = float(ring["t"]) + delta
		if float(ring["t"]) < float(ring["life"]):
			keep.append(ring)
	_rings = keep
	queue_redraw()


func _draw() -> void:
	if sim != null and not sim.batch_state.is_empty():
		for patch in sim.batch_state.get("salt", []):
			var at := Vector2(float(patch.get("x", 0.0)), float(patch.get("y", 0.0)))
			var radius := float(patch.get("radius", 70.0))
			draw_circle(at, radius, Color(0.95, 0.96, 0.9, 0.28))
			draw_arc(at, radius, 0.0, TAU, 18, Color(0.98, 0.98, 0.94, 0.7), 2.0, true)
		for stake in sim.batch_state.get("stakes", []):
			var at := Vector2(float(stake.get("x", 0.0)), float(stake.get("y", 0.0)))
			draw_line(at + Vector2(-8, 6), at + Vector2(10, -16), Color("4A2E18"), 4.0, true)
			draw_line(at + Vector2(10, -16), at + Vector2(16, -22), Color("C4A574"), 3.0, true)
		for stone in sim.batch_state.get("stones", []):
			var at := Vector2(float(stone.get("x", 0.0)), float(stone.get("y", 0.0)))
			var body := Rect2(at.x - 14.0, at.y - 36.0, 28.0, 34.0)
			draw_rect(body, Color("6E726C"))
			draw_rect(Rect2(at.x - 16.0, at.y - 8.0, 32.0, 8.0), Color("555850"))
			draw_line(at + Vector2(0, -30), at + Vector2(0, -16), Color("E7E4DC"), 2.0, true)
			draw_line(at + Vector2(-6, -24), at + Vector2(6, -24), Color("E7E4DC"), 2.0, true)
	for ring in _rings:
		var life := float(ring["life"])
		var t := clampf(float(ring["t"]) / life, 0.0, 1.0)
		var pos: Vector2 = ring["pos"]
		var radius := float(ring["radius"]) * lerpf(0.4, 1.0, t)
		var alpha := 1.0 - t
		if bool(ring.get("salt", false)):
			draw_circle(pos, radius, Color(1.0, 0.98, 0.9, 0.45 * alpha))
		else:
			draw_arc(pos, radius, 0.0, TAU, 28, Color(0.95, 0.96, 0.9, alpha), 4.0, true)
