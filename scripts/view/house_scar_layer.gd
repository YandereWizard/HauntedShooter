extends Node2D

## Rooftop and facade scars for House HP tiers. Drawn in the cartoon-comic
## house palette so the warm windows stay readable. Stage 0 is a clean roof.

var config: MatchConfig
var stage: StageData
## 0 pristine, 1 chipped, 2 splintered, 3 urgent. Lerps so a repair can fade.
var shown: float = 0.0
var clock: float = 0.0
var repair_left: float = 0.0
## Front-rail chips sit on the lip the defenders walk behind.
var rail_pass := false

const _WOOD := Color(0.42, 0.26, 0.16, 1.0)
const _WOOD_DARK := Color(0.22, 0.12, 0.08, 1.0)
const _CHIP := Color(0.62, 0.40, 0.24, 1.0)
const _BOARD := Color(0.50, 0.34, 0.20, 1.0)
const _CRACK := Color(0.16, 0.10, 0.08, 0.92)
const _DUST := Color(0.72, 0.62, 0.48, 1.0)
const _SPARK := Color(1.0, 0.82, 0.38, 1.0)
const _SMOKE := Color(0.38, 0.34, 0.36, 1.0)
const _WARN := Color(1.0, 0.62, 0.28, 1.0)
const _SPARKLE := Color(1.0, 0.94, 0.62, 1.0)


func setup(match_config: MatchConfig, stage_data: StageData, for_rail: bool = false) -> void:
	config = match_config
	stage = stage_data
	rail_pass = for_rail
	z_as_relative = not for_rail
	z_index = 2501 if for_rail else 8


func _draw() -> void:
	if config == null:
		return
	if rail_pass:
		_draw_front_rail()
		if repair_left > 0.0:
			_draw_repair_burst(_rail_center(), 0.72)
		return
	_draw_rooftop()
	_draw_facade()
	if repair_left > 0.0:
		_draw_repair_burst(Vector2(config.mansion_center_x, 168.0), 1.0)
		_draw_repair_burst(Vector2(config.mansion_center_x - 40.0, 310.0), 0.78)


func _tier(index: int) -> float:
	return clampf(shown - float(index - 1), 0.0, 1.0)


func _roof_span() -> Vector2:
	return Vector2(config.walk_x_min - 18.0, config.walk_x_max + 36.0)


func _rail_center() -> Vector2:
	return Vector2((config.walk_x_min + config.walk_x_max) * 0.5, config.player_feet_y + 4.0)


func _chimney() -> Vector2:
	if stage != null and str(stage.id) == "cemetery":
		return Vector2(config.mansion_center_x + 86.0, 78.0)
	if stage != null and str(stage.id) == "orchard":
		return Vector2(config.mansion_center_x + 118.0, 92.0)
	return Vector2(config.mansion_center_x + 208.0, 72.0)


func _draw_rooftop() -> void:
	var t1 := _tier(1)
	var t2 := _tier(2)
	var t3 := _tier(3)
	if t1 <= 0.01 and repair_left <= 0.0:
		return
	var span := _roof_span()
	var rail_y := 86.0
	if t1 > 0.01:
		_chip_run(span.x + 18.0, span.y - 24.0, rail_y, 14, t1, 11)
		_missing_baluster(span.x + 58.0, rail_y, t1)
		_missing_baluster(span.x + 148.0, rail_y, t1)
		_missing_baluster(span.x + 246.0, rail_y, t1 * 0.9)
		_missing_baluster(span.x + 338.0, rail_y, t1 * 0.85)
		_crack_shutter(Vector2(config.mansion_center_x - 78.0, 198.0), t1)
		_crack_shutter(Vector2(config.mansion_center_x + 162.0, 198.0), t1 * 0.92)
		_flicker_window(Vector2(config.mansion_center_x + 162.0, 206.0), t1, 7.4)
	if t2 > 0.01:
		_splinter_rail(span.x + 40.0, span.y - 50.0, rail_y + 2.0, t2)
		_board_patch(Vector2(config.mansion_center_x - 96.0, 188.0), 42.0, 36.0, t2)
		_board_patch(Vector2(config.mansion_center_x + 142.0, 190.0), 40.0, 34.0, t2 * 0.9)
		_board_patch(Vector2(config.mansion_center_x - 118.0, 248.0), 38.0, 20.0, t2)
		_rising_dust(Vector2(config.mansion_center_x - 20.0, 118.0), t2)
		_sparks(Vector2(config.mansion_center_x + 54.0, 108.0), t2)
	if t3 > 0.01:
		_urgent_cracks(t3)
		_smoke_chimney(_chimney(), t3)
		_warning_glow(t3)
		_flicker_window(Vector2(config.mansion_center_x - 78.0, 206.0), t3, 11.0)
		_board_patch(Vector2(config.mansion_center_x + 28.0, 188.0), 36.0, 32.0, t3)


