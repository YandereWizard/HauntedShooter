extends Control
class_name BossRushPerkCard

## Illustrated comic perk card. Click or press to draft.

signal picked(perk_id: String)

const Ink := preload("res://scripts/bossrush/boss_rush_ink.gd")
const ComicInk := preload("res://scripts/codex/comic_ink.gd")

var perk_id := ""
var perk_name := ""
var shout := ""
var chip := ""
var icon := ""
var accent := Color("F5C542")
var chosen := false

var _title: Label
var _shout: Label
var _chip: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(260, 420)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shout = ComicInk.shout_label("", 30, Ink.CREAM)
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_shout.offset_top = 16
	_shout.offset_bottom = 58
	add_child(_shout)
	_title = ComicInk.ink_label("", 24, Ink.INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_left = 16
	_title.offset_right = -16
	_title.offset_top = -92
	_title.offset_bottom = -48
	add_child(_title)
	_chip = ComicInk.ink_label("", 16, ComicInk.MUTED)
	_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_chip.offset_top = -44
	_chip.offset_bottom = -16
	add_child(_chip)
	gui_input.connect(_on_gui_input)
	queue_redraw()


func bind(card: Dictionary) -> void:
	perk_id = str(card.get("id", ""))
	perk_name = str(card.get("name", ""))
	shout = str(card.get("shout", "PICK!"))
	chip = str(card.get("chip", ""))
	icon = str(card.get("icon", perk_id))
	accent = card.get("accent", Ink.GOLD)
	if _title != null:
		_title.text = perk_name
		_shout.text = shout
		_chip.text = chip
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(perk_id)


func _draw() -> void:
	var rect := Rect2(Vector2(6, 6), size - Vector2(12, 12))
	Ink.draw_ink_rect(self, rect, Ink.CREAM, 8.0 if chosen else 6.0)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 62.0)), accent, true)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 62.0)), Ink.INK, false, 5.0)
	var well := Rect2(rect.position + Vector2(18, 78), Vector2(rect.size.x - 36, maxf(120.0, rect.size.y - 190.0)))
	draw_rect(well, Color("FFF8E6"), true)
	draw_rect(well, Ink.INK, false, 4.0)
	Ink.draw_halftone(self, well, Color(0.10, 0.06, 0.04, 0.10), 12.0)
	var icon_r := minf(well.size.x, well.size.y) * 0.38
	Ink.draw_perk_icon(self, icon, well.get_center(), icon_r)
	if chosen:
		draw_rect(rect.grow(-4.0), Ink.CHERRY, false, 4.0)
