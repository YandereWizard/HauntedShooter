extends Node2D

## XP orbs are presentation only. The simulation has already credited the XP.
## Small mobs drop one pale orb. Bigger bodies burst a cluster that scatters,
## settles, then magnets to the defender before the HUD banks the amount.

const MAX_WISPS := 48
const BURST_TIME := 0.38
const SETTLE_TIME := 0.22
const MAGNET_RANGE := 34.0
const GRAVITY := 980.0

var defender_pos := Vector2(1100, 236)
var _flight: Array = []
var _swirl: Array = []
var _pops: Array = []
var _seq := 0
var _hud = null
var _sfx = null
var _streak := 0
var _since_chime := 10.0
var _clock := 0.0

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
	for orb in _flight:
		total += _progress_of(orb)
	return total / float(_flight.size())

func clear_flight() -> void:
	_flight.clear()
	_swirl.clear()
	_pops.clear()
	queue_redraw()

func spawn_xp(origin: Vector2, amount: float, audible: bool) -> void:
	if amount <= 0.0:
		return
	var type_id := "regular_zombie"
	if amount >= 48.0:
		type_id = "grave_colossus"
	elif amount >= 22.0:
		type_id = "troll"
	elif amount >= 16.0:
		type_id = "heavy_zombie"
	elif amount >= 12.0:
		type_id = "ghoul"
	spawn_orbs(origin, XpOrbs.drops(type_id, amount), audible)

func spawn_orbs(origin: Vector2, orbs: Array, audible: bool) -> void:
	if orbs.is_empty():
		return
	var room := MAX_WISPS - _flight.size()
	if room <= 0:
		_merge_into_largest(XpOrbs.total(orbs), _richest_tier(orbs))
		return
	var spawned := 0
	for i in orbs.size():
		var row: Dictionary = orbs[i]
		var amount := float(row.get("xp", 0.0))
		if amount <= 0.0:
			continue
		if spawned >= room:
			_merge_into_largest(amount, str(row.get("tier", XpOrbs.TIER_SMALL)))
			continue
		_flight.append(_make_orb(origin, str(row.get("tier", XpOrbs.TIER_SMALL)), amount, audible, i, orbs.size()))
		spawned += 1
	_seq += spawned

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

func orb_tiers() -> PackedStringArray:
	var out := PackedStringArray()
	for orb in _flight:
		out.append(str(orb.get("tier", XpOrbs.TIER_SMALL)))
	return out

func _make_orb(origin: Vector2, tier: String, amount: float, audible: bool, index: int, total: int) -> Dictionary:
	var spread := 0.0
	if total > 1:
		spread = (float(index) - float(total - 1) * 0.5) * (28.0 if tier != XpOrbs.TIER_LARGE else 38.0)
	var side := -1.0 if (_seq + index) % 2 == 0 else 1.0
	var kick := 96.0 + float((_seq + index) % 5) * 12.0
	if tier == XpOrbs.TIER_MEDIUM:
		kick += 22.0
	elif tier == XpOrbs.TIER_LARGE:
		kick += 40.0
	var ground := origin.y + 18.0 + float(index % 3) * 4.0
	return {
		"origin": origin + Vector2(spread * 0.35, -8.0),
		"pos": origin + Vector2(spread * 0.35, -8.0),
		"vel": Vector2(side * (58.0 + absf(spread) * 1.7) + spread * 2.2, -kick),
		"ground": ground,
		"tier": tier,
		"xp": amount,
		"radius": _radius_for(tier),
		"phase": "burst",
		"t": 0.0,
		"age": 0.0,
		"bounces": 0,
		"audible": audible,
		"spin": float((_seq + index) % 7) * 0.4,
	}

func _radius_for(tier: String) -> float:
	match tier:
		XpOrbs.TIER_LARGE:
			return 21.0
		XpOrbs.TIER_MEDIUM:
			return 14.2
		_:
			return 9.0

func _richest_tier(orbs: Array) -> String:
	var best := XpOrbs.TIER_SMALL
	for orb in orbs:
		var tier := str(orb.get("tier", XpOrbs.TIER_SMALL))
		if tier == XpOrbs.TIER_LARGE:
			return XpOrbs.TIER_LARGE
		if tier == XpOrbs.TIER_MEDIUM:
			best = XpOrbs.TIER_MEDIUM
	return best

func _merge_into_largest(amount: float, tier: String) -> void:
	if _flight.is_empty():
		return
	var best: Dictionary = _flight[0]
	for orb in _flight:
		if float(orb["xp"]) > float(best["xp"]):
			best = orb
	best["xp"] = float(best["xp"]) + amount
	if tier == XpOrbs.TIER_LARGE or str(best.get("tier", "")) == XpOrbs.TIER_LARGE:
		best["tier"] = XpOrbs.TIER_LARGE
	elif tier == XpOrbs.TIER_MEDIUM or str(best.get("tier", "")) == XpOrbs.TIER_MEDIUM:
		best["tier"] = XpOrbs.TIER_MEDIUM
	best["radius"] = _radius_for(str(best["tier"]))

