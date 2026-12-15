extends Control
class_name ShopCard

## One Armory offer. The face is a title, one plain line, rank pips, and a price.
## Exact numbers live on the info mark. A locked reason, a maxed check, and a
## capstone ribbon are states of this same card. [method choice_pair] lays two
## of them side by side under a "Pick one" label when a path offers a choice.
## Nothing in here knows which upgrades exist, so a later gun can feed it locks
## and pairs without a rewrite.

signal chosen

const STATE_BUY := "buy"
const STATE_BROKE := "broke"
const STATE_OWNED := "owned"
const STATE_LOCKED := "locked"

const _INK := Color("2A1C16")
const _BODY := Color("5C4030")
const _GOLD := Color("8A4E16")
const _RED := Color("9C2E2E")
const _GREEN := Color("1E6B3A")
const _CREAM := Color("F6E7C8")
const _LOCKED_INK := Color("5C554C")

var title_text := ""
var state := STATE_BUY

var _summary := ""
var _action := ""
var _price := ""
var _rank := 0
var _max_rank := 0
var _capstone := false
var _accent := Color("C47A32")
var _stats: PackedStringArray = PackedStringArray()
var _title_size := 24
var _summary_size := 18
var _action_size := 22
var _min_size := Vector2(320, 140)
var _hover := false
var _preview_hover := false
var _info_hot := false
var _force_tip := false
var _info: Control
var _tip: PanelContainer


static func choice_pair(left: ShopCard, right: ShopCard) -> Control:
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	var heading := Label.new()
	heading.text = "Pick one"
	heading.mouse_filter = MOUSE_FILTER_IGNORE
	heading.add_theme_font_size_override("font_size", 20)
	heading.add_theme_color_override("font_color", Color("6B4A28"))
	heading.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	box.add_child(heading)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(right)
	box.add_child(row)
	return box


func configure(spec: Dictionary) -> void:
	title_text = str(spec.get("title", ""))
	_summary = str(spec.get("summary", ""))
	_action = str(spec.get("action", ""))
	_price = str(spec.get("price", ""))
	_rank = int(spec.get("rank", 0))
	_max_rank = int(spec.get("max_rank", 0))
	_capstone = bool(spec.get("capstone", false))
	state = str(spec.get("state", STATE_BUY))
	_accent = spec.get("accent", Color("C47A32"))
	_title_size = int(spec.get("title_size", 24))
	_summary_size = int(spec.get("summary_size", 18))
	_action_size = int(spec.get("action_size", 22))
	var asked: Vector2 = spec.get("min_size", Vector2(320, 140))
	_min_size = asked
	_stats = PackedStringArray()
	var raw = spec.get("stats", [])
	if raw is PackedStringArray:
		_stats = raw
	elif raw is Array:
		for item in raw:
			_stats.append(str(item))
	_clear()
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if state == STATE_BUY else CURSOR_ARROW
	var colors := _colors()
	var box := VBoxContainer.new()
	box.name = "Body"
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.set_anchors_preset(PRESET_FULL_RECT)
	box.offset_left = 14.0
	box.offset_top = 10.0
	box.offset_right = -36.0
	box.offset_bottom = -12.0
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	if _capstone:
		box.add_child(_ribbon())
	var glyph_kind := str(spec.get("glyph", ""))
	if glyph_kind != "":
		var glyph := UpgradeGlyph.new()
		glyph.kind = glyph_kind
		glyph.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(glyph)
	var centered := bool(spec.get("center", false))
	if centered:
		box.offset_left = 36.0
	var title := _label(title_text, _title_size, colors["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(title)
	var summary := _label(_summary, _summary_size, colors["body"])
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(summary)
	if _max_rank > 0:
		var pips := RankPips.new()
		pips.have = _rank
		pips.cap = _max_rank
		pips.dim = state == STATE_LOCKED
		if centered:
			pips.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(pips)
	var action_row := _action_row(colors)
	if centered:
		action_row.alignment = BoxContainer.ALIGNMENT_CENTER
		for child in action_row.get_children():
			if child is Label:
				child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(action_row)
	_info = InfoDot.new()
	_info.name = "Info"
	_info.set_anchors_preset(PRESET_TOP_RIGHT)
	_info.offset_left = -32.0
	_info.offset_top = 8.0
	_info.offset_right = -8.0
	_info.offset_bottom = 32.0
	_info.focus_mode = FOCUS_ALL
	(_info as InfoDot).ink = Color("3A2E26") if state == STATE_LOCKED else _GOLD
	_info.mouse_entered.connect(func() -> void:
		_info_hot = true
	)
	_info.mouse_exited.connect(func() -> void:
		_info_hot = false
	)
	_info.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			_info.accept_event()
	)
	add_child(_info)
	_build_tip()
	call_deferred("_wire_info_focus")
	_fit(box)
	queue_redraw()


func _wire_info_focus() -> void:
	if _info == null or not is_inside_tree():
		return
	_info.focus_neighbor_left = _info.get_path_to(self)
	_info.focus_neighbor_top = _info.get_path_to(self)
	_info.focus_neighbor_bottom = _info.get_path_to(self)
	focus_neighbor_right = get_path_to(_info)


func reveal_stats() -> void:
	_force_tip = true
	_sync_tip()


func hide_stats() -> void:
	_force_tip = false
	_info_hot = false
	_sync_tip()


func set_preview_hover(on: bool) -> void:
	_preview_hover = on
	queue_redraw()


func stats_text() -> String:
	return "\n".join(_stats)


func _fit(box: VBoxContainer) -> void:
	var font := ThemeDB.fallback_font
	var inner_w := maxf(_min_size.x - 50.0, 80.0)
	var height := 10.0 + 12.0
	if _capstone:
		height += 30.0
	if box.get_node_or_null("GlyphPad") != null:
		height += 80.0
	for child in box.get_children():
		if child is UpgradeGlyph:
			height += 92.0
	height += font.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, _title_size).y
	height += 4.0 + font.get_multiline_string_size(_summary, HORIZONTAL_ALIGNMENT_LEFT, inner_w, _summary_size).y
	if _max_rank > 0:
		height += 4.0 + 22.0
	height += 4.0 + font.get_height(_action_size)
	height += 10.0
	custom_minimum_size = Vector2(_min_size.x, maxf(_min_size.y, height))


