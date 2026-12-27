extends Control
class_name JukeboxPanel

## Standalone bold cartoon-comic haunted jukebox. Hosts the procedural synth
## and never touches the title screen, HUD, or existing audio players.

const ComicInkScript := preload("res://scripts/codex/comic_ink.gd")
const ControllerScript := preload("res://scripts/jukebox/jukebox_controller.gd")
const VisualsScript := preload("res://scripts/jukebox/jukebox_visuals.gd")
const SynthScript := preload("res://scripts/jukebox/jukebox_synth.gd")

var controller: JukeboxController
var _time := 0.0
var _vinyl_angle := 0.0
var _stage: Control
var _title: Label
var _now_playing: Label
var _status: Label
var _track_buttons: Array[Button] = []
var _intensity_buttons: Dictionary = {}
var _lock_button: Button
var _mute_button: Button
var _volume: HSlider
var _eq_energy := 0.7


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInkScript.fill_rect(self)
	_build()
	_sync_from_controller()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var spinning := controller != null and controller.is_playing() and not controller.is_muted()
	if spinning:
		_vinyl_angle += delta * (2.4 + 0.7 * float(controller.current_intensity()))
	if controller != null:
		_eq_energy = 0.28 if controller.is_muted() else (0.45 + 0.25 * float(controller.current_intensity()))
	if _stage != null:
		_stage.queue_redraw()
	queue_redraw()


func _exit_tree() -> void:
	if controller != null:
		controller.halt()


func _draw() -> void:
	VisualsScript.draw_night(self, size, _time)


func play_track(track_id: Variant) -> void:
	if controller != null:
		controller.play_track(track_id)
		_sync_from_controller()


func set_intensity(level: Variant) -> void:
	if controller != null:
		controller.set_intensity(level)
		_sync_from_controller()


func _build() -> void:
	controller = ControllerScript.new()
	controller.name = "JukeboxController"
	add_child(controller)

	_stage = Control.new()
	_stage.name = "CabinetStage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.draw.connect(_draw_stage)
	add_child(_stage)

	var root := MarginContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ComicInkScript.fill_rect(root)
	root.add_theme_constant_override("margin_left", 28)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_top", 16)
	root.add_theme_constant_override("margin_bottom", 16)
	add_child(root)

	var page := VBoxContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation", 10)
	root.add_child(page)

	_title = ComicInkScript.shout_label("HAUNTED JUKEBOX", 46, VisualsScript.NEON_ORANGE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_title)

	var subtitle := ComicInkScript.shout_label("SPOOKY WAVE SYNTH   ·   100% ORIGINAL LOOPS", 18, VisualsScript.NEON_TEAL)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(subtitle)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(body)

	var cabinet_slot := Control.new()
	cabinet_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabinet_slot.size_flags_stretch_ratio = 1.15
	cabinet_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(cabinet_slot)

	var sheet := PanelContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.add_theme_stylebox_override("panel", ComicInkScript.paper_style(ComicInkScript.PAPER, 8, 20))
	body.add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	sheet.add_child(column)

	_now_playing = ComicInkScript.shout_label("NOW PLAYING", 24, ComicInkScript.CHERRY)
	_now_playing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_now_playing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_now_playing)

	_status = ComicInkScript.ink_label("WAVE  ·  TRACK LOCK OFF", 16, ComicInkScript.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)

	var tracks := HBoxContainer.new()
	tracks.alignment = BoxContainer.ALIGNMENT_CENTER
	tracks.add_theme_constant_override("separation", 8)
	tracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(tracks)
	var fills: Array[Color] = [
		ComicInkScript.PUMPKIN,
		ComicInkScript.TEAL,
		VisualsScript.NEON_PURPLE,
		ComicInkScript.CHERRY,
	]
	for i in 4:
		var idx := i
		var button := ComicInkScript.ink_button(str(i + 1), func() -> void: play_track(idx + 1), fills[i], 96, 58)
		button.tooltip_text = SynthScript.TRACK_TITLES[SynthScript.TRACK_IDS[i]]
		tracks.add_child(button)
		_track_buttons.append(button)

	var names := HBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 8)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(names)
	for i in 4:
		var caption := ComicInkScript.ink_label(SynthScript.TRACK_TITLES[SynthScript.TRACK_IDS[i]].to_upper(), 12, ComicInkScript.INK)
		caption.custom_minimum_size = Vector2(96, 0)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		names.add_child(caption)

	var intensity_row := HBoxContainer.new()
	intensity_row.alignment = BoxContainer.ALIGNMENT_CENTER
	intensity_row.add_theme_constant_override("separation", 8)
	intensity_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(intensity_row)
	var intensity_fills := {
		"CALM": ComicInkScript.TEAL,
		"WAVE": ComicInkScript.GOLD,
		"BOSS": ComicInkScript.CHERRY,
	}
	for name in ["CALM", "WAVE", "BOSS"]:
		var level: String = name
		var button := ComicInkScript.ink_button(name, func() -> void: set_intensity(level), intensity_fills[name], 128, 52)
		intensity_row.add_child(button)
		_intensity_buttons[name] = button

	var transport := HBoxContainer.new()
	transport.alignment = BoxContainer.ALIGNMENT_CENTER
	transport.add_theme_constant_override("separation", 8)
	transport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(transport)
	transport.add_child(ComicInkScript.ink_button("PREV", func() -> void:
		controller.prev_track()
		_sync_from_controller()
	, ComicInkScript.CREAM, 100, 50))
	transport.add_child(ComicInkScript.ink_button("NEXT", func() -> void:
		controller.next_track()
		_sync_from_controller()
	, ComicInkScript.CREAM, 100, 50))
	_lock_button = ComicInkScript.ink_button("LOCK OFF", func() -> void:
		controller.toggle_track_lock()
		_sync_from_controller()
	, ComicInkScript.GOLD, 140, 50)
	transport.add_child(_lock_button)
	_mute_button = ComicInkScript.ink_button("MUTE", func() -> void:
		controller.toggle_mute()
		_sync_from_controller()
	, ComicInkScript.PUMPKIN, 118, 50)
	transport.add_child(_mute_button)

	var volume_row := HBoxContainer.new()
	volume_row.alignment = BoxContainer.ALIGNMENT_CENTER
	volume_row.add_theme_constant_override("separation", 10)
	volume_row.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(volume_row)
	volume_row.add_child(ComicInkScript.ink_label("VOL", 18, ComicInkScript.INK))
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.01
	_volume.value = 0.82
	_volume.custom_minimum_size = Vector2(280, 28)
	_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_slider(_volume)
	_volume.value_changed.connect(func(value: float) -> void:
		if controller != null:
			controller.set_volume(value)
			_sync_from_controller()
	)
	volume_row.add_child(_volume)

	var footer := ComicInkScript.ink_label("PRESS 1-4 TO SPIN A LOOP   ·   Q / W / B FOR INTENSITY", 14, ComicInkScript.MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(footer)

	controller.track_changed.connect(func(_id: String) -> void: _sync_from_controller())
	controller.intensity_changed.connect(func(_level: int) -> void: _sync_from_controller())
	controller.mute_changed.connect(func(_muted: bool) -> void: _sync_from_controller())
	controller.lock_changed.connect(func(_locked: bool) -> void: _sync_from_controller())
	controller.volume_changed.connect(func(_linear: float) -> void: _sync_from_controller())


func _draw_stage() -> void:
	if _stage == null:
		return
	var cabinet := Rect2(Vector2(size.x * 0.035, size.y * 0.18), Vector2(size.x * 0.50, size.y * 0.74))
	var intensity := 1
	if controller != null:
		intensity = controller.current_intensity()
	VisualsScript.draw_cabinet(_stage, cabinet, _time, intensity)
	var vinyl_center := cabinet.position + Vector2(cabinet.size.x * 0.50, cabinet.size.y * 0.36)
	VisualsScript.draw_vinyl(_stage, vinyl_center, minf(cabinet.size.x * 0.26, cabinet.size.y * 0.24), _vinyl_angle)
	var eq := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.14, cabinet.size.y * 0.74), Vector2(cabinet.size.x * 0.72, cabinet.size.y * 0.18))
	var muted := controller != null and controller.is_muted()
	VisualsScript.draw_equalizer(_stage, eq, _time, _eq_energy, muted)


