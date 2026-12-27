extends Control
class_name WaveMilestoneBanner

## Crisp comic-strip banner along the top edge for key wave moments.
## Non-blocking, skippable, and still under reduced motion.

signal banner_started(milestone_id: String)
signal banner_finished(milestone_id: String, skipped: bool)

const DURATION := 2.15
const SLIDE_IN := 0.22
const HOLD_UNTIL := 1.72

var reduced_motion := false
var skippable := true

var _card: Dictionary = {}
var _elapsed := 0.0
var _showing := false
var _skipped := false
var _slide := 0.0
var _fade := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor_bottom = 0.0
	offset_bottom = 168.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(true)
	set_process_unhandled_input(true)
	if OS.get_environment("HAUNTED_REDUCED_MOTION") == "1":
		reduced_motion = true


func is_showing() -> bool:
	return _showing


func current_card() -> Dictionary:
	return _card.duplicate(true)


func elapsed() -> float:
	return _elapsed


func show_milestone(milestone_id: String) -> void:
	_card = WaveMilestoneCatalog.card_for(milestone_id)
	if _card.is_empty():
		return
	_begin()


func show_for_wave(wave: int, blood_moon: bool = false, wave_count: int = 30) -> bool:
	_card = WaveMilestoneCatalog.milestone_for(wave, blood_moon, wave_count)
	if _card.is_empty():
		return false
	_begin()
	return true


func skip() -> void:
	if not _showing or not skippable:
		return
	_skipped = true
	_finish()


func advance(delta: float) -> void:
	if not _showing:
		return
	_elapsed += maxf(delta, 0.0)
	_apply_pose()
	queue_redraw()
	if _elapsed >= DURATION:
		_finish()


func _begin() -> void:
	_elapsed = 0.0
	_showing = true
	_skipped = false
	visible = true
	_apply_pose()
	banner_started.emit(str(_card.get("id", "")))
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _showing or not skippable:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		skip()
		get_viewport().set_input_as_handled()


func _apply_pose() -> void:
	if reduced_motion:
		_slide = 1.0
		_fade = 1.0 if _elapsed < DURATION - 0.12 else clampf((DURATION - _elapsed) / 0.12, 0.0, 1.0)
		modulate.a = _fade
		return
	_slide = clampf(_elapsed / SLIDE_IN, 0.0, 1.0)
	if _elapsed < HOLD_UNTIL:
		_fade = 1.0
	else:
		_fade = clampf((DURATION - _elapsed) / (DURATION - HOLD_UNTIL), 0.0, 1.0)
	modulate.a = _fade


func _finish() -> void:
	if not _showing:
		return
	_showing = false
	visible = false
	modulate.a = 1.0
	banner_finished.emit(str(_card.get("id", "")), _skipped)


func _draw() -> void:
	if not _showing or _card.is_empty():
		return
	var view := size
	if view.x < 32.0:
		view.x = 1920.0
	if view.y < 32.0:
		view.y = 168.0
	var fill: Color = _card.get("fill", CinematicInk.BRASS)
	var deep: Color = _card.get("fill_deep", CinematicInk.HOT)
	var paper: Color = _card.get("paper", CinematicInk.PAPER)
	var title := str(_card.get("title", ""))
	var kicker := str(_card.get("kicker", ""))
	var drop := 0.0 if reduced_motion else (1.0 - _ease_out_cubic(_slide)) * -view.y

	var strip := Rect2(Vector2(0.0, drop), Vector2(view.x, 132.0))
	draw_rect(strip.grow(8.0), CinematicInk.INK, true)
	draw_rect(strip, deep, true)
	CinematicInk.halftone(self, strip, Color(fill.r, fill.g, fill.b, 0.28), 14.0, 2.3, _elapsed * 22.0)

	var band := Rect2(Vector2(36.0, 22.0 + drop), Vector2(view.x - 72.0, 88.0))
	CinematicInk.slash_panel(self, band, fill, 48.0, 8.0)
	CinematicInk.halftone(self, band.grow(-10.0), Color(deep.r, deep.g, deep.b, 0.18), 12.0, 1.7)

	var tilt := 0.0 if reduced_motion else deg_to_rad(-2.4)
	var plate_c := Vector2(view.x * 0.5, 66.0 + drop)
	CinematicInk.tilted_plate(self, plate_c, Vector2(minf(view.x - 220.0, 1180.0), 70.0), paper, tilt, 8.0)
	var title_size := 42 if title.length() < 28 else 34
	CinematicInk.outlined_text(
		self,
		title,
		plate_c + Vector2(-560.0, 14.0),
		title_size,
		deep,
		CinematicInk.INK,
		8,
		HORIZONTAL_ALIGNMENT_CENTER,
		1120.0
	)

	CinematicInk.tilted_plate(self, Vector2(168.0, 28.0 + drop), Vector2(210.0, 36.0), deep, tilt, 6.0)
	CinematicInk.outlined_text(
		self,
		kicker,
		Vector2(63.0, 40.0 + drop),
		16,
		paper,
		CinematicInk.INK,
		4,
		HORIZONTAL_ALIGNMENT_CENTER,
		210.0
	)

	if not reduced_motion:
		CinematicInk.speed_lines(self, Vector2(view.x - 80.0, 66.0 + drop), Vector2.LEFT, 7, 120.0, Color(paper.r, paper.g, paper.b, 0.7))


func _ease_out_cubic(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u