func _draw_facade() -> void:
	var t2 := _tier(2)
	var t3 := _tier(3)
	if t2 > 0.01:
		_board_patch(Vector2(config.mansion_center_x - 168.0, 338.0), 30.0, 20.0, t2)
		_rising_dust(Vector2(config.mansion_center_x + 140.0, 360.0), t2 * 0.7)
	if t3 > 0.01:
		_facade_crack(Vector2(config.mansion_center_x - 36.0, 300.0), 46.0, t3)
		_facade_crack(Vector2(config.mansion_center_x + 72.0, 318.0), 38.0, t3 * 0.88)


func _draw_front_rail() -> void:
	var t1 := _tier(1)
	var t2 := _tier(2)
	var t3 := _tier(3)
	if t1 <= 0.01:
		return
	var left := config.walk_x_min - 20.0
	var right := config.walk_x_max + 20.0
	var y := config.player_feet_y + 2.0
	_chip_run(left + 12.0, right - 12.0, y, 9, t1, 19)
	if t2 > 0.01:
		_splinter_rail(left + 30.0, right - 30.0, y + 1.0, t2)
	if t3 > 0.01:
		_chip_run(left + 8.0, right - 8.0, y + 6.0, 6, t3, 29)
		draw_line(Vector2(left + 80.0, y - 8.0), Vector2(left + 118.0, y + 10.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.7 * t3), 2.0, true)


func _chip_run(left: float, right: float, y: float, count: int, alpha: float, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1700 + salt
	for i in count:
		var t := (float(i) + 0.35) / float(count)
		var x := lerpf(left, right, t) + rng.randf_range(-6.0, 6.0)
		var w := rng.randf_range(7.0, 13.0)
		var h := rng.randf_range(3.0, 6.0)
		draw_rect(Rect2(x, y + rng.randf_range(-3.0, 4.0), w + 3.0, h + 2.0), Color(_CHIP.r, _CHIP.g, _CHIP.b, 0.92 * alpha))
		draw_rect(Rect2(x + 1.0, y + 1.0, w * 0.45, 2.0), Color(_WOOD_DARK.r, _WOOD_DARK.g, _WOOD_DARK.b, 0.85 * alpha))


func _missing_baluster(x: float, y: float, alpha: float) -> void:
	draw_rect(Rect2(x, y - 16.0, 7.0, 22.0), Color(0.08, 0.06, 0.08, 0.55 * alpha))
	draw_line(Vector2(x - 2.0, y - 14.0), Vector2(x + 10.0, y + 8.0), Color(_WOOD_DARK.r, _WOOD_DARK.g, _WOOD_DARK.b, 0.9 * alpha), 2.2, true)


func _splinter_rail(left: float, right: float, y: float, alpha: float) -> void:
	var marks := [0.12, 0.31, 0.48, 0.67, 0.84]
	for i in marks.size():
		var x := lerpf(left, right, float(marks[i]))
		var lean := -7.0 if i % 2 == 0 else 8.0
		draw_line(Vector2(x, y - 10.0), Vector2(x + lean, y + 12.0), Color(_WOOD.r, _WOOD.g, _WOOD.b, 0.9 * alpha), 2.4, true)
		draw_line(Vector2(x + 3.0, y - 8.0), Vector2(x + lean * 0.4, y + 8.0), Color(_CHIP.r, _CHIP.g, _CHIP.b, 0.75 * alpha), 1.4, true)
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(x - 3.0, y + 10.0),
				Vector2(x + 5.0, y + 8.0),
				Vector2(x + 1.0, y + 16.0),
			]),
			Color(_WOOD_DARK.r, _WOOD_DARK.g, _WOOD_DARK.b, 0.8 * alpha)
		)


