extends Control
class_name WardrobePaperdoll

## Procedural vector-ink paperdoll. Draws Barnaby, Agnes, or Goth with the
## equipped hat, cloak palette, and dangling weapon charm.

const Catalog := preload("res://scripts/wardrobe/wardrobe_catalog.gd")
const Ink := preload("res://scripts/wardrobe/wardrobe_ink.gd")

var defender_id := Catalog.DEFENDER_BARNABY
var hat_id := "classic_brim"
var cloak_id := "parchment_ink"
var charm_id := "lucky_skull"
var compact := false
var show_caption := true

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(220, 280) if compact else Vector2(360, 460)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func show_look(next_defender: String, loadout: Dictionary) -> void:
	defender_id = next_defender if Catalog.has_defender(next_defender) else Catalog.DEFENDER_BARNABY
	hat_id = str(loadout.get(Catalog.SLOT_HAT, Catalog.default_item(Catalog.SLOT_HAT)))
	cloak_id = str(loadout.get(Catalog.SLOT_CLOAK, Catalog.default_item(Catalog.SLOT_CLOAK)))
	charm_id = str(loadout.get(Catalog.SLOT_CHARM, Catalog.default_item(Catalog.SLOT_CHARM)))
	if not Catalog.has_item(Catalog.SLOT_HAT, hat_id):
		hat_id = Catalog.default_item(Catalog.SLOT_HAT)
	if not Catalog.has_item(Catalog.SLOT_CLOAK, cloak_id):
		cloak_id = Catalog.default_item(Catalog.SLOT_CLOAK)
	if not Catalog.has_item(Catalog.SLOT_CHARM, charm_id):
		charm_id = Catalog.default_item(Catalog.SLOT_CHARM)
	queue_redraw()


func current_look() -> Dictionary:
	return {
		"defender": defender_id,
		Catalog.SLOT_HAT: hat_id,
		Catalog.SLOT_CLOAK: cloak_id,
		Catalog.SLOT_CHARM: charm_id,
	}


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	_draw_panel()
	var bob := sin(_time * 2.4) * (3.0 if compact else 5.0)
	var origin := Vector2(size.x * 0.46, size.y * (0.52 if compact else 0.50) + bob)
	var scale := minf(size.x / 300.0, size.y / (340.0 if compact else 390.0))
	if compact:
		scale *= 0.96
	_draw_speed_lines(origin, scale)
	_draw_shadow(origin, scale)
	_draw_body(origin, scale)
	_draw_weapon(origin, scale)
	_draw_hat(origin, scale)
	if show_caption and not compact:
		_draw_caption()


func _draw_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Ink.PAPER_DEEP, true)
	draw_rect(Rect2(Vector2.ZERO, size), Ink.INK, false, 6.0)
	var step := 18.0 if compact else 22.0
	var dot := 2.2 if compact else 2.8
	var y := 10.0
	while y < size.y - 8.0:
		var x := 10.0 + fmod(y, step)
		while x < size.x - 8.0:
			draw_circle(Vector2(x, y), dot, Color(0.42, 0.22, 0.10, 0.10))
			x += step
		y += step
	# Comic corner ticks.
	var tick := 16.0
	draw_line(Vector2(10, 10), Vector2(10 + tick, 10), Ink.INK, 3.0, true)
	draw_line(Vector2(10, 10), Vector2(10, 10 + tick), Ink.INK, 3.0, true)
	draw_line(Vector2(size.x - 10, 10), Vector2(size.x - 10 - tick, 10), Ink.INK, 3.0, true)
	draw_line(Vector2(size.x - 10, 10), Vector2(size.x - 10, 10 + tick), Ink.INK, 3.0, true)


func _draw_speed_lines(origin: Vector2, scale: float) -> void:
	var ink := Color(Ink.INK, 0.18)
	for i in 7:
		var y := origin.y - 90.0 * scale + float(i) * 22.0 * scale
		draw_line(Vector2(12.0, y), Vector2(46.0 * scale + 18.0, y + 8.0), ink, 3.0, true)


