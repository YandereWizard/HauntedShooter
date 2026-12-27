extends RefCounted
class_name ComicCoverRaster

## Software comic-cover painter. Headless Godot cannot read a Viewport
## texture, so SNAP COVER and the QA suite rasterize the issue here.

const Ink := preload("res://scripts/photomode/comic_cover_ink.gd")

const COVER_SIZE := Vector2i(900, 1200)
const ART_TOP := 168
const ART_BOTTOM := 1048

var _font: Font
var _ts: TextServer
var _font_rid: RID
var _sprites: Dictionary = {}
var _glyph_atlases: Dictionary = {}


func _init() -> void:
	_font = ThemeDB.fallback_font
	_ts = TextServerManager.get_primary_interface()
	if _font != null and _font.get_rids().size() > 0:
		_font_rid = _font.get_rids()[0]
	_glyph_atlases = {}
	_load_sprite("player", "res://assets/art/characters/player_shoot.png")
	_load_sprite("zombie", "res://assets/art/characters/zombie_walk_a.png")
	_load_sprite("skeleton", "res://assets/art/characters/skeleton_walk_a.png")
	_load_sprite("pumpkin", "res://assets/art/characters/pumpkin_idle.png")


func render(state: Dictionary) -> Image:
	var img := Image.create(COVER_SIZE.x, COVER_SIZE.y, false, Image.FORMAT_RGBA8)
	var pal: Dictionary = Ink.palette(str(state.get("filter", "CLASSIC PULP")))
	img.fill(pal["paper"])
	_paint_art(img, pal)
	_paint_halftone(img, pal, str(state.get("filter", "CLASSIC PULP")))
	_paint_masthead(img, pal, state)
	_paint_corner(img, pal, state)
	_paint_stamp(img, pal, state)
	_paint_tagline(img, pal, state)
	_paint_stickers(img, pal, state)
	_paint_frame(img, pal, str(state.get("filter", "CLASSIC PULP")))
	return img