func _crack_shutter(at: Vector2, alpha: float) -> void:
	draw_rect(Rect2(at.x - 20.0, at.y - 22.0, 10.0, 42.0), Color(_WOOD.r, _WOOD.g, _WOOD.b, 0.82 * alpha))
	draw_rect(Rect2(at.x + 12.0, at.y - 22.0, 10.0, 42.0), Color(_WOOD.r, _WOOD.g, _WOOD.b, 0.82 * alpha))
	draw_line(at + Vector2(-18.0, -14.0), at + Vector2(-12.0, 16.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.95 * alpha), 2.2, true)
	draw_line(at + Vector2(14.0, -12.0), at + Vector2(20.0, 18.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.92 * alpha), 2.0, true)
	draw_line(at + Vector2(-16.0, 2.0), at + Vector2(-8.0, 8.0), Color(_CHIP.r, _CHIP.g, _CHIP.b, 0.8 * alpha), 1.6, true)


func _flicker_window(at: Vector2, alpha: float, rate: float) -> void:
	var flicker := 0.45 + 0.55 * absf(sin(clock * rate))
	var glow := Color(1.0, 0.78, 0.32, 0.22 * alpha * flicker)
	DrawUtil.ellipse(self, at, 16.0, 20.0, glow, 12)
	if flicker < 0.55:
		draw_rect(Rect2(at.x - 10.0, at.y - 14.0, 20.0, 28.0), Color(0.12, 0.08, 0.06, 0.28 * alpha))


func _board_patch(at: Vector2, w: float, h: float, alpha: float) -> void:
	draw_rect(Rect2(at.x, at.y, w, h), Color(_BOARD.r, _BOARD.g, _BOARD.b, 0.94 * alpha))
	draw_rect(Rect2(at.x, at.y, w, 3.0), Color(_WOOD_DARK.r, _WOOD_DARK.g, _WOOD_DARK.b, 0.85 * alpha))
	draw_rect(Rect2(at.x, at.y + h * 0.45, w, 3.0), Color(_WOOD_DARK.r, _WOOD_DARK.g, _WOOD_DARK.b, 0.7 * alpha))
	draw_line(Vector2(at.x + 3.0, at.y + 3.0), Vector2(at.x + w - 3.0, at.y + h - 3.0), Color(_CHIP.r, _CHIP.g, _CHIP.b, 0.7 * alpha), 1.8, true)
	draw_circle(at + Vector2(5.0, 5.0), 1.3, Color(0.18, 0.12, 0.08, 0.8 * alpha))
	draw_circle(at + Vector2(w - 5.0, h - 5.0), 1.3, Color(0.18, 0.12, 0.08, 0.8 * alpha))


func _rising_dust(at: Vector2, alpha: float) -> void:
	for i in 5:
		var phase := fposmod(clock * (0.55 + float(i) * 0.08) + float(i) * 0.37, 1.0)
		var p := at + Vector2(sin(clock * 1.4 + float(i)) * 10.0 + float(i - 2) * 7.0, -phase * 36.0)
		var a := (1.0 - phase) * 0.28 * alpha
		DrawUtil.ellipse(self, p, 5.0 + phase * 4.0, 3.0 + phase * 2.0, Color(_DUST.r, _DUST.g, _DUST.b, a), 8)


func _sparks(at: Vector2, alpha: float) -> void:
	for i in 4:
		var phase := fposmod(clock * 1.8 + float(i) * 0.23, 1.0)
		if phase > 0.72:
			continue
		var p := at + Vector2(float(i - 1) * 8.0 + sin(clock * 6.0 + float(i)) * 3.0, -phase * 22.0)
		draw_rect(Rect2(p.x, p.y, 2.0, 2.0), Color(_SPARK.r, _SPARK.g, _SPARK.b, (1.0 - phase) * 0.85 * alpha))