func _draw_shadow(origin: Vector2, scale: float) -> void:
	_ellipse(origin + Vector2(8.0 * scale, 118.0 * scale), 62.0 * scale, 14.0 * scale, Color(0.10, 0.06, 0.04, 0.28))


func _draw_body(origin: Vector2, scale: float) -> void:
	var who := Catalog.defender(defender_id)
	var palette := Catalog.cloak_colors(cloak_id)
	var cloak: Color = palette["cloak"]
	var trim: Color = palette["trim"]
	var accent: Color = palette["accent"]
	var lining: Color = palette["lining"]
	var skin: Color = who.get("skin", Color("F0C39A"))
	var hair: Color = who.get("hair", Color("5A3A22"))
	var boot: Color = who.get("boot", Color("3A2418"))

	# Legs / boots
	_ink_poly(_rect_poly(origin + Vector2(-28, 62) * scale, Vector2(20, 52) * scale), boot, scale)
	_ink_poly(_rect_poly(origin + Vector2(8, 62) * scale, Vector2(20, 52) * scale), boot, scale)
	_ink_poly(_rect_poly(origin + Vector2(-32, 104) * scale, Vector2(28, 16) * scale), boot.darkened(0.1), scale)
	_ink_poly(_rect_poly(origin + Vector2(6, 104) * scale, Vector2(28, 16) * scale), boot.darkened(0.1), scale)

	# Cloak / coat body
	var torso := PackedVector2Array([
		origin + Vector2(-48, -8) * scale,
		origin + Vector2(46, -10) * scale,
		origin + Vector2(58, 70) * scale,
		origin + Vector2(-60, 72) * scale,
	])
	_ink_poly(torso, cloak, scale)
	# Trim hem
	draw_line(origin + Vector2(-58, 64) * scale, origin + Vector2(56, 62) * scale, trim, 7.0 * scale, true)
	draw_line(origin + Vector2(-58, 64) * scale, origin + Vector2(56, 62) * scale, Ink.INK, 2.0 * scale, true)

	# Lining flash at the open coat
	_ink_poly(PackedVector2Array([
		origin + Vector2(-10, -4) * scale,
		origin + Vector2(12, -4) * scale,
		origin + Vector2(16, 58) * scale,
		origin + Vector2(-14, 58) * scale,
	]), lining, scale)

	# Collar / clasp
	_ink_circle(origin + Vector2(0, -6) * scale, 8.0 * scale, trim, scale)
	_ink_circle(origin + Vector2(0, -6) * scale, 3.4 * scale, accent, scale)

	# Arms
	_ink_poly(_capsule(origin + Vector2(-58, 8) * scale, origin + Vector2(-78, 48) * scale, 11.0 * scale), cloak.darkened(0.08), scale)
	_ink_poly(_capsule(origin + Vector2(54, 6) * scale, origin + Vector2(78, 36) * scale, 11.0 * scale), cloak.darkened(0.08), scale)
	_ink_circle(origin + Vector2(-80, 52) * scale, 10.0 * scale, skin, scale)
	_ink_circle(origin + Vector2(82, 38) * scale, 10.0 * scale, skin, scale)

	# Head
	_ink_circle(origin + Vector2(0, -52) * scale, 34.0 * scale, skin, scale)
	_draw_face(origin, scale, hair, skin)

	# Character extras that stay readable under hats
	match defender_id:
		Catalog.DEFENDER_BARNABY:
			_ink_poly(_rect_poly(origin + Vector2(34, 28) * scale, Vector2(16, 22) * scale), Color("C89B54"), scale)
			draw_circle(origin + Vector2(42, 40) * scale, 4.0 * scale, Color("F5C542"))
			draw_arc(origin + Vector2(42, 28) * scale, 8.0 * scale, PI, TAU, 10, Ink.INK, 3.0 * scale, true)
		Catalog.DEFENDER_AGNES:
			_ink_poly(PackedVector2Array([
				origin + Vector2(-40, -28) * scale,
				origin + Vector2(40, -28) * scale,
				origin + Vector2(48, 8) * scale,
				origin + Vector2(-48, 8) * scale,
			]), lining, scale)
			draw_line(origin + Vector2(0, 10) * scale, origin + Vector2(0, 28) * scale, Color("C89B54"), 3.0 * scale, true)
			draw_line(origin + Vector2(-7, 18) * scale, origin + Vector2(7, 18) * scale, Color("C89B54"), 3.0 * scale, true)
		Catalog.DEFENDER_GOTH:
			_ink_poly(PackedVector2Array([
				origin + Vector2(-36, -78) * scale,
				origin + Vector2(36, -78) * scale,
				origin + Vector2(42, -40) * scale,
				origin + Vector2(-42, -40) * scale,
			]), hair, scale)


