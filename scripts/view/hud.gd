extends CanvasLayer

var _house_bar: ProgressBar
var _house_label: Label
var _wave_label: Label
var _left_label: Label
var _progress: ProgressBar
var _kills_label: Label
var _banner_title: Label
var _banner_sub: Label
var _hint: Label
var _dim: ColorRect
var _end_panel: PanelContainer
var _end_title: Label
var _end_body: Label
var _end_kills: Label

func build() -> void:
	var bar := Panel.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 78.0
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.07, 0.88)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 8.0
	bar.add_theme_stylebox_override("panel", style)
	add_child(bar)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 28)
	bar.add_child(row)

	var house_box := VBoxContainer.new()
	house_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(house_box)
	_house_label = _label("House", 22)
	house_box.add_child(_house_label)
	_house_bar = _bar(Color("3EBE4A"))
	_house_bar.custom_minimum_size = Vector2(420, 22)
	house_box.add_child(_house_bar)

	var wave_box := VBoxContainer.new()
	wave_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(wave_box)
	_wave_label = _label("Wave 1/5", 22)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_box.add_child(_wave_label)
	_progress = _bar(Color("F0D48A"))
	_progress.custom_minimum_size = Vector2(280, 18)
	wave_box.add_child(_progress)
	_left_label = _label("0 left", 18)
	_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_box.add_child(_left_label)

	var kill_box := VBoxContainer.new()
	kill_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(kill_box)
	_kills_label = _label("Kills  0", 26)
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kill_box.add_child(_kills_label)

	_banner_title = _label("", 64)
	_banner_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_title.offset_top = 220.0
	_banner_title.offset_left = -400.0
	_banner_title.offset_right = 400.0
	_banner_title.offset_bottom = 300.0
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_title)

	_banner_sub = _label("", 32)
	_banner_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_sub.offset_top = 300.0
	_banner_sub.offset_left = -400.0
	_banner_sub.offset_right = 400.0
	_banner_sub.offset_bottom = 360.0
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_sub)

	_hint = _label("Click a monster to focus your fire", 22)
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_top = 370.0
	_hint.offset_left = -420.0
	_hint.offset_right = 420.0
	_hint.offset_bottom = 420.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -280.0
	_end_panel.offset_right = 280.0
	_end_panel.offset_top = -190.0
	_end_panel.offset_bottom = 190.0
	_end_panel.visible = false
	var end_style := StyleBoxFlat.new()
	end_style.bg_color = Color("2A1C16")
	end_style.border_color = Color("E7D3A1")
	end_style.set_border_width_all(4)
	end_style.set_corner_radius_all(12)
	end_style.content_margin_left = 28.0
	end_style.content_margin_right = 28.0
	end_style.content_margin_top = 24.0
	end_style.content_margin_bottom = 24.0
	_end_panel.add_theme_stylebox_override("panel", end_style)
	add_child(_end_panel)

	var end_box := VBoxContainer.new()
	end_box.add_theme_constant_override("separation", 12)
	_end_panel.add_child(end_box)
	_end_title = _label("", 48)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_box.add_child(_end_title)
	_end_body = _label("", 24)
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_box.add_child(_end_body)
	_end_kills = _label("", 24)
	_end_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_box.add_child(_end_kills)
	var retry := Button.new()
	retry.text = "Retry"
	retry.custom_minimum_size = Vector2(0, 52)
	retry.add_theme_font_size_override("font_size", 26)
	retry.pressed.connect(func() -> void:
		get_tree().reload_current_scene()
	)
	end_box.add_child(retry)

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
	else:
		_left_label.text = "Clear"
	_kills_label.text = "Kills  %d" % sim.kills

	var show_banner := sim.phase == GameSimulation.Phase.PREP
	_banner_title.visible = show_banner
	_banner_sub.visible = show_banner
	_hint.visible = show_banner and sim.wave_index == 0
	if show_banner:
		_banner_title.text = "Wave %d" % (sim.wave_index + 1)
		var remaining := maxf(sim.config.prep_seconds - sim.phase_time, 0.0)
		_banner_sub.text = "Starts in %d" % maxi(ceili(remaining), 1) if remaining > 0.05 else "Starting"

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
	back.bg_color = Color(0, 0, 0, 0.45)
	back.set_corner_radius_all(6)
	var front := StyleBoxFlat.new()
	front.bg_color = fill
	front.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", front)
