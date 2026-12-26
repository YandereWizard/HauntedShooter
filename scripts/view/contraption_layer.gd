extends Node2D

## Draws the owned Attic Contraption on the hill. The simulation owns the
## sweep, the crash, and the greenhouse gourd; this node only paints them.

var sim: GameSimulation

const INK := Color("1A1014")


func _init() -> void:
	z_index = 36
	z_as_relative = false


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var id := AtticContraption.owned(sim)
	if id == "":
		return
	if id == AtticContraption.MOON_MIRROR and (sim.phase == GameSimulation.Phase.COMBAT or sim.phase == GameSimulation.Phase.PREP):
		_draw_mirror()
	if AtticContraption.crash_left(sim) > 0.0:
		_draw_crash()
	if id == AtticContraption.GREENHOUSE:
		_draw_greenhouse_tag()
	if id == AtticContraption.CHANDELIER:
		_draw_chandelier_idle()


func _draw_mirror() -> void:
	if sim.config == null:
		return
	var x := AtticContraption.mirror_x(sim)
	var top := sim.config.attack_line_y - 18.0
	var bottom := sim.config.spawn_y - 20.0
	var width := AtticContraption.MIRROR_WIDTH
	draw_rect(Rect2(x - width, top, width * 2.0, bottom - top), Color(0.86, 0.90, 1.0, 0.10), true)
	draw_line(Vector2(x, top), Vector2(x, bottom), Color(0.95, 0.96, 1.0, 0.72), 5.0, true)
	draw_line(Vector2(x, top), Vector2(x, bottom), Color("F5B951"), 2.0, true)
	draw_circle(Vector2(x, top + 10.0), 11.0, Color(0.95, 0.96, 1.0, 0.85))
	draw_arc(Vector2(x, top + 10.0), 11.0, 0.0, TAU, 18, INK, 2.2, true)


func _draw_crash() -> void:
	var at := AtticContraption.crash_pos(sim)
	var fade := clampf(AtticContraption.crash_left(sim) / 0.85, 0.0, 1.0)
	draw_circle(at, AtticContraption.CHANDELIER_RADIUS * (1.05 - fade * 0.15), Color(0.96, 0.78, 0.32, 0.18 * fade))
	draw_arc(at, AtticContraption.CHANDELIER_RADIUS, 0.0, TAU, 28, Color(0.96, 0.82, 0.38, 0.85 * fade), 4.0, true)
	var brass := Color("C9A24A")
	draw_circle(at + Vector2(0, -18), 16.0, brass)
	draw_arc(at + Vector2(0, -18), 16.0, 0.0, TAU, 16, INK, 2.4, true)
	for i in 5:
		var ang := -0.9 + float(i) * 0.45
		var arm := at + Vector2(cos(ang), sin(ang)) * 28.0
		draw_line(at + Vector2(0, -18), arm, INK, 3.0, true)
		draw_circle(arm, 4.0, Color("F5B951"))


func _draw_greenhouse_tag() -> void:
	if sim.config == null:
		return
	var at := Vector2((sim.config.spawn_x_min + sim.config.spawn_x_max) * 0.5, sim.config.attack_line_y + 28.0)
	draw_rect(Rect2(at.x - 54.0, at.y - 10.0, 108.0, 18.0), Color(0.18, 0.32, 0.16, 0.55), true)


func _draw_chandelier_idle() -> void:
	if sim.config == null:
		return
	if bool(sim.contraption_state.get("chandelier_used", false)) and AtticContraption.crash_left(sim) <= 0.0:
		return
	var at := Vector2((sim.config.house_front_x_min + sim.config.house_front_x_max) * 0.5, sim.config.house_door_y - 36.0)
	draw_line(at + Vector2(0, -22), at, Color("C9A24A"), 3.0, true)
	draw_circle(at, 10.0, Color("C9A24A"))
	draw_arc(at, 10.0, 0.0, TAU, 14, INK, 2.0, true)
