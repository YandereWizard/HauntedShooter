extends Control
class_name ComicVuMeter

## Beat-reactive comic VU. Bars jump on the downbeat and punch when an SFX hits.

const INK := Color("1A120C")
const CREAM := Color("FFF4D6")
const GOLD := Color("F5C542")
const PUMPKIN := Color("F08A24")
const CHERRY := Color("E23D3D")
const TEAL := Color("2EC4B6")
const MOSS := Color("3FAE5A")

var level := 0.0
var pulse := 0.0
var bars := 12
var _shown: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(280, 72)
	_shown.resize(bars)
	for i in bars:
		_shown[i] = 0.0
	set_process(true)


func set_reading(next_level: float, next_pulse: float) -> void:
	level = clampf(next_level, 0.0, 1.0)
	pulse = clampf(next_pulse, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if _shown.size() != bars:
		_shown.resize(bars)
	for i in bars:
		var thresh := float(i + 1) / float(bars)
		var want := 0.0
		if level >= thresh - 0.08:
			want = clampf((level - (thresh - 0.18)) / 0.22, 0.0, 1.0)
		want = maxf(want, pulse * (1.0 - float(i) / float(bars) * 0.35))
		_shown[i] = move_toward(_shown[i], want, delta * 8.5)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, INK, true)
	draw_rect(rect.grow(-4.0), CREAM, true)
	var inner := rect.grow(-10.0)
	var gap := 5.0
	var bar_w := (inner.size.x - gap * float(bars - 1)) / float(bars)
	for i in bars:
		var h := inner.size.y * clampf(_shown[i], 0.06, 1.0)
		var x := inner.position.x + float(i) * (bar_w + gap)
		var y := inner.position.y + inner.size.y - h
		var fill := MOSS
		if i >= 8:
			fill = CHERRY
		elif i >= 5:
			fill = PUMPKIN
		elif i >= 3:
			fill = GOLD
		else:
			fill = TEAL
		draw_rect(Rect2(Vector2(x, y), Vector2(bar_w, h)), fill, true)
		draw_rect(Rect2(Vector2(x, y), Vector2(bar_w, h)), INK, false, 2.0)