func _draw_face(origin: Vector2, scale: float, hair: Color, skin: Color) -> void:
	# Hair cap, then bangs unique to each defender.
	match defender_id:
		Catalog.DEFENDER_BARNABY:
			_ink_poly(PackedVector2Array([
				origin + Vector2(-30, -62) * scale,
				origin + Vector2(30, -62) * scale,
				origin + Vector2(26, -40) * scale,
				origin + Vector2(-26, -40) * scale,
			]), hair, scale)
			# Mustache
			draw_line(origin + Vector2(-12, -40) * scale, origin + Vector2(-2, -38) * scale, hair, 4.0 * scale, true)
			draw_line(origin + Vector2(12, -40) * scale, origin + Vector2(2, -38) * scale, hair, 4.0 * scale, true)
		Catalog.DEFENDER_AGNES:
			_ink_poly(PackedVector2Array([
				origin + Vector2(-28, -70) * scale,
				origin + Vector2(28, -70) * scale,
				origin + Vector2(32, -48) * scale,
				origin + Vector2(-32, -48) * scale,
			]), hair, scale)
		Catalog.DEFENDER_GOTH:
			_ink_poly(PackedVector2Array([
				origin + Vector2(-34, -78) * scale,
				origin + Vector2(34, -78) * scale,
				origin + Vector2(30, -46) * scale,
				origin + Vector2(10, -58) * scale,
				origin + Vector2(-8, -50) * scale,
				origin + Vector2(-32, -44) * scale,
			]), hair, scale)

	# Eyes and grin
	_ink_circle(origin + Vector2(-12, -54) * scale, 5.2 * scale, Color.WHITE, scale)
	_ink_circle(origin + Vector2(12, -54) * scale, 5.2 * scale, Color.WHITE, scale)
	draw_circle(origin + Vector2(-11, -53) * scale, 2.4 * scale, Ink.INK)
	draw_circle(origin + Vector2(13, -53) * scale, 2.4 * scale, Ink.INK)
	draw_arc(origin + Vector2(0, -42) * scale, 10.0 * scale, 0.25, PI - 0.25, 12, Ink.INK, 3.0 * scale, true)
	# Cheek blush
	draw_circle(origin + Vector2(-20, -44) * scale, 4.0 * scale, Color(skin.r, 0.45, 0.42, 0.45))
	draw_circle(origin + Vector2(20, -44) * scale, 4.0 * scale, Color(skin.r, 0.45, 0.42, 0.45))


