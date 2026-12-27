extends RefCounted
class_name UiKit

## Shared haunted-mansion controls. Decorative nodes stay mouse-transparent so
## a full-screen backdrop cannot eat clicks meant for the buttons.

const SCRIM := Color(0.039, 0.027, 0.063, 0.72)
const PANEL_FILL := Color(0.102, 0.067, 0.125, 0.94)
const CARD_FILL := Color("241C2B")
const INSET_FILL := Color("120E18")
const INK := Color("120E18")
const BRASS := Color("C89B54")
const BRASS_HOT := Color("F0C975")
const CTA := Color("C43A28")
const CTA_HOVER := Color("E05632")
const CTA_PRESSED := Color("8E241C")
const SECONDARY := Color("2C2238")
const SECONDARY_HOVER := Color("3C2E4C")
const SECONDARY_PRESSED := Color("1F1826")
const SECONDARY_BORDER := Color("C89B54")
const TEXT := Color("F5E9D3")
const TEXT_MUTED := Color("A89BB3")
const PLACEHOLDER := Color("8C7E99")
const UTILITY := Color("241C2B")
const UTILITY_HOVER := Color("34283F")
const QUIT_HOVER := Color(0.56, 0.18, 0.17, 0.28)

class GothicOverlay extends Control:
	var target: Control

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 8
		set_process(true)

	func _process(_delta: float) -> void:
		if target == null or not is_instance_valid(target) or not target.is_inside_tree():
			visible = false
			return
		visible = target.visible
		if not visible:
			return
		if position != target.position or size != target.size:
			position = target.position
			size = target.size
			queue_redraw()

	func _draw() -> void:
		if size.x < 16.0 or size.y < 16.0:
			return
		var inset := 6.0
		var inner := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
		draw_rect(inner, Color("F0C975", 0.22), false, 1.0)
		var rivets: Array[Vector2] = [
			Vector2(16.0, 16.0),
			Vector2(size.x - 16.0, 16.0),
			Vector2(16.0, size.y - 16.0),
			Vector2(size.x - 16.0, size.y - 16.0),
		]
		for point in rivets:
			draw_circle(point, 4.0, Color("120E18"))
			draw_circle(point, 3.0, Color("C89B54"))
			_bracket(point, point.x < size.x * 0.5, point.y < size.y * 0.5)

	func _bracket(origin: Vector2, left: bool, top: bool) -> void:
		var dx := 1.0 if left else -1.0
		var dy := 1.0 if top else -1.0
		var brass := Color("C89B54")
		draw_line(origin + Vector2(dx * 8.0, 0.0), origin + Vector2(dx * 22.0, 0.0), brass, 2.0, true)
		draw_line(origin + Vector2(0.0, dy * 8.0), origin + Vector2(0.0, dy * 22.0), brass, 2.0, true)


static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	node.add_theme_constant_override("shadow_offset_x", 2)
	node.add_theme_constant_override("shadow_offset_y", 2)
	return node


static func button(text: String, on_pressed: Callable, width: float = 440.0, height: float = 64.0) -> Button:
	return _make_button(text, on_pressed, width, height, "secondary")


static func primary_button(text: String, on_pressed: Callable, width: float = 440.0, height: float = 68.0) -> Button:
	return _make_button(text, on_pressed, width, height, "primary")


static func ghost_button(text: String, on_pressed: Callable, width: float = 180.0, height: float = 48.0, danger: bool = false) -> Button:
	var node := _make_button(text, on_pressed, width, height, "ghost_danger" if danger else "ghost")
	return node


static func utility_button(text: String, on_pressed: Callable, width: float = 200.0, height: float = 48.0) -> Button:
	return _make_button(text, on_pressed, width, height, "utility")


static func line_edit(placeholder: String) -> LineEdit:
	var node := LineEdit.new()
	node.placeholder_text = placeholder
	node.custom_minimum_size = Vector2(440, 56)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 26)
	node.add_theme_color_override("font_color", TEXT)
	node.add_theme_color_override("font_placeholder_color", PLACEHOLDER)
	node.add_theme_color_override("caret_color", BRASS_HOT)
	node.add_theme_color_override("font_selected_color", TEXT)
	node.add_theme_color_override("selection_color", Color("8E2E2B", 0.55))
	var normal := _inset_style(BRASS)
	var focus := _inset_style(BRASS_HOT)
	focus.set_border_width_all(3)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("focus", focus)
	node.add_theme_stylebox_override("read_only", normal)
	return node


static func panel() -> PanelContainer:
	var node := PanelContainer.new()
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_stylebox_override("panel", panel_style())
	return node


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_FILL
	style.border_color = BRASS_HOT
	style.set_border_width_all(4)
	style.set_corner_radius_all(20)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	style.shadow_size = 16
	style.shadow_color = Color(0.04, 0.02, 0.06, 0.62)
	style.shadow_offset = Vector2(0, 8)
	return style


static func decorate_gothic_panel(panel: Control) -> void:
	if panel == null:
		return
	if panel.has_meta("gothic_overlay"):
		return
	panel.set_meta("gothic_overlay", true)
	var attach := func() -> void:
		_attach_gothic_overlay(panel)
	if panel.is_inside_tree():
		attach.call()
	else:
		panel.tree_entered.connect(attach, CONNECT_ONE_SHOT)