func _action_row(colors: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var ink: Color = colors["price"]
	if state == STATE_OWNED:
		row.add_child(CheckMark.new())
		ink = _GREEN
	elif state == STATE_LOCKED:
		row.add_child(LockMark.new())
		ink = _LOCKED_INK
	var text := _action
	if state == STATE_BROKE and text == "":
		text = "Not enough coins"
	var label := _label(text, _action_size if state != STATE_BROKE else maxi(_action_size - 2, 20), ink)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	if state == STATE_BROKE and _price != "":
		row.add_child(_label(_price, _action_size, _RED))
	return row


func _ribbon() -> Control:
	var chip := PanelContainer.new()
	chip.mouse_filter = MOUSE_FILTER_IGNORE
	chip.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color("E2B340")
	style.border_color = Color("8A5A10")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", style)
	var label := _label("CAPSTONE", 18, _INK)
	chip.add_child(label)
	return chip


func _build_tip() -> void:
	_tip = PanelContainer.new()
	_tip.visible = false
	_tip.top_level = true
	_tip.mouse_filter = MOUSE_FILTER_IGNORE
	_tip.z_index = 80
	var style := StyleBoxFlat.new()
	style.bg_color = Color("FFF6E4")
	style.border_color = Color("8A4E16")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	_tip.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	_tip.add_child(column)
	var font := ThemeDB.fallback_font
	var body_width := 0.0
	var body_height := 0.0
	for line in _stats:
		var row := _stat_row(line)
		column.add_child(row)
		body_width = maxf(body_width, _stat_width(font, line))
		body_height += font.get_height(18) + 2.0
	if body_height > 0.0:
		body_height -= 2.0
	# The card already shows the title, so the tip is only the numbers.
	var width := clampf(body_width + 36.0, 180.0, 480.0)
	_tip.custom_minimum_size = Vector2(width, body_height + 28.0)
	_tip.size = _tip.custom_minimum_size
	add_child(_tip)


func _process(_delta: float) -> void:
	_sync_tip()


func _sync_tip() -> void:
	if _tip == null:
		return
	var info_focus := _info != null and _info.has_focus()
	var show := _stats.size() > 0 and (_force_tip or _info_hot or info_focus or has_focus())
	if _tip.visible != show:
		_tip.visible = show
	if show:
		_place_tip()
	if _info is InfoDot:
		(_info as InfoDot).set_hot(info_focus or _info_hot)


func _tip_top() -> float:
	# Clear the title (and the capstone ribbon above it) plus the tip shadow,
	# so the popup never cuts a glyph in half.
	var top := global_position.y + 36.0
	var body := get_node_or_null("Body")
	if body == null:
		return top
	for child in body.get_children():
		if child is Label and str((child as Label).text) == title_text:
			return (child as Label).get_global_rect().end.y + 10.0
	return top


func _place_tip() -> void:
	if _tip == null:
		return
	var view := get_viewport().get_visible_rect()
	var margin := 12.0
	var tip_size := _tip.get_combined_minimum_size()
	if tip_size.x < 8.0:
		tip_size = _tip.custom_minimum_size
	_tip.size = tip_size
	var card := get_global_rect()
	# Span this card. A narrower tip slices the line it sits on ("Rifle hits ha").
	var width := tip_size.x
	var inner := maxf(card.size.x - 16.0, width)
	if card.size.x > 32.0:
		width = minf(inner, card.size.x - 12.0)
	var height := tip_size.y
	_tip.size = Vector2(width, height)
	var pos := Vector2(card.position.x + 8.0, _tip_top())
	var max_x := maxf(view.position.x + margin, view.end.x - margin - width)
	var max_y := maxf(view.position.y + margin, view.end.y - margin - height)
	pos.x = clampf(pos.x, view.position.x + margin, max_x)
	pos.y = clampf(pos.y, view.position.y + margin, max_y)
	_tip.global_position = pos


func _gui_input(event: InputEvent) -> void:
	if state != STATE_BUY:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if _info != null and _info.get_global_rect().has_point(mouse.global_position):
		return
	# Space is ui_accept and, on another branch, the weapon swap. Buying stays a click.
	accept_event()
	chosen.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_hover = true
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover = false
		queue_redraw()
	elif what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	var colors := _colors()
	var style := StyleBoxFlat.new()
	style.bg_color = colors["fill"]
	style.border_color = colors["border"]
	style.set_border_width_all(4)
	style.set_corner_radius_all(14)
	style.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))


