extends Node2D

var sim: GameSimulation

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if sim == null:
		return
	for shot in sim.projectiles:
		var pos := Vector2(shot.x, shot.y)
		var vel := Vector2(shot.vx, shot.vy)
		var tail := pos
		var length := 22.0
		var width := 4.0
		var color := Color("FFF6D0")
		var tip := Color("FFFBEA")
		if shot.kind == "rifle":
			length = 34.0
			width = 5.5
			color = Color("FFB060")
			tip = Color("FFE0A0")
		elif shot.kind == "smg":
			length = 14.0
			width = 2.6
			color = Color("F4F7FF")
			tip = Color("FFFFFF")
		if shot.spectral:
			length += 52.0
			width += 5.0
			color = Color("9EE7FF")
			tip = Color("F4FEFF")
		if vel.length_squared() > 1.0:
			tail = pos - vel.normalized() * length
		if shot.spectral:
			draw_line(tail, pos, Color(0.45, 0.75, 0.95, 0.45), width + 6.0, true)
		draw_line(tail, pos, color, width, true)
		draw_circle(pos, width, tip)
