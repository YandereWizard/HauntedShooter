extends Control
class_name ComicPanelArt

## Procedural comic-vector panel. Draws one intro beat or a lore portrait
## with thick ink, newsprint fills, and halftone shade.

const Ink := preload("res://scripts/comic_codex/comic_codex_ink.gd")
const Catalog := preload("res://scripts/comic_codex/lore_catalog.gd")

enum Mode { INTRO, PORTRAIT }

var mode: Mode = Mode.INTRO
var panel_index := 0
var revealed := true
var portrait_tab := "monsters"
var portrait_id := "regular_zombie"
var portrait_locked := false
var clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(true)


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func show_intro(index: int, is_revealed: bool = true) -> void:
	mode = Mode.INTRO
	panel_index = clampi(index, 0, 3)
	revealed = is_revealed
	queue_redraw()


func show_portrait(tab: String, entry_id: String, locked: bool = false) -> void:
	mode = Mode.PORTRAIT
	portrait_tab = tab
	portrait_id = entry_id
	portrait_locked = locked
	queue_redraw()


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var rect := Rect2(Vector2.ZERO, size)
	if mode == Mode.PORTRAIT:
		_draw_portrait(rect)
		return
	_draw_intro(rect)


func _draw_intro(rect: Rect2) -> void:
	Ink.ink_panel(self, rect.grow(-6.0), Ink.PAPER, 8.0)
	var inner := rect.grow(-14.0)
	if not revealed:
		draw_rect(inner, Ink.PAPER_DEEP, true)
		Ink.halftone(self, inner, Color(0.12, 0.08, 0.06, 0.18), 14.0, 2.4)
		Ink.outlined_text(self, "?", inner.position + Vector2(inner.size.x * 0.46, inner.size.y * 0.58), 64, Ink.MUTED, 8)
		return
	match panel_index:
		0:
			_panel_arrival(inner)
		1:
			_panel_graveyard(inner)
		2:
			_panel_rooftop(inner)
		_:
			_panel_horde(inner)


func _panel_arrival(rect: Rect2) -> void:
	draw_rect(rect, Color("2A2158"), true)
	Ink.halftone(self, Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.55)), Color(0.96, 0.86, 0.55, 0.16), 11.0, 2.0)
	var s := _scale(rect)
	_moon(rect.position + Vector2(rect.size.x * 0.82, rect.size.y * 0.20), 28.0 * s)
	_mansion(rect, rect.position.y + rect.size.y * 0.62)
	_hill(rect, Color("2F4A3A"))
	_gate(rect.position + Vector2(rect.size.x * 0.50, rect.size.y * 0.70), s)
	_hunter(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.78), Color("F08A24"), 1.15 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.80), Color("C45A2A"), 1.10 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.46, rect.size.y * 0.79), Color("1A4FA8"), 1.10 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.81), Color("6E2E9A"), 1.05 * s)
	Ink.caption_box(self, Rect2(rect.position + Vector2(10, 10), Vector2(minf(rect.size.x - 20.0, 300.0), 44.0)), "MEANWHILE, AT MIDNIGHT...")
	Ink.speech_bubble(
		self,
		Rect2(rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.16), Vector2(minf(230.0, rect.size.x * 0.42), 58.0)),
		"That's the house. Nobody blinks.",
		rect.position + Vector2(rect.size.x * 0.24, rect.size.y * 0.58)
	)
	Ink.sfx_burst(self, rect.position + Vector2(rect.size.x * 0.82, rect.size.y * 0.58), "CREAK!", Ink.PUMPKIN, -0.2 + sin(clock * 3.0) * 0.04)


func _panel_graveyard(rect: Rect2) -> void:
	draw_rect(rect, Color("1B2438"), true)
	Ink.halftone(self, rect, Color(0.70, 0.82, 0.90, 0.10), 12.0, 2.1)
	var s := _scale(rect)
	_moon(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.18), 24.0 * s)
	_hill(rect, Color("24382E"))
	_tomb(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.70), 46.0 * s)
	_tomb(rect.position + Vector2(rect.size.x * 0.40, rect.size.y * 0.74), 38.0 * s)
	_tomb(rect.position + Vector2(rect.size.x * 0.62, rect.size.y * 0.68), 52.0 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.78), Color("6FBF4A"), 1.15 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.54, rect.size.y * 0.80), Color("7A8A62"), 1.25 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.74, rect.size.y * 0.76), Color("6FBF4A"), 1.05 * s)
	_fog(rect)
	Ink.caption_box(self, Rect2(rect.position + Vector2(10, 10), Vector2(minf(rect.size.x - 20.0, 280.0), 40.0)), "THE YARD REMEMBERS.")
	Ink.speech_bubble(
		self,
		Rect2(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.16), Vector2(minf(200.0, rect.size.x * 0.40), 52.0)),
		"They heard the gate!",
		rect.position + Vector2(rect.size.x * 0.54, rect.size.y * 0.62)
	)
	Ink.sfx_burst(self, rect.position + Vector2(rect.size.x * 0.84, rect.size.y * 0.30), "GRRRAH!", Ink.CHERRY, 0.16)


