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
var _note := ""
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
var _compact := false
var _inline_pips := false
var _icon_id := ""
var _icon_side := 0.0
var _hover := false
var _preview_hover := false
var _info_hot := false
var _force_tip := false
var _info: Control
var _tip: Control
var _tip_panel := Vector2.ZERO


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
	_note = str(spec.get("note", ""))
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
	_compact = bool(spec.get("compact", false))
	_inline_pips = bool(spec.get("inline_pips", false))
	_icon_id = str(spec.get("icon", ""))
	_icon_side = 64.0 if _icon_id != "" else (48.0 if _compact else 56.0)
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
	box.offset_top = 6.0 if _compact else 10.0
	box.offset_right = -12.0 if _min_size.x < 220.0 else -46.0
	box.offset_bottom = -8.0 if _compact else -12.0
	box.add_theme_constant_override("separation", 2 if _compact else 4)
	add_child(box)
	z_index = 2 if _capstone else 0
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
		box.offset_left = 46.0
	var title := _label(title_text, _title_size, colors["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	var summary := _label(_summary, _summary_size, colors["body"])
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	if _icon_id != "":
		var head := HBoxContainer.new()
		head.name = "GunHead"
		head.mouse_filter = MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 8)
		var icon := WeaponIcons.portrait(_icon_id, _icon_side)
		head.add_child(icon)
		var copy := VBoxContainer.new()
		copy.mouse_filter = MOUSE_FILTER_IGNORE
		copy.size_flags_horizontal = SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 2)
		copy.add_child(title)
		copy.add_child(summary)
		head.add_child(copy)
		box.add_child(head)
	else:
		box.add_child(title)
		box.add_child(summary)
	if _note != "":
		var note := _label(_note, 13, Color("B86A12"))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(note)
	if _max_rank > 0 and not _inline_pips:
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
	_info.offset_left = -40.0
	_info.offset_top = 6.0
	_info.offset_right = -8.0
	_info.offset_bottom = 38.0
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
	if not resized.is_connected(_on_card_resized):
		resized.connect(_on_card_resized)


func _wire_info_focus() -> void:
	if _info == null or not is_inside_tree():
		return
	_info.focus_neighbor_left = _info.get_path_to(self)
	_info.focus_neighbor_top = _info.get_path_to(self)
	_info.focus_neighbor_bottom = _info.get_path_to(self)
	focus_neighbor_right = get_path_to(_info)


func tip_rect() -> Rect2:
	if _tip == null or not _tip.visible:
		return Rect2()
	return _tip.get_global_rect()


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


func _on_card_resized() -> void:
	var body := get_node_or_null("Body") as VBoxContainer
	if body != null:
		_fit(body)


func _fit(box: VBoxContainer) -> void:
	var font := ThemeDB.fallback_font
	var width := size.x if size.x > 8.0 else _min_size.x
	var inner_w := maxf(width - 62.0, 72.0)
	var gap := 2.0 if _compact else 4.0
	var height := (6.0 if _compact else 10.0) + (8.0 if _compact else 12.0)
	if _capstone:
		height += 30.0
	if box.get_node_or_null("GlyphPad") != null:
		height += 80.0
	for child in box.get_children():
		if child is UpgradeGlyph:
			height += 92.0
	if _icon_id != "":
		var copy_w := maxf(inner_w - _icon_side - 8.0, 64.0)
		var text_h := font.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, copy_w, _title_size).y
		text_h += gap + font.get_multiline_string_size(_summary, HORIZONTAL_ALIGNMENT_LEFT, copy_w, _summary_size).y
		height += maxf(_icon_side, text_h)
	else:
		height += font.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, _title_size).y
		height += gap + font.get_multiline_string_size(_summary, HORIZONTAL_ALIGNMENT_LEFT, inner_w, _summary_size).y
	if _note != "":
		height += gap + font.get_multiline_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 13).y
	if _max_rank > 0 and not _inline_pips:
		height += gap + 22.0
	height += gap + font.get_height(_action_size)
	height += 6.0 if _compact else 10.0
	var next := Vector2(_min_size.x, maxf(_min_size.y, height))
	if custom_minimum_size != next:
		custom_minimum_size = next


