extends Control
class_name ComicCoverFrame

## Live comic-book cover. Draws the illustrated hill, masthead, corner box,
## Ghost Council stamp, filter overlay, and placeable SFX stickers.

signal sticker_picked(index: int)
signal cover_clicked(local_pos: Vector2)

const Ink := preload("res://scripts/photomode/comic_cover_ink.gd")
const Raster := preload("res://scripts/photomode/comic_cover_raster.gd")

var controller: ComicCoverController
var _player: Texture2D
var _zombie: Texture2D
var _skeleton: Texture2D
var _pumpkin: Texture2D
var _crops: Dictionary = {}
var _dragging := false
var _drag_index := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(450, 600)
	_player = _load_tex("res://assets/art/characters/player_shoot.png")
	_zombie = _load_tex("res://assets/art/characters/zombie_walk_a.png")
	_skeleton = _load_tex("res://assets/art/characters/skeleton_walk_a.png")
	_pumpkin = _load_tex("res://assets/art/characters/pumpkin_idle.png")
	_crops["player"] = _opaque_rect(_player)
	_crops["zombie"] = _opaque_rect(_zombie)
	_crops["skeleton"] = _opaque_rect(_skeleton)
	_crops["pumpkin"] = _opaque_rect(_pumpkin)
	set_process(true)


func bind(cover: ComicCoverController) -> void:
	controller = cover
	if controller != null:
		if not controller.masthead_changed.is_connected(_refresh):
			controller.masthead_changed.connect(_refresh)
		if not controller.filter_changed.is_connected(_refresh):
			controller.filter_changed.connect(_refresh)
		if not controller.stickers_changed.is_connected(_refresh):
			controller.stickers_changed.connect(_refresh)
	queue_redraw()


func _refresh(_unused: Variant = null) -> void:
	queue_redraw()


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _cover_scale() -> Vector2:
	return Vector2(size.x / float(Raster.COVER_SIZE.x), size.y / float(Raster.COVER_SIZE.y))


func to_cover(local_pos: Vector2) -> Vector2:
	var s := _cover_scale()
	return Vector2(local_pos.x / maxf(s.x, 0.001), local_pos.y / maxf(s.y, 0.001))