func _panel_rooftop(rect: Rect2) -> void:
	draw_rect(rect, Color("241833"), true)
	var s := _scale(rect)
	_moon(rect.position + Vector2(rect.size.x * 0.84, rect.size.y * 0.16), 22.0 * s)
	_mansion(rect, rect.position.y + rect.size.y * 0.58)
	draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y * 0.52, rect.size.x, 18.0 * s), Color("5A3A28"), true)
	draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y * 0.52, rect.size.x, 18.0 * s), Ink.INK, false, 4.0)
	_hunter(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.50), Color("F08A24"), 1.20 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.40, rect.size.y * 0.50), Color("1A4FA8"), 1.15 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.50), Color("F0C975"), 1.15 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.76, rect.size.y * 0.50), Color("3FAE5A"), 1.15 * s)
	_hill(rect, Color("2A4034"))
	Ink.caption_box(self, Rect2(rect.position + Vector2(10, 10), Vector2(minf(rect.size.x - 20.0, 220.0), 40.0)), "HOLD THE RAIL.")
	Ink.speech_bubble(
		self,
		Rect2(rect.position + Vector2(rect.size.x * 0.38, rect.size.y * 0.12), Vector2(minf(210.0, rect.size.x * 0.42), 52.0)),
		"Lanterns up. Here they come!",
		rect.position + Vector2(rect.size.x * 0.62, rect.size.y * 0.36)
	)
	Ink.sfx_burst(self, rect.position + Vector2(rect.size.x * 0.86, rect.size.y * 0.78), "KA-CHAK!", Ink.GOLD, -0.12)


func _panel_horde(rect: Rect2) -> void:
	draw_rect(rect, Color("1A1430"), true)
	Ink.halftone(self, Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.45)), Color(0.90, 0.30, 0.22, 0.12), 10.0, 2.0)
	var s := _scale(rect)
	_moon(rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.16), 20.0 * s)
	_mansion(rect, rect.position.y + rect.size.y * 0.42)
	_hill(rect, Color("2F4A3A"))
	_zombie(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.78), Color("6FBF4A"), 1.00 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.82), Color("E8D7A8"), 1.05 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.48, rect.size.y * 0.76), Color("7A8A62"), 1.20 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.64, rect.size.y * 0.84), Color("F08A24"), 1.15 * s)
	_zombie(rect.position + Vector2(rect.size.x * 0.80, rect.size.y * 0.78), Color("6FBF4A"), 1.00 * s)
	_hunter(rect.position + Vector2(rect.size.x * 0.50, rect.size.y * 0.40), Color("F08A24"), 1.05 * s)
	_muzzle(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.42))
	Ink.caption_box(self, Rect2(rect.position + Vector2(10, 10), Vector2(minf(rect.size.x - 20.0, 300.0), 40.0)), "HOLD THE ROOF UNTIL DAWN.")
	Ink.sfx_burst(self, rect.position + Vector2(rect.size.x * 0.82, rect.size.y * 0.28), "BLAM!", Ink.CHERRY, 0.22)
	Ink.sfx_burst(self, rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.30), "POW!", Ink.GOLD, -0.28)


func _draw_portrait(rect: Rect2) -> void:
	var row := Catalog.entry(portrait_tab, portrait_id)
	var fill: Color = Ink.LOCKED if portrait_locked else Color(row.get("fill", Ink.PAPER_DEEP))
	var accent: Color = Ink.MUTED if portrait_locked else Color(row.get("accent", Ink.INK))
	Ink.ink_panel(self, rect.grow(-4.0), fill, 6.0)
	var inner := rect.grow(-12.0)
	Ink.halftone(self, inner, Color(accent.r, accent.g, accent.b, 0.28), 10.0, 2.0)
	if portrait_locked:
		Ink.outlined_text(self, "???", inner.position + Vector2(inner.size.x * 0.32, inner.size.y * 0.58), 36, Ink.CREAM, 8)
		return
	match portrait_tab:
		"hunters":
			var hunter_scale := clampf(inner.size.y / 92.0, 0.72, 1.45)
			_hunter(inner.position + Vector2(inner.size.x * 0.50, inner.size.y * 0.92), fill.lightened(0.15), hunter_scale)
		"maps":
			_map_icon(inner, portrait_id, accent)
		_:
			_monster_icon(inner, portrait_id, accent)


