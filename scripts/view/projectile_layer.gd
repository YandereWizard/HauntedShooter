extends Node2D

## Above window boards and the gate, so a tracer leaving a boarded sash stays visible.
const LAYER_Z := 3000

var sim: GameSimulation

func _init() -> void:
	z_index = LAYER_Z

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
			length = 36.0
			width = 3.0
			color = Color("F4F7FF")
			tip = Color("FFFFFF")
		if shot.spectral:
			length += 52.0
			width += 5.0
			color = Color("9EE7FF")
			tip = Color("F4FEFF")
		if vel.length_squared() > 1.0:
			tail = pos - vel.normalized() * length
			# A longer faint streak so a far SMG burst reads as a fan, not a dot.
			if shot.kind == "smg":
				var trail := pos - vel.normalized() * 112.0
				draw_line(trail, pos, Color(0.78, 0.9, 1.0, 0.42), 2.4, true)
		if shot.spectral:
			draw_line(tail, pos, Color(0.45, 0.75, 0.95, 0.45), width + 6.0, true)
		draw_line(tail, pos, color, width, true)
		draw_circle(pos, width, tip)
