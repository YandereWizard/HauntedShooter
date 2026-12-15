extends Node2D

## Soul wisps are presentation only. The simulation has already credited the XP.

const MAX_WISPS := 24
const FLASH_HEAVY := 16.0

var defender_pos := Vector2(1100, 236)
var _flight: Array = []
var _swirl: Array = []
var _seq := 0
var _hud = null
var _sfx = null
var _streak := 0
var _since_chime := 10.0

func bind(hud, sfx) -> void:
	_hud = hud
	_sfx = sfx

func xp_flying() -> bool:
	return not _flight.is_empty()

func count() -> int:
	return _flight.size()

func mean_progress() -> float:
	if _flight.is_empty():
		return 1.0
	var total := 0.0
	for wisp in _flight:
		total += clampf(float(wisp["t"]) / float(wisp["dur"]), 0.0, 1.0)
	return total / float(_flight.size())

func clear_flight() -> void:
	_flight.clear()
	_swirl.clear()
	queue_redraw()

func spawn_xp(origin: Vector2, amount: float, audible: bool) -> void:
	if amount <= 0.0:
		return
	var heavy := amount >= FLASH_HEAVY
	var want := 4 if heavy else 2
	var room := MAX_WISPS - _flight.size()
	if room <= 0:
		_merge_into_largest(amount)
		return
	var count := mini(want, room)
	var share := amount / float(count)
	var radius := 13.5 if heavy else 8.4
	if count < want:
		radius *= sqrt(float(want) / float(count))
	radius = clampf(radius, 5.0, 15.0)
	for i in count:
		var side := -1.0 if (_seq + i) % 2 == 0 else 1.0
		var spread := (float(i) - float(count - 1) * 0.5) * 16.0
		_flight.append({
			"origin": origin + Vector2(spread, -float(i) * 8.0),
			"side": side,
			"rise": 96.0 + float(i) * 14.0,
			"xp": share,
			"radius": radius,
			"t": 0.0,
			"dur": 0.85 + float((_seq + i) % 4) * 0.08,
			"audible": audible,
		})
	_seq += count

func start_swirl() -> void:
	_swirl.clear()
	for i in 7:
		_swirl.append({
			"angle": float(i) / 7.0 * TAU,
			"radius": 28.0 + float(i % 3) * 7.0,
			"spin": 8.5,
			"size": 7.4 if i % 2 == 0 else 5.6,
			"t": 0.0,
		})

func _merge_into_largest(amount: float) -> void:
	if _flight.is_empty():
		return
	var best: Dictionary = _flight[0]
	for wisp in _flight:
		if float(wisp["xp"]) > float(best["xp"]):
			best = wisp
	best["xp"] = float(best["xp"]) + amount
	best["radius"] = clampf(5.6 * sqrt(float(best["xp"]) / 5.5), 5.0, 15.0)

func _pace() -> float:
	# The smoke test preloads this script before the autoload name exists.
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return 1.0
	var net := (loop as SceneTree).root.get_node_or_null("Net")
	if net == null:
		return 1.0
	return float(net.get("presentation_scale"))

func _process(delta: float) -> void:
	delta *= _pace()
	_since_chime += delta
	var target := _home()
	var keep: Array = []
	for wisp in _flight:
		wisp["t"] = float(wisp["t"]) + delta
		if float(wisp["t"]) >= float(wisp["dur"]):
			_land(wisp)
		else:
			keep.append(wisp)
	_flight = keep
	if not _swirl.is_empty():
		var alive := false
		for mote in _swirl:
			mote["t"] = float(mote["t"]) + delta
			mote["angle"] = float(mote["angle"]) + float(mote["spin"]) * delta
			if float(mote["t"]) < 0.4:
				alive = true
		if not alive:
			_swirl.clear()
	queue_redraw()

func _home() -> Vector2:
	if _hud != null and _hud.has_method("xp_home"):
		return _hud.xp_home()
	return Vector2(960, 1060)

func _land(wisp: Dictionary) -> void:
	if _hud != null:
		_hud.on_wisp_landed(float(wisp["xp"]))
	if not bool(wisp["audible"]) or _sfx == null:
		return
	if _since_chime > 0.45:
		_streak = 0
	else:
		_streak = mini(_streak + 1, 6)
	_since_chime = 0.0
	_sfx.play("chime", 1.0 + float(_streak) * 0.07)

func _draw() -> void:
	var target := _home()
	for wisp in _flight:
		var pos := _flight_pos(wisp, target)
		var prev: Vector2 = wisp.get("pos", pos)
		wisp["pos"] = pos
		var back := prev - pos
		_draw_soul(pos, float(wisp["radius"]), back)
	var life := 0.4
	for mote in _swirl:
		var u := clampf(float(mote["t"]) / life, 0.0, 1.0)
		var fade := sin(clampf(u, 0.0, 1.0) * PI)
		var arm := float(mote["radius"]) * lerpf(0.55, 1.0, smoothstep(0.0, 0.35, u))
		var pos := defender_pos + Vector2(cos(float(mote["angle"])), sin(float(mote["angle"]))) * arm
		var tangent := Vector2(-sin(float(mote["angle"])), cos(float(mote["angle"])))
		_draw_soul(pos, float(mote["size"]) * lerpf(0.8, 1.0, fade), -tangent, fade)

func _flight_pos(wisp: Dictionary, target: Vector2) -> Vector2:
	var u := clampf(float(wisp["t"]) / float(wisp["dur"]), 0.0, 1.0)
	var origin: Vector2 = wisp["origin"]
	var side := float(wisp["side"])
	var risen := origin + Vector2(side * 14.0, -float(wisp["rise"]))
	if u < 0.2:
		return origin.lerp(risen, smoothstep(0.0, 1.0, u / 0.2))
	var home_u := smoothstep(0.0, 1.0, (u - 0.2) / 0.8)
	# The control sits in the night sky, under the HUD, so the curve crosses
	# both the grass and the sky on the way to the bar.
	var ctrl := Vector2((risen.x + target.x) * 0.5 + side * 260.0, 190.0)
	return _quad(risen, ctrl, target, home_u)

func _quad(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * u * u + b * 2.0 * u * t + c * t * t

func _draw_soul(pos: Vector2, radius: float, back: Vector2, alpha: float = 1.0) -> void:
	# Tight rings, not a wide faint halo, so the glow stays a cartoon wisp.
	var tail := back
	if tail.length_squared() > 0.01:
		tail = tail.normalized()
	else:
		tail = Vector2(0, 1)
	var glow := Color(0.35, 0.95, 0.88, 0.34 * alpha)
	var rim := Color(0.04, 0.16, 0.18, 0.95 * alpha)
	var body := Color(0.55, 0.98, 0.92, alpha)
	var hot := Color(0.92, 1.0, 0.98, alpha)
	draw_circle(pos + tail * radius * 1.15, radius * 0.62, Color(body.r, body.g, body.b, 0.7 * alpha))
	draw_circle(pos, radius * 1.7, glow)
	draw_circle(pos, radius * 1.16, rim)
	draw_circle(pos, radius, body)
	draw_circle(pos + Vector2(-radius * 0.22, -radius * 0.28), radius * 0.32, hot)
