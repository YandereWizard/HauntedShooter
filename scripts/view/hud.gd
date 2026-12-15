extends CanvasLayer

var _house_bar: ProgressBar
var _house_label: Label
var _wave_label: Label
var _left_label: Label
var _progress: ProgressBar
var _kills_label: Label
var _banner: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _hint: Label
var _dim: ColorRect
var _end_panel: PanelContainer
var _end_title: Label
var _end_body: Label
var _end_kills: Label

func build() -> void:
	_build_top_bar()
	_build_banner()
	_build_end_panel()

func refresh(sim: GameSimulation) -> void:
	var max_hp := maxf(sim.config.house_max_hp, 1.0)
	var ratio := clampf(sim.house_hp / max_hp, 0.0, 1.0)
	_house_bar.max_value = max_hp
	_house_bar.value = sim.house_hp
	_house_label.text = "House  %d / %d" % [int(round(sim.house_hp)), int(round(max_hp))]
	var hp_color := Color("3EBE4A")
	if ratio <= 0.3:
		hp_color = Color("D6453D")
	elif ratio <= 0.6:
		hp_color = Color("E0A03A")
	_paint_bar(_house_bar, hp_color)

	var wave_count := maxi(sim.waves.size(), 1)
	var shown_wave := mini(sim.wave_index + 1, wave_count)
	_wave_label.text = "Wave  %d / %d" % [shown_wave, wave_count]
	var total := maxi(sim.wave_size, 1)
	_progress.max_value = total
	_progress.value = sim.wave_killed if sim.phase == GameSimulation.Phase.COMBAT else 0
	if sim.phase == GameSimulation.Phase.COMBAT:
		_left_label.text = "%d left" % sim.enemies_remaining()
	elif sim.phase == GameSimulation.Phase.PREP:
		_left_label.text = "Get ready"
		_progress.value = 0
	elif sim.phase == GameSimulation.Phase.WON:
		_left_label.text = "Clear"
	else:
		_left_label.text = "Fallen"
	_kills_label.text = "Kills  %d" % sim.kills

	var show_banner := sim.phase == GameSimulation.Phase.PREP
	_banner.visible = show_banner
	_hint.visible = show_banner and sim.wave_index == 0
	if show_banner:
		_banner_title.text = "Wave %d" % (sim.wave_index + 1)
		var remaining := maxf(sim.config.prep_seconds - sim.phase_time, 0.0)
		_banner_sub.text = "Starts in %d" % maxi(ceili(remaining), 1) if remaining > 0.05 else "Starting"
		_fit_banner()

	var ended := sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST
	_dim.visible = ended
	_end_panel.visible = ended
	if sim.phase == GameSimulation.Phase.WON:
		_end_title.text = "The hill is quiet"
		_end_body.text = "The mansion stands through all 5 waves."
		_end_kills.text = "Kills  %d" % sim.kills
	elif sim.phase == GameSimulation.Phase.LOST:
		_end_title.text = "The mansion has fallen"
		_end_body.text = "You reached wave %d." % shown_wave
		_end_kills.text = "Kills  %d" % sim.kills
	if ended:
		_fit_center(_end_panel)

func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 20.0
	bar.offset_top = 16.0
	bar.offset_right = -20.0
	bar.offset_bottom = 138.0
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.08, 0.82)
	style.border_color = Color(0.9, 0.82, 0.64, 0.28)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	bar.add_theme_stylebox_override("panel", style)
	add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	bar.add_child(row)

	var house_box := VBoxContainer.new()
	house_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	house_box.add_theme_constant_override("separation", 6)
	row.add_child(house_box)
	_house_label = _label("House", 32)
	house_box.add_child(_house_label)
	_house_bar = _bar(Color("3EBE4A"))
	_house_bar.custom_minimum_size = Vector2(360, 26)
	house_box.add_child(_house_bar)

	var wave_box := VBoxContainer.new()
	wave_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave_box.add_theme_constant_override("separation", 4)
	row.add_child(wave_box)
	_wave_label = _label("Wave 1 / 5", 32)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_box.add_child(_wave_label)
	_progress = _bar(Color("F0D48A"))
	_progress.custom_minimum_size = Vector2(260, 20)
	_progress.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wave_box.add_child(_progress)
	_left_label = _label("Get ready", 22)
	_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_box.add_child(_left_label)

	var kill_box := VBoxContainer.new()
	kill_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(kill_box)
	_kills_label = _label("Kills  0", 34)
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kill_box.add_child(_kills_label)

func _build_banner() -> void:
	_banner = PanelContainer.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.07, 0.86)
	style.border_color = Color("E7D3A1")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.content_margin_left = 36.0
	style.content_margin_right = 36.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	_banner.add_theme_stylebox_override("panel", style)
	add_child(_banner)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.add_child(box)
	_banner_title = _label("Wave 1", 58)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_banner_title)
	_banner_sub = _label("Starts in 4", 32)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_banner_sub)
	_hint = _label("Click a monster to focus your fire", 24)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)

func _build_end_panel() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.custom_minimum_size = Vector2(540, 0)
	_end_panel.visible = false
	var end_style := StyleBoxFlat.new()
	end_style.bg_color = Color("2A1C16")
	end_style.border_color = Color("E7D3A1")
	end_style.set_border_width_all(4)
	end_style.set_corner_radius_all(14)
	end_style.content_margin_left = 32.0
	end_style.content_margin_right = 32.0
	end_style.content_margin_top = 22.0
	end_style.content_margin_bottom = 22.0
	_end_panel.add_theme_stylebox_override("panel", end_style)
	add_child(_end_panel)

	var end_box := VBoxContainer.new()
	end_box.add_theme_constant_override("separation", 10)
	_end_panel.add_child(end_box)
	_end_title = _label("", 44)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.custom_minimum_size = Vector2(480, 0)
	end_box.add_child(_end_title)
	_end_body = _label("", 24)
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.custom_minimum_size = Vector2(480, 0)
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_box.add_child(_end_body)
	_end_kills = _label("", 24)
	_end_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_kills.custom_minimum_size = Vector2(480, 0)
	end_box.add_child(_end_kills)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	end_box.add_child(buttons)
	buttons.add_child(_end_button("Retry", func() -> void:
		get_tree().reload_current_scene()
	))
	buttons.add_child(_end_button("Quit", func() -> void:
		get_tree().quit()
	))

func _end_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(180, 48)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(on_pressed)
	return button

func _fit_banner() -> void:
	var min_size := _banner.get_combined_minimum_size()
	var width := maxf(min_size.x, 560.0)
	var top := 728.0
	_banner.offset_left = -width * 0.5
	_banner.offset_right = width * 0.5
	_banner.offset_top = top
	_banner.offset_bottom = top + min_size.y

func _fit_center(panel: Control) -> void:
	var min_size := panel.get_combined_minimum_size()
	# Before the first layout pass a label can report a tiny width and a huge
	# wrapped height. Fall back to the card's real size in that case.
	if min_size.x < 400.0 or min_size.y > 340.0 or min_size.y < 80.0:
		min_size = Vector2(540, 228)
	panel.offset_left = -min_size.x * 0.5
	panel.offset_right = min_size.x * 0.5
	panel.offset_top = -min_size.y * 0.5
	panel.offset_bottom = min_size.y * 0.5

func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("F6EBD4"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	_paint_bar(bar, fill)
	return bar

func _paint_bar(bar: ProgressBar, fill: Color) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.5)
	back.set_corner_radius_all(7)
	var front := StyleBoxFlat.new()
	front.bg_color = fill
	front.set_corner_radius_all(7)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", front)