func _colors() -> Dictionary:
	var fill := _CREAM
	var border := _accent
	var title := _INK
	var body := _BODY
	var price := _GOLD
	match state:
		STATE_BROKE:
			fill = Color("E4D3B4")
			border = Color("A08068")
			title = Color("4A382C")
			body = Color("6B5344")
			price = _RED
		STATE_OWNED:
			fill = Color("F4E8D0")
			border = Color("2E6B42")
			price = _GREEN
		STATE_LOCKED:
			fill = Color("D7CFC4")
			border = Color("8A8176")
			title = _LOCKED_INK
			body = Color("6E675E")
			price = _LOCKED_INK
	if _capstone and state != STATE_LOCKED:
		border = Color("C9A227")
		if state == STATE_BUY:
			fill = Color("F8E6C0")
	var hot := _hover or _preview_hover
	if hot and state == STATE_BUY:
		fill = Color("FFF6E4")
		border = Color("E0B040") if _capstone else Color("F0A030")
	if has_focus() or (_info != null and _info.has_focus()):
		border = Color("E0B040") if _capstone else Color("F0A030")
	return {"fill": fill, "border": border, "title": title, "body": body, "price": price}


func _clear() -> void:
	while get_child_count() > 0:
		var child := get_child(0)
		remove_child(child)
		child.free()
	_info = null
	_tip = null


func _stat_row(line: String) -> Control:
	var parts := _split_arrow(line)
	if parts.is_empty():
		return _label(line, 18, _BODY)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	row.add_child(_label(parts[0], 18, _BODY))
	row.add_child(ArrowMark.new())
	row.add_child(_label(parts[1], 18, _BODY))
	return row


func _stat_width(font: Font, line: String) -> float:
	var parts := _split_arrow(line)
	if parts.is_empty():
		return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var left := font.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var right := font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	return left + right + 20.0 + 12.0


func _split_arrow(line: String) -> PackedStringArray:
	for token in [" → ", " -> "]:
		var at := line.find(token)
		if at >= 0:
			return PackedStringArray([line.substr(0, at), line.substr(at + token.length())])
	return PackedStringArray()


func _label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return node


class RankPips extends Control:
	var have := 0
	var cap := 0
	var dim := false

	func _ready() -> void:
		var gaps := maxi(cap - 1, 0)
		custom_minimum_size = Vector2(cap * 16 + gaps * 8, 22)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var fill := Color("6A6158") if dim else Color("2A1C16")
		var empty := Color("A3988C") if dim else Color("8A6A48")
		for i in cap:
			var center := Vector2(8.0 + float(i) * 24.0, 11.0)
			if i < have:
				draw_circle(center, 7.0, fill)
			else:
				draw_arc(center, 6.5, 0.0, TAU, 24, empty, 2.0, true)


class InfoDot extends Control:
	var ink := Color("8A4E16")
	var hot := false

	func _ready() -> void:
		custom_minimum_size = Vector2(24, 24)
		mouse_filter = MOUSE_FILTER_STOP
		focus_mode = FOCUS_ALL

	func set_hot(on: bool) -> void:
		if hot == on:
			return
		hot = on
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var ring := Color("F0A030") if hot or has_focus() else ink
		draw_circle(center, 10.0, Color("FFF6E4"))
		draw_arc(center, 9.5, 0.0, TAU, 32, ring, 2.2, true)
		var font := ThemeDB.fallback_font
		var width := font.get_string_size("i", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var baseline := center.y + font.get_ascent(16) * 0.36
		draw_string(font, Vector2(center.x - width * 0.5, baseline), "i", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)


class ArrowMark extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(20, 22)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color("5C4030")
		var y := size.y * 0.5 + 1.0
		draw_line(Vector2(1, y), Vector2(11, y), ink, 2.4, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(9, y - 5.5),
			Vector2(19, y),
			Vector2(9, y + 5.5),
		]), ink)


class CheckMark extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color("1E6B3A")
		draw_line(Vector2(3, 12), Vector2(8, 17), ink, 3.0, true)
		draw_line(Vector2(8, 17), Vector2(19, 5), ink, 3.0, true)


class LockMark extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color("5C554C")
		draw_arc(Vector2(11, 8), 5.0, PI, TAU, 16, ink, 2.0, true)
		draw_rect(Rect2(4, 10, 14, 10), ink)