func _gui_input(event: InputEvent) -> void:
	if controller == null:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		var cover_pos := to_cover(mouse.position)
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				var hit := controller.hit_sticker(cover_pos)
				if hit >= 0:
					controller.select_sticker(hit)
					_dragging = true
					_drag_index = hit
					sticker_picked.emit(hit)
				else:
					controller.place_sticker(controller.pending_sticker, cover_pos, randf_range(-0.35, 0.35), 1.0)
					cover_clicked.emit(cover_pos)
				queue_redraw()
				accept_event()
			else:
				_dragging = false
				_drag_index = -1
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			if controller.selected_sticker >= 0:
				controller.nudge_scale(controller.selected_sticker, 0.08)
				accept_event()
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if controller.selected_sticker >= 0:
				controller.nudge_scale(controller.selected_sticker, -0.08)
				accept_event()
	elif event is InputEventMouseMotion and _dragging and _drag_index >= 0:
		var motion := event as InputEventMouseMotion
		controller.move_sticker(_drag_index, to_cover(motion.position))
		queue_redraw()
		accept_event()


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var pal: Dictionary = Ink.palette(controller.filter_name() if controller != null else "CLASSIC PULP")
	var sx := size.x / float(Raster.COVER_SIZE.x)
	var sy := size.y / float(Raster.COVER_SIZE.y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	_draw_cover(pal)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_cover(pal: Dictionary) -> void:
	var w := float(Raster.COVER_SIZE.x)
	var h := float(Raster.COVER_SIZE.y)
	draw_rect(Rect2(0, 0, w, h), pal["paper"])
	_draw_art(pal)
	_draw_halftone(pal)
	_draw_masthead(pal)
	_draw_corner(pal)
	_draw_stamp(pal)
	_draw_tagline(pal)
	_draw_stickers(pal)
	_draw_frame(pal)


func _draw_art(pal: Dictionary) -> void:
	var top := float(Raster.ART_TOP)
	var bot := float(Raster.ART_BOTTOM)
	for i in 28:
		var t := float(i) / 27.0
		var y := top + (bot - top) * t
		draw_rect(Rect2(28, y, 844, (bot - top) / 27.0 + 1.0), pal["sky_top"].lerp(pal["sky_bot"], t))
	draw_circle(Vector2(690, 280), 78.0, pal["moon"])
	draw_circle(Vector2(668, 262), 10.0, pal["sky_top"].darkened(0.15))
	draw_circle(Vector2(712, 262), 10.0, pal["sky_top"].darkened(0.15))
	draw_circle(Vector2(690, 292), 16.0, pal["accent"])
	draw_colored_polygon(PackedVector2Array([
		Vector2(28, 900), Vector2(180, 820), Vector2(340, 860), Vector2(520, 790),
		Vector2(700, 850), Vector2(872, 800), Vector2(872, bot), Vector2(28, bot),
	]), pal["hill"])
	draw_colored_polygon(PackedVector2Array([
		Vector2(28, 980), Vector2(220, 940), Vector2(480, 990), Vector2(760, 930),
		Vector2(872, 970), Vector2(872, bot), Vector2(28, bot),
	]), pal["hill"].darkened(0.18))
	draw_rect(Rect2(318, 500, 264, 250), pal["house"])
	draw_colored_polygon(PackedVector2Array([Vector2(300, 510), Vector2(450, 390), Vector2(600, 510)]), pal["house"])
	draw_rect(Rect2(430, 620, 48, 130), pal["paper_deep"])
	for window in [Rect2(348, 540, 42, 50), Rect2(510, 540, 42, 50), Rect2(348, 620, 42, 50), Rect2(510, 620, 42, 50), Rect2(392, 430, 28, 36)]:
		draw_rect(window, pal["window"])
	draw_rect(Rect2(318, 500, 264, 250), pal["ink"], false, 6.0)
	draw_line(Vector2(300, 510), Vector2(450, 390), pal["ink"], 6.0)
	draw_line(Vector2(450, 390), Vector2(600, 510), pal["ink"], 6.0)
	draw_rect(Rect2(548, 360, 28, 70), pal["house"])
	draw_rect(Rect2(548, 360, 28, 70), pal["ink"], false, 4.0)
	for x in range(80, 840, 46):
		draw_rect(Rect2(x, 868, 8, 46), pal["ink"])
	draw_rect(Rect2(80, 878, 760, 6), pal["ink"])
	_draw_sprite(_pumpkin, "pumpkin", Vector2(150, 900), 0.28)
	_draw_sprite(_pumpkin, "pumpkin", Vector2(760, 930), 0.22)
	_draw_sprite(_zombie, "zombie", Vector2(250, 900), 0.32)
	_draw_sprite(_skeleton, "skeleton", Vector2(640, 890), 0.30)
	_draw_sprite(_player, "player", Vector2(450, 620), 0.48)
	_draw_ghost(Vector2(180, 360), pal)
	_draw_bat(Vector2(320, 250), pal["ink"])
	_draw_bat(Vector2(390, 220), pal["ink"])
	_draw_bat(Vector2(510, 270), pal["ink"])


func _draw_sprite(tex: Texture2D, key: String, feet: Vector2, scale: float) -> void:
	if tex == null:
		draw_circle(feet + Vector2(0, -40), 18.0 * scale, Ink.INK)
		return
	var crop: Rect2 = _crops.get(key, Rect2(Vector2.ZERO, tex.get_size()))
	var sz := crop.size * scale
	draw_texture_rect_region(tex, Rect2(feet - Vector2(sz.x * 0.5, sz.y), sz), crop)


func _opaque_rect(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	var image := tex.get_image()
	if image == null:
		return Rect2(Vector2.ZERO, tex.get_size())
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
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
		return Rect2(Vector2.ZERO, tex.get_size())
	return Rect2(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _draw_ghost(at: Vector2, pal: Dictionary) -> void:
	draw_circle(at, 34.0, Ink.GHOST)
	draw_rect(Rect2(at.x - 34, at.y, 68, 40), Ink.GHOST)
	draw_circle(at + Vector2(-18, 40), 16.0, Ink.GHOST)
	draw_circle(at + Vector2(18, 40), 16.0, Ink.GHOST)
	draw_circle(at + Vector2(-12, -4), 6.0, pal["ink"])
	draw_circle(at + Vector2(12, -4), 6.0, pal["ink"])
	draw_circle(at + Vector2(0, 12), 7.0, pal["accent"])


func _draw_bat(at: Vector2, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-28, 4), at + Vector2(-10, -8), at, at + Vector2(10, -8), at + Vector2(28, 4),
		at + Vector2(8, 2), at + Vector2(0, 10), at + Vector2(-8, 2),
	]), ink)


func _draw_halftone(pal: Dictionary) -> void:
	var filter_name := controller.filter_name() if controller != null else "CLASSIC PULP"
	if filter_name == "CLEAN":
		return
	var step := 14 if filter_name != "NEON HORROR" else 12
	var radius := 2.4 if filter_name != "MIDNIGHT INK" else 1.8
	for y in range(Raster.ART_TOP + 8, Raster.ART_BOTTOM - 8, step):
		var row := int((y - Raster.ART_TOP) / step)
		var ox := 0 if row % 2 == 0 else int(step / 2)
		for x in range(36 + ox, Raster.COVER_SIZE.x - 36, step):
			draw_circle(Vector2(x, y), radius, pal["halftone"])


