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
	z_index = 80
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
		Traps.BRIAR:
			_draw_briar(at, scale * 1.82, bool(row.get("triggered", false)), false)
		Traps.KEG:
			_draw_keg(at, scale * 1.52, false)
		Traps.SPRINKLER:
			_draw_sprinkler(at, scale * 1.52, float(row.get("life", 0.0)), float(row.get("flash", 0.0)), float(row.get("cd", 0.0)), false)
		Traps.TESLA:
			_draw_tesla(at, scale * 1.52, float(row.get("life", 0.0)), float(row.get("flash", 0.0)), float(row.get("cd", 0.0)), false)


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
		Traps.BRIAR:
			_draw_briar(ghost, scale, false, true)
		Traps.KEG:
			_draw_keg(ghost, scale, true)
		Traps.SPRINKLER:
			_draw_sprinkler(ghost, scale, Traps.SPRINKLER_TIME, 0.2, 0.0, true)
		Traps.TESLA:
			_draw_tesla(ghost, scale, Traps.TESLA_TIME, 0.0, 0.4, true)
	modulate = Color.WHITE
	var ring := Color("F0C975") if ghost_ok else Color("C4453A")
	draw_arc(ghost, 34.0 * scale, 0.0, TAU, 28, ring, 3.0, true)


func _poly(points: PackedVector2Array, fill: Color, outline: float) -> void:
	draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	if not loop.is_empty():
		loop.append(loop[0])
	draw_polyline(loop, INK, outline, true)


func _shadow(at: Vector2, scale: float, rx: float, ry: float) -> void:
	var origin := at + Vector2(0, 5) * scale
	for i in 5:
		var t := 1.0 - float(i) * 0.16
		draw_circle(origin + Vector2(0, float(i) * 0.4) * scale, rx * t * scale, Color(0.04, 0.02, 0.03, 0.10 + float(i) * 0.04))
	draw_circle(origin + Vector2(0, ry * 0.15) * scale, rx * 0.72 * scale, Color(0.03, 0.02, 0.03, 0.28))


func _draw_snare(at: Vector2, scale: float, ghosting: bool) -> void:
	var iron := Color("4A4254") if not ghosting else Color("6A6274")
	var iron_hi := Color("8A8294")
	var tooth := Color("F0E2B4")
	_shadow(at, scale, 28.0, 12.0)
	draw_circle(at + Vector2(0, 3) * scale, 20.0 * scale, Color(0.30, 0.18, 0.11, 0.72))
	draw_arc(at + Vector2(0, 2) * scale, 20.0 * scale, 0.15, PI - 0.15, 16, Color(0.12, 0.08, 0.08, 0.55), 5.0 * scale, true)
	draw_arc(at, 20.0 * scale, 0.0, TAU, 28, INK, 8.0 * scale, true)
	draw_arc(at, 20.0 * scale, 0.0, TAU, 28, iron, 5.0 * scale, true)
	draw_arc(at, 20.0 * scale, -0.8, 0.6, 10, iron_hi, 2.0 * scale, true)
	for i in 8:
		var ang := float(i) * TAU / 8.0 - 0.2
		var tip := at + Vector2(cos(ang), sin(ang)) * 30.0 * scale
		var left := at + Vector2(cos(ang - 0.16), sin(ang - 0.16)) * 15.0 * scale
		var right := at + Vector2(cos(ang + 0.16), sin(ang + 0.16)) * 15.0 * scale
		_poly(PackedVector2Array([tip, left, right]), tooth, 2.0 * scale)
		var rivet := at + Vector2(cos(ang), sin(ang)) * 20.0 * scale
		draw_circle(rivet, 2.2 * scale, Color("C9B48A"))
		draw_arc(rivet, 2.2 * scale, 0.0, TAU, 8, INK, 1.4 * scale, true)
	draw_circle(at, 6.0 * scale, INK)
	draw_circle(at, 4.4 * scale, Color("C4453A"))
	draw_circle(at + Vector2(-1.4, -1.4) * scale, 1.4 * scale, Color("F0A090"))


