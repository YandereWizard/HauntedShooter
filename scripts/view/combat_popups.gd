extends CanvasLayer

## Comic damage numbers and pooled labels. Presentation only: the simulation
## already applied the hit. Headless runs still track live state and recycle
## the same Label pool so a long fight cannot leak nodes.

const POOL := 36
const LIFE := 0.82
const CRIT_LIFE := 1.08
const SPREAD_WINDOW := 0.14

var _pool: Array[Label] = []
var _live: Array = []
var _clock := 0.0
var _spread := 0
var _spread_until := 0.0
var _last_amount := 0
var last_text := ""
var last_crit := false
var spawned := 0


func _init() -> void:
	layer = 12
	name = "CombatPopups"


func _ready() -> void:
	_ensure_pool()


func _ensure_pool() -> void:
	if not _pool.is_empty():
		return
	for i in POOL:
		var label := _make_label()
		label.name = "Dmg%d" % i
		add_child(label)
		_pool.append(label)


func _make_label() -> Label:
	var label := Label.new()
	label.visible = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02, 0.96))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.custom_minimum_size = Vector2(168, 52)
	label.size = Vector2(168, 52)
	return label


func spawn_damage(at: Vector2, amount: float, crit: bool = false) -> void:
	if not _damage_enabled() or amount <= 0.0:
		return
	_ensure_pool()
	var shown := int(round(amount))
	if shown <= 0:
		return
	if _clock <= _spread_until:
		_spread += 1
	else:
		_spread = 0
	_spread_until = _clock + SPREAD_WINDOW
	var slot := _take_label()
	if slot == null:
		return
	var fan := float(_spread)
	var side := -1.0 if _spread % 2 == 0 else 1.0
	var drift := side * (10.0 + fan * 16.0)
	if crit:
		drift *= 0.55
	var text := "CRIT!  %d" % shown if crit else str(shown)
	slot.text = text
	slot.visible = true
	slot.modulate = Color.WHITE
	slot.add_theme_font_size_override("font_size", 40 if crit else 26)
	slot.add_theme_color_override("font_color", Color("FFE14A") if crit else Color("FFF8EC"))
	slot.add_theme_constant_override("outline_size", 10 if crit else 8)
	var origin := at + Vector2(drift, -28.0 - fan * 6.0)
	slot.position = origin - slot.size * 0.5
	slot.pivot_offset = slot.size * 0.5
	slot.scale = Vector2(1.38, 1.38) if crit else Vector2(1.16, 1.16)
	slot.rotation = deg_to_rad((-7.0 if crit else -3.0) * side)
	_live.append({
		"label": slot,
		"origin": origin,
		"t": 0.0,
		"life": CRIT_LIFE if crit else LIFE,
		"crit": crit,
		"drift": drift,
		"side": side,
		"fan": fan,
	})
	last_text = text
	last_crit = crit
	_last_amount = shown
	spawned += 1


func live_count() -> int:
	return _live.size()


func pool_size() -> int:
	_ensure_pool()
	return _pool.size()


func live_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for row in _live:
		var label: Label = row.get("label")
		if label != null:
			out.append(label.text)
	return out


func tick(delta: float) -> void:
	_clock += delta
	if _live.is_empty():
		return
	var keep: Array = []
	for row in _live:
		row["t"] = float(row["t"]) + delta
		var label: Label = row.get("label")
		if label == null or not is_instance_valid(label):
			continue
		var life := maxf(float(row["life"]), 0.001)
		var t := clampf(float(row["t"]) / life, 0.0, 1.0)
		if t >= 1.0:
			_park(label)
			continue
		_place(row, t)
		keep.append(row)
	_live = keep


func clear() -> void:
	for row in _live:
		var label: Label = row.get("label")
		if label != null and is_instance_valid(label):
			_park(label)
	_live.clear()
	_spread = 0
	_spread_until = 0.0
	last_text = ""
	last_crit = false


func _process(delta: float) -> void:
	tick(delta * _presentation_scale())


func _place(row: Dictionary, t: float) -> void:
	var label: Label = row["label"]
	var crit := bool(row.get("crit", false))
	var origin: Vector2 = row["origin"]
	var side := float(row.get("side", 1.0))
	var rise := (52.0 if crit else 34.0) * t
	var arc := sin(t * PI) * (22.0 if crit else 10.0)
	var drift := float(row.get("drift", 0.0)) * (0.35 + 0.65 * t)
	label.position = origin + Vector2(drift, -rise - arc) - label.size * 0.5
	var pop := 1.0
	if t < 0.18:
		pop = lerpf(1.38 if crit else 1.16, 1.0, t / 0.18)
	elif crit and t < 0.34:
		pop = lerpf(1.0, 1.12, (t - 0.18) / 0.16)
	elif crit:
		pop = lerpf(1.12, 1.0, clampf((t - 0.34) / 0.4, 0.0, 1.0))
	label.scale = Vector2(pop, pop)
	label.rotation = deg_to_rad(side * lerpf(-8.0 if crit else -3.0, 4.0, t))
	var fade := 1.0 if t < 0.62 else 1.0 - (t - 0.62) / 0.38
	label.modulate = Color(1, 1, 1, clampf(fade, 0.0, 1.0))
	if crit:
		var flash := Color("FFE14A").lerp(Color("FF4A3A"), 0.35 + 0.35 * sin(t * 18.0))
		label.add_theme_color_override("font_color", flash)


func _take_label() -> Label:
	for label in _pool:
		if label != null and is_instance_valid(label) and not label.visible:
			return label
	if _live.is_empty():
		return null
	var oldest: Dictionary = _live[0]
	_live.remove_at(0)
	var recycled: Label = oldest.get("label")
	if recycled != null and is_instance_valid(recycled):
		_park(recycled)
		return recycled
	return null


func _park(label: Label) -> void:
	label.visible = false
	label.text = ""
	label.modulate = Color.WHITE
	label.scale = Vector2.ONE
	label.rotation = 0.0


func _damage_enabled() -> bool:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return true
	var net := (loop as SceneTree).root.get_node_or_null("Net")
	if net == null:
		return true
	return bool(net.get("show_damage"))


func _presentation_scale() -> float:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return 1.0
	var net := (loop as SceneTree).root.get_node_or_null("Net")
	if net == null:
		return 1.0
	return float(net.get("presentation_scale"))


func _exit_tree() -> void:
	clear()
	_pool.clear()
