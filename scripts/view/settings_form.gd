extends RefCounted

## The same controls the title screen and the in-match pause menu share.
## Values are written to user://settings.cfg as they change.

static func populate(box: VBoxContainer, speed_locked: bool, shown_speed: int) -> void:
	box.add_theme_constant_override("separation", 8)
	box.add_child(_slider_row("Master", Net.volume, func(value: float) -> void:
		Net.volume = value
		Net.apply_audio()
		Net.save_settings()
	))
	box.add_child(_slider_row("Music", Net.music_volume, func(value: float) -> void:
		Net.music_volume = value
		Net.apply_audio()
		Net.save_settings()
	))
	box.add_child(_slider_row("SFX", Net.sfx_volume, func(value: float) -> void:
		Net.sfx_volume = value
		Net.apply_audio()
		Net.save_settings()
	))
	box.add_child(_check("Fullscreen", Net.fullscreen, func(on: bool) -> void:
		Net.fullscreen = on
		Net.apply_display()
		Net.save_settings()
	))
	box.add_child(_check("VSync", Net.vsync, func(on: bool) -> void:
		Net.vsync = on
		Net.apply_display()
		Net.save_settings()
	))
	box.add_child(_check("Screen shake", Net.screen_shake, func(on: bool) -> void:
		Net.screen_shake = on
		Net.save_settings()
	))
	box.add_child(_check("Damage numbers", Net.show_damage, func(on: bool) -> void:
		Net.show_damage = on
		Net.save_settings()
	))
	box.add_child(_check("Show FPS", Net.show_fps, func(on: bool) -> void:
		Net.show_fps = on
		Net.save_settings()
	))
	var speed := 2 if shown_speed >= 2 else 1
	var speed_button: Button
	speed_button = UiKit.button("Test speed: %dx" % speed, func() -> void:
		if speed_locked:
			return
		Net.set_test_speed(1 if Net.test_speed >= 2 else 2)
		speed_button.text = "Test speed: %dx" % Net.test_speed
	)
	speed_button.custom_minimum_size = Vector2(440, 52)
	speed_button.disabled = speed_locked
	if speed_locked:
		speed_button.text = "Test speed: %dx (host)" % speed
	box.add_child(speed_button)

static func _slider_row(title: String, current: float, on_change: Callable) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	var caption := UiKit.label("%s  %d%%" % [title, int(round(current * 100.0))], 22)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = round(current * 100.0)
	slider.custom_minimum_size = Vector2(440, 28)
	slider.focus_mode = Control.FOCUS_NONE
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	slider.value_changed.connect(func(value: float) -> void:
		var linear := clampf(value / 100.0, 0.0, 1.0)
		caption.text = "%s  %d%%" % [title, int(round(linear * 100.0))]
		on_change.call(linear)
	)
	column.add_child(caption)
	column.add_child(slider)
	return column

static func _check(title: String, on: bool, toggled: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = title
	button.button_pressed = on
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", Color("F6EBD4"))
	button.add_theme_color_override("font_hover_color", Color("FFF8E8"))
	button.add_theme_color_override("font_pressed_color", Color("E7D3A1"))
	button.toggled.connect(toggled)
	return button
