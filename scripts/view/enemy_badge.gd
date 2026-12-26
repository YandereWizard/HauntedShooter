extends Control
class_name EnemyBadge

## Compact portrait chip for one upcoming special. A missing sprite still
## draws a moonlit plate with the enemy's initials so a new roster id shows.

const SIZE := Vector2(78, 86)
const COMPACT_SIZE := Vector2(58, 62)

var enemy_id := ""
var title := ""
var count := 1
var boss := false
var portrait: Texture2D
var compact := false


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_compact(on: bool = true) -> void:
	compact = on
	custom_minimum_size = COMPACT_SIZE if compact else SIZE
	queue_redraw()


func setup(row: Dictionary, tex: Texture2D) -> void:
	enemy_id = str(row.get("id", ""))
	title = str(row.get("name", enemy_id))
	count = maxi(int(row.get("count", 1)), 1)
	boss = bool(row.get("boss", false))
	portrait = tex
	var full := str(row.get("full_name", title))
	tooltip_text = "%s  x%d" % [full, count]
	queue_redraw()


func _draw() -> void:
	var plate_size := size if size.x >= 8.0 and size.y >= 8.0 else (COMPACT_SIZE if compact else SIZE)
	var plate := Rect2(Vector2(2, 2), plate_size - Vector2(4, 4))
	var fill := Color(0.05, 0.04, 0.08, 0.88)
	var edge := Color("E7D3A1") if not boss else Color("F0C14A")
	draw_rect(plate, fill, true)
	draw_rect(plate, edge, false, 2.0)
	var inner := Rect2(Vector2(6, 5), Vector2(plate_size.x - 12, plate_size.y - 22))
	if not compact:
		inner = Rect2(Vector2(8, 6), Vector2(62, 54))
	if portrait != null:
		draw_texture_rect(portrait, inner, false)
	else:
		_draw_fallback(inner)
	var font := ThemeDB.fallback_font
	var label := title
	var max_chars := 11 if compact else 12
	if label.length() > max_chars:
		label = label.substr(0, max_chars - 1) + "."
	var name_y := plate_size.y - 8.0
	var name_w := plate_size.x - 6.0
	var font_size := 9 if compact and label.length() > 8 else (10 if compact else 11)
	draw_string(font, Vector2(3, name_y), label, HORIZONTAL_ALIGNMENT_CENTER, name_w, font_size, Color("F6EBD4"))
	if count > 1:
		var pip := Vector2(plate_size.x - 12, 12)
		draw_circle(pip, 8.0 if compact else 9.0, Color("3A2418"))
		draw_arc(pip, 8.0 if compact else 9.0, 0.0, TAU, 16, Color("F0D48A"), 1.5, true)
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
