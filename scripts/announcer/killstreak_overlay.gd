extends Control
class_name KillstreakOverlay

## Non-blocking comic medal queue and combo decay meter. Hosts bind a
## [KillstreakTracker]; mouse input passes through to the fight below.

signal medal_shown(medal_id: String, title: String)
signal queue_emptied

const Ink := preload("res://scripts/announcer/announcer_ink.gd")
const TrackerScript := preload("res://scripts/announcer/killstreak_tracker.gd")
const BadgeScript := preload("res://scripts/announcer/announcer_medal_badge.gd")
const FanfareScript := preload("res://scripts/announcer/announcer_fanfare.gd")

var reduced_motion := false
var tracker: KillstreakTracker
var _queue: Array[Dictionary] = []
var _badge: AnnouncerMedalBadge
var _fanfare: AnnouncerFanfare
var _meter: Control
var _combo_label: Label
var _mult_label: Label
var _streak_label: Label
var _bar_fill := 0.0
var _combo_count := 0
var _multiplier := 1.0
var _gallery := false
var _gallery_ids: Array[String] = []
var _break_flash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	set_process(true)


func bind_tracker(next: KillstreakTracker) -> void:
	if tracker != null:
		if tracker.medal_earned.is_connected(_on_medal):
			tracker.medal_earned.disconnect(_on_medal)
		if tracker.combo_changed.is_connected(_on_combo):
			tracker.combo_changed.disconnect(_on_combo)
		if tracker.streak_broken.is_connected(_on_break):
			tracker.streak_broken.disconnect(_on_break)
	tracker = next
	if tracker == null:
		return
	tracker.medal_earned.connect(_on_medal)
	tracker.combo_changed.connect(_on_combo)
	tracker.streak_broken.connect(_on_break)
	_on_combo(tracker.combo_count, tracker.get_multiplier(), tracker.combo_time_ratio())


func set_reduced_motion(on: bool) -> void:
	reduced_motion = on
	if _badge != null:
		_badge.reduced_motion = on
	if _fanfare != null:
		_fanfare.muted = on


func present_medal(medal_id: String, title: String = "", color: Color = Color(0, 0, 0, 0)) -> void:
	var resolved_title := title if title != "" else TrackerScript.medal_title(medal_id)
	var resolved_color := color if color.a > 0.0 else TrackerScript.medal_color(medal_id)
	_queue.append({"id": medal_id, "title": resolved_title, "color": resolved_color})
	_pump_queue()


func show_gallery(ids: Array[String] = []) -> void:
	_gallery = true
	_gallery_ids = ids if not ids.is_empty() else TrackerScript.medal_ids()
	if _badge != null:
		_badge.visible = false
	queue_redraw()


func hide_gallery() -> void:
	_gallery = false
	queue_redraw()


func clear_queue() -> void:
	_queue.clear()
	if _badge != null:
		_badge.dismiss()


func queued_count() -> int:
	return _queue.size() + (1 if _badge != null and _badge.is_alive() else 0)


func current_title() -> String:
	if _badge != null and _badge.is_alive():
		return _badge.title
	return ""


func current_medal_id() -> String:
	if _badge != null and _badge.is_alive():
		return _badge.medal_id
	return ""


func combo_meter_ratio() -> float:
	return _bar_fill


func is_gallery_visible() -> bool:
	return _gallery


func _build() -> void:
	_fanfare = FanfareScript.new()
	_fanfare.name = "Fanfare"
	add_child(_fanfare)

	_badge = BadgeScript.new()
	_badge.name = "MedalBadge"
	_badge.visible = false
	add_child(_badge)

	_meter = Control.new()
	_meter.name = "ComboMeter"
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.custom_minimum_size = Vector2(380, 118)
	add_child(_meter)

	_combo_label = Ink.shout_label("COMBO x0", 28, Ink.INK)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter.add_child(_combo_label)

	_mult_label = Ink.shout_label("1.0x", 22, Ink.CHERRY)
	_mult_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter.add_child(_mult_label)

	_streak_label = Ink.ink_label("STREAK 0", 16, Ink.INK, 4)
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter.add_child(_streak_label)

	_meter.draw.connect(_draw_meter)
	resized.connect(_layout)
	_layout()


func _process(delta: float) -> void:
	if tracker != null:
		tracker.tick(minf(delta, 0.10))
	if _break_flash > 0.0:
		_break_flash = maxf(_break_flash - delta, 0.0)
	if _badge != null and not _badge.is_alive() and not _queue.is_empty():
		_pump_queue()
	elif _badge != null and not _badge.is_alive() and _queue.is_empty() and not _badge.visible:
		queue_emptied.emit()
	_layout()
	if _meter != null:
		_meter.queue_redraw()
	queue_redraw()


