extends "res://scripts/weather/weather_layer.gd"

## Stylized comic-book rain streaks plus brief lightning flashes.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")
const RAIN_SHADER := preload("res://scripts/weather/comic_rain.gdshader")
const FLASH_SHADER := preload("res://scripts/weather/comic_flash.gdshader")

signal thunder(power: float)
signal lightning_flash(power: float)

var streaks: Array = []
var bolts: Array = []
var flash: float = 0.0
var _next_strike: float = 1.4
var _thunder_wait: float = -1.0
var _thunder_power: float = 0.0
var _rain: ColorRect
var _rain_mat: ShaderMaterial
var _flash_rect: ColorRect
var _flash_mat: ShaderMaterial


func _ready() -> void:
	_ensure_overlays()


func rebuild() -> void:
	super.rebuild()
	streaks.clear()
	var n := scaled_count(72)
	for i in n:
		streaks.append({
			"x": rng.randf_range(-40.0, 1960.0),
			"y": rng.randf_range(-80.0, 1080.0),
			"len": rng.randf_range(22.0, 40.0),
			"speed": rng.randf_range(780.0, 1180.0),
			"width": rng.randf_range(2.4, 4.0),
		})
	_ensure_overlays()
	_sync_overlays()


func tick(delta: float) -> void:
	super.tick(delta)
	if budget <= 0.001:
		flash = 0.0
		_sync_overlays()
		return
	for streak in streaks:
		streak["y"] = float(streak["y"]) + float(streak["speed"]) * delta
		streak["x"] = float(streak["x"]) + float(streak["speed"]) * 0.18 * delta
		if float(streak["y"]) > 1120.0:
			streak["y"] = rng.randf_range(-80.0, -10.0)
			streak["x"] = rng.randf_range(-40.0, 1960.0)
	flash = maxf(flash - delta * (14.0 if flash_reduction else 8.5), 0.0)
	_next_strike -= delta
	if _next_strike <= 0.0:
		cue_lightning(rng.randf_range(0.72, 1.0))
		_next_strike = rng.randf_range(2.4, 4.6)
	if _thunder_wait >= 0.0:
		_thunder_wait -= delta
		if _thunder_wait <= 0.0:
			thunder.emit(_thunder_power)
			_thunder_wait = -1.0
	var live: Array = []
	for bolt in bolts:
		bolt["age"] = float(bolt["age"]) + delta
		if float(bolt["age"]) <= float(bolt["life"]):
			live.append(bolt)
	bolts = live
	_sync_overlays()


func particle_count() -> int:
	return streaks.size()


func cue_lightning(power: float = 0.92) -> void:
	if budget <= 0.001:
		return
	var peak := power * (0.38 if flash_reduction else 1.0)
	flash = peak
	lightning_flash.emit(peak)
	var origin := Vector2(rng.randf_range(280.0, 1640.0), rng.randf_range(20.0, 90.0))
	var dir := -1.0 if rng.randf() < 0.5 else 1.0
	var points := PackedVector2Array([origin])
	var cursor := origin
	for _i in 6:
		cursor += Vector2(rng.randf_range(10.0, 34.0) * dir, rng.randf_range(28.0, 52.0))
		dir *= -1.0 if rng.randf() < 0.55 else 1.0
		points.append(cursor)
	bolts.append({
		"points": points,
		"age": 0.0,
		"life": 0.09 if flash_reduction else 0.14,
		"power": peak,
	})
	_thunder_wait = 0.32 + rng.randf_range(0.0, 0.18)
	_thunder_power = peak


func flash_amount() -> float:
	return flash


func _ensure_overlays() -> void:
	if _rain != null:
		return
	_rain = ColorRect.new()
	_rain.name = "RainWash"
	_rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain.position = Vector2.ZERO
	_rain.size = Vector2(1920.0, 1080.0)
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = RAIN_SHADER
	_rain.material = _rain_mat
	add_child(_rain)
	_flash_rect = ColorRect.new()
	_flash_rect.name = "FlashWash"
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.position = Vector2.ZERO
	_flash_rect.size = Vector2(1920.0, 1080.0)
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = FLASH_SHADER
	_flash_rect.material = _flash_mat
	add_child(_flash_rect)


func _sync_overlays() -> void:
	if _rain_mat != null:
		_rain_mat.set_shader_parameter("clock", clock)
		_rain_mat.set_shader_parameter("intensity", budget)
		_rain.visible = budget > 0.001
	if _flash_mat != null:
		_flash_mat.set_shader_parameter("flash", flash)
		_flash_mat.set_shader_parameter("reduced", 1.0 if flash_reduction else 0.0)
		_flash_rect.visible = flash > 0.01


func _draw() -> void:
	if budget <= 0.001:
		return
	for streak in streaks:
		var head := Vector2(float(streak["x"]), float(streak["y"]))
		var tail := head - Vector2(float(streak["len"]) * 0.18, float(streak["len"]))
		draw_line(tail, head, Color(Palette.RAIN.r, Palette.RAIN.g, Palette.RAIN.b, 0.78 * budget), float(streak["width"]) + 0.6, true)
		draw_circle(head, float(streak["width"]) * 0.9, Color(Palette.RAIN_HEAD.r, Palette.RAIN_HEAD.g, Palette.RAIN_HEAD.b, 0.95 * budget))
	for bolt in bolts:
		_draw_bolt(bolt)


func _draw_bolt(bolt: Dictionary) -> void:
	var life := float(bolt["life"])
	var age := float(bolt["age"])
	var fade := 1.0 - clampf(age / life, 0.0, 1.0)
	var alpha := fade * float(bolt["power"])
	if alpha <= 0.03:
		return
	var points: PackedVector2Array = bolt["points"]
	for i in points.size() - 1:
		draw_line(points[i], points[i + 1], Color(Palette.LIGHTNING_AMBER.r, Palette.LIGHTNING_AMBER.g, Palette.LIGHTNING_AMBER.b, alpha), 6.0, true)
		draw_line(points[i], points[i + 1], Color(Palette.LIGHTNING_CORE.r, Palette.LIGHTNING_CORE.g, Palette.LIGHTNING_CORE.b, alpha), 2.2, true)
	if points.size() > 2:
		draw_circle(points[2], 28.0, Color(Palette.LIGHTNING.r, Palette.LIGHTNING.g, Palette.LIGHTNING.b, alpha * 0.18))