func _action_row(colors: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var ink: Color = colors["price"]
	if _inline_pips and _max_rank > 0:
		var pips := RankPips.new()
		pips.have = _rank
		pips.cap = _max_rank
		pips.dim = state == STATE_LOCKED
		row.add_child(pips)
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
	var bubble := TipBubble.new()
	bubble.visible = false
	bubble.top_level = true
	bubble.mouse_filter = MOUSE_FILTER_IGNORE
	bubble.z_index = 80
	_tip = bubble
	var column := VBoxContainer.new()
	column.name = "Stats"
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	bubble.add_child(column)
	var font := ThemeDB.fallback_font
	var number_size := maxi(_summary_size, 20)
	var label_size := number_size + 2
	var body_width := 0.0
	var body_height := 0.0
	for line in _stats:
		column.add_child(_stat_row(line, number_size, label_size))
		body_width = maxf(body_width, _stat_width(font, line, number_size, label_size))
		body_height += maxf(font.get_height(number_size), font.get_height(label_size)) + 4.0
	if body_height > 0.0:
		body_height -= 4.0
	_tip_panel = Vector2(clampf(body_width + 28.0, 200.0, 520.0), body_height + 24.0)
	bubble.custom_minimum_size = _tip_panel
	bubble.size = _tip_panel
	add_child(bubble)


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
		(_info as InfoDot).set_hot(info_focus or _info_hot or _force_tip)


func _place_tip() -> void:
	if _tip == null or not (_tip is TipBubble):
		return
	var bubble := _tip as TipBubble
	var view := get_viewport().get_visible_rect()
	var margin := 12.0
	var gap := 8.0
	var pointer := TipBubble.POINTER
	var card := get_global_rect()
	var icon := Rect2(card.position + Vector2(card.size.x - 36.0, 8.0), Vector2(26, 26))
	if _info != null and _info.size.x > 1.0:
		icon = _info.get_global_rect()
	var aim := icon.get_center()
	var panel := _tip_panel
	if panel.x < 8.0:
		panel = bubble.custom_minimum_size
	var side := "right"
	var size := Vector2(panel.x + pointer, panel.y)
	var pos := Vector2(card.end.x + gap, aim.y - size.y * 0.42)
	if pos.x + size.x > view.end.x - margin:
		side = "left"
		pos.x = card.position.x - gap - size.x
	if side == "left" and pos.x < view.position.x + margin:
		side = "above"
		size = Vector2(panel.x, panel.y + pointer)
		pos = Vector2(aim.x - size.x * 0.72, card.position.y - gap - size.y)
	if side == "right" or side == "left":
		var max_y := maxf(view.position.y + margin, view.end.y - margin - size.y)
		pos.y = clampf(pos.y, view.position.y + margin, max_y)
		bubble.pointer_at = clampf(aim.y - pos.y, 20.0, size.y - 20.0)
	else:
		var max_x := maxf(view.position.x + margin, view.end.x - margin - size.x)
		var max_y := maxf(view.position.y + margin, view.end.y - margin - size.y)
		pos.x = clampf(pos.x, view.position.x + margin, max_x)
		pos.y = clampf(pos.y, view.position.y + margin, max_y)
		bubble.pointer_at = clampf(aim.x - pos.x, 20.0, size.x - 20.0)
		# A clamp that pulls the tip down onto its card loses the "above" slot.
		# Slide it to the side with more free space instead of covering the card.
		if Rect2(pos, size).intersects(card.grow(-2.0)):
			var room_right := view.end.x - margin - (card.end.x + gap)
			var room_left := card.position.x - gap - (view.position.x + margin)
			side = "right" if room_right >= room_left else "left"
			size = Vector2(panel.x + pointer, panel.y)
			pos.x = card.end.x + gap if side == "right" else card.position.x - gap - size.x
			pos.x = clampf(pos.x, view.position.x + margin, maxf(view.position.x + margin, view.end.x - margin - size.x))
			pos.y = clampf(aim.y - size.y * 0.42, view.position.y + margin, maxf(view.position.y + margin, view.end.y - margin - size.y))
			bubble.pointer_at = clampf(aim.y - pos.y, 20.0, size.y - 20.0)
	var cleared := _clear_of_cards(Rect2(pos, size), card)
	if cleared != pos:
		pos = cleared
		if side == "right" or side == "left":
			bubble.pointer_at = clampf(aim.y - pos.y, 20.0, size.y - 20.0)
		# Parked above the row, so point down at the info mark instead of sideways into the sky.
		if pos.y + size.y <= card.position.y - 24.0 and (side == "right" or side == "left"):
			var above_size := Vector2(panel.x, panel.y + pointer)
			var above_y := clampf(minf(pos.y, card.position.y - gap - above_size.y), view.position.y + margin, maxf(view.position.y + margin, view.end.y - margin - above_size.y))
			var above := Rect2(Vector2(pos.x, above_y), above_size)
			if not above.intersects(card.grow(-2.0)) and not _hits_other_card(above):
				side = "above"
				pos = above.position
				size = above_size
				bubble.pointer_at = clampf(aim.x - pos.x, 20.0, size.x - 20.0)
	bubble.side = side
	bubble.size = size
	_seat_tip_text(bubble, side)
	bubble.queue_redraw()
	bubble.global_position = pos


func _clear_of_cards(rect: Rect2, own: Rect2) -> Vector2:
	if not _hits_other_card(rect):
		return rect.position
	var view := get_viewport().get_visible_rect()
	var floor_y := view.position.y + 12.0
	var limit := view.end.y - 12.0 - rect.size.y
	var best := rect.position
	var best_score := -1.0e20
	var y := floor_y
	while y <= limit:
		var moved := Rect2(Vector2(rect.position.x, y), rect.size)
		if moved.intersects(own.grow(-2.0)) or _hits_other_card(moved):
			y += 8.0
			continue
		# Leave room for the line of text that sits just above the next card.
		# Leave room for the line of text that sits just above the next card.
		var gap := _space_below(moved)
		var score := (200000.0 if gap >= 48.0 else 0.0) - absf(y - rect.position.y)
		if score > best_score:
			best_score = score
			best = moved.position
		y += 8.0
	return best


func _space_below(rect: Rect2) -> float:
	var nearest := 4000.0
	var node: Node = get_tree().root
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is ShopCard and current != self:
			var other := (current as Control).get_global_rect()
			if other.size.x > 2.0 and other.position.y >= rect.end.y - 1.0 and rect.intersects(Rect2(other.position.x, rect.position.y, other.size.x, 4000.0)):
				nearest = minf(nearest, other.position.y - rect.end.y)
		for child in current.get_children():
			pending.append(child)
	return nearest


func _hits_other_card(rect: Rect2) -> bool:
	var node: Node = get_tree().root
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is ShopCard and current != self:
			var other := (current as Control).get_global_rect()
			if other.size.x > 2.0 and rect.intersects(other.grow(2.0)):
				return true
		for child in current.get_children():
			pending.append(child)
	return false


func _seat_tip_text(bubble: TipBubble, side: String) -> void:
	var column := bubble.get_node_or_null("Stats") as Control
	if column == null:
		return
	var origin := Vector2(14.0, 12.0)
	if side == "right":
		origin.x += TipBubble.POINTER
	var pointer_x := TipBubble.POINTER if side == "right" or side == "left" else 0.0
	var pointer_y := TipBubble.POINTER if side == "above" else 0.0
	column.position = origin
	column.size = Vector2(maxf(bubble.size.x - origin.x - 14.0 - (pointer_x if side == "left" else 0.0), 40.0), maxf(bubble.size.y - origin.y - 12.0 - pointer_y, 20.0))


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
	# Buying stays a click. Space is ui_accept on the focused card.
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
	var thick := _capstone and state != STATE_LOCKED
	style.set_border_width_all(8 if thick else 5)
	style.set_corner_radius_all(16)
	if thick:
		style.shadow_color = Color(0.90, 0.68, 0.16, 0.85)
		style.shadow_size = 18
		style.shadow_offset = Vector2.ZERO
	style.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))


