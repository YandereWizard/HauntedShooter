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
	box.add_child(_check("Play as the Survivor", Net.play_survivor, func(on: bool) -> void:
		Net.play_survivor = on
		Net.save_settings()
	))
	var survivor_note := UiKit.label("Draws you as the groundskeeper on this machine. The goth girl stays the default.", 18, Color("E7D3A1"))
	survivor_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	survivor_note.custom_minimum_size = Vector2(440, 0)
	box.add_child(survivor_note)
	var testing := _check("Testing", Net.testing, func(on: bool) -> void:
		Net.set_testing(on)
	)
	testing.name = "TestingSwitch"
	box.add_child(testing)
	var testing_note := UiKit.label("Aim cone and loud tracers. F3 toggles this.", 18, Color("E7D3A1"))
	testing_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testing_note.custom_minimum_size = Vector2(440, 0)
	box.add_child(testing_note)
	# Build the button before the handler. A lambda captures locals when it is
	# created, so a handler passed into UiKit.button() would still see null.
	var speed_button := UiKit.button(_speed_caption(_displayed_speed(shown_speed), speed_locked), func() -> void:
		pass
	)
	speed_button.custom_minimum_size = Vector2(440, 52)
	speed_button.disabled = speed_locked
	speed_button.pressed.connect(func() -> void:
		if speed_locked:
			return
		var current := _displayed_speed()
		Net.set_test_speed(1 if current >= 2 else 2)
		speed_button.text = _speed_caption(_displayed_speed(), speed_locked)
	)
	box.add_child(speed_button)
	var controls := UiKit.label("You carry one gun. Buy or equip a different gun in the Armory. E ability · T trap · Esc pause.", 18, Color("F5E9D3"))
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.custom_minimum_size = Vector2(440, 0)
	box.add_child(controls)

static func sync_testing(root: Node) -> void:
	var button := _find_testing_switch(root)
	if button != null:
		button.set_pressed_no_signal(Net.testing)


static func _find_testing_switch(node: Node) -> CheckButton:
	if node is CheckButton and node.name == "TestingSwitch":
		return node
	for child in node.get_children():
		var found := _find_testing_switch(child)
		if found != null:
			return found
	return null


static func _speed_caption(speed: int, locked: bool) -> String:
	if locked:
		return "Test speed: %dx (host)" % speed
	return "Test speed: %dx" % speed

## In a match the host's sim speed is what everyone is running. Elsewhere the
## saved test speed is the one on the button.
static func _displayed_speed(fallback: int = -1) -> int:
	var session := Net.session
	if session != null and session.phase == CoopSession.PHASE_PLAYING:
		return 2 if session.sim_speed >= 2 else 1
	if fallback >= 0:
		return 2 if fallback >= 2 else 1
	return 2 if Net.test_speed >= 2 else 1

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
	slider.custom_minimum_size = Vector2(440, 30)
	slider.focus_mode = Control.FOCUS_NONE
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_slider(slider)
	slider.value_changed.connect(func(value: float) -> void:
		var linear := clampf(value / 100.0, 0.0, 1.0)
		caption.text = "%s  %d%%" % [title, int(round(linear * 100.0))]
		on_change.call(linear)
	)
	column.add_child(caption)
	column.add_child(slider)
	return column

static var _icon_on: Texture2D
static var _icon_off: Texture2D
static var _grabber: Texture2D
static var _grabber_hot: Texture2D

static func _check(title: String, on: bool, toggled: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = title
	button.button_pressed = on
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(440, 40)
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", Color("F6EBD4"))
	button.add_theme_color_override("font_hover_color", Color("FFF8E8"))
	button.add_theme_color_override("font_pressed_color", Color("E7D3A1"))
	button.add_theme_constant_override("h_separation", 16)
	_apply_switch_icons(button)
	button.toggled.connect(toggled)
	return button

## The default CheckButton off icon is a dark track, which vanishes on this
## panel and leaves a dot. Both states are drawn here so the off pill matches
## the on pill, with the knob on the left.
static func _apply_switch_icons(button: CheckButton) -> void:
	if _icon_on == null:
		_icon_on = _switch_texture(true)
	if _icon_off == null:
		_icon_off = _switch_texture(false)
	for icon_name in ["checked", "checked_disabled", "checked_mirrored", "checked_disabled_mirrored"]:
		button.add_theme_icon_override(icon_name, _icon_on)
	for icon_name in ["unchecked", "unchecked_disabled", "unchecked_mirrored", "unchecked_disabled_mirrored"]:
		button.add_theme_icon_override(icon_name, _icon_off)

static func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("120E18")
	track.border_color = Color("C89B54")
	track.set_border_width_all(2)
	track.set_corner_radius_all(8)
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("E08A10")
	fill.border_color = Color("F0C975")
	fill.set_border_width_all(2)
	fill.set_corner_radius_all(8)
	var fill_hot := fill.duplicate() as StyleBoxFlat
	fill_hot.bg_color = Color("F0C975")
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hot)
	if _grabber == null:
		_grabber = _knob_texture(false)
	if _grabber_hot == null:
		_grabber_hot = _knob_texture(true)
	slider.add_theme_icon_override("grabber", _grabber)
	slider.add_theme_icon_override("grabber_highlight", _grabber_hot)
	slider.add_theme_icon_override("grabber_disabled", _grabber)

static func _knob_texture(hot: bool) -> ImageTexture:
	var size := 26
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var center := Vector2(float(size) * 0.5, float(size) * 0.5)
	var fill := Color("F0C975") if hot else Color("E08A10")
	for y in size:
		for x in size:
			var point := Vector2(float(x) + 0.5, float(y) + 0.5)
			var dist := point.distance_to(center)
			if dist <= 11.0:
				var color := Color("120E18") if dist > 9.2 else fill
				color.a = clampf(11.0 - dist, 0.0, 1.0) if dist > 10.0 else 1.0
				image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

static func _switch_texture(on: bool) -> ImageTexture:
	var width := 68
	var height := 36
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var track := Color("E08A10") if on else Color("4A3C58")
	var rim := Color("120E18")
	var knob := Color("FFF6E4") if on else Color("E7D3A1")
	var radius := float(height) * 0.5
	var knob_radius := radius - 5.0
	var knob_center := Vector2(float(width) - radius, radius) if on else Vector2(radius, radius)
	for y in height:
		for x in width:
			var point := Vector2(float(x) + 0.5, float(y) + 0.5)
			var along := clampf(point.x, radius, float(width) - radius)
			var dist := point.distance_to(Vector2(along, radius))
			var track_cover := radius - dist
			var knob_cover := knob_radius - point.distance_to(knob_center)
			if knob_cover > 0.0:
				var color := knob
				if knob_cover < 1.6:
					color = rim
				color.a = clampf(knob_cover, 0.0, 1.0)
				image.set_pixel(x, y, color)
			elif track_cover > 0.0:
				var color := rim if track_cover < 2.2 else track
				color.a = clampf(track_cover, 0.0, 1.0)
				image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)