func _load_sprite(key: String, path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var image := tex.get_image()
	if image == null:
		return
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	_sprites[key] = _crop_opaque(image)


func _paint_art(img: Image, pal: Dictionary) -> void:
	var art := Rect2i(28, ART_TOP, COVER_SIZE.x - 56, ART_BOTTOM - ART_TOP)
	_vgradient(img, art, pal["sky_top"], pal["sky_bot"])
	_circle(img, Vector2(690, 280), 78.0, pal["moon"])
	_circle(img, Vector2(668, 262), 10.0, pal["sky_top"].darkened(0.15))
	_circle(img, Vector2(712, 262), 10.0, pal["sky_top"].darkened(0.15))
	_circle(img, Vector2(690, 292), 16.0, pal["accent"])
	_hill(img, pal)
	_house(img, pal)
	_blit_sprite(img, "pumpkin", Vector2(150, 900), 0.28)
	_blit_sprite(img, "pumpkin", Vector2(760, 930), 0.22)
	_blit_sprite(img, "zombie", Vector2(250, 900), 0.32)
	_blit_sprite(img, "skeleton", Vector2(640, 890), 0.30)
	_blit_sprite(img, "player", Vector2(450, 620), 0.48)
	_ghost(img, Vector2(180, 360), pal)
	_bat(img, Vector2(320, 250), pal["ink"])
	_bat(img, Vector2(390, 220), pal["ink"])
	_bat(img, Vector2(510, 270), pal["ink"])


func _hill(img: Image, pal: Dictionary) -> void:
	var pts := PackedVector2Array([
		Vector2(28, 900),
		Vector2(180, 820),
		Vector2(340, 860),
		Vector2(520, 790),
		Vector2(700, 850),
		Vector2(872, 800),
		Vector2(872, ART_BOTTOM),
		Vector2(28, ART_BOTTOM),
	])
	_fill_poly(img, pts, pal["hill"])
	_fill_poly(img, PackedVector2Array([
		Vector2(28, 980),
		Vector2(220, 940),
		Vector2(480, 990),
		Vector2(760, 930),
		Vector2(872, 970),
		Vector2(872, ART_BOTTOM),
		Vector2(28, ART_BOTTOM),
	]), pal["hill"].darkened(0.18))


func _house(img: Image, pal: Dictionary) -> void:
	var ink: Color = pal["ink"]
	_fill_rect(img, Rect2i(318, 500, 264, 250), pal["house"])
	_fill_poly(img, PackedVector2Array([
		Vector2(300, 510), Vector2(450, 390), Vector2(600, 510),
	]), pal["house"])
	_fill_rect(img, Rect2i(430, 620, 48, 130), pal["paper_deep"])
	_fill_rect(img, Rect2i(348, 540, 42, 50), pal["window"])
	_fill_rect(img, Rect2i(510, 540, 42, 50), pal["window"])
	_fill_rect(img, Rect2i(348, 620, 42, 50), pal["window"])
	_fill_rect(img, Rect2i(510, 620, 42, 50), pal["window"])
	_fill_rect(img, Rect2i(392, 430, 28, 36), pal["window"])
	_stroke_rect(img, Rect2i(318, 500, 264, 250), ink, 6)
	_line(img, Vector2(300, 510), Vector2(450, 390), ink, 6)
	_line(img, Vector2(450, 390), Vector2(600, 510), ink, 6)
	_fill_rect(img, Rect2i(548, 360, 28, 70), pal["house"])
	_stroke_rect(img, Rect2i(548, 360, 28, 70), ink, 4)
	# Fence posts along the yard.
	for x in range(80, 840, 46):
		_fill_rect(img, Rect2i(x, 868, 8, 46), ink)
	_fill_rect(img, Rect2i(80, 878, 760, 6), ink)


func _ghost(img: Image, at: Vector2, pal: Dictionary) -> void:
	_circle(img, at, 34.0, Ink.GHOST)
	_fill_rect(img, Rect2i(int(at.x - 34), int(at.y), 68, 40), Ink.GHOST)
	_circle(img, Vector2(at.x - 18, at.y + 40), 16.0, Ink.GHOST)
	_circle(img, Vector2(at.x + 18, at.y + 40), 16.0, Ink.GHOST)
	_circle(img, at + Vector2(-12, -4), 6.0, pal["ink"])
	_circle(img, at + Vector2(12, -4), 6.0, pal["ink"])
	_circle(img, at + Vector2(0, 12), 7.0, pal["accent"])


func _bat(img: Image, at: Vector2, ink: Color) -> void:
	_fill_poly(img, PackedVector2Array([
		at + Vector2(-28, 4), at + Vector2(-10, -8), at, at + Vector2(10, -8), at + Vector2(28, 4),
		at + Vector2(8, 2), at + Vector2(0, 10), at + Vector2(-8, 2),
	]), ink)


func _paint_halftone(img: Image, pal: Dictionary, filter_name: String) -> void:
	if filter_name == "CLEAN":
		return
	var dot: Color = pal["halftone"]
	var step := 14 if filter_name != "NEON HORROR" else 12
	var radius := 2.4 if filter_name != "MIDNIGHT INK" else 1.8
	for y in range(ART_TOP + 8, ART_BOTTOM - 8, step):
		var row := int((y - ART_TOP) / step)
		var ox := 0 if row % 2 == 0 else int(step / 2)
		for x in range(36 + ox, COVER_SIZE.x - 36, step):
			_circle(img, Vector2(x, y), radius, dot)


func _paint_masthead(img: Image, pal: Dictionary, state: Dictionary) -> void:
	_fill_rect(img, Rect2i(18, 18, COVER_SIZE.x - 36, 142), pal["masthead"])
	_stroke_rect(img, Rect2i(18, 18, COVER_SIZE.x - 36, 142), pal["ink"], 8)
	_fill_rect(img, Rect2i(28, 128, COVER_SIZE.x - 56, 22), pal["banner"])
	var title := str(state.get("masthead", Ink.MASTHEADS[0]))
	var size := 46 if title.length() <= 16 else 30
	_text_centered(img, title, Vector2(500, 78), size, pal["masthead_text"], pal["ink"], 6)
	_text_centered(img, "A HAUNTED HILL PICTURE MAGAZINE", Vector2(500, 142), 16, pal["ink"], pal["banner"], 0)


func _paint_corner(img: Image, pal: Dictionary, state: Dictionary) -> void:
	var box := Rect2i(28, 28, 168, 92)
	_fill_rect(img, box, pal["banner"])
	_stroke_rect(img, box, pal["ink"], 6)
	var issue := int(state.get("issue", 13))
	var price := str(state.get("price", "15¢"))
	var month := str(state.get("month", "OCT"))
	_text_centered(img, "ISSUE #%d" % issue, Vector2(112, 52), 20, pal["ink"], pal["banner"], 0)
	_text_centered(img, "%s · %s" % [price, month], Vector2(112, 82), 20, pal["ink"], pal["banner"], 0)


func _paint_stamp(img: Image, pal: Dictionary, state: Dictionary) -> void:
	var center := Vector2(808, 88)
	_circle(img, center, 54.0, pal["accent"])
	_circle(img, center, 46.0, pal["paper"])
	_ring(img, center, 54.0, pal["ink"], 5)
	_ring(img, center, 46.0, pal["ink"], 3)
	_text_centered(img, "APPROVED", Vector2(center.x, center.y - 16), 12, pal["ink"], pal["paper"], 0)
	_text_centered(img, "GHOST", Vector2(center.x, center.y + 0), 12, pal["ink"], pal["paper"], 0)
	_text_centered(img, "COUNCIL", Vector2(center.x, center.y + 16), 12, pal["ink"], pal["paper"], 0)


func _paint_tagline(img: Image, pal: Dictionary, state: Dictionary) -> void:
	_fill_rect(img, Rect2i(18, 1056, COVER_SIZE.x - 36, 126), pal["banner"])
	_stroke_rect(img, Rect2i(18, 1056, COVER_SIZE.x - 36, 126), pal["ink"], 8)
	_text_centered(img, "THEY CAME UP THE HILL!", Vector2(COVER_SIZE.x * 0.5, 1104), 36, pal["tag"], pal["banner"], 3)
	_text_centered(img, "HOLD THE ROOF  ·  KEEP THE HOUSE STANDING", Vector2(COVER_SIZE.x * 0.5, 1150), 18, pal["ink"], pal["banner"], 0)


func _paint_stickers(img: Image, pal: Dictionary, state: Dictionary) -> void:
	var stickers: Array = state.get("stickers", [])
	for item in stickers:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var word := str(item.get("text", "KRAK!"))
		var pos := Vector2(float(item.get("x", 450)), float(item.get("y", 640)))
		var rot := float(item.get("rotation", 0.0))
		var scale := float(item.get("scale", 1.0))
		_burst(img, pos, 78.0 * scale, rot, Ink.sticker_fill(word), pal["ink"])
		_text_centered_rotated(img, word, pos, int(26.0 * scale), pal["ink"], Ink.sticker_fill(word), 0, rot)


func _paint_frame(img: Image, pal: Dictionary, filter_name: String) -> void:
	var ink: Color = pal["frame"]
	_stroke_rect(img, Rect2i(8, 8, COVER_SIZE.x - 16, COVER_SIZE.y - 16), ink, 14)
	_stroke_rect(img, Rect2i(22, 22, COVER_SIZE.x - 44, COVER_SIZE.y - 44), pal["banner"] if filter_name != "CLEAN" else ink, 4)
	# Corner ticks, like a printed comic plate.
	for corner in [Vector2(28, 28), Vector2(872, 28), Vector2(28, 1172), Vector2(872, 1172)]:
		_circle(img, corner, 8.0, pal["accent"])
		_ring(img, corner, 8.0, ink, 3)


func _burst(img: Image, center: Vector2, radius: float, rotation: float, fill: Color, ink: Color) -> void:
	var pts := Ink.burst_points(Vector2.ZERO, radius, 12, 0.62)
	var rotated := PackedVector2Array()
	for p in pts:
		rotated.append(center + p.rotated(rotation))
	_fill_poly(img, rotated, fill)
	for i in rotated.size():
		_line(img, rotated[i], rotated[(i + 1) % rotated.size()], ink, 5)


func _blit_sprite(img: Image, key: String, feet: Vector2, scale: float) -> void:
	if not _sprites.has(key):
		_silhouette_fallback(img, key, feet, scale)
		return
	var src: Image = _sprites[key]
	var w := maxi(1, int(round(float(src.get_width()) * scale)))
	var h := maxi(1, int(round(float(src.get_height()) * scale)))
	var scaled := src.duplicate()
	scaled.resize(w, h, Image.INTERPOLATE_NEAREST)
	var dest := Vector2i(int(feet.x - w * 0.5), int(feet.y - h))
	img.blend_rect(scaled, Rect2i(0, 0, w, h), dest)


func _silhouette_fallback(img: Image, key: String, feet: Vector2, scale: float) -> void:
	var ink := Ink.INK
	match key:
		"player":
			_circle(img, feet + Vector2(0, -70 * scale), 16.0 * scale, ink)
			_fill_rect(img, Rect2i(int(feet.x - 14 * scale), int(feet.y - 58 * scale), int(28 * scale), int(40 * scale)), ink)
		"pumpkin":
			_circle(img, feet + Vector2(0, -18 * scale), 20.0 * scale, Ink.PUMPKIN)
		_:
			_circle(img, feet + Vector2(0, -48 * scale), 14.0 * scale, ink)
			_fill_rect(img, Rect2i(int(feet.x - 12 * scale), int(feet.y - 40 * scale), int(24 * scale), int(36 * scale)), ink)


func _text_centered(img: Image, text: String, center: Vector2, size: int, fill: Color, outline: Color, outline_px: int) -> void:
	_text_centered_rotated(img, text, center, size, fill, outline, outline_px, 0.0)


func _text_centered_rotated(img: Image, text: String, center: Vector2, size: int, fill: Color, outline: Color, outline_px: int, rotation: float) -> void:
	if text.is_empty() or _ts == null or not _font_rid.is_valid():
		return
	var width := _text_width(text, size)
	var ascent := _ts.font_get_ascent(_font_rid, size)
	var origin := Vector2(-width * 0.5, ascent * 0.35)
	if outline_px > 0:
		for ox in range(-outline_px, outline_px + 1, outline_px):
			for oy in range(-outline_px, outline_px + 1, outline_px):
				if ox == 0 and oy == 0:
					continue
				_draw_text(img, text, center, origin + Vector2(ox, oy), size, outline, rotation)
	_draw_text(img, text, center, origin, size, fill, rotation)


func _text_width(text: String, size: int) -> float:
	var width := 0.0
	for i in text.length():
		var glyph := _ts.font_get_glyph_index(_font_rid, size, text.unicode_at(i), 0)
		width += _ts.font_get_glyph_advance(_font_rid, size, glyph).x
	return width


func _draw_text(img: Image, text: String, center: Vector2, origin: Vector2, size: int, color: Color, rotation: float) -> void:
	var pen := origin
	var glyph_size := Vector2i(size, 0)
	for i in text.length():
		var glyph := _ts.font_get_glyph_index(_font_rid, size, text.unicode_at(i), 0)
		_ts.font_render_glyph(_font_rid, glyph_size, glyph)
		var tex_rid: RID = _ts.font_get_glyph_texture_rid(_font_rid, glyph_size, glyph)
		var uv: Rect2 = _ts.font_get_glyph_uv_rect(_font_rid, glyph_size, glyph)
		var offset: Vector2 = _ts.font_get_glyph_offset(_font_rid, glyph_size, glyph)
		if tex_rid.is_valid() and uv.size.x > 0.0 and uv.size.y > 0.0:
			var atlas := _atlas_image(tex_rid)
			if atlas != null:
				_blit_glyph(img, atlas, uv, center, pen + offset, color, rotation)
		pen.x += _ts.font_get_glyph_advance(_font_rid, size, glyph).x


func _atlas_image(tex_rid: RID) -> Image:
	var key := str(tex_rid)
	if _glyph_atlases.has(key):
		return _glyph_atlases[key]
	var atlas: Image = RenderingServer.texture_2d_get(tex_rid)
	_glyph_atlases[key] = atlas
	return atlas


func _crop_opaque(image: Image) -> Image:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := 0
	var max_y := 0
	var found := false
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.08:
				found = true
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if not found:
		return image
	return image.get_region(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))