func _monster_icon(rect: Rect2, monster_id: String, accent: Color) -> void:
	var origin := rect.position + Vector2(rect.size.x * 0.50, rect.size.y * 0.92)
	var fit := clampf(rect.size.y / 110.0, 0.70, 1.35)
	match monster_id:
		"fast_skeleton":
			_zombie(origin, Color("E8D7A8"), 1.05 * fit)
		"heavy_zombie":
			_zombie(origin, Color("7A8A62"), 1.15 * fit)
		"crawler":
			_zombie(origin + Vector2(0, 6), Color("C47A3A"), 0.78 * fit)
		"ghoul":
			_zombie(origin, Color("8A5A9A"), 1.00 * fit)
		"rindwalker":
			draw_circle(origin + Vector2(0, -28.0 * fit), 26.0 * fit, Color("F08A24"))
			draw_arc(origin + Vector2(0, -28.0 * fit), 26.0 * fit, 0.0, TAU, 28, Ink.INK, 5.0, true)
			draw_circle(origin + Vector2(-8.0 * fit, -32.0 * fit), 4.0 * fit, Ink.INK)
			draw_circle(origin + Vector2(8.0 * fit, -32.0 * fit), 4.0 * fit, Ink.INK)
			draw_rect(Rect2(origin + Vector2(-7.0 * fit, -20.0 * fit), Vector2(14.0 * fit, 7.0 * fit)), Color("3FAE5A"), true)
		"banshee":
			draw_circle(origin + Vector2(0, -40.0 * fit), 20.0 * fit, Color("D7F4FF"))
			draw_arc(origin + Vector2(0, -40.0 * fit), 20.0 * fit, 0.0, TAU, 24, Ink.INK, 4.0, true)
			var gown := PackedVector2Array([
				origin + Vector2(-22.0 * fit, -24.0 * fit),
				origin + Vector2(22.0 * fit, -24.0 * fit),
				origin + Vector2(14.0 * fit, 4.0 * fit),
				origin + Vector2(-14.0 * fit, 4.0 * fit),
			])
			draw_colored_polygon(gown, Color("9AD7E8"))
			_ink_poly(gown)
		"troll":
			_zombie(origin, Color("5A8A4A"), 1.22 * fit)
		"coffin_bearer":
			_zombie(origin + Vector2(-10, 0), Color("6A4A32"), 1.00 * fit)
			draw_rect(Rect2(origin + Vector2(8, -48.0 * fit), Vector2(24.0 * fit, 42.0 * fit)), Color("8A6238"), true)
			draw_rect(Rect2(origin + Vector2(8, -48.0 * fit), Vector2(24.0 * fit, 42.0 * fit)), Ink.INK, false, 4.0)
		"grave_brute":
			_zombie(origin, Color("8A6A3A"), 1.12 * fit)
			draw_line(origin + Vector2(18.0 * fit, -42.0 * fit), origin + Vector2(32.0 * fit, -6.0 * fit), Ink.INK, 6.0, true)
		"grave_colossus":
			_zombie(origin, Color("5A4A6A"), 1.28 * fit)
		"choirless_bishop":
			draw_circle(origin + Vector2(0, -52.0 * fit), 16.0 * fit, Color("F3D2A8"))
			draw_arc(origin + Vector2(0, -52.0 * fit), 16.0 * fit, 0.0, TAU, 22, Ink.INK, 4.0, true)
			var robe := PackedVector2Array([
				origin + Vector2(-24.0 * fit, -38.0 * fit),
				origin + Vector2(24.0 * fit, -38.0 * fit),
				origin + Vector2(28.0 * fit, 4.0 * fit),
				origin + Vector2(-28.0 * fit, 4.0 * fit),
			])
			draw_colored_polygon(robe, Color("C9B48A"))
			_ink_poly(robe)
			draw_rect(Rect2(origin + Vector2(-7.0 * fit, -70.0 * fit), Vector2(14.0 * fit, 14.0 * fit)), Color("5A2A8C"), true)
		_:
			_zombie(origin, Color("6FBF4A"), 1.08 * fit)
	draw_circle(rect.position + Vector2(16, 16), 7.0, accent)


