extends PanelContainer

## Lightweight unlock toast. Queues badges so two unlocks do not stomp.

var _queue: Array[Dictionary] = []
var _left := 0.0
var _title: Label
var _blurb: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -280.0
	offset_right = 280.0
	offset_top = 96.0
	offset_bottom = 176.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.094, 0.071, 0.118, 0.94)
	style.border_color = Color("F0C975")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	add_child(box)
	_title = UiKit.label("Badge unlocked", 22, Color("F0C975"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_blurb = UiKit.label("", 16, Color("F5E9D3"))
	_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_blurb)


func push_unlock(id: String) -> void:
	var row := Achievements.entry(id)
	if row.is_empty():
		return
	_queue.append(row)
	if not visible:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		visible = false
		return
	var row: Dictionary = _queue.pop_front()
	_title.text = "Badge  ·  %s" % str(row.get("name", "Unlock"))
	_blurb.text = str(row.get("blurb", ""))
	visible = true
	_left = 2.4
	modulate.a = 1.0
	move_to_front()


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0:
		_show_next()
		return
	modulate.a = 1.0 if _left > 0.35 else clampf(_left / 0.35, 0.0, 1.0)