func _blit_glyph(dst: Image, atlas: Image, uv: Rect2, center: Vector2, local: Vector2, color: Color, rotation: float) -> void:
	var w := int(uv.size.x)
	var h := int(uv.size.y)
	for y in h:
		for x in w:
			var sample := atlas.get_pixel(int(uv.position.x) + x, int(uv.position.y) + y)
			var alpha := sample.a
			if alpha <= 0.02:
				alpha = sample.r
			if alpha <= 0.02:
				continue
			var local_px := local + Vector2(x, y)
			var world := center + local_px.rotated(rotation)
			_blend(dst, int(round(world.x)), int(round(world.y)), Color(color.r, color.g, color.b, color.a * alpha))


func _vgradient(img: Image, rect: Rect2i, top: Color, bot: Color) -> void:
	for y in rect.size.y:
		var t := float(y) / float(maxi(rect.size.y - 1, 1))
		var color := top.lerp(bot, t)
		_fill_rect(img, Rect2i(rect.position.x, rect.position.y + y, rect.size.x, 1), color)


func _fill_rect(img: Image, rect: Rect2i, color: Color) -> void:
	var clipped := rect.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	img.fill_rect(clipped, color)


func _stroke_rect(img: Image, rect: Rect2i, color: Color, thickness: int) -> void:
	_fill_rect(img, Rect2i(rect.position.x, rect.position.y, rect.size.x, thickness), color)
	_fill_rect(img, Rect2i(rect.position.x, rect.position.y + rect.size.y - thickness, rect.size.x, thickness), color)
	_fill_rect(img, Rect2i(rect.position.x, rect.position.y, thickness, rect.size.y), color)
	_fill_rect(img, Rect2i(rect.position.x + rect.size.x - thickness, rect.position.y, thickness, rect.size.y), color)


