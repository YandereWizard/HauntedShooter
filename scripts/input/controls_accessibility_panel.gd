extends Control
class_name ControlsAccessibilityPanel

## Comic remapping and accessibility panel. Self-contained: it owns the three
## input modules and writes user://controls_config.json.

signal closed

const PANEL_SIZE := Vector2(1200, 696)

var remap: KeybindRemapManager
var accessibility: AccessibilitySettings
var gamepad: GamepadControllerSupport

var _listening_action := ""
var _listening_device := ""
var _status: Label
var _device_chip: Label
var _glyph_ability: Label
var _glyph_fire: Label
var _glyph_pause: Label
var _shake_value: Label
var _deadzone_value: Label
var _bind_buttons: Dictionary = {}
var _preset_buttons: Dictionary = {}
var _shake_slider: HSlider
var _deadzone_slider: HSlider
var _aim_assist: Button
var _reduced_flash: Button
var _auto_fire: Button
var _show_gamepad_glyphs := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_modules()
	_build()
	refresh()
	set_process_unhandled_input(true)


func _draw() -> void:
	ComicInputChrome.draw_backdrop(self, size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
		_place_panel()


func _process(_delta: float) -> void:
	_place_panel()


func setup(remap_manager: KeybindRemapManager = null, access: AccessibilitySettings = null, pad: GamepadControllerSupport = null) -> void:
	if remap_manager != null:
		remap = remap_manager
	if access != null:
		accessibility = access
	if pad != null:
		gamepad = pad
	_ensure_modules()
	if is_inside_tree() and get_child_count() > 0:
		refresh()


func preview_gamepad_glyphs(on: bool) -> void:
	_show_gamepad_glyphs = on
	if gamepad != null:
		gamepad.device_kind = GamepadControllerSupport.DeviceKind.GAMEPAD if on else GamepadControllerSupport.DeviceKind.KEYBOARD_MOUSE
	refresh()


func refresh() -> void:
	_ensure_modules()
	_refresh_glyphs()
	_refresh_binds()
	_refresh_accessibility()
	_refresh_presets()
	queue_redraw()


func reset_all() -> void:
	_ensure_modules()
	remap.reset_to_defaults()
	accessibility.reset_to_defaults()
	gamepad.deadzone = 0.22
	gamepad.aim_assist_enabled = true
	remap.save()
	accessibility.save()
	gamepad.save_gamepad_section()
	remap.apply_to_input_map()
	_listening_action = ""
	_set_status("Defaults restored. Binds saved.")
	refresh()


func begin_remap(action: String, device: String) -> void:
	_listening_action = action
	_listening_device = device
	_set_status("Press a new %s bind for %s…" % [device, remap.action_label(action)])
	_refresh_binds()


func apply_listen_event(event: InputEvent) -> Dictionary:
	if _listening_action == "":
		return {"ok": false, "reason": "idle"}
	var parsed := remap.bind_from_event(event)
	if parsed.is_empty():
		return {"ok": false, "reason": "unsupported_event"}
	var device := _listening_device
	if device == "":
		device = KeybindRemapManager.DEVICE_GAMEPAD if str(parsed.get("kind", "")).begins_with("joy") else KeybindRemapManager.DEVICE_KEYBOARD
	var result := remap.rebind(_listening_action, device, parsed, false)
	if not bool(result.get("ok", false)):
		var other := str(result.get("conflict_with", ""))
		_set_status("CONFLICT! %s already uses that bind." % remap.action_label(other))
		return result
	remap.save()
	remap.apply_to_input_map()
	_listening_action = ""
	_listening_device = ""
	_set_status("Bind saved.")
	refresh()
	return result


func _unhandled_input(event: InputEvent) -> void:
	if gamepad != null:
		gamepad.note_event(event)
		_refresh_glyphs()
	if _listening_action == "":
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if event.is_pressed():
		apply_listen_event(event)
		get_viewport().set_input_as_handled()


func _ensure_modules() -> void:
	if remap == null:
		remap = KeybindRemapManager.new()
		remap.load_from_disk()
	if accessibility == null:
		accessibility = AccessibilitySettings.new()
		accessibility.load_from_disk()
	if gamepad == null:
		gamepad = GamepadControllerSupport.new()
		gamepad.name = "GamepadSupport"
		gamepad.remap = remap
		gamepad.accessibility = accessibility
		var stored := InputConfigStore.section("gamepad")
		if not stored.is_empty():
			gamepad.deadzone = clampf(float(stored.get("deadzone", 0.22)), 0.05, 0.6)
			gamepad.aim_assist_enabled = bool(stored.get("aim_assist", true))
	if gamepad.get_parent() == null and is_inside_tree():
		add_child(gamepad)


func _build() -> void:
	for child in get_children():
		if child == gamepad:
			continue
		remove_child(child)
		child.queue_free()
	var panel := PanelContainer.new()
	panel.name = "ComicPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true
	panel.custom_minimum_size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel", ComicInputChrome.ink_panel())
	add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)
	root.add_child(_build_header())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_binds_column())
	body.add_child(_build_side_column())
	root.add_child(_build_footer())
	_place_panel()


