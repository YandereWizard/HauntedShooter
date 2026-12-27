extends Control
class_name ComicRadialWheel

## Eight-slot comic-ink radial taunt wheel. Hold G or click the toggle to open.

signal slot_hovered(index: int)
signal slot_confirmed(index: int)
signal closed

const Ink := preload("res://scripts/comic_emotes/comic_emote_ink.gd")
const Catalog := preload("res://scripts/comic_emotes/emote_catalog.gd")

const OUTER_RADIUS := 248.0
const INNER_RADIUS := 92.0
const LABEL_RADIUS := 168.0
const PLAQUE_SIZE := Vector2(168.0, 74.0)
const HUB_FONT := 22
const SLOT_FONT := 20

var wheel_open: bool = false
var hovered_slot: int = -1
var cooldown_ratio: float = 0.0
var center_point: Vector2 = Vector2(960, 392)

var _plaques: Array[Control] = []
var _labels: Array[Label] = []
var _hub_label: Label
var _hint_label: Label
var _built: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	clip_contents = false
	_build()
	visible = false
	set_process(true)


func _build() -> void:
	if _built:
		return
	_built = true
	_hub_label = Ink.shout_label("TAUNTS", HUB_FONT, Ink.INK)
	_hub_label.add_theme_color_override("font_color", Ink.INK)
	_hub_label.add_theme_constant_override("outline_size", 0)
	add_child(_hub_label)
	_hint_label = Ink.ink_label("HOLD G  ·  CLICK A SLICE", 16, Ink.CREAM, 6)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint_label)
	for i in Catalog.SLOT_COUNT:
		var plaque := Control.new()
		plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque.clip_contents = false
		plaque.custom_minimum_size = PLAQUE_SIZE
		plaque.size = PLAQUE_SIZE
		add_child(plaque)
		_plaques.append(plaque)
		var label := Ink.shout_label(Catalog.wheel_label_at(i), SLOT_FONT, Ink.INK)
		label.add_theme_color_override("font_color", Ink.INK)
		label.add_theme_constant_override("outline_size", 0)
		label.clip_text = false
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = false
		plaque.add_child(label)
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.offset_left = 8.0
		label.offset_top = 6.0
		label.offset_right = -8.0
		label.offset_bottom = -6.0
		_labels.append(label)
	_layout_chrome()


func open_wheel() -> void:
	_build()
	wheel_open = true
	visible = true
	hovered_slot = -1
	_refresh_hub()
	_layout_chrome()
	queue_redraw()


func close_wheel() -> void:
	wheel_open = false
	visible = false
	hovered_slot = -1
	closed.emit()
	queue_redraw()


func set_hovered(index: int) -> void:
	if hovered_slot == index:
		return
	hovered_slot = index
	_refresh_hub()
	queue_redraw()
	slot_hovered.emit(index)


func set_cooldown_ratio(ratio: float) -> void:
	cooldown_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func slot_count() -> int:
	return Catalog.SLOT_COUNT


func slot_label_text(index: int) -> String:
	if index < 0 or index >= _labels.size():
		return ""
	return _labels[index].text


func slot_shout(index: int) -> String:
	return Catalog.shout_at(index)


func hub_text() -> String:
	if _hub_label == null:
		return ""
	return _hub_label.text


func plaque_rect(index: int) -> Rect2:
	if index < 0 or index >= _plaques.size():
		return Rect2()
	var plaque := _plaques[index]
	return Rect2(plaque.position, plaque.size)


func label_fits(index: int) -> bool:
	if index < 0 or index >= _labels.size():
		return false
	var label := _labels[index]
	var plaque := _plaques[index]
	if label.clip_text:
		return false
	if label.text != Catalog.wheel_label_at(index):
		return false
	var inner := Rect2(Vector2(6, 4), plaque.size - Vector2(12, 8))
	var box := Rect2(label.position, label.size)
	if not inner.grow(2.0).encloses(box):
		return false
	var lines := label.text.split("\n")
	for line in lines:
		var measured := Ink.text_size(str(line), SLOT_FONT)
		if measured.x > label.size.x + 1.0:
			return false
		if measured.y > label.size.y + 1.0:
			return false
	return true


func all_labels_fit() -> bool:
	for i in Catalog.SLOT_COUNT:
		if not label_fits(i):
			return false
	return hub_fits()


func hub_fits() -> bool:
	if _hub_label == null:
		return false
	if _hub_label.clip_text:
		return false
	var lines := _hub_label.text.split("\n")
	if _hub_label.text.length() > 12 and _hub_label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return _hub_label.size.x >= 160.0 and _hub_label.size.y >= 64.0
	for line in lines:
		var measured := Ink.text_size(str(line), HUB_FONT)
		if measured.x > _hub_label.size.x + 2.0:
			return false
	return Ink.text_size(_hub_label.text, HUB_FONT).y <= _hub_label.size.y + 2.0


func hover_at_global(global_pos: Vector2) -> int:
	var local := global_pos - global_position
	var direction := local - center_point
	if direction.length() < INNER_RADIUS or direction.length() > OUTER_RADIUS + 36.0:
		return -1
	var angle := direction.angle() + PI * 0.5
	if angle < 0.0:
		angle += TAU
	var slice := TAU / float(Catalog.SLOT_COUNT)
	return int(floor((angle + slice * 0.5) / slice)) % Catalog.SLOT_COUNT