func _layout() -> void:
	if size.x < 8.0:
		return
	if _badge != null:
		_badge.size = Vector2(340, 250)
		_badge.position = Vector2(size.x - 368.0, 28.0)
		_badge.pivot_offset = _badge.size * 0.5
	if _meter != null:
		_meter.size = Vector2(380, 118)
		_meter.position = Vector2((size.x - 380.0) * 0.5, 16.0)
		_combo_label.position = Vector2(0, 8)
		_combo_label.size = Vector2(380, 30)
		_mult_label.position = Vector2(0, 36)
		_mult_label.size = Vector2(380, 24)
		_streak_label.position = Vector2(0, 90)
		_streak_label.size = Vector2(380, 20)
	_meter.visible = _combo_count > 0 or _break_flash > 0.0 or _gallery


func _pump_queue() -> void:
	if _badge == null:
		return
	if _badge.is_alive():
		return
	if _queue.is_empty():
		return
	var next: Dictionary = _queue.pop_front()
	_badge.hold_s = 1.15 if reduced_motion else 1.55
	_badge.present(str(next["id"]), str(next["title"]), next["color"], reduced_motion)
	if _fanfare != null:
		_fanfare.play_medal(str(next["id"]))
	medal_shown.emit(str(next["id"]), str(next["title"]))


func _on_medal(medal_id: String, title: String, color: Color) -> void:
	present_medal(medal_id, title, color)


func _on_combo(count: int, multiplier: float, time_ratio: float) -> void:
	var grew := count > _combo_count
	_combo_count = count
	_multiplier = multiplier
	_bar_fill = time_ratio
	if _combo_label != null:
		_combo_label.text = "COMBO x%d" % count if count > 0 else "COMBO"
	if _mult_label != null:
		_mult_label.text = "%.1fx" % multiplier
	if _streak_label != null and tracker != null:
		_streak_label.text = "STREAK %d" % tracker.streak_count
	if grew and _fanfare != null:
		_fanfare.play_combo_tick(count)


func _on_break(final_streak: int) -> void:
	_break_flash = 0.7
	if _streak_label != null:
		_streak_label.text = "STREAK BROKEN  %d" % final_streak
	if _fanfare != null:
		_fanfare.play_break()


func _draw() -> void:
	if not _gallery:
		return
	var ids := _gallery_ids
	var cols := 4
	var card := Vector2(280, 230)
	var gap := Vector2(24, 18)
	var grid := Vector2(cols * card.x + (cols - 1) * gap.x, 2 * card.y + gap.y)
	var origin := Vector2((size.x - grid.x) * 0.5, (size.y - grid.y) * 0.5 + 12.0)
	for i in ids.size():
		var medal_id := ids[i]
		var col := i % cols
		var row := int(i / cols)
		var at := origin + Vector2(col * (card.x + gap.x), row * (card.y + gap.y))
		_draw_gallery_card(at, card, medal_id)


func _draw_gallery_card(at: Vector2, card: Vector2, medal_id: String) -> void:
	var fill: Color = TrackerScript.medal_color(medal_id)
	var title: String = TrackerScript.medal_title(medal_id)
	draw_rect(Rect2(at + Vector2(8, 10), card), Color(0.10, 0.06, 0.04, 0.40), true)
	draw_rect(Rect2(at, card), Ink.INK, true)
	draw_rect(Rect2(at + Vector2(6, 6), card - Vector2(12, 12)), Ink.PAPER, true)
	Ink.draw_halftone(self, Rect2(at + Vector2(10, 10), card - Vector2(20, 20)), Color(Ink.INK, 0.10), 10.0, 1.6)
	var center := at + Vector2(card.x * 0.5, 92.0)
	Ink.draw_starburst(self, center, 62.0, 36.0, fill, 12, 0.2)
	Ink.draw_tilted_ribbon(self, at + Vector2(card.x * 0.5, card.y - 48.0), Vector2(card.x - 48.0, 42.0), Ink.CREAM, -0.08)
	Ink.draw_outlined_text(self, Vector2(at.x + 16.0, at.y + card.y - 36.0), title, 18, Ink.INK, card.x - 32.0)


func _draw_meter() -> void:
	if _meter == null:
		return
	var plate := Rect2(Vector2(8, 6), _meter.size - Vector2(16, 12))
	_meter.draw_rect(plate.grow(5.0), Ink.INK, true)
	_meter.draw_rect(plate, Ink.PAPER, true)
	Ink.draw_halftone(_meter, plate.grow(-4.0), Color(Ink.INK, 0.12), 8.0, 1.4)
	var bar := Rect2(Vector2(28, 64), Vector2(_meter.size.x - 56.0, 18.0))
	_meter.draw_rect(bar.grow(3.0), Ink.INK, true)
	_meter.draw_rect(bar, Ink.NIGHT, true)
	var fill_w := bar.size.x * clampf(_bar_fill, 0.0, 1.0)
	var fill_color := Ink.PUMPKIN if _bar_fill > 0.28 else Ink.CHERRY
	if fill_w > 1.0:
		_meter.draw_rect(Rect2(bar.position, Vector2(fill_w, bar.size.y)), fill_color, true)
	if _break_flash > 0.0:
		_meter.draw_rect(plate, Color(Ink.CHERRY, 0.28 * _break_flash), true)