func _place_panel() -> void:
	var panel := get_node_or_null("ComicPanel") as Control
	if panel == null:
		return
	var view := size
	if view.x < 8.0 or view.y < 8.0:
		view = Vector2(1280, 720)
	var fitted := Vector2(minf(PANEL_SIZE.x, view.x - 36.0), minf(PANEL_SIZE.y, view.y - 36.0))
	panel.custom_minimum_size = fitted
	panel.size = fitted
	panel.position = Vector2((view.x - fitted.x) * 0.5, (view.y - fitted.y) * 0.5)


func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", ComicInputChrome.badge_style(ComicInputChrome.YELLOW, 16))
	var badge_label := ComicInputChrome.title_label("CONTROLS", 22, ComicInputChrome.INK)
	badge_label.add_theme_constant_override("outline_size", 0)
	badge.add_child(badge_label)
	head.add_child(badge)
	var title := ComicInputChrome.title_label("BINDS & ACCESS", 32, ComicInputChrome.INK)
	title.add_theme_constant_override("outline_size", 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var chip := PanelContainer.new()
	chip.name = "DeviceChip"
	chip.add_theme_stylebox_override("panel", ComicInputChrome.badge_style(ComicInputChrome.TEAL, 16))
	_device_chip = ComicInputChrome.title_label("KB+M", 20, ComicInputChrome.WHITE)
	_device_chip.add_theme_constant_override("outline_size", 6)
	chip.add_child(_device_chip)
	head.add_child(chip)
	return head


func _build_binds_column() -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.15
	card.add_theme_stylebox_override("panel", ComicInputChrome.ink_panel(ComicInputChrome.CREAM, 16, 4))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var caption := ComicInputChrome.title_label("KEYBINDS", 20, ComicInputChrome.INK)
	caption.add_theme_constant_override("outline_size", 0)
	box.add_child(caption)
	var hint := ComicInputChrome.body_label("Click a chip, then press a new bind. Conflicts stay blocked.", 13, ComicInputChrome.TEXT_SOFT)
	box.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 280)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := GridContainer.new()
	list.columns = 2
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 10)
	list.add_theme_constant_override("v_separation", 4)
	scroll.add_child(list)
	_bind_buttons.clear()
	for action in KeybindRemapManager.ACTIONS:
		list.add_child(_bind_row(action))
	return card


