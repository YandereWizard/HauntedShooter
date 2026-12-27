extends Control
class_name ComicPerkCard

## One oversized comic-issue perk card. Common Issue is cream and ink,
## Rare Foil shimmers cyan and gold, Mythic Variant bursts crimson and yellow.

signal picked(perk_id: String)
signal banished(perk_id: String)

const Ink := preload("res://scripts/comic_perks/comic_perk_ink.gd")
const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")
const Art := preload("res://scripts/comic_perks/comic_perk_art.gd")

var perk_id := ""
var banish_mode := false
var shimmer := 0.0

var _title: Label
var _callout: Label
var _rarity: Label
var _tag: Label
var _issue: Label
var _pick: Button
var _banish: Button
var _icon: Control
var _built := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(420, 620)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build()
	set_process(true)


func configure(id: String, banishing: bool = false) -> void:
	perk_id = id
	banish_mode = banishing
	if not _built:
		_build()
	_refresh()
	queue_redraw()


func title_label() -> Label:
	return _title


func callout_label() -> Label:
	return _callout


func rarity_text() -> String:
	return _rarity.text if _rarity != null else ""


func _process(delta: float) -> void:
	if Catalog.rarity_of(perk_id) == Catalog.RARE:
		shimmer = fmod(shimmer + delta * 0.55, 1.0)
		queue_redraw()


func _build() -> void:
	if _built:
		return
	_built = true
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 22.0
	column.offset_top = 20.0
	column.offset_right = -22.0
	column.offset_bottom = -20.0
	column.add_theme_constant_override("separation", 8)
	add_child(column)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)
	column.add_child(top)
	_issue = Ink.ink_label("ISSUE #00", 18, Ink.INK)
	_issue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_issue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_issue)
	_rarity = Ink.ink_label("COMMON ISSUE", 16, Ink.INK)
	_rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rarity.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rarity.custom_minimum_size = Vector2(168, 28)
	top.add_child(_rarity)

	_icon = Control.new()
	_icon.custom_minimum_size = Vector2(0, 196)
	_icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.draw.connect(_draw_icon_panel)
	column.add_child(_icon)

	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_theme_stylebox_override("panel", Ink.badge_style(Ink.GOLD))
	column.add_child(banner)
	_title = Ink.ink_label("Perk Title", 28, Ink.INK)
	_title.add_theme_constant_override("outline_size", 0)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_child(_title)

	_tag = Ink.ink_label("SYNERGY", 16, Ink.MUTED)
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_tag)

	_callout = Ink.wrap_label("One-line effect.", 20, Ink.INK)
	_callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout.custom_minimum_size = Vector2(0, 52)
	column.add_child(_callout)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	_pick = Ink.ink_button("PICK", func() -> void:
		picked.emit(perk_id)
	, Ink.MOSS, 150, 48)
	_banish = Ink.ink_button("BANISH", func() -> void:
		banished.emit(perk_id)
	, Ink.CHERRY, 150, 48)
	_banish.add_theme_color_override("font_color", Ink.CREAM)
	_banish.add_theme_color_override("font_hover_color", Ink.CREAM)
	_banish.add_theme_color_override("font_pressed_color", Ink.CREAM)
	actions.add_child(_pick)
	actions.add_child(_banish)