func _urgent_cracks(alpha: float) -> void:
	var cx := config.mansion_center_x
	draw_line(Vector2(cx - 150.0, 148.0), Vector2(cx - 128.0, 214.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.95 * alpha), 3.0, true)
	draw_line(Vector2(cx - 128.0, 214.0), Vector2(cx - 148.0, 268.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.9 * alpha), 2.4, true)
	draw_line(Vector2(cx + 40.0, 140.0), Vector2(cx + 62.0, 210.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.94 * alpha), 2.8, true)
	draw_line(Vector2(cx + 188.0, 108.0), Vector2(cx + 170.0, 176.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.9 * alpha), 2.4, true)
	draw_line(Vector2(cx - 20.0, 96.0), Vector2(cx + 8.0, 132.0), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.88 * alpha), 2.2, true)


func _facade_crack(at: Vector2, length: float, alpha: float) -> void:
	draw_line(at, at + Vector2(8.0, length * 0.45), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.86 * alpha), 2.0, true)
	draw_line(at + Vector2(8.0, length * 0.45), at + Vector2(-4.0, length), Color(_CRACK.r, _CRACK.g, _CRACK.b, 0.8 * alpha), 1.7, true)


func _smoke_chimney(at: Vector2, alpha: float) -> void:
	for i in 6:
		var phase := fposmod(clock * 0.42 + float(i) * 0.16, 1.0)
		var p := at + Vector2(sin(clock * 1.1 + float(i) * 0.8) * (6.0 + phase * 10.0), -8.0 - phase * 52.0)
		var a := (1.0 - phase) * 0.55 * alpha
		DrawUtil.ellipse(self, p, 10.0 + phase * 16.0, 7.0 + phase * 11.0, Color(_SMOKE.r, _SMOKE.g, _SMOKE.b, a), 12)
		DrawUtil.ellipse(self, p + Vector2(3.0, -2.0), 6.0 + phase * 8.0, 4.0 + phase * 6.0, Color(0.55, 0.50, 0.48, a * 0.55), 10)


func _warning_glow(alpha: float) -> void:
	var pulse := 0.55 + 0.45 * absf(sin(clock * 5.2))
	var warm := Color(_WARN.r, _WARN.g, _WARN.b, 0.24 * alpha * pulse)
	DrawUtil.ellipse(self, Vector2(config.mansion_center_x, 300.0), 230.0, 160.0, warm, 18)
	DrawUtil.ellipse(self, Vector2(config.mansion_center_x, 168.0), 180.0, 80.0, Color(_WARN.r, _WARN.g, 0.22, 0.20 * alpha * pulse), 16)
	DrawUtil.ellipse(self, _chimney() + Vector2(0.0, 8.0), 28.0, 18.0, Color(1.0, 0.48, 0.18, 0.28 * alpha * pulse), 12)


func _draw_repair_burst(at: Vector2, scale: float) -> void:
	var life := clampf(repair_left / 0.48, 0.0, 1.0)
	var fade := life * life
	for i in 8:
		var ang := float(i) / 8.0 * TAU + (1.0 - life) * 1.4
		var dist := (18.0 + (1.0 - life) * 34.0) * scale
		var p := at + Vector2(cos(ang), sin(ang) * 0.62) * dist
		var arm := 3.0 + fade * 4.0
		var col := Color(_SPARKLE.r, _SPARKLE.g, _SPARKLE.b, 0.9 * fade)
		draw_line(p + Vector2(-arm, 0.0), p + Vector2(arm, 0.0), col, 1.6)
		draw_line(p + Vector2(0.0, -arm), p + Vector2(0.0, arm), col, 1.6)
		draw_circle(p, 1.6, Color(1.0, 0.98, 0.86, 0.85 * fade))
	for i in 6:
		var dust := at + Vector2(float(i - 2) * 11.0 * scale, 8.0 + (1.0 - life) * 10.0)
		DrawUtil.ellipse(self, dust, 6.0 * scale, 3.2 * scale, Color(_DUST.r, _DUST.g, _DUST.b, 0.34 * fade), 8)
	# Tiny hammer-head ticks so the burst reads as a repair, not a hit spark.
	var hammer := at + Vector2(22.0 * scale, -10.0 * scale)
	draw_rect(Rect2(hammer.x, hammer.y, 10.0 * scale, 4.0 * scale), Color(0.72, 0.74, 0.78, 0.8 * fade))
	draw_rect(Rect2(hammer.x + 8.0 * scale, hammer.y + 3.0 * scale, 2.2 * scale, 12.0 * scale), Color(_WOOD.r, _WOOD.g, _WOOD.b, 0.85 * fade))
