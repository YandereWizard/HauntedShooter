extends Control
class_name WaveSandboxTimeline

## Live spawn-timeline strip plus a tiny comic hill preview.

const Ink := preload("res://scripts/sandbox/wave_sandbox_ink.gd")
const ConfigScript := preload("res://scripts/sandbox/wave_sandbox_config.gd")

var events: Array = []
var duration: float = 0.0
var pacing: String = "NORMAL"
var playhead: float = 0.0
var mutators: Dictionary = {}

var _art: ArtBank


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 118)
	clip_contents = true
	set_process(true)
	_art = ArtBank.new()
	_art.load_all()


func set_wave(wave: WaveSandboxConfig) -> void:
	if wave == null:
		events = []
		duration = 0.0
		queue_redraw()
		return
	events = wave.spawn_timeline()
	duration = wave.duration_seconds()
	pacing = wave.pacing
	mutators = wave.mutators.duplicate()
	queue_redraw()


func _process(delta: float) -> void:
	var span := maxf(duration, 1.2)
	playhead = fmod(playhead + delta * 0.55, span + 0.8)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Ink.CREAM)
	draw_rect(rect, Ink.INK, false, 5.0)
	var hill_h := clampf(size.y - 42.0, 58.0, 78.0)
	_draw_hill(Rect2(8, 6, size.x - 16, hill_h))
	_draw_strip(Rect2(8, hill_h + 10.0, size.x - 16, maxf(size.y - hill_h - 16.0, 28.0)))


func _draw_hill(area: Rect2) -> void:
	draw_rect(area, Color("6EC8F0"))
	# Moon and bats keep the preview playful, not grimdark.
	draw_circle(area.position + Vector2(area.size.x - 36, 18), 12.0, Ink.GOLD)
	draw_circle(area.position + Vector2(area.size.x - 31, 16), 9.0, Color("6EC8F0"))
	var hill := PackedVector2Array([
		area.position + Vector2(0, area.size.y),
		area.position + Vector2(0, area.size.y * 0.62),
		area.position + Vector2(area.size.x * 0.35, area.size.y * 0.38),
		area.position + Vector2(area.size.x * 0.72, area.size.y * 0.52),
		area.position + Vector2(area.size.x, area.size.y * 0.34),
		area.position + Vector2(area.size.x, area.size.y),
	])
	draw_colored_polygon(hill, Ink.HILL)
	draw_polyline(hill, Ink.INK, 3.0, true)
	# Tiny mansion on the crest.
	var house := area.position + Vector2(area.size.x * 0.78, area.size.y * 0.18)
	draw_rect(Rect2(house, Vector2(42, 28)), Color("F4D7A1"))
	draw_rect(Rect2(house, Vector2(42, 28)), Ink.INK, false, 3.0)
	draw_colored_polygon(PackedVector2Array([
		house + Vector2(-4, 0),
		house + Vector2(21, -16),
		house + Vector2(46, 0),
	]), Ink.CHERRY)
	draw_polyline(PackedVector2Array([
		house + Vector2(-4, 0),
		house + Vector2(21, -16),
		house + Vector2(46, 0),
	]), Ink.INK, 3.0, true)
	draw_rect(Rect2(house + Vector2(16, 12), Vector2(10, 16)), Ink.INK)

	var shown := mini(events.size(), 14)
	for i in shown:
		var event: Dictionary = events[i]
		var t := float(event.get("t", 0.0))
		var u := 0.0 if shown <= 1 else float(i) / float(shown - 1)
		# Preview the pack as a comic parade: first bodies nearer the house,
		# later spawns still coming up the lawn. Playhead nudges the front line.
		var released := playhead + 0.05 >= t
		var climb := clampf(0.18 + u * 0.62 + (0.08 if released else 0.0), 0.0, 0.92)
		var x := area.position.x + 22.0 + climb * (area.size.x * 0.62)
		var y := area.position.y + area.size.y * (0.80 - climb * 0.34)
		if bool(mutators.get("low_gravity", false)):
			y -= 8.0 + sin(playhead * 4.0 + u * 6.0) * 5.0
		if not released:
			y += 2.0
		_draw_pip(Vector2(x, y), str(event.get("id", "")), str(event.get("game_id", "")))


func _draw_pip(pos: Vector2, enemy_id: String, game_id: String) -> void:
	var radius := 16.0
	if bool(mutators.get("big_heads", false)):
		radius = 20.0
	var tex: Texture2D = null
	if _art != null and game_id != "":
		tex = _art.portrait(game_id)
	draw_circle(pos, radius + 2.5, Ink.INK)
	draw_circle(pos, radius, Ink.enemy_color(enemy_id))
	if tex != null:
		var side := radius * 2.15
		draw_texture_rect(tex, Rect2(pos - Vector2(side, side) * 0.5, Vector2(side, side)), false)


func _draw_strip(area: Rect2) -> void:
	draw_rect(area, Ink.PAPER)
	draw_rect(area, Ink.INK, false, 3.0)
	var font := ThemeDB.fallback_font
	var label := "SPAWN  ·  %s" % pacing
	var footer := "%d bodies · %.1fs · %.2fs" % [events.size(), duration, float(ConfigScript.pacing_info(pacing).get("interval", 0.8))]
	var label_w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var footer_w := font.get_string_size(footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var mid_y := area.position.y + area.size.y * 0.5
	draw_string(font, Vector2(area.position.x + 8, mid_y + 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Ink.INK)
	draw_string(font, Vector2(area.position.x + area.size.x - footer_w - 8, mid_y + 4), footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Ink.MUTED)
	var track := Rect2(
		area.position + Vector2(label_w + 18, area.size.y * 0.5 - 7),
		Vector2(maxf(area.size.x - label_w - footer_w - 36, 40.0), 14)
	)
	draw_rect(track, Ink.PAPER_DEEP)
	draw_rect(track, Ink.INK, false, 2.0)
	var span := maxf(duration, 0.8)
	for event in events:
		var t := float(event.get("t", 0.0))
		var x := track.position.x + 4.0 + (track.size.x - 8.0) * clampf(t / span, 0.0, 1.0)
		var color := Ink.enemy_color(str(event.get("id", "")))
		draw_circle(Vector2(x, track.position.y + track.size.y * 0.5), 5.0, Ink.INK)
		draw_circle(Vector2(x, track.position.y + track.size.y * 0.5), 3.4, color)
	var head_x := track.position.x + 4.0 + (track.size.x - 8.0) * clampf(playhead / span, 0.0, 1.0)
	draw_line(Vector2(head_x, track.position.y - 2.0), Vector2(head_x, track.position.y + track.size.y + 2.0), Ink.CHERRY, 3.0)