static func attach_hover_juice(btn: Control) -> void:
	if btn == null or btn.has_meta("hover_juice"):
		return
	btn.set_meta("hover_juice", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5
	)
	btn.mouse_entered.connect(func() -> void:
		_juice_to(btn, 1.03)
	)
	btn.mouse_exited.connect(func() -> void:
		if btn is Control and (btn as Control).has_focus():
			return
		_juice_to(btn, 1.0)
	)
	btn.focus_entered.connect(func() -> void:
		_juice_to(btn, 1.03)
	)
	btn.focus_exited.connect(func() -> void:
		if is_instance_valid(btn) and btn.get_global_rect().has_point(btn.get_global_mouse_position()):
			return
		_juice_to(btn, 1.0)
	)
	btn.tree_exiting.connect(func() -> void:
		if is_instance_valid(btn):
			btn.scale = Vector2.ONE
	)


static func pill_style(fill: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func _make_button(text: String, on_pressed: Callable, width: float, height: float, kind: String) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 28 if height >= 60.0 else 24)
	node.add_theme_color_override("font_color", TEXT)
	node.add_theme_color_override("font_hover_color", Color("FFF8E8"))
	node.add_theme_color_override("font_pressed_color", Color("E7D3A1"))
	node.add_theme_color_override("font_focus_color", Color("FFF8E8"))
	node.add_theme_color_override("font_disabled_color", Color("8A7A88"))
	var styles := _styles_for(kind)
	node.add_theme_stylebox_override("normal", styles["normal"])
	node.add_theme_stylebox_override("hover", styles["hover"])
	node.add_theme_stylebox_override("pressed", styles["pressed"])
	node.add_theme_stylebox_override("disabled", styles["disabled"])
	node.add_theme_stylebox_override("focus", styles["focus"])
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	attach_hover_juice(node)
	return node


static func _styles_for(kind: String) -> Dictionary:
	match kind:
		"primary":
			return {
				"normal": _button_style(CTA, BRASS_HOT, 4, true),
				"hover": _button_style(CTA_HOVER, Color("FFE7A3"), 4, true),
				"pressed": _button_style(CTA_PRESSED, BRASS, 4, true),
				"disabled": _button_style(Color("3A2428"), Color("6B5A48"), 3),
				"focus": _button_style(CTA_HOVER, Color("FFF1C2"), 5, true),
			}
		"utility":
			return {
				"normal": _button_style(UTILITY, BRASS, 3),
				"hover": _button_style(UTILITY_HOVER, BRASS_HOT, 3),
				"pressed": _button_style(SECONDARY_PRESSED, BRASS, 3),
				"disabled": _button_style(Color("1A1420"), Color("6B5A48"), 2),
				"focus": _button_style(UTILITY_HOVER, BRASS_HOT, 4),
			}
		"ghost":
			return {
				"normal": _button_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0),
				"hover": _button_style(Color(1, 1, 1, 0.07), Color("8C7250", 0.55), 1),
				"pressed": _button_style(Color(1, 1, 1, 0.04), SECONDARY_BORDER, 1),
				"disabled": _button_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0),
				"focus": _button_style(Color(1, 1, 1, 0.07), BRASS_HOT, 2),
			}
		"ghost_danger":
			return {
				"normal": _button_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0),
				"hover": _button_style(QUIT_HOVER, Color("B03B36", 0.7), 1),
				"pressed": _button_style(Color("6E201E", 0.45), Color("B03B36"), 1),
				"disabled": _button_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0),
				"focus": _button_style(QUIT_HOVER, BRASS_HOT, 2),
			}
		_:
			return {
				"normal": _button_style(SECONDARY, BRASS, 3),
				"hover": _button_style(SECONDARY_HOVER, BRASS_HOT, 3),
				"pressed": _button_style(SECONDARY_PRESSED, BRASS, 3),
				"disabled": _button_style(Color("1A1420"), Color("6B5A48"), 3),
				"focus": _button_style(SECONDARY_HOVER, BRASS_HOT, 4),
			}


static func _button_style(fill: Color, border: Color, border_width: int, comic: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(14 if comic else 12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.shadow_size = 8 if comic else 5
	style.shadow_color = Color(0.05, 0.03, 0.07, 0.72 if comic else 0.45)
	style.shadow_offset = Vector2(0, 3)
	return style


static func _inset_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = INSET_FILL
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func _attach_gothic_overlay(panel: Control) -> void:
	if panel == null or not is_instance_valid(panel) or not panel.is_inside_tree():
		return
	var parent := panel.get_parent()
	if parent == null:
		return
	if panel.has_meta("gothic_overlay_node"):
		var existing: Variant = panel.get_meta("gothic_overlay_node")
		if existing is Control and is_instance_valid(existing):
			return
	var overlay := GothicOverlay.new()
	overlay.name = "GothicOverlay"
	overlay.target = panel
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("gothic_overlay_node", overlay)
	# Parent screens often decorate while they are still adding children.
	_place_gothic_overlay.call_deferred(panel, overlay)


static func _place_gothic_overlay(panel: Control, overlay: Control) -> void:
	if panel == null or overlay == null or not is_instance_valid(panel) or not is_instance_valid(overlay):
		return
	if not panel.is_inside_tree():
		overlay.queue_free()
		return
	var parent := panel.get_parent()
	if parent == null:
		overlay.queue_free()
		return
	if overlay.get_parent() == null:
		parent.add_child(overlay)
	parent.move_child(overlay, mini(panel.get_index() + 1, parent.get_child_count() - 1))
	overlay.position = panel.position
	overlay.size = panel.size


static func _juice_to(btn: Control, amount: float) -> void:
	if btn == null or not is_instance_valid(btn) or not btn.is_inside_tree():
		return
	btn.pivot_offset = btn.size * 0.5
	if btn.has_meta("juice_tween"):
		var prior: Variant = btn.get_meta("juice_tween")
		if prior is Tween and (prior as Tween).is_valid():
			(prior as Tween).kill()
	var tween := btn.create_tween()
	btn.set_meta("juice_tween", tween)
	tween.tween_property(btn, "scale", Vector2(amount, amount), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