func _draw_salt(at: Vector2, scale: float, life: float, ghosting: bool) -> void:
	var fade := clampf(life / Traps.SALT_TIME, 0.25, 1.0)
	var patch := Color(0.92, 0.94, 0.98, 0.30 * fade)
	_shadow(at, scale, 22.0, 10.0)
	draw_circle(at, Traps.SALT_RADIUS * scale * 0.72, patch)
	draw_arc(at, Traps.SALT_RADIUS * scale * 0.72, 0.0, TAU, 28, Color(0.95, 0.97, 1.0, 0.75 * fade), 3.0, true)
	draw_circle(at + Vector2(0, 4) * scale, 16.0 * scale, Color(0.86, 0.88, 0.92, 0.55 * fade))
	for i in 7:
		var ang := float(i) * 0.9 + 0.3
		var speck := at + Vector2(cos(ang), sin(ang) * 0.55) * (18.0 + float(i % 3) * 8.0) * scale
		draw_circle(speck, (1.6 + float(i % 2)) * scale, Color(0.96, 0.97, 1.0, 0.85 * fade))
	var jar := at + Vector2(0, -16) * scale
	var glass := Color("F7F4EA") if not ghosting else Color("D9D4C4")
	_poly(PackedVector2Array([
		jar + Vector2(-14, -8) * scale,
		jar + Vector2(14, -8) * scale,
		jar + Vector2(16, 18) * scale,
		jar + Vector2(-16, 18) * scale,
	]), glass, 2.6 * scale)
	draw_rect(Rect2(jar + Vector2(-10, -2) * scale, Vector2(6, 14) * scale), Color(1, 1, 1, 0.6), true)
	_poly(PackedVector2Array([
		jar + Vector2(-15, -18) * scale,
		jar + Vector2(15, -18) * scale,
		jar + Vector2(14, -7) * scale,
		jar + Vector2(-14, -7) * scale,
	]), Color("C47A32"), 2.4 * scale)
	draw_line(jar + Vector2(-12, -11) * scale, jar + Vector2(12, -11) * scale, Color("8A4E16"), 1.8 * scale, true)
	draw_circle(jar + Vector2(-4, 4) * scale, 3.4 * scale, Color("FFFFFF"))
	draw_circle(jar + Vector2(5, 9) * scale, 2.6 * scale, Color("E8EEF8"))
	draw_string(ThemeDB.fallback_font, jar + Vector2(-13, 14) * scale, "SALT", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(12 * scale), 10), INK)


