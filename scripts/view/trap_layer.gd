extends Node2D

## Bold cartoon-comic yard traps. The simulation owns the rows; this node only
## draws them, plus the local placement ghost while a trap is armed.

var sim: GameSimulation
var placing := false
var place_kind := ""
var ghost := Vector2.ZERO
var ghost_ok := false

const INK := Color("1A1014")


func _init() -> void:
	z_index = 40
	z_as_relative = false


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	for row in Traps.placed_rows(sim):
		_draw_trap(row)
	if placing and place_kind != "":
		_draw_ghost()


func _draw_trap(row: Dictionary) -> void:
	var kind := str(row.get("kind", ""))
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var scale := 1.0
	if sim.config != null:
		scale = sim.config.depth_scale(at.y)
	match kind:
		Traps.SNARE:
			_draw_snare(at, scale, false)
		Traps.SALT:
			_draw_salt(at, scale, float(row.get("life", 0.0)), false)
		Traps.SCARECROW:
			_draw_crow(at, scale, float(row.get("life", 0.0)), false)
		Traps.GOURD:
			_draw_gourd(at, scale, false)


func _draw_ghost() -> void:
	var tint := Color(1, 1, 1, 0.55) if ghost_ok else Color(0.85, 0.25, 0.22, 0.55)
	modulate = tint
	var scale := 1.0
	if sim != null and sim.config != null:
		scale = sim.config.depth_scale(ghost.y)
	match place_kind:
		Traps.SNARE:
			_draw_snare(ghost, scale, true)
		Traps.SALT:
			_draw_salt(ghost, scale, Traps.SALT_TIME, true)
		Traps.SCARECROW:
			_draw_crow(ghost, scale, Traps.CROW_TIME, true)
		Traps.GOURD:
			_draw_gourd(ghost, scale, true)
	modulate = Color.WHITE
	var ring := Color("F0C975") if ghost_ok else Color("C4453A")
	draw_arc(ghost, 34.0 * scale, 0.0, TAU, 28, ring, 3.0, true)


func _draw_snare(at: Vector2, scale: float, ghosting: bool) -> void:
	var iron := Color("3A3344") if not ghosting else Color("6A6274")
	var tooth := Color("E8D7A8")
	draw_circle(at + Vector2(0, 4) * scale, 22.0 * scale, Color(0.05, 0.03, 0.06, 0.35))
	draw_arc(at, 20.0 * scale, 0.0, TAU, 22, INK, 7.0 * scale, true)
	draw_arc(at, 20.0 * scale, 0.0, TAU, 22, iron, 4.2 * scale, true)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var tip := at + Vector2(cos(ang), sin(ang)) * 28.0 * scale
		var left := at + Vector2(cos(ang - 0.18), sin(ang - 0.18)) * 16.0 * scale
		var right := at + Vector2(cos(ang + 0.18), sin(ang + 0.18)) * 16.0 * scale
		draw_colored_polygon(PackedVector2Array([tip, left, right]), tooth)
		draw_polyline(PackedVector2Array([left, tip, right]), INK, 2.0 * scale, true)
	draw_circle(at, 5.0 * scale, Color("C4453A"))
	draw_arc(at, 5.0 * scale, 0.0, TAU, 12, INK, 2.0, true)


func _draw_salt(at: Vector2, scale: float, life: float, ghosting: bool) -> void:
	var fade := clampf(life / Traps.SALT_TIME, 0.25, 1.0)
	var patch := Color(0.92, 0.94, 0.98, 0.28 * fade)
	draw_circle(at, Traps.SALT_RADIUS * scale * 0.72, patch)
	draw_arc(at, Traps.SALT_RADIUS * scale * 0.72, 0.0, TAU, 28, Color(0.95, 0.97, 1.0, 0.7 * fade), 3.0, true)
	var jar := at + Vector2(0, -10) * scale
	var body := Rect2(jar + Vector2(-11, -8) * scale, Vector2(22, 26) * scale)
	draw_rect(body.grow(2.0), INK, true)
	draw_rect(body, Color("F4F1E6") if not ghosting else Color("D9D4C4"), true)
	draw_rect(Rect2(jar + Vector2(-13, -16) * scale, Vector2(26, 10) * scale), INK, true)
	draw_rect(Rect2(jar + Vector2(-11, -14) * scale, Vector2(22, 7) * scale), Color("C47A32"), true)
	draw_circle(jar + Vector2(-3, 2) * scale, 3.2 * scale, Color("FFFFFF"))
	draw_circle(jar + Vector2(4, 6) * scale, 2.4 * scale, Color("E8EEF8"))
	draw_string(ThemeDB.fallback_font, jar + Vector2(-10, 8) * scale, "SALT", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * scale), INK)