func _circle(img: Image, center: Vector2, radius: float, color: Color) -> void:
	var r := int(ceil(radius))
	var r2 := radius * radius
	for y in range(int(center.y) - r, int(center.y) + r + 1):
		for x in range(int(center.x) - r, int(center.x) + r + 1):
			var dx := float(x) + 0.5 - center.x
			var dy := float(y) + 0.5 - center.y
			if dx * dx + dy * dy <= r2:
				_blend(img, x, y, color)


func _ring(img: Image, center: Vector2, radius: float, color: Color, thickness: int) -> void:
	var outer := radius
	var inner := maxf(radius - float(thickness), 0.0)
	var r := int(ceil(outer))
	var o2 := outer * outer
	var i2 := inner * inner
	for y in range(int(center.y) - r, int(center.y) + r + 1):
		for x in range(int(center.x) - r, int(center.x) + r + 1):
			var dx := float(x) + 0.5 - center.x
			var dy := float(y) + 0.5 - center.y
			var d2 := dx * dx + dy * dy
			if d2 <= o2 and d2 >= i2:
				_blend(img, x, y, color)


func _line(img: Image, a: Vector2, b: Vector2, color: Color, thickness: int) -> void:
	var steps := int(ceil(a.distance_to(b)))
	steps = maxi(steps, 1)
	for i in steps + 1:
		var p := a.lerp(b, float(i) / float(steps))
		_circle(img, p, float(thickness) * 0.5, color)