func _draw_crow(at: Vector2, scale: float, life: float, ghosting: bool) -> void:
	var fade := clampf(life / Traps.CROW_TIME, 0.3, 1.0)
	_shadow(at, scale, 28.0, 11.0)
	draw_circle(at, Traps.CROW_RADIUS * 0.18 * scale, Color(0.72, 0.18, 0.16, 0.12 * fade))
	draw_arc(at, 46.0 * scale, 0.0, TAU, 24, Color(0.95, 0.78, 0.32, 0.45 * fade), 2.5, true)
	draw_circle(at + Vector2(0, 2) * scale, 14.0 * scale, Color(0.26, 0.16, 0.10, 0.7))
	var post_top := at + Vector2(1, -86) * scale
	draw_line(at + Vector2(-1, 2) * scale, post_top, INK, 10.0 * scale, true)
	draw_line(at, post_top, Color("6B4423"), 6.0 * scale, true)
	draw_line(at + Vector2(-1.4, -8) * scale, post_top + Vector2(-1.4, 10) * scale, Color("8A5A30"), 1.6 * scale, true)
	var arm_y := at + Vector2(0, -62) * scale
	draw_line(arm_y + Vector2(-40, 2) * scale, arm_y + Vector2(40, -2) * scale, INK, 9.0 * scale, true)
	draw_line(arm_y + Vector2(-38, 2) * scale, arm_y + Vector2(38, -2) * scale, Color("C9A15A"), 5.0 * scale, true)
	_straw(arm_y + Vector2(-40, 2) * scale, scale, -1.0)
	_straw(arm_y + Vector2(40, -2) * scale, scale, 1.0)
	var coat := Color("7A2A32") if not ghosting else Color("8A4A4A")
	_poly(PackedVector2Array([
		arm_y + Vector2(-16, 2) * scale,
		arm_y + Vector2(16, 0) * scale,
		at + Vector2(22, -16) * scale,
		at + Vector2(14, -8) * scale,
		at + Vector2(4, -18) * scale,
		at + Vector2(-8, -6) * scale,
		at + Vector2(-20, -16) * scale,
	]), coat, 2.6 * scale)
	draw_rect(Rect2(arm_y + Vector2(-8, 10) * scale, Vector2(10, 8) * scale), Color("C4A15A"), true)
	draw_rect(Rect2(arm_y + Vector2(-8, 10) * scale, Vector2(10, 8) * scale), INK, false, 1.6 * scale)
	draw_rect(Rect2(at + Vector2(2, -28) * scale, Vector2(9, 7) * scale), Color("3E5A38"), true)
	draw_rect(Rect2(at + Vector2(2, -28) * scale, Vector2(9, 7) * scale), INK, false, 1.6 * scale)
	_straw(at + Vector2(-10, -14) * scale, scale * 0.8, -0.4)
	_straw(at + Vector2(12, -12) * scale, scale * 0.8, 0.5)
	var head := post_top + Vector2(0, -4) * scale
	_poly(PackedVector2Array([
		head + Vector2(-15, -4) * scale,
		head + Vector2(-12, -16) * scale,
		head + Vector2(12, -16) * scale,
		head + Vector2(16, -2) * scale,
		head + Vector2(12, 14) * scale,
		head + Vector2(-13, 14) * scale,
	]), Color("D8B56A") if not ghosting else Color("C4A06A"), 2.6 * scale)
	draw_line(head + Vector2(0, -14) * scale, head + Vector2(0, 12) * scale, Color("8A6230"), 1.6 * scale, true)
	_stitch_x(head + Vector2(-6, -2) * scale, scale)
	_stitch_x(head + Vector2(6, -2) * scale, scale)
	draw_arc(head + Vector2(0, 6) * scale, 7.0 * scale, 0.25, PI - 0.25, 8, INK, 2.0 * scale, true)
	draw_line(head + Vector2(-5, 8) * scale, head + Vector2(-5, 11) * scale, INK, 1.5 * scale, true)
	draw_line(head + Vector2(0, 9) * scale, head + Vector2(0, 12) * scale, INK, 1.5 * scale, true)
	draw_line(head + Vector2(5, 8) * scale, head + Vector2(5, 11) * scale, INK, 1.5 * scale, true)
	_straw(head + Vector2(-12, 10) * scale, scale * 0.7, -1.1)
	_straw(head + Vector2(13, 10) * scale, scale * 0.7, 1.1)
	var hat_tilt := -0.18
	var brim_c := head + Vector2(-1, -14) * scale
	draw_set_transform(brim_c, hat_tilt, Vector2.ONE)
	_poly(PackedVector2Array([
		Vector2(-22, 2) * scale,
		Vector2(22, 2) * scale,
		Vector2(18, -4) * scale,
		Vector2(-18, -4) * scale,
	]), Color("C9A15A"), 2.4 * scale)
	_poly(PackedVector2Array([
		Vector2(-12, -4) * scale,
		Vector2(11, -4) * scale,
		Vector2(8, -22) * scale,
		Vector2(-2, -26) * scale,
		Vector2(-10, -18) * scale,
	]), Color("3A2418"), 2.4 * scale)
	draw_rect(Rect2(Vector2(-12, -8) * scale, Vector2(23, 5) * scale), Color("8C2F39"), true)
	draw_rect(Rect2(Vector2(-12, -8) * scale, Vector2(23, 5) * scale), INK, false, 1.6 * scale)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _straw(at: Vector2, scale: float, dir: float) -> void:
	var straw := Color("E2C56A")
	for i in 4:
		var tip := at + Vector2(dir * (8.0 + float(i) * 2.0), -6.0 + float(i) * 3.4) * scale
		draw_line(at, tip, INK, 2.4 * scale, true)
		draw_line(at, tip, straw, 1.3 * scale, true)


func _stitch_x(at: Vector2, scale: float) -> void:
	draw_line(at + Vector2(-3.2, -3.2) * scale, at + Vector2(3.2, 3.2) * scale, INK, 2.0 * scale, true)
	draw_line(at + Vector2(3.2, -3.2) * scale, at + Vector2(-3.2, 3.2) * scale, INK, 2.0 * scale, true)


