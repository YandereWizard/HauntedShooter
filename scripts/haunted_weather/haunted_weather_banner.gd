extends Control
class_name HauntedWeatherBanner

## Slide-in comic issue banner plus a HUD timer pill.
## Example: WEATHER ALERT: BLOOD MOON!

const Ink := preload("res://scripts/haunted_weather/haunted_weather_ink.gd")
const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")

const SLIDE_IN := 0.28

var reduced_motion := false
var _shift_id: String = Catalog.NONE
var _banner := ""
var _kicker := "MID-WAVE HAUNT"
var _timer_text := "0.0s"
var _fill: Color = Ink.CHERRY
var _deep: Color = Ink.BLOOD
var _paper: Color = Ink.PAPER
var _showing := false
var _slide := 0.0
var _clock := 0.0
var _seconds := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(true)
	if OS.get_environment("HAUNTED_REDUCED_MOTION") == "1":
		reduced_motion = true


func is_showing() -> bool:
	return _showing


func banner_text() -> String:
	return _banner


func timer_label() -> String:
	return _timer_text


func show_alert(shift_id: String, seconds: float) -> void:
	var card := Catalog.card_for(shift_id)
	if card.is_empty():
		hide_alert()
		return
	_shift_id = shift_id
	_banner = str(card.get("banner", "WEATHER ALERT!"))
	_kicker = str(card.get("kicker", "MID-WAVE HAUNT"))
	_fill = card.get("fill", Ink.CHERRY)
	_deep = card.get("deep", Ink.BLOOD)
	_paper = card.get("paper", Ink.PAPER)
	_seconds = maxf(seconds, 0.0)
	_timer_text = _format_timer(_seconds)
	_showing = true
	visible = true
	_clock = 0.0
	_slide = 1.0 if reduced_motion else 0.0
	queue_redraw()


func hide_alert() -> void:
	_showing = false
	visible = false
	_shift_id = Catalog.NONE
	_banner = ""
	queue_redraw()


func set_timer(seconds: float) -> void:
	_seconds = maxf(seconds, 0.0)
	_timer_text = _format_timer(_seconds)
	queue_redraw()


func sync_from(director) -> void:
	if director == null or director.phase == director.Phase.IDLE:
		if _showing:
			hide_alert()
		return
	var id: String = director.shift_id
	if id == Catalog.NONE:
		id = director._ended_id
	if not _showing or _shift_id != id:
		show_alert(id, director.timer_seconds())
	else:
		set_timer(director.timer_seconds())


func advance(delta: float) -> void:
	if not _showing:
		return
	_clock += maxf(delta, 0.0)
	if reduced_motion:
		_slide = 1.0
	else:
		_slide = clampf(_clock / SLIDE_IN, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func layout_rect() -> Rect2:
	var view := _view_size()
	var title_size := _title_size()
	var title_w := Ink.text_width(_banner, title_size)
	var kicker_w := Ink.text_width(_kicker, 18)
	var width := maxf(maxf(title_w, kicker_w) + 168.0, 760.0)
	width = minf(width, view.x - 280.0)
	var height := 118.0
	var top := 46.0
	var left := (view.x - width) * 0.5
	return Rect2(Vector2(left, top), Vector2(width, height))


func _draw() -> void:
	if not _showing:
		return
	var view := _view_size()
	var ease := 1.0 - pow(1.0 - _slide, 3.0)
	var slide_y := (1.0 - ease) * -160.0
	var plate := layout_rect()
	plate.position.y += slide_y

	var burst_c := Vector2(plate.position.x + 18.0, plate.position.y + plate.size.y * 0.5)
	Ink.speech_burst(self, burst_c, 52.0, Ink.GOLD, 0.18)
	Ink.comic_ribbon(self, plate, Ink.GOLD, 9.0)
	var inner := plate.grow(-14.0)
	inner.position.x += 36.0
	inner.size.x -= 48.0
	Ink.comic_ribbon(self, inner, _fill, 5.0)
	Ink.halftone(
		self,
		inner.grow(-8.0),
		Color(_deep.r, _deep.g, _deep.b, 0.22),
		12.0,
		2.0,
		_clock * 16.0
	)

	var title_size := _title_size()
	Ink.outlined_text(
		self,
		_kicker,
		Vector2(plate.position.x, plate.position.y + 38.0),
		18,
		Ink.CREAM,
		Ink.INK,
		5,
		HORIZONTAL_ALIGNMENT_CENTER,
		plate.size.x
	)
	Ink.outlined_text(
		self,
		_banner,
		Vector2(plate.position.x, plate.position.y + 86.0),
		title_size,
		Ink.CREAM,
		Ink.INK,
		8,
		HORIZONTAL_ALIGNMENT_CENTER,
		plate.size.x
	)

	var pill := Rect2(Vector2(view.x - 232.0, 48.0 + slide_y * 0.25), Vector2(188.0, 54.0))
	Ink.pill(self, pill, _paper)
	Ink.outlined_text(self, "HAUNT LEFT", Vector2(pill.position.x, pill.position.y + 18.0), 12, _deep, Ink.CREAM, 0, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x)
	Ink.outlined_text(self, _timer_text, Vector2(pill.position.x, pill.position.y + 42.0), 24, Ink.INK, Ink.CREAM, 0, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x)


func _view_size() -> Vector2:
	var view := size
	if view.x < 32.0 or view.y < 32.0:
		return Vector2(1920.0, 1080.0)
	return view


func _title_size() -> int:
	return 36 if _banner.length() <= 28 else 30


func _format_timer(seconds: float) -> String:
	return "%0.1fs" % seconds
