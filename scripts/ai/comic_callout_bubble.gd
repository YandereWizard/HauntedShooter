extends Node2D
class_name ComicCalloutBubble

## Punchy cartoon speech bubble. Cream fill, thick ink outline, short tail.
## Lives just long enough to read, then pops away.

signal finished

const LIFE := 1.35
const FADE := 0.28
const INK := Color("2A1C16")
const FILL := Color("FFF6E4")
const TEXT := Color("2A1C16")
const SHADOW := Color(0.22, 0.10, 0.02, 0.32)

var text: String = ""
var coat: Color = Color("F08A24")

var _life: float = 0.0
var _age: float = 0.0
var _label: Label
var _body := Vector2(148.0, 46.0)


func _ready() -> void:
	z_as_relative = false
	z_index = 3600
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", TEXT)
	_label.add_theme_color_override("font_outline_color", Color("FFF6E4"))
	_label.add_theme_constant_override("outline_size", 0)
	add_child(_label)
	if text != "":
		show_line(text, coat)


func show_line(line: String, coat_color: Color = Color("F08A24")) -> void:
	text = line
	coat = coat_color
	_life = LIFE
	_age = 0.0
	visible = true
	modulate.a = 1.0
	_fit_body()
	if _label != null:
		_label.text = text
	queue_redraw()


func follow(world: Vector2) -> void:
	position = world


func _process(delta: float) -> void:
	if _life <= 0.0:
		return
	_age += delta
	_life -= delta
	var pop := 1.0 + 0.08 * sin(clampf(_age / 0.16, 0.0, 1.0) * PI)
	scale = Vector2(pop, pop)
	if _life < FADE:
		modulate.a = clampf(_life / FADE, 0.0, 1.0)
	if _life <= 0.0:
		visible = false
		finished.emit()
		queue_free()


func _fit_body() -> void:
	var font := ThemeDB.fallback_font
	var width := 132.0
	if font != null and text != "":
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
	_body = Vector2(clampf(width, 132.0, 220.0), 46.0)
	if _label != null:
		_label.position = Vector2(-_body.x * 0.5, -_body.y - 18.0)
		_label.size = _body


func _draw() -> void:
	if text == "":
		return
	var body := Rect2(Vector2(-_body.x * 0.5, -_body.y - 18.0), _body)
	var tip := Vector2(0.0, 0.0)
	var base_a := Vector2(-9.0, -18.0)
	var base_b := Vector2(9.0, -18.0)
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(2, 3),
		base_a + Vector2(2, 3),
		base_b + Vector2(2, 3),
	]), SHADOW)
	var panel := StyleBoxFlat.new()
	panel.bg_color = FILL
	panel.border_color = INK
	panel.set_border_width_all(4)
	panel.set_corner_radius_all(14)
	panel.shadow_color = SHADOW
	panel.shadow_size = 8
	panel.shadow_offset = Vector2(0, 3)
	panel.draw(get_canvas_item(), body)
	# Coat-color pip so co-op bubbles read as that defender's shout.
	draw_circle(Vector2(body.position.x + 14.0, body.position.y + 14.0), 5.0, INK)
	draw_circle(Vector2(body.position.x + 14.0, body.position.y + 14.0), 3.4, coat)
	draw_colored_polygon(PackedVector2Array([tip, base_a, base_b]), FILL)
	draw_line(tip, base_a, INK, 3.2, true)
	draw_line(tip, base_b, INK, 3.2, true)
	draw_line(base_a, base_b, FILL, 4.0, true)