func _fill_poly(img: Image, points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3:
		return
	var min_y := points[0].y
	var max_y := points[0].y
	for p in points:
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	var y0 := maxi(int(floor(min_y)), 0)
	var y1 := mini(int(ceil(max_y)), img.get_height() - 1)
	for y in range(y0, y1 + 1):
		var scan := float(y) + 0.5
		var xs: Array[float] = []
		for i in points.size():
			var a: Vector2 = points[i]
			var b: Vector2 = points[(i + 1) % points.size()]
			if (a.y <= scan and b.y > scan) or (b.y <= scan and a.y > scan):
				var t := (scan - a.y) / (b.y - a.y)
				xs.append(a.x + t * (b.x - a.x))
		xs.sort()
		var i := 0
		while i + 1 < xs.size():
			var x_start := maxi(int(ceil(xs[i])), 0)
			var x_end := mini(int(floor(xs[i + 1])), img.get_width() - 1)
			for x in range(x_start, x_end + 1):
				_blend(img, x, y, color)
			i += 2


func _blend(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if color.a >= 0.999:
		img.set_pixel(x, y, color)
		return
	if color.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := color.a + dst.a * (1.0 - color.a)
	if out_a <= 0.0:
		return
	var blended := Color(
		(color.r * color.a + dst.r * dst.a * (1.0 - color.a)) / out_a,
		(color.g * color.a + dst.g * dst.a * (1.0 - color.a)) / out_a,
		(color.b * color.a + dst.b * dst.a * (1.0 - color.a)) / out_a,
		out_a
	)
	img.set_pixel(x, y, blended)