func _draw_gourd(at: Vector2, scale: float, ghosting: bool) -> void:
	var body := at + Vector2(0, -18) * scale
	var rind := Color("E07A22") if not ghosting else Color("C46A28")
	_shadow(at, scale, 22.0, 9.0)
	draw_circle(at + Vector2(0, 2) * scale, 14.0 * scale, Color(0.26, 0.16, 0.10, 0.55))
	draw_circle(body + Vector2(-10, 2) * scale, 14.0 * scale, INK)
	draw_circle(body + Vector2(10, 2) * scale, 14.0 * scale, INK)
	draw_circle(body, 20.0 * scale, INK)
	draw_circle(body + Vector2(-9, 2) * scale, 12.0 * scale, rind.darkened(0.08))
	draw_circle(body + Vector2(9, 2) * scale, 12.0 * scale, rind.darkened(0.04))
	draw_circle(body, 17.5 * scale, rind)
	draw_circle(body + Vector2(-7, -4) * scale, 8.0 * scale, Color("F0A03A"))
	draw_arc(body, 17.5 * scale, 0.4, 2.2, 12, Color("B85A14"), 2.0 * scale, true)
	_poly(PackedVector2Array([
		body + Vector2(-4, -16) * scale,
		body + Vector2(4, -16) * scale,
		body + Vector2(3, -28) * scale,
		body + Vector2(-2, -30) * scale,
	]), Color("3E6B2A"), 2.0 * scale)
	draw_colored_polygon(PackedVector2Array([
		body + Vector2(2, -24) * scale,
		body + Vector2(14, -28) * scale,
		body + Vector2(8, -18) * scale,
	]), Color("4E8A34"))
	draw_polyline(PackedVector2Array([
		body + Vector2(2, -24) * scale,
		body + Vector2(14, -28) * scale,
		body + Vector2(8, -18) * scale,
		body + Vector2(2, -24) * scale,
	]), INK, 1.8 * scale, true)
	draw_colored_polygon(PackedVector2Array([
		body + Vector2(-8, -3) * scale,
		body + Vector2(-2, -8) * scale,
		body + Vector2(-1, -1) * scale,
	]), INK)
	draw_colored_polygon(PackedVector2Array([
		body + Vector2(8, -3) * scale,
		body + Vector2(2, -8) * scale,
		body + Vector2(1, -1) * scale,
	]), INK)
	draw_colored_polygon(PackedVector2Array([
		body + Vector2(-6, 6) * scale,
		body + Vector2(0, 12) * scale,
		body + Vector2(7, 5) * scale,
		body + Vector2(0, 8) * scale,
	]), Color("3A1810"))
	draw_circle(body + Vector2(-5, -4) * scale, 1.6 * scale, Color("F6D36A"))
	draw_circle(body + Vector2(5, -4) * scale, 1.6 * scale, Color("F6D36A"))


func _draw_briar(at: Vector2, scale: float, triggered: bool, ghosting: bool) -> void:
	var iron := Color("6A5340") if not ghosting else Color("7A6350")
	var briar := Color("3E8A32")
	var tooth := Color("F0E2B4")
	_shadow(at, scale, 34.0, 13.0)
	draw_circle(at + Vector2(0, 4) * scale, 22.0 * scale, Color(0.18, 0.28, 0.12, 0.78))
	# Lower jaw stays planted. Upper jaw sits open until the snap.
	_poly(PackedVector2Array([
		at + Vector2(-28, 6) * scale,
		at + Vector2(28, 6) * scale,
		at + Vector2(22, 18) * scale,
		at + Vector2(-22, 18) * scale,
	]), iron, 2.6 * scale)
	var lift := 4.0 if triggered else 22.0
	_poly(PackedVector2Array([
		at + Vector2(-26, 4 - lift) * scale,
		at + Vector2(26, 4 - lift) * scale,
		at + Vector2(20, -8 - lift) * scale,
		at + Vector2(-20, -8 - lift) * scale,
	]), iron.lightened(0.08), 2.6 * scale)
	for i in 6:
		var x := -20.0 + float(i) * 8.0
		_poly(PackedVector2Array([
			at + Vector2(x, 6) * scale,
			at + Vector2(x + 3.5, -4) * scale,
			at + Vector2(x + 7, 6) * scale,
		]), tooth, 1.8 * scale)
		_poly(PackedVector2Array([
			at + Vector2(x, 4 - lift) * scale,
			at + Vector2(x + 3.5, 14 - lift) * scale,
			at + Vector2(x + 7, 4 - lift) * scale,
		]), tooth, 1.8 * scale)
	for i in 6:
		var ang := 0.2 + float(i) * 0.95
		var vine := at + Vector2(cos(ang), sin(ang) * 0.45) * 30.0 * scale
		draw_line(at + Vector2(0, 8) * scale, vine, INK, 3.6 * scale, true)
		draw_line(at + Vector2(0, 8) * scale, vine, briar, 2.0 * scale, true)
		draw_circle(vine, 3.6 * scale, Color("7CB342"))
		draw_circle(vine + Vector2(3, -2) * scale, 2.2 * scale, Color("C4453A"))
	draw_circle(at + Vector2(0, 2) * scale, 5.4 * scale, Color("C4453A") if not triggered else Color("6A3030"))
	if triggered:
		draw_string(ThemeDB.fallback_font, at + Vector2(-18, -28) * scale, "SNAP", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(12 * scale), 10), Color("F0C975"))