func _draw_hat(origin: Vector2, scale: float) -> void:
	var head := origin + Vector2(0, -78) * scale
	match hat_id:
		"classic_brim":
			_ink_ellipse(head + Vector2(0, 10) * scale, 52.0 * scale, 12.0 * scale, Color("C89B54"), scale)
			_ink_poly(_rect_poly(head + Vector2(-22, -18) * scale, Vector2(44, 28) * scale), Color("8E5A2A"), scale)
			draw_line(head + Vector2(-22, 4) * scale, head + Vector2(22, 4) * scale, Ink.CHERRY, 5.0 * scale, true)
		"tinfoil_witch_cone":
			_ink_ellipse(head + Vector2(0, 12) * scale, 46.0 * scale, 10.0 * scale, Color("D9E2EA"), scale)
			_ink_poly(PackedVector2Array([
				head + Vector2(0, -62) * scale,
				head + Vector2(28, 12) * scale,
				head + Vector2(-28, 12) * scale,
			]), Color("EEF3F7"), scale)
			draw_line(head + Vector2(-10, -20) * scale, head + Vector2(12, -8) * scale, Color("9AA8B5"), 3.0 * scale, true)
			draw_line(head + Vector2(-16, 0) * scale, head + Vector2(8, 8) * scale, Color("9AA8B5"), 3.0 * scale, true)
			_ink_circle(head + Vector2(0, -62) * scale, 5.0 * scale, Color("F5C542"), scale)
		"pumpkin_crown":
			_ink_ellipse(head + Vector2(0, 8) * scale, 40.0 * scale, 28.0 * scale, Color("F08A24"), scale)
			_ink_poly(PackedVector2Array([
				head + Vector2(-6, -22) * scale,
				head + Vector2(8, -34) * scale,
				head + Vector2(4, -18) * scale,
			]), Color("3FAE5A"), scale)
			# Comic jack-o grin
			draw_colored_polygon(PackedVector2Array([
				head + Vector2(-16, 2) * scale,
				head + Vector2(-8, 10) * scale,
				head + Vector2(-2, 2) * scale,
			]), Ink.INK)
			draw_colored_polygon(PackedVector2Array([
				head + Vector2(4, 2) * scale,
				head + Vector2(12, 10) * scale,
				head + Vector2(18, 2) * scale,
			]), Ink.INK)
			draw_arc(head + Vector2(0, 12) * scale, 14.0 * scale, 0.2, PI - 0.2, 10, Ink.INK, 3.0 * scale, true)
		"brass_goggles":
			# Strap
			draw_arc(origin + Vector2(0, -54) * scale, 36.0 * scale, PI * 1.05, PI * 1.95, 16, Color("5A3A22"), 7.0 * scale, true)
			_ink_circle(origin + Vector2(-14, -54) * scale, 13.0 * scale, Color("C89B54"), scale)
			_ink_circle(origin + Vector2(14, -54) * scale, 13.0 * scale, Color("C89B54"), scale)
			draw_circle(origin + Vector2(-14, -54) * scale, 7.0 * scale, Color("7ED0E6"))
			draw_circle(origin + Vector2(14, -54) * scale, 7.0 * scale, Color("7ED0E6"))
			draw_line(origin + Vector2(-2, -54) * scale, origin + Vector2(2, -54) * scale, Ink.INK, 4.0 * scale, true)
		_:
			pass


func _draw_weapon(origin: Vector2, scale: float) -> void:
	var grip := origin + Vector2(78, 34) * scale
	var muzzle := grip + Vector2(54, -10) * scale
	# Comic pistol
	_ink_poly(PackedVector2Array([
		grip + Vector2(-6, -8) * scale,
		muzzle + Vector2(8, -6) * scale,
		muzzle + Vector2(8, 6) * scale,
		grip + Vector2(10, 8) * scale,
		grip + Vector2(4, 22) * scale,
		grip + Vector2(-10, 20) * scale,
	]), Color("3A2418"), scale)
	draw_circle(muzzle, 4.0 * scale, Color("C89B54"))
	# Charm string and swing
	var swing := sin(_time * 3.6) * 10.0 * scale
	var hang := muzzle + Vector2(6.0 * scale + swing * 0.15, 10.0 * scale)
	var charm_at := hang + Vector2(swing, 28.0 * scale)
	draw_line(hang, charm_at, Ink.INK, 2.4 * scale, true)
	_draw_charm(charm_at, scale)


