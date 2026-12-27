extends Control

## Ability cards before wave 1. Gothic elevated cards over a moonlit scrim.
## Ready is per player.

const COAT_SWATCH: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]

const LOOK := {
	"flask": {
		"accent": Color("4FA8E0"),
		"tint": Color("1A2B38"),
		"role": "DEBUFF · AOE",
	},
	"salt": {
		"accent": Color("E6B86A"),
		"tint": Color("2E2418"),
		"role": "BARRIER · DOT",
	},
	"spectral": {
		"accent": Color("5CE1E6"),
		"tint": Color("1A2930"),
		"role": "PIERCE · BURST",
	},
	"prayer": {
		"accent": Color("F5D061"),
		"tint": Color("2F2716"),
		"role": "WARD · RESET",
	},
	"belfry_toll": {
		"accent": Color("C89B54"),
		"tint": Color("2A2218"),
		"role": "TOLL · SHOVE",
	},
	"grave_briar": {
		"accent": Color("5CE1B8"),
		"tint": Color("1A2822"),
		"role": "ROOT · THORNS",
	},
}

class IconWell extends Control:
	var accent := Color("4FA8E0")
	var pulse := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(72, 72)

	func _process(delta: float) -> void:
		pulse += delta
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var glow := 0.22 + 0.10 * (0.5 + 0.5 * sin(pulse * 2.2))
		draw_circle(center, 34.0, Color(accent.r, accent.g, accent.b, glow))
		draw_circle(center, 27.0, Color("120E18"))
		draw_circle(center, 24.0, Color("1A1422"))
		draw_arc(center, 26.0, 0.0, TAU, 32, Color("120E18"), 3.0, true)
		draw_arc(center, 24.0, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.92), 2.4, true)


class Keycap extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(32, 26)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color("1A1422"))
		draw_rect(Rect2(0, size.y - 4.0, size.x, 4.0), Color("F0C975"))
		draw_rect(rect, Color("120E18"), false, 3.0)
		draw_rect(rect.grow(-2.0), Color("C89B54"), false, 1.5)


var on_action: Callable = Callable()
var _sim: GameSimulation
var _local_id := 1
var _key := ""
var _root: Control
var _title: Label
var _sub: Label
var _row: GridContainer
var _ready_row: HBoxContainer
var _ready_button: Button
var _panel: PanelContainer
var _pulse := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_viewport()
	_build()
	visible = false


func _fill_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := Vector2(1920, 1080)
	if get_viewport() != null:
		var seen := get_viewport().get_visible_rect().size
		if seen.x >= 8.0 and seen.y >= 8.0:
			view = seen
	if size.x < 8.0 or size.y < 8.0:
		position = Vector2.ZERO
		size = view
	if _root != null:
		_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if _root.size.x < 8.0 or _root.size.y < 8.0:
			_root.position = Vector2.ZERO
			_root.size = view


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_fill_viewport()


func _process(delta: float) -> void:
	_sync_draw_order()
	if not visible:
		return
	_pulse += delta
	if _row == null:
		return
	for child in _row.get_children():
		if child is Button and child.has_meta("selected") and bool(child.get_meta("selected")):
			var wave := 0.55 + 0.45 * (0.5 + 0.5 * sin(_pulse * 3.2))
			(child as CanvasItem).modulate = Color(1, 1, 1, 1).lerp(Color(1.08, 1.05, 0.96, 1), wave * 0.18)


func refresh(sim: GameSimulation, local_id: int) -> void:
	_sim = sim
	_local_id = local_id
	var showing := sim != null and sim.phase == GameSimulation.Phase.PICK
	visible = showing
	_fill_viewport()
	_sync_draw_order()
	if not showing:
		_key = ""
		return
	var player := _player()
	if player == null:
		visible = false
		return
	var left := maxf(AbilityRules.PICK_TIMEOUT - sim.pick_time, 0.0)
	_title.text = "Choose one ability"
	_sub.text = "It charges from your kills. Press E when the meter is full.   %d seconds." % maxi(ceili(left), 1)
	_ready_button.text = "Ready" if not player.pick_ready else "Waiting"
	_ready_button.disabled = player.pick_ready or player.ability_id == ""
	_paint_ready_button(player)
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
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_fill_viewport()
	var dim := ColorRect.new()
	dim.color = Color(0.055, 0.028, 0.078, 1.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	_panel = PanelContainer.new()
	_panel.offset_left = 36.0
	_panel.offset_top = 150.0
	_panel.offset_right = 1884.0
	_panel.offset_bottom = 1056.0
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _panel_style())
	_root.add_child(_panel)
	UiKit.decorate_gothic_panel(_panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	_panel.add_child(column)
	_title = _label("Choose one ability", 38, Color("F5E9D3"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Color("120E18"))
	column.add_child(_title)
	_sub = _label("", 20, Color("E7D3A1"))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_sub)
	_row = GridContainer.new()
	_row.columns = 3
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("h_separation", 14)
	_row.add_theme_constant_override("v_separation", 10)
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_row)
	_ready_row = HBoxContainer.new()
	_ready_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ready_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_row.add_theme_constant_override("separation", 12)
	_ready_row.custom_minimum_size = Vector2(0, 36)
	column.add_child(_ready_row)
	var button_row := CenterContainer.new()
	button_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(button_row)
	_ready_button = UiKit.primary_button("Ready", func() -> void:
		_emit("ready", "")
	, 300, 54)
	_ready_button.focus_mode = Control.FOCUS_NONE
	button_row.add_child(_ready_button)