func _refresh() -> void:
	var row := Catalog.perk_row(perk_id)
	if row.is_empty():
		return
	_issue.text = "ISSUE #%02d" % int(row.get("issue", 0))
	var rarity := Catalog.rarity_of(perk_id)
	_rarity.text = Catalog.rarity_label(rarity).to_upper()
	if rarity == Catalog.MYTHIC:
		_issue.add_theme_color_override("font_color", Ink.YELLOW)
		_rarity.add_theme_color_override("font_color", Ink.YELLOW)
		_tag.add_theme_color_override("font_color", Ink.YELLOW)
		_callout.add_theme_color_override("font_color", Ink.CREAM)
	elif rarity == Catalog.RARE:
		_issue.add_theme_color_override("font_color", Ink.CREAM)
		_rarity.add_theme_color_override("font_color", Ink.GOLD)
		_tag.add_theme_color_override("font_color", Ink.CREAM)
		_callout.add_theme_color_override("font_color", Ink.CREAM)
	else:
		_issue.add_theme_color_override("font_color", Ink.INK)
		_rarity.add_theme_color_override("font_color", Ink.INK)
		_tag.add_theme_color_override("font_color", Ink.MUTED)
		_callout.add_theme_color_override("font_color", Ink.INK)
	_title.text = str(row.get("name", perk_id))
	_tag.text = Catalog.tag_label(Catalog.tag_of(perk_id)).to_upper()
	_callout.text = str(row.get("callout", ""))
	_pick.visible = not banish_mode
	_banish.visible = true
	if _icon != null:
		_icon.queue_redraw()


func _draw() -> void:
	var rarity := Catalog.rarity_of(perk_id)
	var rect := Rect2(Vector2.ZERO, size)
	if rarity == Catalog.MYTHIC:
		Ink.draw_burst(self, Vector2(size.x * 0.5, 78.0), minf(size.x, 220.0) * 0.42, Ink.YELLOW, 14)
		draw_rect(rect.grow(-10), Ink.CRIMSON, true)
		draw_rect(rect.grow(-10), Ink.INK, false, 8.0)
		draw_rect(rect.grow(-20), Ink.YELLOW, false, 4.0)
		Ink.draw_halftone(self, Rect2(Vector2(24, 24), size - Vector2(48, 48)), Color(1.0, 0.88, 0.2, 0.16), 16.0, 2.4)
	elif rarity == Catalog.RARE:
		draw_rect(rect.grow(-8), Ink.CYAN_DEEP, true)
		draw_rect(rect.grow(-8), Ink.INK, false, 8.0)
		draw_rect(rect.grow(-18), Ink.GOLD, false, 4.0)
		var shine_x := lerpf(12.0, size.x - 40.0, shimmer)
		draw_rect(Rect2(Vector2(shine_x, 16), Vector2(28, size.y - 32)), Color(1, 1, 1, 0.18), true)
		Ink.draw_halftone(self, Rect2(Vector2(24, 24), size - Vector2(48, 48)), Color(0.2, 0.9, 1.0, 0.14), 15.0, 2.2)
	else:
		draw_rect(rect.grow(-8), Ink.CREAM, true)
		draw_rect(rect.grow(-8), Ink.INK, false, 8.0)
		draw_rect(rect.grow(-18), Ink.PAPER_DEEP, false, 3.0)
		Ink.draw_halftone(self, Rect2(Vector2(24, 24), size - Vector2(48, 48)), Color(0.12, 0.08, 0.05, 0.10), 15.0, 2.0)
	draw_rect(Rect2(Vector2(10, size.y - 18), Vector2(size.x - 20, 8)), Color(0.10, 0.06, 0.04, 0.28), true)


func _draw_icon_panel() -> void:
	if _icon == null:
		return
	var panel := Rect2(Vector2.ZERO, _icon.size)
	var rarity := Catalog.rarity_of(perk_id)
	var fill := Ink.PAPER
	if rarity == Catalog.RARE:
		fill = Color("D8FBFF")
	elif rarity == Catalog.MYTHIC:
		fill = Color("FFE7A8")
	_icon.draw_rect(panel, fill, true)
	_icon.draw_rect(panel, Ink.INK, false, 5.0)
	Ink.draw_halftone(_icon, panel.grow(-8), Color(0.10, 0.06, 0.04, 0.12), 12.0, 1.8)
	var scale := clampf(minf(_icon.size.x, _icon.size.y) / 145.0, 2.0, 3.6)
	Art.draw_icon(_icon, perk_id, _icon.size * 0.5 + Vector2(0, 6), scale)
