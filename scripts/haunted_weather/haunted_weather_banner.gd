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


func _draw() -> void:
	if not _showing:
		return
	var view := size
	if view.x < 32.0:
		view = Vector2(1920.0, 1080.0)
	var ease := 1.0 - pow(1.0 - _slide, 3.0)
	var slide_x := (1.0 - ease) * -view.x
	var burst_c := Vector2(view.x * 0.5 + slide_x, 118.0)
	Ink.speech_burst(self, burst_c, 168.0, _fill, _clock * 0.35)
	Ink.halftone(self, Rect2(burst_c - Vector2(150.0, 92.0), Vector2(300.0, 184.0)), Color(_deep.r, _deep.g, _deep.b, 0.28), 13.0, 2.2, _clock * 18.0)
	Ink.outlined_text(self, _kicker, Vector2(burst_c.x - 220.0, burst_c.y - 38.0), 18, _paper, Ink.INK, 5, HORIZONTAL_ALIGNMENT_CENTER, 440.0)
	var title_size := 34 if _banner.length() < 28 else 28
	Ink.outlined_text(self, _banner, Vector2(burst_c.x - 280.0, burst_c.y + 10.0), title_size, Ink.CREAM, Ink.INK, 8, HORIZONTAL_ALIGNMENT_CENTER, 560.0)

	var pill := Rect2(Vector2(view.x - 248.0 + slide_x * 0.15, 28.0), Vector2(196.0, 52.0))
	Ink.pill(self, pill, _paper)
	Ink.outlined_text(self, _timer_text, Vector2(pill.position.x, pill.position.y + 36.0), 26, Ink.INK, Ink.CREAM, 0, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x)
	Ink.outlined_text(self, "HAUNT LEFT", Vector2(pill.position.x, pill.position.y + 16.0), 12, _deep, Ink.CREAM, 0, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x)


func _format_timer(seconds: float) -> String:
	return "%0.1fs" % seconds
