extends Control

## Wide XP bar along the bottom. Draws from the HUD's visual total, which lags
## the simulation while soul wisps are still flying.

var hud = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func bar_rect() -> Rect2:
	var size := get_viewport_rect().size
	var margin := 48.0
	var badge_w := 112.0
	var gap := 14.0
	var bar_h := 18.0
	var bottom := 10.0
	var bar_w := size.x - margin * 2.0 - gap - badge_w
	var y := size.y - bottom - bar_h
	return Rect2(margin, y, bar_w, bar_h)

func badge_rect() -> Rect2:
	var bar := bar_rect()
	return Rect2(bar.end.x + 14.0, bar.position.y + bar.size.y - 34.0, 112.0, 34.0)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if hud == null:
		return
	var view: Dictionary = hud.xp_view()
	var bar: Rect2 = bar_rect()
	var badge: Rect2 = badge_rect()
	var pulse := float(view["pulse"])
	var flash := float(view["flash"])
	var ratio := float(view["ratio"])
	var glow := lerpf(1.0, 4.0, clampf(pulse / 0.22, 0.0, 1.0))
	_pill(bar.grow(glow), Color(0.25, 0.9, 0.84, 0.28 * clampf(pulse / 0.22, 0.0, 1.0) + flash * 0.4))
	_pill(bar.grow(2.0), Color("E7D3A1"))
	_pill(bar, Color(0.05, 0.04, 0.1, 0.94))
	var fill := bar
	fill.size.x = maxf(bar.size.x * ratio, 0.0)
	var fill_color: Color = view["fill"]
	if fill.size.x > 1.0:
		_pill(fill, fill_color)
	if flash > 0.2:
		_pill(bar, Color(1, 1, 1, flash * 0.35))
	var font := ThemeDB.fallback_font
	var text := str(view["text"])
	var text_size := 15
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	var chip := Rect2(bar.end.x - text_w - 22.0, bar.position.y + 2.0, text_w + 14.0, bar.size.y - 4.0)
	_pill(chip, Color(0.05, 0.04, 0.09, 0.94))
	var baseline := bar.position.y + bar.size.y * 0.5 + font.get_ascent(text_size) * 0.35
	var text_pos := Vector2(chip.position.x + 7.0, baseline)
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color("F6EBD4"))
	_pill(badge.grow(3.0), Color("C47A32"))
	_pill(badge, Color("F6E7C8"))
	var badge_text := str(view["badge"])
	var badge_size := 22
	var badge_w := font.get_string_size(badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, badge_size).x
	var badge_base := badge.position.y + badge.size.y * 0.5 + font.get_ascent(badge_size) * 0.32
	draw_string(font, Vector2(badge.position.x + (badge.size.x - badge_w) * 0.5, badge_base), badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, badge_size, Color("2A1C16"))

func _pill(rect: Rect2, color: Color) -> void:
	if rect.size.x <= 0.5 or rect.size.y <= 0.5 or color.a <= 0.01:
		return
	var radius := minf(rect.size.y, rect.size.x) * 0.5
	var center_y := rect.position.y + rect.size.y * 0.5
	var left := Vector2(rect.position.x + radius, center_y)
	var right := Vector2(rect.end.x - radius, center_y)
	if right.x > left.x:
		draw_rect(Rect2(left.x, rect.position.y, right.x - left.x, rect.size.y), color)
	draw_circle(left, radius, color)
	if right.x > left.x + 0.5:
		draw_circle(right, radius, color)
