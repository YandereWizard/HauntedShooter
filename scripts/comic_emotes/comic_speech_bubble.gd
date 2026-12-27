extends Control
class_name ComicSpeechBubble

## Ink-outlined comic speech bubble with a directional tail and bounce-in.

const Ink := preload("res://scripts/comic_emotes/comic_emote_ink.gd")

const FONT_SIZE := 28
const PAD_X := 34.0
const PAD_Y := 18.0
const TAIL_H := 28.0
const MIN_W := 188.0
const MAX_W := 460.0
const BORDER := 6.0

var bubble_id: int = -1
var speaker_id: int = -1
var shout: String = ""
var reaction: bool = false
var fill: Color = Ink.CREAM
var tail_target: Vector2 = Vector2.ZERO
var life_scale: float = 1.0
var life_alpha: float = 1.0
var bounce_y: float = 0.0

var _label: Label
var _body: Rect2 = Rect2()
var _tail_tip: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_label = Ink.shout_label("", FONT_SIZE, Ink.INK)
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.clip_text = false
	_label.add_theme_constant_override("outline_size", 0)
	_label.add_theme_color_override("font_color", Ink.INK)
	add_child(_label)
	_rebuild()


func setup(payload: Dictionary) -> void:
	bubble_id = int(payload.get("id", -1))
	speaker_id = int(payload.get("speaker_id", -1))
	shout = str(payload.get("text", ""))
	reaction = bool(payload.get("reaction", false))
	fill = Ink.PAPER if reaction else Ink.CREAM
	if _label != null:
		_rebuild()


func apply_life(scale_value: float, alpha_value: float, bounce: float) -> void:
	life_scale = scale_value
	life_alpha = alpha_value
	bounce_y = bounce
	modulate = Color(1, 1, 1, clampf(life_alpha, 0.0, 1.0))
	scale = Vector2.ONE * maxf(0.05, life_scale)
	queue_redraw()


func point_tail_at(global_target: Vector2) -> void:
	tail_target = global_target
	queue_redraw()
	_place_label()


func fitted_size() -> Vector2:
	return size


func body_rect() -> Rect2:
	return _body


func label_rect() -> Rect2:
	if _label == null:
		return Rect2()
	return Rect2(_label.position, _label.size)


func text_fits() -> bool:
	if _label == null:
		return false
	if _label.text != shout:
		return false
	if _label.clip_text:
		return false
	var measured := _measure_shout()
	var label_box := label_rect()
	if label_box.size.x + 1.0 < measured.x:
		return false
	if label_box.size.y + 1.0 < measured.y:
		return false
	return (
		label_box.position.x >= _body.position.x + 8.0
		and label_box.position.y >= _body.position.y + 6.0
		and label_box.end.x <= _body.end.x - 8.0
		and label_box.end.y <= _body.end.y - 6.0
	)


func _rebuild() -> void:
	if _label == null:
		return
	_label.text = shout
	_label.add_theme_color_override("font_color", Ink.INK)
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	var measured := _measure_shout()
	var width := clampf(measured.x + PAD_X * 2.0 + 28.0, MIN_W, MAX_W)
	if measured.x + PAD_X * 2.0 + 28.0 > MAX_W:
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		width = MAX_W
		measured = Vector2(MAX_W - PAD_X * 2.0, measured.y * 2.0 + 8.0)
	else:
		_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var height := measured.y + PAD_Y * 2.0 + TAIL_H + 12.0
	custom_minimum_size = Vector2(width, height)
	size = custom_minimum_size
	pivot_offset = Vector2(width * 0.5, height)
	_body = Rect2(Vector2(BORDER, BORDER), Vector2(width - BORDER * 2.0, height - TAIL_H - BORDER))
	_place_label()
	queue_redraw()


func _place_label() -> void:
	if _label == null:
		return
	_label.position = Vector2(_body.position.x + 12.0, _body.position.y + 8.0)
	_label.size = Vector2(_body.size.x - 24.0, _body.size.y - 14.0)


func _measure_shout() -> Vector2:
	if _label != null:
		var face := _label.get_theme_font("font")
		var font_size := _label.get_theme_font_size("font_size")
		if face != null:
			return face.get_string_size(shout, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return Ink.text_size(shout, FONT_SIZE)


func _draw() -> void:
	if shout == "":
		return
	var local_target := tail_target - global_position
	var anchor_x := clampf(local_target.x, _body.position.x + 28.0, _body.end.x - 28.0)
	var base_y := _body.end.y - 2.0
	_tail_tip = Vector2(
		clampf(local_target.x, 10.0, size.x - 10.0),
		size.y - 2.0
	)
	if local_target.y < base_y:
		_tail_tip.y = base_y + TAIL_H
	var tail := PackedVector2Array([
		Vector2(anchor_x - 16.0, base_y - 2.0),
		Vector2(anchor_x + 16.0, base_y - 2.0),
		_tail_tip,
	])
	draw_colored_polygon(tail, Ink.INK)
	var inner_tip := _tail_tip.lerp(Vector2(anchor_x, base_y), 0.18)
	var inner_tail := PackedVector2Array([
		Vector2(anchor_x - 9.0, base_y - 4.0),
		Vector2(anchor_x + 9.0, base_y - 4.0),
		inner_tip,
	])
	Ink.draw_ink_round_rect(self, _body, fill, 18.0, BORDER)
	draw_colored_polygon(inner_tail, fill)
	Ink.draw_halftone(self, _body.grow(-10.0), Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.10), 12.0, 1.6)
	draw_circle(_body.position + Vector2(16, 14), 3.2, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.18))
	draw_circle(_body.position + Vector2(26, 18), 2.2, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.14))