func _bind_row(action: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name := ComicInputChrome.body_label(remap.action_label(action), 15, ComicInputChrome.INK)
	name.custom_minimum_size = Vector2(92, 0)
	row.add_child(name)
	var kb := ComicInputChrome.comic_button("[?]", ComicInputChrome.YELLOW, func() -> void:
		begin_remap(action, KeybindRemapManager.DEVICE_KEYBOARD)
	, 78, 28)
	kb.name = "BindKb_%s" % action
	row.add_child(kb)
	var pad := ComicInputChrome.comic_button("(?)", ComicInputChrome.BLUE, func() -> void:
		begin_remap(action, KeybindRemapManager.DEVICE_GAMEPAD)
	, 86, 28)
	pad.name = "BindPad_%s" % action
	pad.add_theme_color_override("font_color", ComicInputChrome.WHITE)
	pad.add_theme_color_override("font_hover_color", ComicInputChrome.WHITE)
	pad.add_theme_color_override("font_pressed_color", ComicInputChrome.WHITE)
	pad.add_theme_color_override("font_focus_color", ComicInputChrome.WHITE)
	row.add_child(pad)
	_bind_buttons[action] = {"keyboard": kb, "gamepad": pad}
	return row


func _build_side_column() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	col.add_child(_build_gamepad_card())
	col.add_child(_build_access_card())
	return col


func _build_gamepad_card() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ComicInputChrome.ink_panel(ComicInputChrome.CREAM, 16, 4))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var caption := ComicInputChrome.title_label("GAMEPAD", 22, ComicInputChrome.INK)
	caption.add_theme_constant_override("outline_size", 0)
	box.add_child(caption)
	var pad_hint := ComicInputChrome.body_label("Left stick moves. Right stick aims. RT fire, LT reload, bumpers cycle guns.", 14, ComicInputChrome.TEXT_SOFT)
	pad_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(pad_hint)
	var dead_row := HBoxContainer.new()
	dead_row.add_theme_constant_override("separation", 8)
	dead_row.add_child(ComicInputChrome.body_label("Deadzone", 17))
	_deadzone_slider = HSlider.new()
	_deadzone_slider.min_value = 0.05
	_deadzone_slider.max_value = 0.60
	_deadzone_slider.step = 0.01
	_deadzone_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ComicInputChrome.paint_slider(_deadzone_slider)
	_deadzone_slider.value_changed.connect(func(value: float) -> void:
		gamepad.set_deadzone(value)
		gamepad.save_gamepad_section()
		_deadzone_value.text = "%d%%" % int(round(value * 100.0))
	)
	dead_row.add_child(_deadzone_slider)
	_deadzone_value = ComicInputChrome.body_label("22%", 17)
	_deadzone_value.custom_minimum_size = Vector2(48, 0)
	dead_row.add_child(_deadzone_value)
	box.add_child(dead_row)
	_aim_assist = _comic_toggle("Aim-assist magnet", func(on: bool) -> void:
		gamepad.set_aim_assist(on)
		gamepad.save_gamepad_section()
	)
	box.add_child(_aim_assist)
	return card


func _build_access_card() -> Control:
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ComicInputChrome.ink_panel(ComicInputChrome.CREAM, 16, 4))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var caption := ComicInputChrome.title_label("ACCESSIBILITY", 22, ComicInputChrome.INK)
	caption.add_theme_constant_override("outline_size", 0)
	box.add_child(caption)
	var shake_row := HBoxContainer.new()
	shake_row.add_theme_constant_override("separation", 8)
	shake_row.add_child(ComicInputChrome.body_label("Screen shake", 17))
	_shake_slider = HSlider.new()
	_shake_slider.min_value = 0
	_shake_slider.max_value = 100
	_shake_slider.step = 1
	_shake_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ComicInputChrome.paint_slider(_shake_slider)
	_shake_slider.value_changed.connect(func(value: float) -> void:
		accessibility.set_screen_shake_intensity(value)
		accessibility.save()
		_shake_value.text = "%d%%" % int(round(value))
	)
	shake_row.add_child(_shake_slider)
	_shake_value = ComicInputChrome.body_label("100%", 17)
	_shake_value.custom_minimum_size = Vector2(52, 0)
	shake_row.add_child(_shake_value)
	box.add_child(shake_row)
	_reduced_flash = _comic_toggle("Reduced flash / lightning", func(on: bool) -> void:
		accessibility.set_reduced_flash(on)
		accessibility.save()
	)
	box.add_child(_reduced_flash)
	_auto_fire = _comic_toggle("Auto-fire", func(on: bool) -> void:
		accessibility.set_auto_fire(on)
		accessibility.save()
	)
	box.add_child(_auto_fire)
	box.add_child(ComicInputChrome.body_label("Enemy highlight", 17))
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 6)
	_preset_buttons.clear()
	for preset in AccessibilitySettings.PRESET_NAMES:
		var short := _preset_short(preset)
		var btn := ComicInputChrome.comic_button(short, ComicInputChrome.PAPER_DEEP, func() -> void:
			accessibility.set_colorblind_preset(preset)
			accessibility.save()
			_refresh_presets()
		, 86, 36)
		btn.name = "Preset_%s" % preset
		btn.tooltip_text = preset
		presets.add_child(btn)
		_preset_buttons[preset] = btn
	box.add_child(presets)
	var swatches := HBoxContainer.new()
	swatches.name = "HighlightSwatches"
	swatches.add_theme_constant_override("separation", 8)
	box.add_child(swatches)
	return card


