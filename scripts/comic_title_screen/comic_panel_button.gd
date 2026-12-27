extends Button
class_name ComicPanelButton

## Bold comic-panel menu button with snappy hover tilt and pop-out ink shadow.

const Ink := preload("res://scripts/comic_title_screen/comic_title_ink.gd")

var fill: Color = Ink.GOLD
var tilt_sign: float = 1.0

var _hot := false
var _tilt := 0.0
var _pop := 1.0
var _shadow := Vector2(6.0, 7.0)


func setup(caption: String, plate: Color, lean: float = 1.0) -> void:
	text = caption
	fill = plate
	tilt_sign = lean
	custom_minimum_size = Vector2(430.0, 64.0)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	add_theme_font_size_override("font_size", 26)
	var hidden := Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.0)
	add_theme_color_override("font_color", hidden)
	add_theme_color_override("font_hover_color", hidden)
	add_theme_color_override("font_pressed_color", hidden)
	add_theme_color_override("font_focus_color", hidden)
	_apply_styles()
	pivot_offset = custom_minimum_size * 0.5


func hover_tilt() -> float:
	return _tilt


func hover_pop() -> float:
	return _pop


func shadow_offset() -> Vector2:
	return _shadow


func is_popped() -> bool:
	return _hot or has_focus()


func _ready() -> void:
	mouse_entered.connect(_on_hot.bind(true))
	mouse_exited.connect(_on_hot.bind(false))
	focus_entered.connect(_on_focus.bind(true))
	focus_exited.connect(_on_focus.bind(false))
	resized.connect(_sync_pivot)
	_sync_pivot()
	set_process(true)


func _process(delta: float) -> void:
	var want_hot := _hot or has_focus()
	var target_tilt := (-0.055 if tilt_sign >= 0.0 else 0.055) if want_hot else 0.0
	var target_pop := 1.07 if want_hot else 1.0
	var target_shadow := Vector2(14.0, 16.0) if want_hot else Vector2(6.0, 7.0)
	var snap := 1.0 - exp(-delta * 18.0)
	_tilt = lerpf(_tilt, target_tilt, snap)
	_pop = lerpf(_pop, target_pop, snap)
	_shadow = _shadow.lerp(target_shadow, snap)
	rotation = _tilt
	scale = Vector2(_pop, _pop)
	queue_redraw()


func _draw() -> void:
	var hot := _hot or has_focus()
	var plate_color := fill.lightened(0.14) if hot else fill
	if button_pressed:
		plate_color = fill.darkened(0.10)
	draw_rect(Rect2(_shadow, size), Ink.INK, true)
	draw_rect(Rect2(Vector2.ZERO, size), plate_color, true)
	draw_rect(Rect2(Vector2.ZERO, size), Ink.INK, false, 6.0 if hot else 5.0)
	draw_rect(Rect2(Vector2(5.0, 5.0), size - Vector2(10.0, 10.0)), Color(1, 1, 1, 0.18), false, 2.0)
	var face := Ink.font()
	var font_size := 26
	var text_size := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((size.x - text_size.x) * 0.5, (size.y + text_size.y) * 0.5 - 6.0)
	draw_string(face, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Ink.INK)


func _on_hot(on: bool) -> void:
	_hot = on
	queue_redraw()


func _on_focus(_on: bool) -> void:
	queue_redraw()


func _apply_styles() -> void:
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("hover", empty)
	add_theme_stylebox_override("pressed", empty)
	add_theme_stylebox_override("focus", empty)
	add_theme_stylebox_override("disabled", empty)


func _sync_pivot() -> void:
	pivot_offset = size * 0.5
