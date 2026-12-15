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
		if vel.length_squared() > 1.0:
			tail = pos - vel.normalized() * 46.0
		draw_line(tail, pos, Color("FFF3C4"), 5.0, true)
		draw_circle(pos, 6.0, Color("FFFBEA"))
