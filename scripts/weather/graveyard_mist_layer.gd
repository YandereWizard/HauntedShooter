extends "res://scripts/weather/weather_layer.gd"

## Layered drifting comic fog bands that sit at yard depth.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")
const FOG_SHADER := preload("res://scripts/weather/comic_fog.gdshader")

var bands: Array = []
var puffs: Array = []
var _wash: ColorRect
var _wash_mat: ShaderMaterial


func _ready() -> void:
	_ensure_wash()


func rebuild() -> void:
	super.rebuild()
	bands.clear()
	puffs.clear()
	var band_n := scaled_count(6)
	var puff_n := scaled_count(14)
	for i in band_n:
		var depth := float(i) / float(maxi(band_n - 1, 1))
		bands.append({
			"y": lerpf(640.0, 980.0, depth),
			"h": lerpf(46.0, 92.0, depth),
			"speed": lerpf(18.0, 42.0, depth) * (1.0 if i % 2 == 0 else -1.0),
			"phase": rng.randf() * TAU,
			"alpha": lerpf(0.16, 0.34, depth),
		})
	for i in puff_n:
		puffs.append({
			"x": rng.randf_range(-80.0, 2000.0),
			"y": rng.randf_range(680.0, 1020.0),
			"rx": rng.randf_range(70.0, 160.0),
			"ry": rng.randf_range(22.0, 48.0),
			"speed": rng.randf_range(12.0, 36.0) * (1.0 if i % 2 == 0 else -1.0),
			"phase": rng.randf() * TAU,
		})
	_ensure_wash()
	_sync_wash()


func tick(delta: float) -> void:
	super.tick(delta)
	_sync_wash()


func particle_count() -> int:
	return bands.size() + puffs.size()


func _ensure_wash() -> void:
	if _wash != null:
		return
	_wash = ColorRect.new()
	_wash.name = "FogWash"
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash.position = Vector2.ZERO
	_wash.size = Vector2(1920.0, 1080.0)
	_wash_mat = ShaderMaterial.new()
	_wash_mat.shader = FOG_SHADER
	_wash.material = _wash_mat
	add_child(_wash)


func _sync_wash() -> void:
	if _wash_mat == null:
		return
	_wash_mat.set_shader_parameter("clock", clock)
	_wash_mat.set_shader_parameter("intensity", budget)
	_wash.visible = budget > 0.001


func _draw() -> void:
	if budget <= 0.001:
		return
	for band in bands:
		_draw_band(band)
	for puff in puffs:
		_draw_puff(puff)


func _draw_band(band: Dictionary) -> void:
	var y := float(band["y"]) + sin(clock * 0.7 + float(band["phase"])) * 6.0
	var h := float(band["h"])
	var speed := float(band["speed"])
	var shift := fposmod(clock * speed, 280.0)
	var alpha := float(band["alpha"]) * budget
	var fill := Color(Palette.MIST.r, Palette.MIST.g, Palette.MIST.b, alpha)
	var ink := Color(Palette.MIST_INK.r, Palette.MIST_INK.g, Palette.MIST_INK.b, alpha * 0.85)
	var points := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		var t := float(i) / float(steps)
		var x := -140.0 + t * 2200.0 - shift
		var scallop := sin(t * TAU * 4.0 + float(band["phase"]) + clock * 0.8) * 10.0
		points.append(Vector2(x, y - h * 0.45 + scallop))
	for i in steps + 1:
		var t := 1.0 - float(i) / float(steps)
		var x := -140.0 + t * 2200.0 - shift
		var scallop := sin(t * TAU * 3.0 - float(band["phase"])) * 8.0
		points.append(Vector2(x, y + h * 0.5 + scallop))
	ink_poly(points, fill, ink, 2.6)
	draw_line(Vector2(-40.0, y - h * 0.28), Vector2(1960.0, y - h * 0.22), Color(Palette.MOON.r, Palette.MOON.g, Palette.MOON.b, alpha * 0.45), 2.0, true)


func _draw_puff(puff: Dictionary) -> void:
	var x := fposmod(float(puff["x"]) + clock * float(puff["speed"]) + 120.0, 2160.0) - 120.0
	var y := float(puff["y"]) + sin(clock * 0.9 + float(puff["phase"])) * 8.0
	var rx := float(puff["rx"])
	var ry := float(puff["ry"])
	var fill := Color(Palette.MIST_PURPLE.r, Palette.MIST_PURPLE.g, Palette.MIST_PURPLE.b, 0.18 * budget)
	var ink := Color(Palette.MIST_INK.r, Palette.MIST_INK.g, Palette.MIST_INK.b, 0.35 * budget)
	var points := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		var wobble := 1.0 + 0.08 * sin(a * 3.0 + float(puff["phase"]))
		points.append(Vector2(x + cos(a) * rx * wobble, y + sin(a) * ry * wobble))
	ink_poly(points, fill, ink, 2.0)
