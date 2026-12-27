extends Control
class_name DailyChallengePanel

## Illustrated comic panel that draws maps, mutators, portraits, weapons, or medals.

const Art := preload("res://scripts/daily_challenge/daily_challenge_art.gd")
const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")

enum Kind { MAP, MUTATOR, WEAPON, DEFENDER, MEDAL, STARBURST, TICKET }

@export var kind: Kind = Kind.MAP
var payload := ""
var caption := ""
var callout := ""
var fill := Color("F7E4B8")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func setup(panel_kind: Kind, id: String, title: String = "", stamp: String = "", panel_fill: Color = Ink.PAPER) -> void:
	kind = panel_kind
	payload = id
	caption = title
	callout = stamp
	fill = panel_fill
	queue_redraw()


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var rect := Rect2(Vector2.ZERO, size)
	match kind:
		Kind.MAP:
			Art.draw_map(self, rect, payload)
			_banner(caption, Ink.GOLD)
		Kind.MUTATOR:
			Art.ink_outline_rect(self, rect, fill, 4.0)
			Art.halftone(self, rect.grow(-6), Color(Ink.INK, 0.10), 9.0, 1.5)
			Art.draw_mutator_icon(self, Vector2(size.x * 0.5, size.y * 0.42), payload, minf(size.x, size.y) / 78.0)
			_banner(caption, Ink.CREAM)
			_stamp(callout)
			Art.tape(self, Vector2(size.x - 36, 10), 40.0, 0.35)
			Art.pin(self, Vector2(16, size.y - 40), Ink.PIN_RED)
		Kind.WEAPON:
			Art.draw_weapon(self, rect, payload)
			_banner(caption, Ink.PUMPKIN)
			Art.pin(self, Vector2(size.x - 16, 14), Ink.PIN_GOLD)
		Kind.DEFENDER:
			Art.draw_defender(self, rect, payload)
			_banner(caption, Ink.TEAL)
			Art.tape(self, Vector2(24, 10), 42.0, -0.4)
			Art.pin(self, Vector2(size.x - 16, 14), Ink.PIN_VIOLET)
		Kind.MEDAL:
			Art.draw_medal(self, Vector2(size.x * 0.5, size.y * 0.42), payload, minf(size.x, size.y) * 0.30)
			_banner("%s %s" % [caption, callout], Ink.CREAM)
		Kind.STARBURST:
			Art.starburst(self, size * 0.5, minf(size.x, size.y) * 0.48, fill)
			_center_text(caption, 16, Ink.INK)
		Kind.TICKET:
			_draw_ticket()


func _banner(text: String, color: Color) -> void:
	if text == "":
		return
	var bar := Rect2(Vector2(8, size.y - 30), Vector2(size.x - 16, 24))
	draw_rect(bar, Ink.INK)
	draw_rect(bar.grow(-2), color)
	_text_in(text, bar, 15, Ink.INK)


func _stamp(text: String) -> void:
	if text == "":
		return
	var bar := Rect2(Vector2(10, 8), Vector2(size.x - 20, 24))
	draw_rect(bar, Ink.INK)
	draw_rect(bar.grow(-2), Ink.GOLD)
	_text_in(text, bar, 14, Ink.INK)


func _draw_ticket() -> void:
	Art.ink_outline_rect(self, Rect2(Vector2.ZERO, size), Ink.CREAM, 4.0)
	Art.halftone(self, Rect2(Vector2.ZERO, size).grow(-6), Color(Ink.VIOLET, 0.12), 8.0, 1.3)
	for i in 7:
		var y := 10.0 + float(i) * (size.y - 20.0) / 6.0
		draw_circle(Vector2(0, y), 5.0, Ink.CORK)
		draw_circle(Vector2(size.x, y), 5.0, Ink.CORK)
	_center_text("SEED STUB", 16, Ink.INK, Vector2(0, -18))
	_center_text(caption, 26, Ink.VIOLET, Vector2(0, 12))


func _center_text(text: String, font_size: int, color: Color, offset: Vector2 = Vector2.ZERO) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin := size * 0.5 - text_size * 0.5 + Vector2(0, text_size.y * 0.35) + offset
	draw_string(font, origin + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Ink.INK)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_in(text: String, bar: Rect2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin := bar.position + (bar.size - text_size) * 0.5 + Vector2(0, text_size.y * 0.8)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
