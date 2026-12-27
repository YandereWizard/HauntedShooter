extends RefCounted
class_name ComicTitleInk

## Bold cartoon-comic chrome for the ISSUE #1 cover and credits strip.
## Cream paper, thick ink, Ben-Day dots, and punchy outlined type.

const INK := Color("120E18")
const PAPER := Color("F7E4B8")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const RUST := Color("C45A28")
const BLUE := Color("1A4FA8")
const MUTED := Color("6B4A28")
const SKY_TOP := Color("14102C")
const SKY_MID := Color("2A1858")
const SKY_LOW := Color("5A2878")
const MOON := Color("F6E7B8")
const HILL := Color("1C2438")
const GRASS := Color("24382C")
const MANSION := Color("1A1424")
const WINDOW := Color("F0C975")
const LIGHTNING := Color("FFF4C8")
const LIGHTNING_CORE := Color("FFFFFF")

const HUNTERS: Array[Dictionary] = [
	{"id": "p1", "name": "Pistol Guard", "coat": PUMPKIN},
	{"id": "p2", "name": "Rust Gunner", "coat": RUST},
	{"id": "p3", "name": "Blue Guard", "coat": BLUE},
	{"id": "p4", "name": "Violet Gunner", "coat": VIOLET},
]

const MODES: Array[Dictionary] = [
	{"id": "play", "caption": "PLAY", "fill": GOLD},
	{"id": "daily_challenge", "caption": "DAILY CHALLENGE", "fill": PUMPKIN},
	{"id": "boss_rush", "caption": "BOSS RUSH", "fill": CHERRY},
	{"id": "weapon_foundry", "caption": "WEAPON FOUNDRY", "fill": TEAL},
	{"id": "monster_codex", "caption": "MONSTER CODEX", "fill": VIOLET},
	{"id": "photo_mode", "caption": "PHOTO MODE", "fill": MOSS},
	{"id": "credits", "caption": "CREDITS", "fill": CREAM},
]


static func font() -> Font:
	return ThemeDB.fallback_font