func _fill(player: PlayerState) -> void:
	for child in _row.get_children():
		child.queue_free()
	var ids := AbilityRules.IDS
	for id in ids:
		var data: AbilityData = _sim.abilities.get(id)
		if data == null:
			continue
		_row.add_child(_card(player, data))


func _card(player: PlayerState, data: AbilityData) -> Button:
	var selected := player.ability_id == data.id
	var look: Dictionary = LOOK.get(data.id, LOOK["flask"])
	var accent: Color = look["accent"]
	var tint: Color = look["tint"]
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = player.pick_ready
	button.custom_minimum_size = Vector2(280, 252)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta("selected", selected)
	button.set_meta("ability_id", data.id)
	var fill := tint.lightened(0.06) if selected else Color("2A2233")
	var border := Color("F0C975") if selected else Color("C89B54")
	button.add_theme_stylebox_override("normal", _card_style(fill, border, 5 if selected else 4))
	button.add_theme_stylebox_override("hover", _card_style(tint.lightened(0.12), Color("F0C975"), 5))
	button.add_theme_stylebox_override("pressed", _card_style(tint.darkened(0.06), accent, 5))
	button.add_theme_stylebox_override("disabled", _card_style(fill, border, 4))
	UiKit.attach_hover_juice(button)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12.0
	box.offset_top = 8.0
	box.offset_right = -12.0
	box.offset_bottom = -12.0
	box.add_theme_constant_override("separation", 3)
	button.add_child(box)
	var strip := ColorRect.new()
	strip.color = accent
	strip.custom_minimum_size = Vector2(0, 6)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(strip)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	header.add_child(_pill(str(look["role"]), accent, Color("120E18"), accent))
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var key_wrap := Control.new()
	key_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_wrap.custom_minimum_size = Vector2(32, 26)
	var keycap := Keycap.new()
	keycap.set_anchors_preset(Control.PRESET_FULL_RECT)
	key_wrap.add_child(keycap)
	var key_label := _label("[E]", 14, Color("F5E9D3"))
	key_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_wrap.add_child(key_label)
	header.add_child(key_wrap)
	var well_wrap := CenterContainer.new()
	well_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(well_wrap)
	var well := IconWell.new()
	well.accent = accent
	well_wrap.add_child(well)
	var icon := AbilityIcon.new()
	icon.kind = data.id
	icon.custom_minimum_size = Vector2(50, 50)
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.offset_left = -25.0
	icon.offset_top = -25.0
	icon.offset_right = 25.0
	icon.offset_bottom = 25.0
	well.add_child(icon)
	var title := _label(data.display_name, 24, Color("F5E9D3"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color("120E18"))
	box.add_child(title)
	var body := _label(data.blurb, 15, Color("F0E4D0"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size = Vector2(0, 48)
	box.add_child(body)
	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 6)
	box.add_child(stats)
	for text in _stat_lines(data):
		stats.add_child(_pill(text, Color("F5E9D3"), Color("120E18"), accent))
	var grow := Control.new()
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(grow)
	var footer := CenterContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer)
	if selected:
		footer.add_child(_pill("✓ EQUIPPED", Color("120E18"), Color("F0C975"), Color("120E18")))
	else:
		footer.add_child(_pill("Choose", Color("F5E9D3"), Color("8E2E2B"), Color("F0C975")))
	if not player.pick_ready:
		var picked := data.id
		button.pressed.connect(func() -> void:
			_emit("pick", picked)
		)
	return button


func _stat_lines(data: AbilityData) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%d Kills" % data.charge_cost)
	match data.id:
		"flask":
			lines.append("%d px" % int(round(data.radius)))
			lines.append("%.1fs Puddle" % (data.puddle_duration if data.puddle_duration > 0.0 else 3.0))
			lines.append("%d%% Slow" % int(round(data.slow * 100.0)))
			lines.append("+%d%% Taken" % int(round((data.taken if data.taken > 0.0 else 0.22) * 100.0)))
		"salt":
			lines.append("%d px" % int(round(data.width)))
			lines.append("%.1fs" % data.duration)
			lines.append("%d DPS" % int(round(data.dps)))
		"spectral":
			lines.append("%.1fs" % data.duration)
			lines.append("Pierce %d" % data.pierce)
			lines.append("x%.2f" % data.damage_mult)
		"prayer":
			lines.append("%.1fs" % data.duration)
			lines.append("%d%% Ward" % int(round(data.shield * 100.0)))
			lines.append("Knockback")
			if data.repair > 0.0:
				lines.append("%d Repair" % int(round(data.repair)))
		_:
			if data.duration > 0.0:
				lines.append("%.1fs" % data.duration)
	return lines


func _paint_names() -> void:
	for child in _ready_row.get_children():
		child.queue_free()
	if _sim == null:
		return
	for player in _sim.players:
		if not player.active:
			continue
		var name := player.display_name if player.display_name != "" else "Player %d" % player.id
		var ready := player.pick_ready
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("2A2233")
		style.border_color = Color("C89B54")
		style.set_border_width_all(3)
		style.set_corner_radius_all(16)
		style.content_margin_left = 12
		style.content_margin_right = 14
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		chip.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		chip.add_child(row)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = COAT_SWATCH[player.coat % 4]
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(dot)
		row.add_child(_label(name, 20, Color("F5E9D3")))
		if ready:
			row.add_child(_label("✓ Ready", 20, Color("7DFFB0")))
		else:
			row.add_child(_label("Choosing…", 20, Color("E7D3A1")))
		_ready_row.add_child(chip)


func _paint_ready_button(player: PlayerState) -> void:
	if _ready_button == null:
		return
	var armed := player.ability_id != "" and not player.pick_ready
	if armed:
		_ready_button.add_theme_stylebox_override("normal", _cta_style(Color("8E2E2B")))
		_ready_button.add_theme_stylebox_override("hover", _cta_style(Color("B03B36")))
		_ready_button.add_theme_stylebox_override("pressed", _cta_style(Color("6E201E")))
		_ready_button.add_theme_color_override("font_color", Color("F5E9D3"))
	else:
		_ready_button.add_theme_stylebox_override("normal", _cta_style(Color("2A2233")))
		_ready_button.add_theme_stylebox_override("hover", _cta_style(Color("382D45")))
		_ready_button.add_theme_stylebox_override("disabled", _cta_style(Color("1F1826")))
		_ready_button.add_theme_color_override("font_color", Color("A89BB3"))
		_ready_button.add_theme_color_override("font_disabled_color", Color("8A7A88"))


func _sync_draw_order() -> void:
	z_index = 12 if visible and not _pause_covers() else 0


func _pause_covers() -> bool:
	var host := get_parent()
	if host == null:
		return false
	var seen := false
	for child in host.get_children():
		if child == self:
			seen = true
			continue
		if not seen or not (child is Control):
			continue
		var overlay := child as Control
		if overlay.visible and overlay.mouse_filter == Control.MOUSE_FILTER_STOP and overlay.size.x >= 800.0 and overlay.size.y >= 400.0:
			return true
	return false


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


func _pill(text: String, fg: Color, fill: Color, border: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiKit.pill_style(fill, border, 12)
	style.set_border_width_all(2)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	pill.add_theme_stylebox_override("panel", style)
	pill.add_child(_label(text, 16, fg))
	return pill


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.118, 0.078, 0.145, 0.96)
	style.border_color = Color("F0C975")
	style.set_border_width_all(5)
	style.set_corner_radius_all(20)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_size = 16
	style.shadow_color = Color(0.08, 0.02, 0.04, 0.55)
	style.shadow_offset = Vector2(0, 8)
	return style


func _card_style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(16)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.shadow_size = 10
	style.shadow_color = Color(0.05, 0.02, 0.04, 0.42)
	style.shadow_offset = Vector2(0, 5)
	return style


func _cta_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("F0C975")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
