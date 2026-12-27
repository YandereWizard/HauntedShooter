extends RefCounted
class_name ComicInputChrome

## Bold cartoon-comic chrome for the controls panel: cream paper, thick ink,
## punchy badges. Drawn, not textured, so the module stays self-contained.

const INK := Color("1A1014")
const PAPER := Color("FFF3C4")
const PAPER_DEEP := Color("F0D48A")
const CREAM := Color("FFF8E4")
const ORANGE := Color("FF7A2F")
const RED := Color("E23B2F")
const TEAL := Color("1FA8A0")
const YELLOW := Color("FFD23F")
const BLUE := Color("3D7CFF")
const PINK := Color("FF4F9A")
const NIGHT := Color("1E4A62")
const NIGHT_DEEP := Color("16384C")
const MOON := Color("FFE9A0")
const HILL := Color("2F7A4A")
const HILL_DARK := Color("1F5A38")
const TEXT := Color("1A1014")
const TEXT_SOFT := Color("3A2A22")
const WHITE := Color("FFFDF6")


static func ink_panel(fill: Color = PAPER, radius: int = 22, border: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.shadow_size = 0
	style.shadow_offset = Vector2(6, 7)
	style.shadow_color = Color(0.1, 0.06, 0.08, 0.55)
	return style


static func badge_style(fill: Color, radius: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func button_style(fill: Color, hover: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill.lightened(0.08) if hover else fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	style.shadow_size = 0
	style.shadow_offset = Vector2(3, 3)
	style.shadow_color = Color(0.1, 0.06, 0.08, 0.7)
	return style


static func title_label(text: String, size: int, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_constant_override("outline_size", 8)
	node.add_theme_color_override("font_outline_color", INK)
	return node


static func body_label(text: String, size: int = 18, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_constant_override("outline_size", 0)
	return node


static func comic_button(text: String, fill: Color, on_pressed: Callable, width: float = 160.0, height: float = 44.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 20)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_focus_color", INK)
	node.add_theme_stylebox_override("normal", button_style(fill, false))
	node.add_theme_stylebox_override("hover", button_style(fill, true))
	node.add_theme_stylebox_override("pressed", button_style(fill.darkened(0.08), false))
	node.add_theme_stylebox_override("focus", button_style(fill.lightened(0.12), true))
	node.add_theme_stylebox_override("disabled", button_style(PAPER_DEEP, false))
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


static func paint_slider(slider: Slider) -> void:
	slider.custom_minimum_size = Vector2(220, 28)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = ORANGE
	grabber.border_color = INK
	grabber.set_border_width_all(3)
	grabber.set_corner_radius_all(10)
	grabber.content_margin_left = 8
	grabber.content_margin_right = 8
	grabber.content_margin_top = 8
	grabber.content_margin_bottom = 8
	var track := StyleBoxFlat.new()
	track.bg_color = PAPER_DEEP
	track.border_color = INK
	track.set_border_width_all(3)
	track.set_corner_radius_all(8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", track)
	slider.add_theme_stylebox_override("grabber_area_highlight", track)
	slider.add_theme_icon_override("grabber", _grabber_icon())
	slider.add_theme_icon_override("grabber_highlight", _grabber_icon())


static func _grabber_icon() -> ImageTexture:
	var image := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in 22:
		for x in 22:
			var dx := float(x) - 10.5
			var dy := float(y) - 10.5
			var d := sqrt(dx * dx + dy * dy)
			if d <= 10.0:
				image.set_pixel(x, y, INK if d > 7.2 else ORANGE)
	return ImageTexture.create_from_image(image)


static func draw_backdrop(canvas: CanvasItem, size: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	canvas.draw_circle(Vector2(size.x * 0.82, size.y * 0.16), 78.0, INK)
	canvas.draw_circle(Vector2(size.x * 0.82, size.y * 0.16), 70.0, MOON)
	canvas.draw_circle(Vector2(size.x * 0.80, size.y * 0.14), 10.0, Color("F0D48A"))
	_hill(canvas, size, 0.62, HILL_DARK, 90.0)
	_hill(canvas, size, 0.74, HILL, 70.0)
	for i in 18:
		var px := fmod(float(i * 97), size.x)
		var py := 24.0 + fmod(float(i * 53), size.y * 0.42)
		canvas.draw_circle(Vector2(px, py), 2.0, Color(1, 1, 1, 0.35))


static func _hill(canvas: CanvasItem, size: Vector2, crest: float, fill: Color, amp: float) -> void:
	var points := PackedVector2Array()
	points.append(Vector2(0, size.y))
	var steps := 16
	for i in steps + 1:
		var t := float(i) / float(steps)
		var y := size.y * crest + sin(t * TAU * 1.4) * amp * 0.18
		points.append(Vector2(size.x * t, y))
	points.append(Vector2(size.x, size.y))
	canvas.draw_colored_polygon(points, fill)
	var outline := PackedVector2Array()
	for i in steps + 1:
		outline.append(points[i + 1])
	canvas.draw_polyline(outline, INK, 5.0, true)