func _build_footer() -> Control:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_glyph_ability = ComicInputChrome.title_label("Ability [E]", 18, ComicInputChrome.INK)
	_glyph_ability.add_theme_constant_override("outline_size", 0)
	_glyph_ability.name = "GlyphAbility"
	_glyph_ability.custom_minimum_size = Vector2(280, 0)
	foot.add_child(_glyph_ability)
	_glyph_fire = ComicInputChrome.title_label("Fire [LMB]", 18, ComicInputChrome.INK)
	_glyph_fire.add_theme_constant_override("outline_size", 0)
	foot.add_child(_glyph_fire)
	_glyph_pause = ComicInputChrome.title_label("Pause [ESC]", 18, ComicInputChrome.INK)
	_glyph_pause.add_theme_constant_override("outline_size", 0)
	foot.add_child(_glyph_pause)
	var toggle := ComicInputChrome.comic_button("Pad glyphs", ComicInputChrome.ORANGE, func() -> void:
		preview_gamepad_glyphs(not _show_gamepad_glyphs)
	, 130, 40)
	toggle.name = "GlyphToggle"
	foot.add_child(toggle)
	_status = ComicInputChrome.body_label("Glyphs swap when a pad speaks.", 15, ComicInputChrome.TEXT_SOFT)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.name = "StatusLine"
	foot.add_child(_status)
	var reset := ComicInputChrome.comic_button("Reset defaults", ComicInputChrome.RED, reset_all, 190, 46)
	reset.name = "ResetDefaults"
	reset.add_theme_color_override("font_color", ComicInputChrome.WHITE)
	reset.add_theme_color_override("font_hover_color", ComicInputChrome.WHITE)
	reset.add_theme_color_override("font_pressed_color", ComicInputChrome.WHITE)
	reset.add_theme_color_override("font_focus_color", ComicInputChrome.WHITE)
	foot.add_child(reset)
	return foot


func _refresh_binds() -> void:
	for action in KeybindRemapManager.ACTIONS:
		if not _bind_buttons.has(action):
			continue
		var pair: Dictionary = _bind_buttons[action]
		var kb: Button = pair["keyboard"]
		var pad: Button = pair["gamepad"]
		kb.text = remap.keyboard_glyph(action)
		pad.text = remap.gamepad_glyph(action)
		if _listening_action == action and _listening_device == KeybindRemapManager.DEVICE_KEYBOARD:
			kb.text = "PRESS…"
		if _listening_action == action and _listening_device == KeybindRemapManager.DEVICE_GAMEPAD:
			pad.text = "PRESS…"


func _refresh_glyphs() -> void:
	var pad_on := _show_gamepad_glyphs or (gamepad != null and gamepad.using_gamepad())
	if _device_chip != null:
		_device_chip.text = "GAMEPAD" if pad_on else "KB+M"
	if gamepad != null:
		if pad_on:
			gamepad.device_kind = GamepadControllerSupport.DeviceKind.GAMEPAD
		if _glyph_ability != null:
			_glyph_ability.text = "Ability %s   Fire %s   Pause %s" % [
				gamepad.glyph_for("ability"),
				gamepad.glyph_for("fire"),
				gamepad.glyph_for("pause"),
			]
		if _glyph_fire != null:
			_glyph_fire.visible = false
		if _glyph_pause != null:
			_glyph_pause.visible = false