func _draw_masthead(pal: Dictionary) -> void:
	draw_rect(Rect2(18, 18, 864, 142), pal["masthead"])
	draw_rect(Rect2(18, 18, 864, 142), pal["ink"], false, 8.0)
	draw_rect(Rect2(28, 128, 844, 22), pal["banner"])
	var title := controller.masthead() if controller != null else Ink.MASTHEADS[0]
	var font_size := 46 if title.length() <= 16 else 30
	_draw_centered(title, Vector2(500, 86), font_size, pal["masthead_text"], pal["ink"], 8)
	_draw_centered("A HAUNTED HILL PICTURE MAGAZINE", Vector2(500, 144), 16, pal["ink"], pal["banner"], 0)


func _draw_corner(pal: Dictionary) -> void:
	draw_rect(Rect2(28, 28, 168, 92), pal["banner"])
	draw_rect(Rect2(28, 28, 168, 92), pal["ink"], false, 6.0)
	var issue := controller.issue_number if controller != null else 13
	var price := controller.price if controller != null else "15¢"
	var month := controller.month if controller != null else "OCT"
	_draw_centered("ISSUE #%d" % issue, Vector2(112, 58), 20, pal["ink"], pal["banner"], 0)
	_draw_centered("%s · %s" % [price, month], Vector2(112, 90), 20, pal["ink"], pal["banner"], 0)


func _draw_stamp(pal: Dictionary) -> void:
	var center := Vector2(808, 88)
	draw_circle(center, 54.0, pal["accent"])
	draw_circle(center, 46.0, pal["paper"])
	draw_arc(center, 54.0, 0.0, TAU, 28, pal["ink"], 5.0)
	draw_arc(center, 46.0, 0.0, TAU, 28, pal["ink"], 3.0)
	_draw_centered("APPROVED", Vector2(center.x, center.y - 16), 12, pal["ink"], pal["paper"], 0)
	_draw_centered("GHOST", Vector2(center.x, center.y + 0), 12, pal["ink"], pal["paper"], 0)
	_draw_centered("COUNCIL", Vector2(center.x, center.y + 16), 12, pal["ink"], pal["paper"], 0)


func _draw_tagline(pal: Dictionary) -> void:
	draw_rect(Rect2(18, 1056, 864, 126), pal["banner"])
	draw_rect(Rect2(18, 1056, 864, 126), pal["ink"], false, 8.0)
	_draw_centered("THEY CAME UP THE HILL!", Vector2(450, 1112), 36, pal["tag"], pal["banner"], 4)
	_draw_centered("HOLD THE ROOF  ·  KEEP THE HOUSE STANDING", Vector2(450, 1156), 18, pal["ink"], pal["banner"], 0)


func _draw_stickers(pal: Dictionary) -> void:
	if controller == null:
		return
	for i in controller.sticker_count():
		var sticker: Dictionary = controller.sticker_at(i)
		var pos := Vector2(float(sticker["x"]), float(sticker["y"]))
		var rot := float(sticker["rotation"])
		var scale := float(sticker["scale"])
		var word := str(sticker["text"])
		var fill: Color = Ink.sticker_fill(word)
		var pts := Ink.burst_points(Vector2.ZERO, 78.0 * scale, 12, 0.62)
		var world := PackedVector2Array()
		for p in pts:
			world.append(pos + p.rotated(rot))
		draw_colored_polygon(world, fill)
		for p_i in world.size():
			draw_line(world[p_i], world[(p_i + 1) % world.size()], pal["ink"], 5.0)
		if i == controller.selected_sticker:
			draw_arc(pos, 86.0 * scale, 0.0, TAU, 24, pal["accent"], 3.0)
		_draw_centered_rotated(word, pos, int(26.0 * scale), pal["ink"], fill, 0, rot)


func _draw_frame(pal: Dictionary) -> void:
	var filter_name := controller.filter_name() if controller != null else "CLASSIC PULP"
	draw_rect(Rect2(8, 8, 884, 1184), pal["frame"], false, 14.0)
	draw_rect(Rect2(22, 22, 856, 1156), pal["banner"] if filter_name != "CLEAN" else pal["ink"], false, 4.0)
	for corner in [Vector2(28, 28), Vector2(872, 28), Vector2(28, 1172), Vector2(872, 1172)]:
		draw_circle(corner, 8.0, pal["accent"])
		draw_arc(corner, 8.0, 0.0, TAU, 12, pal["frame"], 3.0)


func _draw_centered(text: String, center: Vector2, font_size: int, fill: Color, outline: Color, outline_px: int) -> void:
	_draw_centered_rotated(text, center, font_size, fill, outline, outline_px, 0.0)


func _draw_centered_rotated(text: String, center: Vector2, font_size: int, fill: Color, outline: Color, outline_px: int, rotation: float) -> void:
	var font := ThemeDB.fallback_font
	var sx := size.x / float(Raster.COVER_SIZE.x)
	var sy := size.y / float(Raster.COVER_SIZE.y)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var ascent := font.get_ascent(font_size)
	# Origin is in Control pixels; local string offsets stay in cover units.
	draw_set_transform(Vector2(center.x * sx, center.y * sy), rotation, Vector2(sx, sy))
	var origin := Vector2(-width * 0.5, ascent * 0.35)
	if outline_px > 0:
		draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_px, outline)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
