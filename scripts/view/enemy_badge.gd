extends Control
class_name EnemyBadge

## Compact portrait chip for one upcoming special. A missing sprite still
## draws a moonlit plate with the enemy's initials so a new roster id shows.

const SIZE := Vector2(78, 86)

var enemy_id := ""
var title := ""
var count := 1
var boss := false
var portrait: Texture2D


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(row: Dictionary, tex: Texture2D) -> void:
	enemy_id = str(row.get("id", ""))
	title = str(row.get("name", enemy_id))
	count = maxi(int(row.get("count", 1)), 1)
	boss = bool(row.get("boss", false))
	portrait = tex
	tooltip_text = "%s  x%d" % [title, count]
	queue_redraw()


func _draw() -> void:
	var plate := Rect2(Vector2(2, 2), SIZE - Vector2(4, 4))
	var fill := Color(0.05, 0.04, 0.08, 0.88)
	var edge := Color("E7D3A1") if not boss else Color("F0C14A")
	draw_rect(plate, fill, true)
	draw_rect(plate, edge, false, 2.0)
	var inner := Rect2(Vector2(8, 6), Vector2(62, 54))
	if portrait != null:
		draw_texture_rect(portrait, inner, false)
	else:
		_draw_fallback(inner)
	var font := ThemeDB.fallback_font
	var label := title
	if label.length() > 11:
		label = label.substr(0, 10) + "."
	draw_string(font, Vector2(6, 76), label, HORIZONTAL_ALIGNMENT_CENTER, 66, 11, Color("F6EBD4"))
	if count > 1:
		var pip := Vector2(SIZE.x - 14, 14)
		draw_circle(pip, 9.0, Color("3A2418"))
		draw_arc(pip, 9.0, 0.0, TAU, 16, Color("F0D48A"), 1.5, true)
		draw_string(font, pip + Vector2(-8, 4), str(count), HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Color("F6EBD4"))


func _draw_fallback(inner: Rect2) -> void:
	var hashed := 0
	for i in enemy_id.length():
		hashed = (hashed * 33 + enemy_id.unicode_at(i)) % 360
	var tint := Color.from_hsv(float(hashed) / 360.0, 0.42, 0.72)
	draw_rect(inner, tint.darkened(0.35), true)
	var initials := _initials(title)
	var font := ThemeDB.fallback_font
	draw_string(font, inner.position + Vector2(0, 34), initials, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 20, Color("F6EBD4"))


func _initials(text: String) -> String:
	var parts := text.split(" ", false)
	var out := ""
	for part in parts:
		if part.is_empty():
			continue
		out += part.substr(0, 1).to_upper()
		if out.length() >= 2:
			break
	if out == "":
		return "?"
	return out