func _progress_of(orb: Dictionary) -> float:
	var phase := str(orb.get("phase", "burst"))
	if phase == "burst":
		return clampf(float(orb["t"]) / BURST_TIME, 0.0, 1.0) * 0.28
	if phase == "settle":
		return 0.28 + clampf(float(orb["t"]) / SETTLE_TIME, 0.0, 1.0) * 0.16
	if phase == "magnet":
		return 0.44 + clampf(float(orb["t"]) / 0.7, 0.0, 1.0) * 0.56
	return 1.0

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
	_clock += delta
	_since_chime += delta
	var keep: Array = []
	for orb in _flight:
		_step_orb(orb, delta)
		if str(orb.get("phase", "")) == "gone":
			_land(orb)
		else:
			keep.append(orb)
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
	var pops: Array = []
	for pop in _pops:
		pop["t"] = float(pop["t"]) + delta
		if float(pop["t"]) < 0.7:
			pops.append(pop)
	_pops = pops
	queue_redraw()

func _step_orb(orb: Dictionary, delta: float) -> void:
	orb["age"] = float(orb["age"]) + delta
	orb["t"] = float(orb["t"]) + delta
	orb["spin"] = float(orb["spin"]) + delta * (3.4 if str(orb["tier"]) == XpOrbs.TIER_LARGE else 2.2)
	var phase := str(orb["phase"])
	if phase == "burst":
		_step_burst(orb, delta)
		if float(orb["t"]) >= BURST_TIME and int(orb["bounces"]) >= 1:
			orb["phase"] = "settle"
			orb["t"] = 0.0
			orb["vel"] = Vector2.ZERO
			orb["pos"] = Vector2(float(orb["pos"].x), float(orb["ground"]))
		elif float(orb["t"]) >= BURST_TIME + 0.18:
			orb["phase"] = "settle"
			orb["t"] = 0.0
	elif phase == "settle":
		var bob := sin(_clock * 6.0 + float(orb["spin"])) * 2.2
		orb["pos"] = Vector2(float(orb["pos"].x), float(orb["ground"]) - 4.0 + bob)
		if float(orb["t"]) >= SETTLE_TIME:
			orb["phase"] = "magnet"
			orb["t"] = 0.0
	elif phase == "magnet":
		_step_magnet(orb, delta)

func _step_burst(orb: Dictionary, delta: float) -> void:
	var vel: Vector2 = orb["vel"]
	vel.y += GRAVITY * delta
	var pos: Vector2 = orb["pos"]
	pos += vel * delta
	var ground := float(orb["ground"])
	if pos.y >= ground:
		pos.y = ground
		if vel.y > 40.0:
			vel.y *= -0.38
			vel.x *= 0.72
			orb["bounces"] = int(orb["bounces"]) + 1
		else:
			vel = Vector2(vel.x * 0.55, 0.0)
	orb["pos"] = pos
	orb["vel"] = vel

func _step_magnet(orb: Dictionary, delta: float) -> void:
	var pos: Vector2 = orb["pos"]
	var to := defender_pos - pos
	var dist := to.length()
	if dist <= MAGNET_RANGE:
		orb["phase"] = "gone"
		return
	var pull := 420.0 + float(orb["t"]) * 980.0
	if str(orb["tier"]) == XpOrbs.TIER_LARGE:
		pull *= 0.92
	var step := minf(dist, pull * delta)
	orb["pos"] = pos + to.normalized() * step

func _home() -> Vector2:
	if _hud != null and _hud.has_method("xp_home"):
		return _hud.xp_home()
	return Vector2(960, 1060)

func _land(orb: Dictionary) -> void:
	if _hud != null:
		_hud.on_wisp_landed(float(orb["xp"]))
	_pops.append({
		"pos": defender_pos + Vector2(0.0, -18.0),
		"text": "+%d" % int(round(float(orb["xp"]))),
		"t": 0.0,
		"tier": str(orb.get("tier", XpOrbs.TIER_SMALL)),
	})
	if not bool(orb["audible"]) or _sfx == null:
		return
	if _since_chime < 0.07:
		return
	if _since_chime > 0.45:
		_streak = 0
	else:
		_streak = mini(_streak + 1, 6)
	_since_chime = 0.0
	var amount := float(orb.get("xp", 0.0))
	var tier := str(orb.get("tier", XpOrbs.TIER_SMALL))
	if _sfx.has_method("play_xp"):
		_sfx.play_xp(amount, tier)
	else:
		var pitch := 1.0 + float(_streak) * 0.06
		if tier == XpOrbs.TIER_LARGE:
			pitch += 0.08
		elif tier == XpOrbs.TIER_MEDIUM:
			pitch += 0.03
		_sfx.play("chime", pitch)