func _draw_keg(at: Vector2, scale: float, ghosting: bool) -> void:
	var body := at + Vector2(0, -20) * scale
	var wood := Color("C46A28") if not ghosting else Color("A45A24")
	_shadow(at, scale, 24.0, 10.0)
	draw_circle(body, 22.0 * scale, INK)
	draw_circle(body, 19.0 * scale, wood)
	draw_circle(body + Vector2(-6, -5) * scale, 8.0 * scale, Color("F0A03A"))
	draw_arc(body, 19.0 * scale, 0.3, 2.4, 12, Color("8A3E12"), 2.2 * scale, true)
	draw_rect(Rect2(body + Vector2(-16, -4) * scale, Vector2(32, 5) * scale), Color("6B4423"), true)
	draw_rect(Rect2(body + Vector2(-16, 8) * scale, Vector2(32, 5) * scale), Color("6B4423"), true)
	draw_rect(Rect2(body + Vector2(-16, -4) * scale, Vector2(32, 5) * scale), INK, false, 1.6 * scale)
	draw_rect(Rect2(body + Vector2(-16, 8) * scale, Vector2(32, 5) * scale), INK, false, 1.6 * scale)
	_poly(PackedVector2Array([
		body + Vector2(-4, -18) * scale,
		body + Vector2(4, -18) * scale,
		body + Vector2(2, -30) * scale,
		body + Vector2(-2, -32) * scale,
	]), Color("3E6B2A"), 2.0 * scale)
	draw_line(body + Vector2(2, -30) * scale, body + Vector2(12, -40) * scale, Color("F0C975"), 2.2 * scale, true)
	draw_circle(body + Vector2(13, -42) * scale, 3.2 * scale, Color("F25A32"))
	draw_circle(body + Vector2(-6, -2) * scale, 2.0 * scale, INK)
	draw_circle(body + Vector2(6, -2) * scale, 2.0 * scale, INK)
	draw_arc(body + Vector2(0, 6) * scale, 7.0 * scale, 0.3, PI - 0.3, 8, INK, 2.0 * scale, true)


