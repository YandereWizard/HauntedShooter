extends Control
class_name ComicIntroStrip

## Four-panel illustrated comic intro. Click, Space, Enter, or arrows turn
## the page. Skip dumps the reader straight into the night.

signal panel_changed(panel: int, panels: int)
signal finished(skipped: bool)
signal skipped

const Ink := preload("res://scripts/comic_codex/comic_codex_ink.gd")
const PanelArt := preload("res://scripts/comic_codex/comic_panel_art.gd")
const Sfx := preload("res://scripts/comic_codex/comic_sfx.gd")

const PANEL_COUNT := 4
const TURN_TIME := 0.28

var play_sfx := true

var _panel := 0
var _finished := false
var _skipped := false
var _turning := 0.0
var _turn_from := 0
var _panels: Array[Control] = []
var _page_curl: ColorRect
var _hint: Label
var _status: Label
var _player: AudioStreamPlayer
var _skip_button: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	set_process(true)
	set_process_unhandled_input(true)
	_build()
	_refresh()


func panel_count() -> int:
	return PANEL_COUNT


func current_panel() -> int:
	return _panel


func is_finished() -> bool:
	return _finished


func was_skipped() -> bool:
	return _skipped


func revealed_count() -> int:
	return 0 if _finished and _skipped else _panel + 1


func start() -> void:
	_panel = 0
	_finished = false
	_skipped = false
	_turning = 0.0
	visible = true
	_refresh()
	panel_changed.emit(_panel, PANEL_COUNT)


func go_to_panel(index: int) -> void:
	if _finished:
		return
	_panel = clampi(index, 0, PANEL_COUNT - 1)
	_turning = 0.0
	_refresh()
	panel_changed.emit(_panel, PANEL_COUNT)


func reveal_all() -> void:
	_finished = false
	_skipped = false
	_panel = PANEL_COUNT - 1
	_turning = 0.0
	visible = true
	_refresh()
	panel_changed.emit(_panel, PANEL_COUNT)


func advance() -> void:
	if _finished:
		return
	if _panel >= PANEL_COUNT - 1:
		_finish(false)
		return
	_turn_from = _panel
	_panel += 1
	_turning = TURN_TIME
	_play(Sfx.page_turn())
	_refresh()
	panel_changed.emit(_panel, PANEL_COUNT)


func retreat() -> void:
	if _finished or _panel <= 0:
		return
	_panel -= 1
	_turning = 0.0
	_refresh()
	panel_changed.emit(_panel, PANEL_COUNT)


func skip() -> void:
	if _finished:
		return
	_skipped = true
	skipped.emit()
	_finish(true)


func _finish(did_skip: bool) -> void:
	_finished = true
	_skipped = did_skip
	visible = false
	finished.emit(did_skip)


func _process(delta: float) -> void:
	if _turning > 0.0:
		_turning = maxf(0.0, _turning - delta)
		if _page_curl != null:
			var t := 1.0 - (_turning / TURN_TIME)
			_page_curl.visible = _turning > 0.0
			_page_curl.modulate.a = 0.55 * (1.0 - t)
			_page_curl.offset_left = lerpf(size.x * 0.55, size.x, t)
	elif _page_curl != null:
		_page_curl.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_ENTER, KEY_RIGHT, KEY_D:
				advance()
				get_viewport().set_input_as_handled()
			KEY_LEFT, KEY_A:
				retreat()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				skip()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Ink.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(scrim)
	add_child(scrim)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 36.0
	sheet.offset_top = 24.0
	sheet.offset_right = -36.0
	sheet.offset_bottom = -24.0
	sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 10, 18))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var title := Ink.shout_label("HAUNTED SHOOTER", 40, Ink.CHERRY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_status = Ink.ink_label("Panel 1 / 4", 22, Ink.MUTED)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_status)
	_skip_button = Ink.ink_button("Skip", skip, Ink.CREAM, 140, 48)
	_skip_button.name = "SkipButton"
	header.add_child(_skip_button)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	column.add_child(grid)

	_panels.clear()
	for i in PANEL_COUNT:
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.custom_minimum_size = Vector2(420, 300)
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.add_theme_stylebox_override("panel", Ink.card_style(Ink.GUTTER, false))
		var art: Control = PanelArt.new()
		art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art.custom_minimum_size = Vector2(400, 280)
		frame.add_child(art)
		grid.add_child(frame)
		_panels.append(art)

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	column.add_child(footer)
	footer.add_child(Ink.ink_button("Prev", retreat, Ink.TEAL, 140, 48))
	_hint = Ink.ink_label("Click, Space, or Enter to turn the page", 20, Ink.INK)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_hint)
	footer.add_child(Ink.ink_button("Next", advance, Ink.GOLD, 140, 48))

	_page_curl = ColorRect.new()
	_page_curl.color = Color(1.0, 0.96, 0.84, 0.55)
	_page_curl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_curl.visible = false
	_page_curl.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_page_curl)

	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)


func _refresh() -> void:
	if _status != null:
		_status.text = "Panel %d / %d" % [_panel + 1, PANEL_COUNT]
	for i in _panels.size():
		var art := _panels[i]
		if art != null and art.has_method("show_intro"):
			art.call("show_intro", i, i <= _panel)
	if _hint != null:
		if _panel >= PANEL_COUNT - 1:
			_hint.text = "Click or Space to close the issue"
		else:
			_hint.text = "Click, Space, or Enter to turn the page"


func _play(stream: AudioStream) -> void:
	if not play_sfx or _player == null or stream == null:
		return
	if DisplayServer.get_name() == "headless":
		return
	_player.stream = stream
	_player.play()
	_play_later_pop()


func _play_later_pop() -> void:
	if _panel <= 0:
		return
	var pop := AudioStreamPlayer.new()
	pop.stream = Sfx.sfx_pop()
	add_child(pop)
	pop.finished.connect(pop.queue_free)
	pop.play()
