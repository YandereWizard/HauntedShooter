extends Node2D

## Short-lived juice. Not part of the simulation: a client can rebuild it from events.

## Muzzle flashes sit above the tracers and the window boards.
const LAYER_Z := 4000
## Capture holds the flash on its first frame so a still shows the muzzle.
var pin_muzzles := false

var _flashes: Array = []
var _bits: Array = []
var _fades: Array = []
var _numbers: Array = []

func _init() -> void:
	z_index = LAYER_Z

func clear() -> void:
	_flashes.clear()
	_bits.clear()
	_fades.clear()
	_numbers.clear()
	queue_redraw()

func number(at: Vector2, amount: float) -> void:
	if not Net.show_damage or amount <= 0.0:
		return
	_numbers.append({
		"pos": at + Vector2(0, -18),
		"text": str(int(round(amount))),
		"t": 0.0,
		"life": 0.7,
	})

func muzzle(at: Vector2, direction: Vector2 = Vector2.DOWN, style: String = "pistol") -> void:
	var dir := direction
	if dir.length_squared() < 0.0001:
		dir = Vector2.DOWN
	var life := 0.07
	var scale := 1.0
	if style == "rifle":
		life = 0.1
		scale = 1.7
	elif style == "smg":
		life = 0.045
		scale = 0.72
	_flashes.append({"pos": at, "dir": dir.normalized(), "t": 0.0, "life": life, "scale": scale, "style": style})

func splinters(at: Vector2) -> void:
	# Chips leave the boards beside the body, not a cloud over the shoes.
	var woods: Array[Color] = [
		Color("FFF3D2"),
		Color("F6C45A"),
		Color("FFE7A0"),
		Color("E7C48A"),
	]
	_bits.append({
		"pos": at,
		"vel": Vector2.ZERO,
		"t": 0.0,
		"life": 0.09,
		"color": Color(1.0, 0.94, 0.75, 0.95),
		"r": 9.0,
		"chip": false,
	})
	for i in 14:
		var outward := -1.0 if i < 7 else 1.0
		var speed := randf_range(70.0, 190.0)
		var side := outward * randf_range(18.0, 46.0)
		_bits.append({
			"pos": at + Vector2(side, randf_range(-28.0, 6.0)),
			"vel": Vector2(outward * speed, randf_range(-90.0, -10.0)),
			"t": 0.0,
			"life": randf_range(0.28, 0.48),
			"color": woods[i % woods.size()],
			"r": randf_range(3.4, 5.6),
			"grav": 280.0,
			"chip": true,
		})
	for i in 6:
		_bits.append({
			"pos": at + Vector2(randf_range(-36.0, 36.0), randf_range(-22.0, 4.0)),
			"vel": Vector2(randf_range(-40.0, 40.0), randf_range(-36.0, -8.0)),
			"t": 0.0,
			"life": randf_range(0.22, 0.4),
			"color": Color(0.82, 0.76, 0.66, 0.55),
			"r": randf_range(3.0, 5.2),
			"grav": 16.0,
			"chip": false,
		})

func hit(at: Vector2) -> void:
	for i in 4:
		var angle := randf() * TAU
		var speed := randf_range(40.0, 140.0)
		_bits.append({
			"pos": at,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.12, 0.22),
			"color": Color("FFE7A0"),
			"r": randf_range(2.0, 4.0),
		})

func death(tex: Texture2D, at: Vector2, fitted_scale: float, height: float) -> void:
	_fades.append({
		"tex": tex,
		"pos": at,
		"scale": fitted_scale,
		"t": 0.0,
		"life": 0.38,
	})
	for i in 7:
		var angle := randf() * TAU
		var speed := randf_range(30.0, 160.0)
		_bits.append({
			"pos": at + Vector2(0.0, -height * 0.45),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.2, 0.35),
			"color": Color("C8D0A8"),
			"r": randf_range(3.0, 6.0),
		})

func _process(delta: float) -> void:
	delta *= Net.presentation_scale
	if pin_muzzles:
		for flash in _flashes:
			flash["t"] = 0.0
	else:
		_advance(_flashes, delta)
	_advance(_bits, delta)
	_advance(_fades, delta)
	_advance(_numbers, delta)
	for bit in _bits:
		var vel: Vector2 = bit["vel"]
		bit["pos"] = (bit["pos"] as Vector2) + vel * delta
		if bit.has("grav"):
			vel.y += float(bit["grav"]) * delta
		bit["vel"] = vel * 0.92
	queue_redraw()

