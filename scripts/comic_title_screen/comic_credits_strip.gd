extends Control
class_name ComicCreditsStrip

## Four-panel closing comic strip with celebratory hunter poses and Back.

signal closed

const Ink := preload("res://scripts/comic_title_screen/comic_title_ink.gd")
const ButtonScript := preload("res://scripts/comic_title_screen/comic_panel_button.gd")

const PANELS: Array[Dictionary] = [
	{"title": "WE HELD THE HILL!", "caption": "Thirty waves. One roof. Zero regrets.", "pose": "cheer"},
	{"title": "THE HOUSE STANDS!", "caption": "Northgate kept every window lit.", "pose": "wave"},
	{"title": "LOCK AND LOAD!", "caption": "Four hunters, four coats, one last volley.", "pose": "aim"},
	{"title": "TO BE CONTINUED", "caption": "ISSUE #2 hits the stands at dawn.", "pose": "highfive"},
]

var clock: float = 0.0
var _back: ComicPanelButton
var _art: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	visible = false
	_build()
	set_process(true)


func open() -> void:
	visible = true
	clock = 0.0
	if _back != null:
		_back.grab_focus()
	queue_redraw()
	if _art != null:
		_art.queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func panel_count() -> int:
	return PANELS.size()


func back_button() -> Button:
	return _back


func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	if _art != null:
		_art.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0.07, 0.04, 0.08, 0.82)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(scrim)
	add_child(scrim)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 48.0
	sheet.offset_top = 36.0
	sheet.offset_right = -48.0
	sheet.offset_bottom = -36.0
	var paper := StyleBoxFlat.new()
	paper.bg_color = Ink.PAPER
	paper.border_color = Ink.INK
	paper.set_border_width_all(8)
	paper.set_corner_radius_all(18)
	paper.content_margin_left = 24
	paper.content_margin_right = 24
	paper.content_margin_top = 18
	paper.content_margin_bottom = 18
	sheet.add_theme_stylebox_override("panel", paper)
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	sheet.add_child(column)

	var header := Label.new()
	header.text = "HAUNTED SHOOTER  ·  CLOSING STRIP"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_font_size_override("font_size", 36)
	header.add_theme_color_override("font_color", Ink.CHERRY)
	header.add_theme_constant_override("outline_size", 10)
	header.add_theme_color_override("font_outline_color", Ink.INK)
	column.add_child(header)

	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art.custom_minimum_size = Vector2(0.0, 640.0)
	_art.draw.connect(_draw_panels.bind(_art))
	column.add_child(_art)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(footer)
	_back = ButtonScript.new()
	_back.setup("BACK", Ink.GOLD, -1.0)
	_back.custom_minimum_size = Vector2(240.0, 60.0)
	_back.pressed.connect(close)
	footer.add_child(_back)


func _draw_panels(canvas: Control) -> void:
	var area := Rect2(Vector2.ZERO, canvas.size)
	if area.size.x < 40.0 or area.size.y < 40.0:
		return
	var gap := 18.0
	var cell := Vector2((area.size.x - gap) * 0.5, (area.size.y - gap) * 0.5)
	for i in PANELS.size():
		var col := i % 2
		var row := int(i / 2)
		var rect := Rect2(Vector2(float(col) * (cell.x + gap), float(row) * (cell.y + gap)), cell)
		_draw_panel(canvas, rect, PANELS[i], i)


func _draw_panel(canvas: Control, rect: Rect2, panel: Dictionary, index: int) -> void:
	Ink.ink_rect(canvas, rect.grow(-6.0), Ink.CREAM, 7.0)
	var sky := Rect2(rect.position + Vector2(16.0, 16.0), Vector2(rect.size.x - 32.0, rect.size.y * 0.52))
	canvas.draw_rect(sky, Ink.SKY_MID.lerp(Ink.SKY_LOW, 0.35 + float(index) * 0.08), true)
	Ink.halftone(canvas, sky, Color(Ink.GOLD.r, Ink.GOLD.g, Ink.GOLD.b, 0.16), 16.0, 2.2, clock * 4.0)
	canvas.draw_circle(sky.position + Vector2(sky.size.x * 0.82, 36.0), 22.0, Ink.MOON)
	canvas.draw_arc(sky.position + Vector2(sky.size.x * 0.82, 36.0), 22.0, 0.0, TAU, 20, Ink.INK, 3.0, true)
	var ground_y := sky.end.y
	canvas.draw_rect(Rect2(sky.position.x, ground_y - 18.0, sky.size.x, rect.end.y - ground_y - 70.0), Ink.GRASS, true)
	canvas.draw_line(Vector2(sky.position.x, ground_y - 18.0), Vector2(sky.end.x, ground_y - 18.0), Ink.INK, 3.0, true)
	var pose := str(panel.get("pose", "cheer"))
	for h in Ink.HUNTERS.size():
		var hunter: Dictionary = Ink.HUNTERS[h]
		var bob := sin(clock * 3.0 + float(h) + float(index)) * 5.0
		Ink.draw_hunter(
			canvas,
			Vector2(sky.position.x + 70.0 + float(h) * (sky.size.x - 120.0) / 3.0, ground_y + 18.0),
			0.78,
			hunter["coat"],
			pose,
			bob
		)
	Ink.outlined_text(
		canvas,
		str(panel.get("title", "")),
		Vector2(rect.position.x + 20.0, rect.end.y - 52.0),
		26,
		Ink.CHERRY,
		Ink.INK,
		8,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x - 40.0
	)
	Ink.outlined_text(
		canvas,
		str(panel.get("caption", "")),
		Vector2(rect.position.x + 20.0, rect.end.y - 22.0),
		16,
		Ink.INK,
		Ink.INK,
		0,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x - 40.0
	)