func _draw_sprinkler(at: Vector2, scale: float, life: float, flash: float, cd: float, ghosting: bool) -> void:
	var fade := clampf(life / Traps.SPRINKLER_TIME, 0.25, 1.0)
	var spraying := flash > 0.0 or ghosting or life > 0.0
	_shadow(at, scale, 22.0, 10.0)
	var lane := Color(0.55, 0.84, 0.98, 0.22 * fade)
	draw_rect(Rect2(at + Vector2(-Traps.SPRINKLER_HALF_W, 8) * scale, Vector2(Traps.SPRINKLER_HALF_W * 2.0, Traps.SPRINKLER_REACH) * scale), lane, true)
	draw_rect(Rect2(at + Vector2(-Traps.SPRINKLER_HALF_W, 8) * scale, Vector2(Traps.SPRINKLER_HALF_W * 2.0, Traps.SPRINKLER_REACH) * scale), Color(0.78, 0.92, 1.0, 0.55 * fade), false, 2.4)
	var brass := Color("E0B45A") if not ghosting else Color("A88848")
	_poly(PackedVector2Array([
		at + Vector2(-18, -10) * scale,
		at + Vector2(18, -10) * scale,
		at + Vector2(16, 18) * scale,
		at + Vector2(-16, 18) * scale,
	]), brass, 2.6 * scale)
	draw_rect(Rect2(at + Vector2(-12, -4) * scale, Vector2(8, 14) * scale), Color("F6E2A4"), true)
	draw_rect(Rect2(at + Vector2(-6, -42) * scale, Vector2(12, 34) * scale), Color("C4923A"), true)
	draw_rect(Rect2(at + Vector2(-6, -42) * scale, Vector2(12, 34) * scale), INK, false, 2.2 * scale)
	draw_circle(at + Vector2(0, -50) * scale, 14.0 * scale, INK)
	draw_circle(at + Vector2(0, -50) * scale, 11.0 * scale, Color("8AD8F0") if spraying else Color("4A7A90"))
	draw_circle(at + Vector2(-3, -53) * scale, 3.4 * scale, Color("F4FCFF"))
	draw_arc(at + Vector2(0, -50) * scale, 14.0 * scale, 0.0, TAU, 16, Color("F0C975"), 2.0 * scale, true)
	if spraying:
		for i in 7:
			var spray := at + Vector2(-24.0 + float(i) * 8.0, 28.0 + float(i % 3) * 22.0) * scale
			draw_circle(spray, 4.6 * scale, Color(0.78, 0.94, 1.0, 0.88 * fade))
			draw_line(at + Vector2(0, -36) * scale, spray, Color(0.70, 0.90, 1.0, 0.45 * fade), 2.2 * scale, true)
	if cd > 0.2 and flash <= 0.0:
		draw_arc(at + Vector2(0, -50) * scale, 16.0 * scale, 0.0, TAU * clampf(1.0 - cd / Traps.SPRINKLER_PULSE, 0.1, 1.0), 12, Color("F0C975"), 2.4, true)
	draw_string(ThemeDB.fallback_font, at + Vector2(-20, 14) * scale, "HOLY", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(13 * scale), 11), INK)


func _draw_tesla(at: Vector2, scale: float, life: float, flash: float, cd: float, ghosting: bool) -> void:
	var fade := clampf(life / Traps.TESLA_TIME, 0.3, 1.0)
	_shadow(at, scale, 24.0, 10.0)
	var iron := Color("5A6270") if not ghosting else Color("6A7280")
	draw_line(at + Vector2(0, 6) * scale, at + Vector2(0, -86) * scale, INK, 12.0 * scale, true)
	draw_line(at, at + Vector2(0, -84) * scale, iron, 7.0 * scale, true)
	for i in 5:
		var y := -16.0 - float(i) * 12.0
		draw_arc(at + Vector2(0, y) * scale, 13.0 * scale, 0.2, PI - 0.2, 10, Color("E0A24A"), 3.4 * scale, true)
	draw_circle(at + Vector2(0, -96) * scale, 16.0 * scale, INK)
	var core := Color("9AE4FF") if flash > 0.0 else Color("3A7A98")
	draw_circle(at + Vector2(0, -96) * scale, 13.0 * scale, core)
	draw_circle(at + Vector2(-3, -99) * scale, 3.8 * scale, Color("F4FCFF"))
	if flash > 0.0:
		draw_arc(at + Vector2(0, -96) * scale, 30.0 * scale, 0.0, TAU, 18, Color(0.55, 0.86, 1.0, 0.9 * fade), 3.6, true)
		draw_line(at + Vector2(0, -96) * scale, at + Vector2(42, -68) * scale, Color("D8F6FF"), 3.4 * scale, true)
		draw_line(at + Vector2(0, -96) * scale, at + Vector2(-40, -62) * scale, Color("D8F6FF"), 3.4 * scale, true)
		draw_line(at + Vector2(42, -68) * scale, at + Vector2(60, -42) * scale, Color("8AD4FF"), 2.6 * scale, true)
	elif cd > 0.25:
		draw_arc(at + Vector2(0, -96) * scale, 18.0 * scale, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - cd / Traps.TESLA_CD, 0.08, 1.0), 14, Color("F0C975"), 2.6, true)
	_poly(PackedVector2Array([
		at + Vector2(-16, -6) * scale,
		at + Vector2(16, -6) * scale,
		at + Vector2(14, 10) * scale,
		at + Vector2(-14, 10) * scale,
	]), Color("6B4423"), 2.2 * scale)