func _map_icon(rect: Rect2, map_id: String, accent: Color) -> void:
	_moon(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.22), 14.0)
	match map_id:
		"cemetery":
			_tomb(rect.position + Vector2(rect.size.x * 0.28, rect.size.y * 0.78), 36.0)
			_tomb(rect.position + Vector2(rect.size.x * 0.48, rect.size.y * 0.80), 30.0)
			var chapel := Rect2(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.42), Vector2(minf(48.0, rect.size.x * 0.28), minf(58.0, rect.size.y * 0.38)))
			draw_rect(chapel, Color("8A8478"), true)
			draw_rect(chapel, Ink.INK, false, 4.0)
		"orchard":
			_tree(rect.position + Vector2(rect.size.x * 0.26, rect.size.y * 0.78))
			_tree(rect.position + Vector2(rect.size.x * 0.74, rect.size.y * 0.80))
			var mill := Rect2(rect.position + Vector2(rect.size.x * 0.38, rect.size.y * 0.50), Vector2(minf(64.0, rect.size.x * 0.32), minf(46.0, rect.size.y * 0.30)))
			draw_rect(mill, Color("8A5A32"), true)
			draw_rect(mill, Ink.INK, false, 4.0)
		_:
			_mansion(rect, rect.position.y + rect.size.y * 0.70)
	draw_circle(rect.position + Vector2(16, 16), 7.0, accent)


func _moon(center: Vector2, radius: float) -> void:
	draw_circle(center, radius + 4.0, Ink.INK)
	draw_circle(center, radius, Color("F5C542"))
	draw_circle(center + Vector2(radius * 0.28, -radius * 0.12), radius * 0.72, Color("2A2158"))


func _mansion(rect: Rect2, base_y: float) -> void:
	var body := Rect2(rect.position.x + rect.size.x * 0.28, base_y - rect.size.y * 0.34, rect.size.x * 0.44, rect.size.y * 0.34)
	draw_rect(body.grow(4.0), Ink.INK, true)
	draw_rect(body, Color("6A4A58"), true)
	var roof := PackedVector2Array([
		Vector2(body.position.x - 10.0, body.position.y),
		Vector2(body.position.x + body.size.x * 0.5, body.position.y - rect.size.y * 0.16),
		Vector2(body.end.x + 10.0, body.position.y),
	])
	draw_colored_polygon(roof, Color("3A2438"))
	_ink_poly(roof)
	for i in 3:
		var win := Rect2(body.position + Vector2(16.0 + float(i) * (body.size.x / 3.2), 16.0), Vector2(18, 22))
		draw_rect(win, Color("F5C542"), true)
		draw_rect(win, Ink.INK, false, 3.0)


func _hill(rect: Rect2, fill: Color) -> void:
	var hill := PackedVector2Array([
		Vector2(rect.position.x, rect.end.y),
		Vector2(rect.position.x, rect.position.y + rect.size.y * 0.72),
		Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.62),
		Vector2(rect.end.x, rect.position.y + rect.size.y * 0.74),
		Vector2(rect.end.x, rect.end.y),
	])
	draw_colored_polygon(hill, fill)
	draw_polyline(hill, Ink.INK, 4.0, true)


func _scale(rect: Rect2) -> float:
	return clampf(rect.size.y / 260.0, 0.85, 1.85)


func _gate(origin: Vector2, scale: float = 1.0) -> void:
	var s := scale
	draw_line(origin + Vector2(-36.0 * s, 0), origin + Vector2(-36.0 * s, -48.0 * s), Ink.INK, 5.0, true)
	draw_line(origin + Vector2(36.0 * s, 0), origin + Vector2(36.0 * s, -48.0 * s), Ink.INK, 5.0, true)
	draw_line(origin + Vector2(-36.0 * s, -48.0 * s), origin + Vector2(36.0 * s, -48.0 * s), Ink.INK, 5.0, true)
	for i in 5:
		var x := (-28.0 + float(i) * 14.0) * s
		draw_line(origin + Vector2(x, 0), origin + Vector2(x, -44.0 * s), Color("C9B48A"), 3.0, true)


func _tomb(origin: Vector2, height: float) -> void:
	var stone := Rect2(origin + Vector2(-14, -height), Vector2(28, height))
	draw_rect(stone.grow(3.0), Ink.INK, true)
	draw_rect(stone, Color("C9B48A"), true)
	draw_circle(origin + Vector2(0, -height), 14.0, Color("C9B48A"))
	draw_arc(origin + Vector2(0, -height), 14.0, PI, TAU, 16, Ink.INK, 3.0, true)


