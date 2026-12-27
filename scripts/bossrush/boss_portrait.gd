extends Control
class_name BossRushPortrait

## Circular comic medallion for one gauntlet boss, with split chip and crown.

const Ink := preload("res://scripts/bossrush/boss_rush_ink.gd")
const ComicInk := preload("res://scripts/codex/comic_ink.gd")

var boss_id := ""
var display_name := ""
var stage_number := 1
var state := "locked"
var split_text := "--:--.--"
var tone := "NONE"
var crowned := false
var selected := false

var _name_label: Label
var _split_label: Label
var _badge: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(320, 128)
	_badge = ComicInk.ink_label("", 13, ComicInk.MUTED)
	_badge.position = Vector2(118, 10)
	add_child(_badge)
	_name_label = ComicInk.ink_label("", 18, Ink.INK)
	_name_label.position = Vector2(118, 30)
	_name_label.size = Vector2(190, 44)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_name_label)
	_split_label = ComicInk.ink_label("", 16, Ink.INK)
	_split_label.position = Vector2(118, 78)
	_split_label.size = Vector2(190, 28)
	add_child(_split_label)
	queue_redraw()


func bind(row: Dictionary) -> void:
	boss_id = str(row.get("id", ""))
	display_name = str(row.get("name", ""))
	stage_number = int(row.get("stage", 1))
	state = str(row.get("state", "locked"))
	split_text = str(row.get("split_text", "--:--.--"))
	tone = str(row.get("tone", "NONE"))
	crowned = bool(row.get("crowned", false))
	selected = bool(row.get("selected", false))
	if _name_label != null:
		_name_label.text = display_name
		_split_label.text = split_text
		_split_label.add_theme_color_override("font_color", Ink.tone_color(tone) if tone != "NONE" else Ink.INK)
		_badge.text = "STAGE %d" % stage_number
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if _name_label != null:
			_name_label.size.x = maxf(120.0, size.x - 132.0)
			_split_label.size.x = maxf(120.0, size.x - 132.0)
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	var fill := Ink.CREAM
	if state == "cleared":
		fill = Color("E7F8D8")
	elif state == "current":
		fill = Color("FFE7A8")
	elif state == "locked":
		fill = Color("E4D2A4")
	Ink.draw_ink_rect(self, rect, fill, 6.0 if selected or state == "current" else 4.0)
	if selected or state == "current":
		draw_rect(rect.grow(-4.0), Ink.CHERRY, false, 3.0)
	var center := Vector2(58.0, size.y * 0.52)
	Ink.draw_boss(self, boss_id, center, 42.0)
	if state == "locked":
		draw_circle(center, 42.0, Color(0.16, 0.10, 0.08, 0.38))
	if crowned:
		Ink.draw_crown(self, Vector2(58.0, 22.0), 0.72)
	var chip := Rect2(Vector2(size.x - 92.0, 12.0), Vector2(78.0, 28.0))
	draw_rect(chip, Ink.tone_color(tone) if tone != "NONE" else Color("E8C98A"), true)
	draw_rect(chip, Ink.INK, false, 3.0)
	var status := "WAIT"
	if state == "current":
		status = "LIVE"
	elif state == "cleared":
		status = "CLEAR"
	elif state == "draft":
		status = "DRAFT"
	draw_string(ThemeDB.fallback_font, Vector2(chip.position.x + 12.0, chip.position.y + 20.0), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ink.INK)
