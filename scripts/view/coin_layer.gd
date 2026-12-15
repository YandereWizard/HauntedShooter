extends Node2D

## Coin pops are presentation. The simulation already paid the killer.

const MAX_COINS := 16

var _flight: Array = []
var _hud = null
var _sfx = null
var _since := 10.0

func _pace() -> float:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return 1.0
	var net := (loop as SceneTree).root.get_node_or_null("Net")
	if net == null:
		return 1.0
	return float(net.get("presentation_scale"))


func bind(hud, sfx) -> void:
	_hud = hud
	_sfx = sfx


func spawn(origin: Vector2, amount: int, fly: bool, audible: bool) -> void:
	if amount <= 0:
		return
	var count := mini(amount, 5)
	var room := MAX_COINS - _flight.size()
	if room <= 0:
		return
	count = mini(count, room)
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		_flight.append({
			"origin": origin + Vector2(side * (8.0 + float(i) * 7.0), -10.0 - float(i) * 6.0),
			"side": side,
			"rise": 72.0 + float(i) * 10.0,
			"t": 0.0,
			"dur": 0.72 + float(i) * 0.06,
			"fly": fly,
			"audible": audible and i == 0,
			"r": 7.2 if amount < 3 else 8.4,
		})


func _process(delta: float) -> void:
	delta *= _pace()
	_since += delta
	if _flight.is_empty():
		return
	var keep: Array = []
	for coin in _flight:
		coin["t"] = float(coin["t"]) + delta
		if float(coin["t"]) >= float(coin["dur"]):
			_land(coin)
		else:
			keep.append(coin)
	_flight = keep
	queue_redraw()


func _land(coin: Dictionary) -> void:
	if not bool(coin["audible"]) or _sfx == null:
		return
	if _since < 0.08:
		return
	_since = 0.0
	_sfx.play("coin", randf_range(0.96, 1.08))


func _draw() -> void:
	var target := _home()
	for coin in _flight:
		var pos := _pos(coin, target)
		_draw_coin(pos, float(coin["r"]), float(coin["t"]) / float(coin["dur"]))


func _home() -> Vector2:
	if _hud != null and _hud.has_method("coin_home"):
		return _hud.coin_home()
	return Vector2(1680, 70)


func _pos(coin: Dictionary, target: Vector2) -> Vector2:
	var u := clampf(float(coin["t"]) / float(coin["dur"]), 0.0, 1.0)
	var origin: Vector2 = coin["origin"]
	var risen := origin + Vector2(float(coin["side"]) * 10.0, -float(coin["rise"]))
	if u < 0.22:
		return origin.lerp(risen, smoothstep(0.0, 1.0, u / 0.22))
	if not bool(coin["fly"]):
		var fade_u := (u - 0.22) / 0.78
		return risen + Vector2(0, -18.0 * fade_u)
	var home_u := smoothstep(0.0, 1.0, (u - 0.22) / 0.78)
	var ctrl := Vector2((risen.x + target.x) * 0.5, minf(risen.y, target.y) - 80.0)
	var a := risen.lerp(ctrl, home_u)
	return a.lerp(ctrl.lerp(target, home_u), home_u)


func _draw_coin(pos: Vector2, radius: float, u: float) -> void:
	var alpha := 1.0
	if u > 0.82:
		alpha = clampf((1.0 - u) / 0.18, 0.0, 1.0)
	draw_circle(pos, radius + 1.6, Color(0.28, 0.16, 0.04, alpha))
	draw_circle(pos, radius, Color(0.95, 0.74, 0.22, alpha))
	draw_circle(pos + Vector2(-radius * 0.28, -radius * 0.3), radius * 0.34, Color(1.0, 0.92, 0.6, alpha))
