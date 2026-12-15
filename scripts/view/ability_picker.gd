extends Control

## Four cards before wave 1. Same cream cards as the shop. Ready is per player.

var on_action: Callable = Callable()
var _sim: GameSimulation
var _local_id := 1
var _key := ""
var _root: Control
var _title: Label
var _sub: Label
var _row: HBoxContainer
var _ready_row: HBoxContainer
var _ready_button: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false


func refresh(sim: GameSimulation, local_id: int) -> void:
	_sim = sim
	_local_id = local_id
	var showing := sim != null and sim.phase == GameSimulation.Phase.PICK
	visible = showing
	if not showing:
		_key = ""
		return
	var player := _player()
	if player == null:
		visible = false
		return
	var left := maxf(AbilityRules.PICK_TIMEOUT - sim.pick_time, 0.0)
	_title.text = "Choose one ability"
	_sub.text = "It charges from your kills. Press E when the meter is full.  %d seconds." % maxi(ceili(left), 1)
	_ready_button.text = "Ready" if not player.pick_ready else "Waiting"
	_ready_button.disabled = player.pick_ready or player.ability_id == ""
	var key := _fingerprint(player, left)
	if key == _key:
		_paint_names()
		return
	_key = key
	_fill(player)
	_paint_names()


func _fingerprint(player: PlayerState, left: float) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(player.ability_id)
	parts.append("1" if player.pick_ready else "0")
	parts.append(str(int(left)))
	for entry in _sim.choosing_pick_names():
		parts.append(entry)
	return "|".join(parts)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	dim.offset_left = 0.0
	dim.offset_top = 172.0
	dim.offset_right = 1920.0
	dim.offset_bottom = 1080.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.offset_left = 48.0
	panel.offset_top = 200.0
	panel.offset_right = 1872.0
	panel.offset_bottom = 980.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style())
	_root.add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	_title = _label("Choose one ability", 40, Color("2A1C16"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_sub = _label("", 22, Color("6B4A28"))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_sub)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 16)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_row)
	_ready_row = HBoxContainer.new()
	_ready_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ready_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_row.add_theme_constant_override("separation", 16)
	_ready_row.custom_minimum_size = Vector2(0, 32)
	column.add_child(_ready_row)
	var button_row := CenterContainer.new()
	button_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(button_row)
	_ready_button = Button.new()
	_ready_button.text = "Ready"
	_ready_button.custom_minimum_size = Vector2(280, 58)
	_ready_button.focus_mode = Control.FOCUS_NONE
	_ready_button.add_theme_font_size_override("font_size", 28)
	_ready_button.add_theme_color_override("font_color", Color("2A1C16"))
	_ready_button.add_theme_color_override("font_disabled_color", Color("6B5A48"))
	_ready_button.add_theme_stylebox_override("normal", _card_style(Color("E7D3A1"), Color("8A4E16")))
	_ready_button.add_theme_stylebox_override("hover", _card_style(Color("FFF1D0"), Color("C47A32")))
	_ready_button.add_theme_stylebox_override("pressed", _card_style(Color("D9C08A"), Color("8A4E16")))
	_ready_button.add_theme_stylebox_override("disabled", _card_style(Color("C9B89A"), Color("8A7A68")))
	_ready_button.pressed.connect(func() -> void:
		_emit("ready", "")
	)
	button_row.add_child(_ready_button)


func _fill(player: PlayerState) -> void:
	for child in _row.get_children():
		child.queue_free()
	var ids := ["flask", "salt", "spectral", "lantern"]
	for id in ids:
		var data: AbilityData = _sim.abilities.get(id)
		if data == null:
			continue
		_row.add_child(_card(player, data))


func _card(player: PlayerState, data: AbilityData) -> Button:
	var selected := player.ability_id == data.id
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = player.pick_ready
	button.custom_minimum_size = Vector2(420, 300)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var border := Color("F0A030") if selected else Color("8A4E16")
	var fill := Color("FFF1D0") if selected else Color("F6E7C8")
	button.add_theme_stylebox_override("normal", _card_style(fill, border))
	button.add_theme_stylebox_override("hover", _card_style(Color("FFF6E4"), Color("F0A030")))
	button.add_theme_stylebox_override("pressed", _card_style(Color("E7D3A8"), border))
	button.add_theme_stylebox_override("disabled", _card_style(fill, border))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 16.0
	box.offset_top = 14.0
	box.offset_right = -16.0
	box.offset_bottom = -14.0
	box.add_theme_constant_override("separation", 6)
	button.add_child(box)
	var icon := AbilityIcon.new()
	icon.kind = data.id
	icon.custom_minimum_size = Vector2(96, 96)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var title := _label(data.display_name, 26, Color("2A1C16"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var body := _label(data.blurb, 18, Color("5C4030"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(380, 72)
	box.add_child(body)
	var cost := _label("Full charge: %d kills" % data.charge_cost, 20, Color("8A4E16"))
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cost)
	var state := _label("Selected" if selected else "Choose", 20, Color("1E6B3A") if selected else Color("8A4E16"))
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(state)
	if not player.pick_ready:
		var picked := data.id
		button.pressed.connect(func() -> void:
			_emit("pick", picked)
		)
	return button


func _paint_names() -> void:
	for child in _ready_row.get_children():
		child.queue_free()
	if _sim == null:
		return
	for entry in _sim.choosing_pick_names():
		var bits := entry.split("|")
		var name := bits[0] if bits.size() > 0 else entry
		var state := bits[1] if bits.size() > 1 else "choosing"
		var ready := state == "ready"
		var text := "%s  %s" % [name, "Ready" if ready else "Choosing"]
		_ready_row.add_child(_label(text, 20, Color("1E6B3A") if ready else Color("8A4E16")))


func _emit(action: String, id: String) -> void:
	if on_action.is_valid():
		on_action.call(action, id)


func _player() -> PlayerState:
	if _sim == null:
		return null
	var player := _sim.player_by_id(_local_id)
	if player == null and not _sim.players.is_empty():
		return _sim.players[0]
	return player


func _label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F3E2C4")
	style.border_color = Color("C47A32")
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _card_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(14)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