func _colors() -> Dictionary:
	var fill := _CREAM
	var border := Color("2A1C16")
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
			fill = Color("FBE8B8")
	var hot := _hover or _preview_hover
	if hot and state == STATE_BUY:
		fill = Color("FFF6E4")
		border = Color("E0B040") if _capstone else Color("8E2E2B")
	if has_focus() or (_info != null and _info.has_focus()):
		border = Color("E0B040") if _capstone else Color("8E2E2B")
	return {"fill": fill, "border": border, "title": title, "body": body, "price": price}


func _clear() -> void:
	while get_child_count() > 0:
		var child := get_child(0)
		remove_child(child)
		child.free()
	_info = null
	_tip = null


func _stat_row(line: String, number_size: int, label_size: int) -> Control:
	var pair := _parse_pair(line)
	if pair.is_empty():
		return _label(line, number_size, _BODY)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	row.add_child(_label(str(pair["label"]), label_size, _INK))
	row.add_child(_label(str(pair["before"]), number_size, _BODY))
	var arrow := ArrowMark.new()
	arrow.custom_minimum_size = Vector2(22, label_size + 4)
	row.add_child(arrow)
	var after_color := _GREEN if bool(pair["improved"]) else _BODY
	row.add_child(_label(str(pair["after"]), number_size, after_color))
	return row