func _tree(origin: Vector2) -> void:
	draw_line(origin, origin + Vector2(0, -36), Ink.INK, 7.0, true)
	draw_circle(origin + Vector2(0, -44), 16.0, Color("6A3A28"))
	draw_arc(origin + Vector2(0, -44), 16.0, 0.0, TAU, 20, Ink.INK, 4.0, true)


func _hunter(origin: Vector2, coat: Color, scale: float) -> void:
	var s := scale
	draw_circle(origin + Vector2(0, -40.0 * s), 13.0 * s, Color("F3D2A8"))
	draw_arc(origin + Vector2(0, -40.0 * s), 13.0 * s, 0.0, TAU, 18, Ink.INK, 3.0, true)
	draw_circle(origin + Vector2(-4.0 * s, -41.0 * s), 2.0 * s, Ink.INK)
	draw_circle(origin + Vector2(4.5 * s, -41.0 * s), 2.0 * s, Ink.INK)
	draw_rect(Rect2(origin + Vector2(-14.0 * s, -54.0 * s), Vector2(28.0 * s, 8.0 * s)), coat.darkened(0.2), true)
	draw_rect(Rect2(origin + Vector2(-14.0 * s, -54.0 * s), Vector2(28.0 * s, 8.0 * s)), Ink.INK, false, 2.5)
	var body := Rect2(origin + Vector2(-14.0 * s, -28.0 * s), Vector2(28.0 * s, 30.0 * s))
	draw_rect(body.grow(2.0), Ink.INK, true)
	draw_rect(body, coat, true)
	Ink.halftone(self, body.grow(-3.0), Color(0.10, 0.06, 0.04, 0.18), 7.0, 1.3)
	draw_line(origin + Vector2(-8.0 * s, 2.0 * s), origin + Vector2(-11.0 * s, 18.0 * s), Ink.INK, 4.0, true)
	draw_line(origin + Vector2(8.0 * s, 2.0 * s), origin + Vector2(11.0 * s, 18.0 * s), Ink.INK, 4.0, true)
	draw_line(origin + Vector2(12.0 * s, -18.0 * s), origin + Vector2(30.0 * s, -14.0 * s), Ink.INK, 4.0, true)
	draw_rect(Rect2(origin + Vector2(26.0 * s, -18.0 * s), Vector2(10.0 * s, 5.0 * s)), Color("C9B48A"), true)


func _zombie(origin: Vector2, skin: Color, scale: float) -> void:
	var s := scale
	draw_circle(origin + Vector2(0, -36.0 * s), 14.0 * s, skin)
	draw_arc(origin + Vector2(0, -36.0 * s), 14.0 * s, 0.0, TAU, 18, Ink.INK, 3.0, true)
	draw_circle(origin + Vector2(-4.5 * s, -38.0 * s), 2.4 * s, Ink.INK)
	draw_circle(origin + Vector2(5.0 * s, -38.0 * s), 2.4 * s, Ink.INK)
	draw_line(origin + Vector2(-5.0 * s, -30.0 * s), origin + Vector2(6.0 * s, -29.0 * s), Ink.INK, 2.0, true)
	var body := Rect2(origin + Vector2(-15.0 * s, -22.0 * s), Vector2(30.0 * s, 26.0 * s))
	draw_rect(body.grow(2.0), Ink.INK, true)
	draw_rect(body, skin.darkened(0.18), true)
	Ink.halftone(self, body.grow(-3.0), Color(0.10, 0.06, 0.04, 0.16), 7.0, 1.3)
	draw_line(origin + Vector2(-16.0 * s, -16.0 * s), origin + Vector2(-28.0 * s, -2.0 * s), Ink.INK, 4.0, true)
	draw_line(origin + Vector2(16.0 * s, -16.0 * s), origin + Vector2(30.0 * s, -6.0 * s), Ink.INK, 4.0, true)


func _fog(rect: Rect2) -> void:
	for i in 4:
		var y := rect.position.y + rect.size.y * (0.58 + float(i) * 0.08)
		draw_rect(Rect2(rect.position.x, y, rect.size.x, 16.0), Color(0.82, 0.88, 0.92, 0.16), true)


func _muzzle(origin: Vector2) -> void:
	Ink.starburst(self, origin, 16.0, 8.0, 7, Color("F5C542"), clock * 2.0)


func _ink_poly(poly: PackedVector2Array) -> void:
	if poly.size() < 2:
		return
	for i in poly.size():
		draw_line(poly[i], poly[(i + 1) % poly.size()], Ink.INK, 4.0, true)