func _draw_crow(at: Vector2, scale: float, life: float, ghosting: bool) -> void:
	var fade := clampf(life / Traps.CROW_TIME, 0.3, 1.0)
	draw_circle(at, Traps.CROW_RADIUS * 0.18 * scale, Color(0.72, 0.18, 0.16, 0.12 * fade))
	draw_arc(at, 46.0 * scale, 0.0, TAU, 24, Color(0.95, 0.78, 0.32, 0.45 * fade), 2.5, true)
	var post_top := at + Vector2(0, -78) * scale
	draw_line(at, post_top, INK, 8.0 * scale, true)
	draw_line(at, post_top, Color("6B4423"), 4.5 * scale, true)
	var arm_y := at + Vector2(0, -58) * scale
	draw_line(arm_y + Vector2(-34, 0) * scale, arm_y + Vector2(34, 0) * scale, INK, 7.0 * scale, true)
	draw_line(arm_y + Vector2(-32, 0) * scale, arm_y + Vector2(32, 0) * scale, Color("C9A15A"), 4.0 * scale, true)
	var head := post_top + Vector2(0, -6) * scale
	draw_circle(head, 16.0 * scale, INK)
	draw_circle(head, 13.0 * scale, Color("E2B15A") if not ghosting else Color("C4A06A"))
	draw_circle(head + Vector2(-5, -2) * scale, 2.4 * scale, INK)
	draw_circle(head + Vector2(5, -2) * scale, 2.4 * scale, INK)
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(-16, -10) * scale,
		head + Vector2(16, -10) * scale,
		head + Vector2(12, -20) * scale,
		head + Vector2(-12, -20) * scale,
	]), Color("2A1C16"))
	draw_rect(Rect2(head + Vector2(-18, -24) * scale, Vector2(36, 8) * scale), Color("1A1014"), true)
	draw_colored_polygon(PackedVector2Array([
		arm_y + Vector2(-10, 4) * scale,
		arm_y + Vector2(10, 4) * scale,
		at + Vector2(14, -18) * scale,
		at + Vector2(-14, -18) * scale,
	]), Color("8C2F39"))


func _draw_gourd(at: Vector2, scale: float, ghosting: bool) -> void:
	var body := at + Vector2(0, -16) * scale
	draw_circle(at + Vector2(0, 2) * scale, 16.0 * scale, Color(0.05, 0.03, 0.04, 0.32))
	draw_circle(body, 22.0 * scale, INK)
	draw_circle(body, 18.5 * scale, Color("E07A22") if not ghosting else Color("C46A28"))
	draw_circle(body + Vector2(-8, -2) * scale, 10.0 * scale, Color("F0A03A"))
	draw_rect(Rect2(body + Vector2(-4, -26) * scale, Vector2(8, 12) * scale), Color("3E6B2A"), true)
	draw_colored_polygon(PackedVector2Array([
		body + Vector2(-7, -4) * scale,
		body + Vector2(-2, -8) * scale,
		body + Vector2(-1, -2) * scale,
	]), INK)
	draw_colored_polygon(PackedVector2Array([
		body + Vector2(7, -4) * scale,
		body + Vector2(2, -8) * scale,
		body + Vector2(1, -2) * scale,
	]), INK)
	draw_arc(body + Vector2(0, 6) * scale, 7.0 * scale, 0.2, PI - 0.2, 10, INK, 2.4 * scale, true)
	draw_circle(body + Vector2(10, 2) * scale, 3.0 * scale, Color("F6D36A"))