func _sync_from_controller() -> void:
	if controller == null:
		return
	if _now_playing != null:
		_now_playing.text = "NOW PLAYING\n%s" % controller.current_title().to_upper()
	if _status != null:
		var lock_text := "TRACK LOCK ON" if controller.is_track_locked() else "TRACK LOCK OFF"
		var mute_text := "MUTED" if controller.is_muted() else "LIVE"
		_status.text = "%s  ·  %s  ·  %s" % [controller.current_intensity_name(), lock_text, mute_text]
	if _lock_button != null:
		_lock_button.text = "LOCK ON" if controller.is_track_locked() else "LOCK OFF"
	if _mute_button != null:
		_mute_button.text = "UNMUTE" if controller.is_muted() else "MUTE"
	if _volume != null and absf(_volume.value - controller.volume()) > 0.001:
		_volume.set_value_no_signal(controller.volume())
	_paint_track_buttons()
	_paint_intensity_buttons()


func _paint_track_buttons() -> void:
	if controller == null:
		return
	var current := controller.current_track()
	for i in _track_buttons.size():
		var selected := SynthScript.TRACK_IDS[i] == current
		_track_buttons[i].modulate = Color(1.12, 1.08, 0.92) if selected else Color.WHITE


func _paint_intensity_buttons() -> void:
	if controller == null:
		return
	var current := controller.current_intensity_name()
	for name in _intensity_buttons.keys():
		var button: Button = _intensity_buttons[name]
		button.modulate = Color(1.15, 1.1, 0.9) if str(name) == current else Color.WHITE


func _style_slider(slider: HSlider) -> void:
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = ComicInkScript.GOLD
	grabber.border_color = ComicInkScript.INK
	grabber.set_border_width_all(3)
	grabber.set_corner_radius_all(8)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("2A1638")
	groove.border_color = ComicInkScript.INK
	groove.set_border_width_all(3)
	groove.set_corner_radius_all(8)
	groove.content_margin_top = 8
	groove.content_margin_bottom = 8
	slider.add_theme_stylebox_override("slider", groove)
	slider.add_theme_stylebox_override("grabber_area", grabber)
	slider.add_theme_stylebox_override("grabber_area_highlight", grabber)


func _unhandled_input(event: InputEvent) -> void:
	if controller == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_1:
			play_track(1)
		KEY_2:
			play_track(2)
		KEY_3:
			play_track(3)
		KEY_4:
			play_track(4)
		KEY_LEFT:
			controller.prev_track()
			_sync_from_controller()
		KEY_RIGHT:
			controller.next_track()
			_sync_from_controller()
		KEY_M:
			controller.toggle_mute()
			_sync_from_controller()
		KEY_L:
			controller.toggle_track_lock()
			_sync_from_controller()
		KEY_Q:
			set_intensity("CALM")
		KEY_W:
			set_intensity("WAVE")
		KEY_B:
			set_intensity("BOSS")