static func fill_rect(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0


static func outlined_text(
	canvas: CanvasItem,
	text: String,
	pos: Vector2,
	size: int,
	fill: Color,
	outline: Color = INK,
	outline_px: int = 8,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	width: float = -1.0
) -> void:
	var face := font()
	if outline_px > 0:
		canvas.draw_string_outline(face, pos, text, align, width, size, outline_px, outline)
	canvas.draw_string(face, pos, text, align, width, size, fill)


static func text_width(text: String, size: int) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func halftone(
	canvas: CanvasItem,
	rect: Rect2,
	dot: Color,
	spacing: float = 16.0,
	radius: float = 2.6,
	phase: float = 0.0
) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0 or spacing < 4.0:
		return
	var y := rect.position.y + spacing * 0.5
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + spacing * 0.5 + (spacing * 0.5 if row % 2 == 1 else 0.0) + phase
		while x < rect.end.x:
			canvas.draw_circle(Vector2(x, y), radius, dot)
			x += spacing
		y += spacing
		row += 1


static func ink_rect(canvas: CanvasItem, rect: Rect2, fill: Color, border: float = 7.0) -> void:
	canvas.draw_rect(rect.grow(border), INK, true)
	canvas.draw_rect(rect, fill, true)
	canvas.draw_rect(rect, INK, false, maxf(border * 0.55, 3.0))


static func starburst(
	canvas: CanvasItem,
	center: Vector2,
	outer_r: float,
	inner_r: float,
	points: int,
	fill: Color,
	spin: float = 0.0
) -> void:
	var poly := PackedVector2Array()
	var count := maxi(points, 5)
	for i in count * 2:
		var angle := spin + TAU * float(i) / float(count * 2) - PI * 0.5
		var radius := outer_r if i % 2 == 0 else inner_r
		poly.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var ink := PackedVector2Array()
	for p in poly:
		ink.append(center + (p - center) * 1.08)
	canvas.draw_colored_polygon(ink, INK)
	canvas.draw_colored_polygon(poly, fill)
	_ink_loop(canvas, poly, 4.0)


static func draw_hunter(
	canvas: CanvasItem,
	feet: Vector2,
	scale: float,
	coat: Color,
	pose: String = "idle",
	bob: float = 0.0
) -> void:
	var s := scale
	var o := feet + Vector2(0.0, bob)
	canvas.draw_circle(o + Vector2(0.0, 6.0 * s), 30.0 * s, Color(0.04, 0.03, 0.06, 0.38))
	var ink := INK
	var body := Color("161018")
	var left_arm := Vector2(-22.0, -78.0)
	var right_arm := Vector2(24.0, -76.0)
	var left_hand := Vector2(-34.0, -52.0)
	var right_hand := Vector2(40.0, -58.0)
	var gun_dir := Vector2(1.0, -0.08)
	match pose:
		"cheer":
			left_arm = Vector2(-28.0, -118.0)
			right_arm = Vector2(30.0, -120.0)
			left_hand = Vector2(-40.0, -142.0)
			right_hand = Vector2(42.0, -146.0)
			gun_dir = Vector2(0.15, -1.0)
		"wave":
			left_arm = Vector2(-20.0, -80.0)
			right_arm = Vector2(28.0, -118.0)
			left_hand = Vector2(-30.0, -54.0)
			right_hand = Vector2(46.0, -142.0)
			gun_dir = Vector2(0.2, -1.0)
		"aim":
			left_arm = Vector2(-8.0, -86.0)
			right_arm = Vector2(18.0, -84.0)
			left_hand = Vector2(18.0, -78.0)
			right_hand = Vector2(46.0, -80.0)
			gun_dir = Vector2(1.0, -0.12)
		"highfive":
			left_arm = Vector2(-18.0, -82.0)
			right_arm = Vector2(34.0, -112.0)
			left_hand = Vector2(-28.0, -56.0)
			right_hand = Vector2(52.0, -128.0)
			gun_dir = Vector2(0.85, -0.4)
		_:
			pass
	_limb(canvas, o, Vector2(-10.0, -46.0) * s, Vector2(-16.0, 0.0) * s, 11.0 * s, body, ink)
	_limb(canvas, o, Vector2(10.0, -46.0) * s, Vector2(16.0, 0.0) * s, 11.0 * s, body, ink)
	var torso := PackedVector2Array([
		o + Vector2(-20.0, -48.0) * s,
		o + Vector2(20.0, -48.0) * s,
		o + Vector2(26.0, -96.0) * s,
		o + Vector2(-26.0, -96.0) * s,
	])
	canvas.draw_colored_polygon(torso, body)
	_ink_loop(canvas, torso, 3.4 * s)
	canvas.draw_rect(Rect2(o + Vector2(-18.0, -78.0) * s, Vector2(36.0, 10.0) * s), coat)
	_limb(canvas, o, left_arm * s, left_hand * s, 8.0 * s, body, ink)
	_limb(canvas, o, right_arm * s, right_hand * s, 8.0 * s, body, ink)
	canvas.draw_circle(o + Vector2(0.0, -114.0) * s, 16.0 * s, body)
	canvas.draw_arc(o + Vector2(0.0, -114.0) * s, 16.0 * s, 0.0, TAU, 20, ink, 3.2 * s, true)
	var brim := PackedVector2Array([
		o + Vector2(-22.0, -122.0) * s,
		o + Vector2(22.0, -122.0) * s,
		o + Vector2(16.0, -128.0) * s,
		o + Vector2(-16.0, -128.0) * s,
	])
	canvas.draw_colored_polygon(brim, body)
	_ink_loop(canvas, brim, 2.6 * s)
	canvas.draw_rect(Rect2(o + Vector2(-12.0, -142.0) * s, Vector2(24.0, 16.0) * s), body)
	canvas.draw_rect(Rect2(o + Vector2(-12.0, -142.0) * s, Vector2(24.0, 16.0) * s), ink, false, 2.4 * s)
	canvas.draw_rect(Rect2(o + Vector2(-12.0, -132.0) * s, Vector2(24.0, 5.0) * s), coat)
	canvas.draw_circle(o + Vector2(-5.0, -114.0) * s, 2.2 * s, CREAM)
	canvas.draw_circle(o + Vector2(6.0, -114.0) * s, 2.2 * s, CREAM)
	var muzzle := o + right_hand * s
	var barrel := gun_dir.normalized() * 34.0 * s
	canvas.draw_line(muzzle, muzzle + barrel, ink, 7.0 * s, true)
	canvas.draw_line(muzzle, muzzle + barrel, Color("2A2430"), 3.4 * s, true)
	canvas.draw_circle(muzzle + barrel, 3.2 * s, GOLD)


static func _limb(
	canvas: CanvasItem,
	origin: Vector2,
	from: Vector2,
	to: Vector2,
	width: float,
	fill: Color,
	ink: Color
) -> void:
	canvas.draw_line(origin + from, origin + to, ink, width + 4.0, true)
	canvas.draw_line(origin + from, origin + to, fill, width, true)
	canvas.draw_circle(origin + to, width * 0.62, fill)
	canvas.draw_arc(origin + to, width * 0.62, 0.0, TAU, 12, ink, 2.0, true)


static func _ink_loop(canvas: CanvasItem, poly: PackedVector2Array, width: float) -> void:
	if poly.size() < 2:
		return
	for i in poly.size():
		canvas.draw_line(poly[i], poly[(i + 1) % poly.size()], INK, width, true)