func _advance(items: Array, delta: float) -> void:
	var keep: Array = []
	for item in items:
		item["t"] = float(item["t"]) + delta
		if float(item["t"]) < float(item["life"]):
			keep.append(item)
	items.clear()
	for item in keep:
		items.append(item)

func _draw() -> void:
	for fade in _fades:
		var tex: Texture2D = fade["tex"]
		if tex == null:
			continue
		var life := float(fade["life"])
		var alpha := 1.0 - float(fade["t"]) / life
		var sc := float(fade["scale"]) * (1.0 + float(fade["t"]) * 0.6)
		var w := float(tex.get_width()) * sc
		var h := float(tex.get_height()) * sc
		var pos: Vector2 = fade["pos"]
		draw_texture_rect(tex, Rect2(pos.x - w * 0.5, pos.y - h, w, h), false, Color(1, 1, 1, alpha))
	for bit in _bits:
		var alpha := 1.0 - float(bit["t"]) / float(bit["life"])
		var color: Color = bit["color"]
		color.a *= alpha
		var pos: Vector2 = bit["pos"]
		if bool(bit.get("chip", false)):
			var vel: Vector2 = bit["vel"]
			var dir := vel.normalized() if vel.length_squared() > 4.0 else Vector2(0.3, -1.0).normalized()
			var side := Vector2(-dir.y, dir.x)
			var length := float(bit["r"]) * 2.4
			var quad := PackedVector2Array([
				pos + dir * length + side * 2.2,
				pos + dir * length - side * 2.2,
				pos - dir * length - side * 2.2,
				pos - dir * length + side * 2.2,
			])
			var edge := Color(0.28, 0.14, 0.06, color.a)
			draw_colored_polygon(quad, edge)
			var inner := PackedVector2Array([
				pos + dir * length * 0.62 + side * 1.1,
				pos + dir * length * 0.62 - side * 1.1,
				pos - dir * length * 0.62 - side * 1.1,
				pos - dir * length * 0.62 + side * 1.1,
			])
			draw_colored_polygon(inner, color)
		else:
			draw_circle(pos, float(bit["r"]), color)
	for flash in _flashes:
		_draw_muzzle(flash)
	var font := ThemeDB.fallback_font
	for pop in _numbers:
		var life := float(pop["life"])
		var t := clampf(float(pop["t"]) / life, 0.0, 1.0)
		var pos: Vector2 = pop["pos"] + Vector2(0, -28.0 * t)
		var color := Color("FFF6D0")
		color.a = 1.0 - t
		draw_string(font, pos + Vector2(-18, 0), str(pop["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)

func _draw_muzzle(flash: Dictionary) -> void:
	# A short bright streak along the shot. A convex quad, so it stays a flash
	# instead of a broken polygon beside the barrel.
	var life := float(flash["life"])
	var t := clampf(float(flash["t"]) / life, 0.0, 1.0)
	var alpha := 1.0 - t
	var pos: Vector2 = flash["pos"]
	var dir: Vector2 = flash["dir"]
	var side := Vector2(-dir.y, dir.x)
	var scale := float(flash.get("scale", 1.0))
	var length := lerpf(20.0, 8.0, t) * scale
	var base := pos - dir * 1.5
	var tip := pos + dir * length
	var width := 3.4 * scale
	var quad := PackedVector2Array([
		base + side * width,
		tip + side * width * 0.32,
		tip - side * width * 0.32,
		base - side * width,
	])
	var color := Color(1.0, 0.82, 0.28, alpha)
	if str(flash.get("style", "")) == "rifle":
		color = Color(1.0, 0.55, 0.16, alpha)
	elif str(flash.get("style", "")) == "smg":
		color = Color(1.0, 0.96, 0.82, alpha)
	draw_colored_polygon(quad, color)
	draw_circle(pos, lerpf(5.5, 2.4, t), Color(1.0, 0.96, 0.75, alpha))
	draw_circle(pos, lerpf(2.6, 1.2, t), Color(1.0, 1.0, 1.0, alpha))
