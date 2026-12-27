extends PanelContainer

## Gothic Blood Moon mutator picker. Interactive on stage select and the host
## lobby. Clients see the host's picks as read-only pills.

signal selection_changed(ids: Array)

var interactive := true
var _selected: Array[String] = []
var _rows: Dictionary = {}
var _bonus: Label
var _badge: Label


func build(can_edit: bool, selected = []) -> void:
	interactive = can_edit
	_selected = BloodMoon.sanitize(selected)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.145, 0.078, 0.118, 0.96)
	style.border_color = Color("F0C975")
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	style.shadow_size = 12
	style.shadow_color = Color(0.18, 0.04, 0.06, 0.5)
	style.shadow_offset = Vector2(0, 5)
	add_theme_stylebox_override("panel", style)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	_badge = UiKit.label("BLOOD MOON", 22, Color("FF8A7A"))
	_badge.custom_minimum_size = Vector2(148, 0)
	_badge.add_theme_constant_override("outline_size", 5)
	_badge.add_theme_color_override("font_outline_color", Color("120E18"))
	var badge_inset := MarginContainer.new()
	badge_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_inset.add_theme_constant_override("margin_left", 10)
	badge_inset.add_child(_badge)
	head.add_child(badge_inset)
	var title := UiKit.label("Mutators", 26, Color("F0C975"))
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color("120E18"))
	head.add_child(title)
	var grow := Control.new()
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(grow)
	_bonus = UiKit.label("", 20, Color("FFE08A"))
	_bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bonus.clip_text = false
	_bonus.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bonus.size_flags_horizontal = Control.SIZE_SHRINK_END
	_bonus.custom_minimum_size = Vector2(280, 0)
	var bonus_inset := MarginContainer.new()
	bonus_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bonus_inset.add_theme_constant_override("margin_right", 16)
	bonus_inset.add_child(_bonus)
	head.add_child(bonus_inset)
	var hint := UiKit.label("Optional. Off keeps the classic night.", 16, Color("E7D3A1"))
	box.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	_rows.clear()
	for row in BloodMoon.catalog():
		grid.add_child(_mutator_row(row))
	_refresh()


func selected() -> Array[String]:
	return _selected.duplicate()


func set_selected(ids) -> void:
	_selected = BloodMoon.sanitize(ids)
	_refresh()


func _mutator_row(spec: Dictionary) -> Control:
	var id := str(spec["id"])
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var toggle: Button
	if interactive:
		toggle = UiKit.button("Off", _toggle.bind(id), 88.0, 40.0)
		toggle.add_theme_font_size_override("font_size", 18)
	else:
		toggle = UiKit.utility_button("Off", Callable(), 88.0, 40.0)
		toggle.disabled = true
		toggle.add_theme_font_size_override("font_size", 18)
	row.add_child(toggle)
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 0)
	row.add_child(copy)
	copy.add_child(UiKit.label(str(spec["name"]), 20, Color("F5E9D3")))
	copy.add_child(UiKit.label("%s  ·  %s" % [str(spec["risk"]), str(spec["reward"])], 16, Color("E7D3A1")))
	_rows[id] = toggle
	return row


func _toggle(id: String) -> void:
	if not interactive:
		return
	if _selected.has(id):
		_selected.erase(id)
	else:
		_selected.append(id)
	_selected = BloodMoon.sanitize(_selected)
	_refresh()
	selection_changed.emit(_selected.duplicate())


func _refresh() -> void:
	for id in _rows.keys():
		var button: Button = _rows[id]
		var on := _selected.has(str(id))
		button.text = "On" if on else "Off"
		if on:
			button.add_theme_color_override("font_color", Color("FFF6E4"))
			button.add_theme_stylebox_override("normal", _toggle_style(true))
			button.add_theme_stylebox_override("hover", _toggle_style(true, true))
		else:
			button.add_theme_color_override("font_color", Color("F5E9D3"))
			button.add_theme_stylebox_override("normal", _toggle_style(false))
			button.add_theme_stylebox_override("hover", _toggle_style(false, true))
	if _bonus != null:
		var coins := BloodMoon.coin_multiplier(_selected)
		var score := BloodMoon.score_multiplier(_selected)
		if _selected.is_empty():
			_bonus.text = "Bonus  ×1.00"
		else:
			_bonus.text = "Coins  ×%.2f    Score  ×%.2f" % [coins, score]


func _toggle_style(on: bool, hot: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if on:
		style.bg_color = Color("B03B36") if hot else Color("8E2E2B")
		style.border_color = Color("F0C975")
	else:
		style.bg_color = Color("382D45") if hot else Color("2A2233")
		style.border_color = Color("F0C975") if hot else Color("C89B54")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