func _draw() -> void:
	for orb in _flight:
		_draw_orb(orb)
	var life := 0.4
	for mote in _swirl:
		var u := clampf(float(mote["t"]) / life, 0.0, 1.0)
		var fade := sin(clampf(u, 0.0, 1.0) * PI)
		var arm := float(mote["radius"]) * lerpf(0.55, 1.0, smoothstep(0.0, 0.35, u))
		var pos := defender_pos + Vector2(cos(float(mote["angle"])), sin(float(mote["angle"]))) * arm
		_draw_tier(pos, float(mote["size"]) * lerpf(0.8, 1.0, fade), XpOrbs.TIER_SMALL, fade, 0.0)
	for pop in _pops:
		var u := clampf(float(pop["t"]) / 0.7, 0.0, 1.0)
		var fade := 1.0 - u
		var pos: Vector2 = pop["pos"] + Vector2(0.0, -28.0 * u)
		var col := Color(0.78, 0.98, 0.94, fade)
		if str(pop.get("tier", "")) == XpOrbs.TIER_LARGE:
			col = Color(1.0, 0.92, 0.55, fade)
		elif str(pop.get("tier", "")) == XpOrbs.TIER_MEDIUM:
			col = Color(0.55, 1.0, 0.82, fade)
		draw_string(ThemeDB.fallback_font, pos, str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 18 if str(pop.get("tier", "")) != XpOrbs.TIER_LARGE else 22, col)

func _draw_orb(orb: Dictionary) -> void:
	var pos: Vector2 = orb["pos"]
	var radius := float(orb["radius"])
	var tier := str(orb["tier"])
	var pulse := 0.0
	if tier == XpOrbs.TIER_LARGE:
		pulse = 0.5 + 0.5 * sin(_clock * 7.0 + float(orb["spin"]))
		radius *= 1.0 + pulse * 0.06
	_draw_tier(pos, radius, tier, 1.0, pulse)
	if str(orb["phase"]) == "magnet":
		var back := defender_pos - pos
		if back.length_squared() > 1.0:
			back = -back.normalized()
			draw_circle(pos + back * radius * 1.2, radius * 0.45, Color(0.7, 1.0, 0.94, 0.28))

func _draw_tier(pos: Vector2, radius: float, tier: String, alpha: float, pulse: float) -> void:
	var glow := Color(0.42, 0.86, 0.92, 0.28 * alpha)
	var rim := Color(0.05, 0.16, 0.2, 0.95 * alpha)
	var body := Color(0.62, 0.9, 0.96, alpha)
	var hot := Color(0.92, 0.99, 1.0, alpha)
	var halo := radius * 1.45
	if tier == XpOrbs.TIER_MEDIUM:
		glow = Color(0.28, 0.95, 0.78, 0.36 * alpha)
		rim = Color(0.04, 0.2, 0.16, 0.95 * alpha)
		body = Color(0.38, 0.96, 0.82, alpha)
		hot = Color(0.86, 1.0, 0.94, alpha)
		halo = radius * 1.75
	elif tier == XpOrbs.TIER_LARGE:
		glow = Color(0.95, 0.86, 0.38, 0.34 * alpha + pulse * 0.12)
		rim = Color(0.22, 0.16, 0.05, 0.95 * alpha)
		body = Color(0.55, 0.96, 0.88, alpha).lerp(Color(0.98, 0.86, 0.32, alpha), 0.55 + pulse * 0.12)
		hot = Color(1.0, 0.98, 0.86, alpha)
		halo = radius * 2.05
	draw_circle(pos, halo, glow)
	if tier != XpOrbs.TIER_SMALL:
		draw_circle(pos, radius * 1.38, Color(glow.r, glow.g, glow.b, glow.a * 0.7))
	draw_circle(pos, radius * 1.14, rim)
	draw_circle(pos, radius, body)
	draw_circle(pos + Vector2(-radius * 0.22, -radius * 0.28), radius * 0.32, hot)
	if tier == XpOrbs.TIER_LARGE:
		for i in 4:
			var ang := _clock * 2.4 + float(i) * TAU / 4.0
			var spark := pos + Vector2(cos(ang), sin(ang)) * (radius * 1.55)
			draw_circle(spark, 2.1 + pulse * 0.8, Color(1.0, 0.94, 0.62, 0.7 * alpha))