func _gui_input(event: InputEvent) -> void:
	if not wheel_open:
		return
	if event is InputEventMouseMotion:
		set_hovered(hover_at_global(event.global_position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot := hover_at_global(event.global_position)
		if Catalog.is_valid_slot(slot):
			set_hovered(slot)
			slot_confirmed.emit(slot)
			accept_event()
		elif (event.global_position - global_position - center_point).length() > OUTER_RADIUS + 40.0:
			close_wheel()
			accept_event()


func _process(_delta: float) -> void:
	if not wheel_open:
		return
	_layout_chrome()


func _layout_chrome() -> void:
	if not _built:
		return
	center_point = Vector2(size.x * 0.5, size.y * 0.255)
	if size.x < 8.0:
		center_point = Vector2(960, 275)
	_hub_label.size = Vector2(188, 84)
	_hub_label.position = center_point - _hub_label.size * 0.5
	_hint_label.size = Vector2(420, 28)
	_hint_label.position = Vector2(center_point.x - 210.0, center_point.y + OUTER_RADIUS + 10.0)
	for i in Catalog.SLOT_COUNT:
		var ang := -PI * 0.5 + float(i) * TAU / float(Catalog.SLOT_COUNT)
		var at := center_point + Vector2(cos(ang), sin(ang)) * LABEL_RADIUS
		_plaques[i].size = PLAQUE_SIZE
		_plaques[i].position = at - PLAQUE_SIZE * 0.5


func _refresh_hub() -> void:
	if _hub_label == null:
		return
	if Catalog.is_valid_slot(hovered_slot):
		_hub_label.text = Catalog.shout_at(hovered_slot)
	else:
		_hub_label.text = "TAUNTS"
	_hub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _draw() -> void:
	if not wheel_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ink.SCRIM.r, Ink.SCRIM.g, Ink.SCRIM.b, 0.18))
	_draw_burst()
	for i in Catalog.SLOT_COUNT:
		_draw_wedge(i, i == hovered_slot)
	_draw_hub()
	for i in Catalog.SLOT_COUNT:
		_draw_plaque_back(i, i == hovered_slot)


func _draw_burst() -> void:
	var rays := 18
	for i in rays:
		var ang := float(i) * TAU / float(rays) + 0.08
		var inner := center_point + Vector2(cos(ang), sin(ang)) * (OUTER_RADIUS + 8.0)
		var outer := center_point + Vector2(cos(ang), sin(ang)) * (OUTER_RADIUS + 46.0)
		draw_line(inner, outer, Color(Ink.GOLD.r, Ink.GOLD.g, Ink.GOLD.b, 0.55), 4.0, true)


func _draw_wedge(index: int, hovered: bool) -> void:
	var slice := TAU / float(Catalog.SLOT_COUNT)
	var mid := -PI * 0.5 + float(index) * slice
	var a0 := mid - slice * 0.5 + 0.035
	var a1 := mid + slice * 0.5 - 0.035
	var fill: Color = Ink.SLOT_FILLS[index]
	if hovered:
		fill = fill.lightened(0.16)
	elif cooldown_ratio > 0.0:
		fill = fill.darkened(0.18)
	var pts := PackedVector2Array()
	var steps := 10
	for s in steps + 1:
		var ang := lerpf(a0, a1, float(s) / float(steps))
		pts.append(center_point + Vector2(cos(ang), sin(ang)) * OUTER_RADIUS)
	for s in steps + 1:
		var ang := lerpf(a1, a0, float(s) / float(steps))
		pts.append(center_point + Vector2(cos(ang), sin(ang)) * INNER_RADIUS)
	draw_colored_polygon(_inflate(pts, 7.0), Ink.INK)
	draw_colored_polygon(pts, fill)
	_draw_wedge_halftone(index, a0, a1)


func _draw_wedge_halftone(index: int, a0: float, a1: float) -> void:
	var mid := (a0 + a1) * 0.5
	var rng_seed := 11 + index * 17
	for n in 14:
		var t := float((n * 37 + rng_seed) % 100) / 100.0
		var u := float((n * 19 + rng_seed) % 100) / 100.0
		var ang := lerpf(a0 + 0.08, a1 - 0.08, t)
		var rad := lerpf(INNER_RADIUS + 18.0, OUTER_RADIUS - 18.0, u)
		var at := center_point + Vector2(cos(ang), sin(ang)) * rad
		if at.distance_to(center_point + Vector2(cos(mid), sin(mid)) * LABEL_RADIUS) < 78.0:
			continue
		draw_circle(at, 2.1, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.16))


func _draw_hub() -> void:
	draw_circle(center_point, INNER_RADIUS + 8.0, Ink.INK)
	draw_circle(center_point, INNER_RADIUS, Ink.CREAM)
	draw_arc(center_point, INNER_RADIUS - 8.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cooldown_ratio), 40, Ink.CHERRY, 6.0, true)
	Ink.draw_halftone(self, Rect2(center_point - Vector2(70, 70), Vector2(140, 140)), Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.08), 13.0, 1.5)


func _draw_plaque_back(index: int, hovered: bool) -> void:
	var rect := plaque_rect(index)
	var fill: Color = Ink.CARD if not hovered else Ink.GOLD
	Ink.draw_ink_round_rect(self, rect, fill, 14.0, 5.0)


func _inflate(pts: PackedVector2Array, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid := center_point
	for p in pts:
		var dir: Vector2 = p - mid
		if dir.length() < 0.001:
			out.append(p)
		else:
			out.append(p + dir.normalized() * amount)
	return out