func _draw_charm(at: Vector2, scale: float) -> void:
	match charm_id:
		"lucky_skull":
			_ink_circle(at, 11.0 * scale, Color("F4EFE4"), scale)
			draw_circle(at + Vector2(-4, -2) * scale, 2.2 * scale, Ink.INK)
			draw_circle(at + Vector2(4, -2) * scale, 2.2 * scale, Ink.INK)
			draw_line(at + Vector2(-4, 5) * scale, at + Vector2(4, 5) * scale, Ink.INK, 2.0 * scale, true)
		"candy_corn":
			_ink_poly(PackedVector2Array([
				at + Vector2(0, -14) * scale,
				at + Vector2(9, 12) * scale,
				at + Vector2(-9, 12) * scale,
			]), Color("FFF4D6"), scale)
			draw_colored_polygon(PackedVector2Array([
				at + Vector2(-6, 4) * scale,
				at + Vector2(6, 4) * scale,
				at + Vector2(9, 12) * scale,
				at + Vector2(-9, 12) * scale,
			]), Color("F5C542"))
			draw_colored_polygon(PackedVector2Array([
				at + Vector2(-3.5, -4) * scale,
				at + Vector2(3.5, -4) * scale,
				at + Vector2(6, 4) * scale,
				at + Vector2(-6, 4) * scale,
			]), Color("F08A24"))
		"silver_bell":
			_ink_poly(PackedVector2Array([
				at + Vector2(-10, -4) * scale,
				at + Vector2(10, -4) * scale,
				at + Vector2(12, 10) * scale,
				at + Vector2(-12, 10) * scale,
			]), Color("D9E2EA"), scale)
			_ink_circle(at + Vector2(0, 12) * scale, 3.4 * scale, Color("F5C542"), scale)
			draw_line(at + Vector2(-10, 8) * scale, at + Vector2(10, 8) * scale, Ink.INK, 2.0 * scale, true)
		"tiny_ghost":
			_ink_poly(PackedVector2Array([
				at + Vector2(-10, 8) * scale,
				at + Vector2(-10, -4) * scale,
				at + Vector2(0, -14) * scale,
				at + Vector2(10, -4) * scale,
				at + Vector2(10, 8) * scale,
				at + Vector2(5, 4) * scale,
				at + Vector2(0, 10) * scale,
				at + Vector2(-5, 4) * scale,
			]), Color("F7FBFF"), scale)
			draw_circle(at + Vector2(-3.5, -3) * scale, 1.8 * scale, Ink.INK)
			draw_circle(at + Vector2(3.5, -3) * scale, 1.8 * scale, Ink.INK)
		_:
			_ink_circle(at, 8.0 * scale, Color.WHITE, scale)


func _draw_caption() -> void:
	var name := Catalog.defender_name(defender_id)
	var font := ThemeDB.fallback_font
	var font_size := 22
	var text_size := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((size.x - text_size.x) * 0.5, 22.0)
	draw_string(font, pos + Vector2(2, 2), name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.35))
	draw_string(font, pos, name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Ink.INK)


func _ink_poly(points: PackedVector2Array, fill: Color, scale: float) -> void:
	if points.size() < 3:
		return
	draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, Ink.INK, maxf(3.0, 4.2 * scale), true)


func _ink_circle(center: Vector2, radius: float, fill: Color, scale: float) -> void:
	draw_circle(center, radius, fill)
	draw_arc(center, radius, 0.0, TAU, 24, Ink.INK, maxf(3.0, 4.0 * scale), true)


func _ink_ellipse(center: Vector2, rx: float, ry: float, fill: Color, scale: float) -> void:
	_ellipse(center, rx, ry, fill)
	var pts := PackedVector2Array()
	for i in 22:
		var angle := TAU * float(i) / 22.0
		pts.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	pts.append(pts[0])
	draw_polyline(pts, Ink.INK, maxf(3.0, 4.0 * scale), true)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 22:
		var angle := TAU * float(i) / 22.0
		pts.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(pts, color)


func _rect_poly(top_left: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		top_left,
		top_left + Vector2(size.x, 0),
		top_left + size,
		top_left + Vector2(0, size.y),
	])


func _capsule(a: Vector2, b: Vector2, radius: float) -> PackedVector2Array:
	var dir := (b - a).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var n := Vector2(-dir.y, dir.x) * radius
	return PackedVector2Array([a + n, b + n, b - n, a - n])