func _refresh_accessibility() -> void:
	if _shake_slider != null:
		_shake_slider.set_value_no_signal(accessibility.screen_shake_intensity)
	if _shake_value != null:
		_shake_value.text = "%d%%" % int(round(accessibility.screen_shake_intensity))
	if _deadzone_slider != null:
		_deadzone_slider.set_value_no_signal(gamepad.deadzone)
	if _deadzone_value != null:
		_deadzone_value.text = "%d%%" % int(round(gamepad.deadzone * 100.0))
	_paint_toggle(_aim_assist, gamepad.aim_assist_enabled)
	_paint_toggle(_reduced_flash, accessibility.reduced_flash)
	_paint_toggle(_auto_fire, accessibility.auto_fire)
	_refresh_swatches()


func _refresh_presets() -> void:
	for preset in AccessibilitySettings.PRESET_NAMES:
		if not _preset_buttons.has(preset):
			continue
		var btn: Button = _preset_buttons[preset]
		var on: bool = accessibility.colorblind_preset == preset
		var fill := ComicInputChrome.ORANGE if on else ComicInputChrome.PAPER_DEEP
		btn.add_theme_stylebox_override("normal", ComicInputChrome.button_style(fill, false))
		btn.add_theme_stylebox_override("hover", ComicInputChrome.button_style(fill, true))
	_refresh_swatches()


func _refresh_swatches() -> void:
	var row := find_child("HighlightSwatches", true, false) as HBoxContainer
	if row == null:
		return
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	var palette := accessibility.highlight_palette()
	for kind in ["regular", "elite", "boss"]:
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(108, 32)
		var fill: Color = palette[kind]
		var style := ComicInputChrome.badge_style(fill, 10)
		chip.add_theme_stylebox_override("panel", style)
		var ink := ComicInputChrome.INK if fill.get_luminance() > 0.62 else ComicInputChrome.WHITE
		var label := ComicInputChrome.body_label(kind.capitalize(), 15, ink)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.add_child(label)
		row.add_child(chip)


func _comic_toggle(caption: String, on_toggled: Callable) -> Button:
	var node := ComicInputChrome.comic_button("%s  OFF" % caption, ComicInputChrome.PAPER_DEEP, func() -> void:
		pass
	, 320, 38)
	node.set_meta("caption", caption)
	node.set_meta("on", false)
	node.pressed.connect(func() -> void:
		var next := not bool(node.get_meta("on", false))
		_paint_toggle(node, next)
		on_toggled.call(next)
	)
	return node


func _paint_toggle(node: Button, on: bool) -> void:
	if node == null:
		return
	node.set_meta("on", on)
	var caption := str(node.get_meta("caption", node.text))
	node.text = "%s  %s" % [caption, "ON" if on else "OFF"]
	var fill := ComicInputChrome.TEAL if on else ComicInputChrome.PAPER_DEEP
	node.add_theme_stylebox_override("normal", ComicInputChrome.button_style(fill, false))
	node.add_theme_stylebox_override("hover", ComicInputChrome.button_style(fill, true))
	node.add_theme_stylebox_override("pressed", ComicInputChrome.button_style(fill.darkened(0.08), false))
	var ink := ComicInputChrome.WHITE if on else ComicInputChrome.INK
	node.add_theme_color_override("font_color", ink)
	node.add_theme_color_override("font_hover_color", ink)
	node.add_theme_color_override("font_pressed_color", ink)
	node.add_theme_color_override("font_focus_color", ink)


func _preset_short(preset: String) -> String:
	match preset:
		"DEFAULT":
			return "DEF"
		"DEUTERANOPIA":
			return "DEUT"
		"PROTANOPIA":
			return "PROT"
		"TRITANOPIA":
			return "TRIT"
		"HIGH_CONTRAST":
			return "HIGH"
		_:
			return preset.substr(0, 4)


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text