func _stat_width(font: Font, line: String, number_size: int, label_size: int) -> float:
	var pair := _parse_pair(line)
	if pair.is_empty():
		return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x
	var width := font.get_string_size(str(pair["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	width += font.get_string_size(str(pair["before"]), HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x
	width += font.get_string_size(str(pair["after"]), HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x
	return width + 22.0 + 21.0


func _parse_pair(line: String) -> Dictionary:
	var parts := _split_arrow(line)
	if parts.is_empty():
		return {}
	var bits := _split_label_value(parts[0])
	var label := bits[0]
	var before := bits[1]
	var after := parts[1].strip_edges()
	return {
		"label": label,
		"before": before,
		"after": after,
		"improved": _improved(label, before, after),
	}


func _split_label_value(text: String) -> PackedStringArray:
	var trimmed := text.strip_edges()
	var split_at := -1
	for i in range(trimmed.length() - 1, 0, -1):
		if trimmed.substr(i, 1) == " ":
			split_at = i
			break
	if split_at <= 0:
		return PackedStringArray([trimmed, ""])
	return PackedStringArray([trimmed.substr(0, split_at), trimmed.substr(split_at + 1)])


func _improved(label: String, before: String, after: String) -> bool:
	var left := _leading_number(before)
	var right := _leading_number(after)
	if is_nan(left) or is_nan(right) or is_equal_approx(left, right):
		return false
	if label in ["Reload", "Close cone", "Far cone", "Bloom", "Bloom cap", "Charge"]:
		return right < left
	return right > left


func _leading_number(text: String) -> float:
	var cleaned := ""
	var started := false
	for i in text.length():
		var ch := text.substr(i, 1)
		var digit := ch >= "0" and ch <= "9"
		if digit or (ch == "." and started):
			cleaned += ch
			started = true
		elif ch == "-" and not started:
			cleaned = "-"
		elif started:
			break
	if cleaned == "" or cleaned == "-" or cleaned == ".":
		return NAN
	return float(cleaned)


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
		custom_minimum_size = Vector2(32, 32)
		mouse_filter = MOUSE_FILTER_STOP
		focus_mode = FOCUS_ALL

	func set_hot(on: bool) -> void:
		if hot == on:
			return
		hot = on
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var lit := hot or has_focus()
		if lit:
			draw_circle(center, 16.0, Color(0.94, 0.62, 0.16, 0.45))
		draw_circle(center, 13.0, Color("FFE3A3") if lit else Color("FFF6E4"))
		var ring := Color("E08A10") if lit else ink
		draw_arc(center, 12.2, 0.0, TAU, 36, ring, 2.6 if lit else 2.2, true)
		var font := ThemeDB.fallback_font
		var width := font.get_string_size("i", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var baseline := center.y + font.get_ascent(18) * 0.36
		draw_string(font, Vector2(center.x - width * 0.5, baseline), "i", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink if not lit else Color("6A3A08"))


class ArrowMark extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(22, 24)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color("5C4030")
		var y := size.y * 0.5 + 1.0
		draw_line(Vector2(1, y), Vector2(12, y), ink, 2.6, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(10, y - 6.0),
			Vector2(21, y),
			Vector2(10, y + 6.0),
		]), ink)


class TipBubble extends Control:
	const POINTER := 12.0
	var side := "right"
	var pointer_at := 28.0

	func _draw() -> void:
		var half := 9.0
		var body := Rect2(Vector2.ZERO, size)
		var tip := Vector2.ZERO
		var base_a := Vector2.ZERO
		var base_b := Vector2.ZERO
		if side == "left":
			body = Rect2(0, 0, size.x - POINTER, size.y)
			var y := clampf(pointer_at, half + 10.0, size.y - half - 10.0)
			tip = Vector2(size.x, y)
			base_a = Vector2(size.x - POINTER, y - half)
			base_b = Vector2(size.x - POINTER, y + half)
		elif side == "above":
			body = Rect2(0, 0, size.x, size.y - POINTER)
			var x := clampf(pointer_at, half + 10.0, size.x - half - 10.0)
			tip = Vector2(x, size.y)
			base_a = Vector2(x - half, size.y - POINTER)
			base_b = Vector2(x + half, size.y - POINTER)
		else:
			body = Rect2(POINTER, 0, size.x - POINTER, size.y)
			var y := clampf(pointer_at, half + 10.0, size.y - half - 10.0)
			tip = Vector2(0, y)
			base_a = Vector2(POINTER, y - half)
			base_b = Vector2(POINTER, y + half)
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("FFF6E4")
		panel.border_color = Color("2A1C16")
		panel.set_border_width_all(4)
		panel.set_corner_radius_all(14)
		panel.shadow_color = Color(0.22, 0.10, 0.02, 0.45)
		panel.shadow_size = 14
		panel.shadow_offset = Vector2(0, 4)
		panel.draw(get_canvas_item(), body)
		var shade := Color(0.22, 0.10, 0.02, 0.28)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(1, 3), base_a + Vector2(1, 3), base_b + Vector2(1, 3)]), shade)
		draw_colored_polygon(PackedVector2Array([tip, base_a, base_b]), Color("FFF6E4"))
		draw_line(tip, base_a, Color("2A1C16"), 3.0, true)
		draw_line(tip, base_b, Color("2A1C16"), 3.0, true)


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
