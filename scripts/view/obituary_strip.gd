extends Control

## Newspaper strip across the top of the shop. Portraits come from ArtBank when
## the HUD has bound one; a missing sprite still prints the enemy name.

const _Badge := preload("res://scripts/view/enemy_badge.gd")

var _sim: GameSimulation
var _art = null
var _mast: Label
var _deck: Label
var _row: HBoxContainer
var _key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func bind_art(art) -> void:
	_art = art


func refresh(sim: GameSimulation) -> void:
	if _mast == null:
		_build()
	_sim = sim
	var showing := Obituaries.showing(sim)
	visible = showing
	if not showing:
		_key = ""
		return
	var key := Obituaries.fingerprint(sim)
	if key == _key:
		return
	_key = key
	_deck.text = Obituaries.headline(sim)
	_fill()


func _build() -> void:
	if _mast != null:
		return
	custom_minimum_size = Vector2(0, 162)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	clip_contents = true
	var paper := PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F8EBC8")
	style.border_color = Color("2A1C16")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	paper.add_theme_stylebox_override("panel", style)
	add_child(paper)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	paper.add_child(column)
	_mast = Label.new()
	_mast.text = "THE OBITUARIES"
	_mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mast.add_theme_font_size_override("font_size", 18)
	_mast.add_theme_color_override("font_color", Color("2A1C16"))
	column.add_child(_mast)
	_deck = Label.new()
	_deck.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck.clip_text = true
	_deck.add_theme_font_size_override("font_size", 13)
	_deck.add_theme_color_override("font_color", Color("5C4030"))
	column.add_child(_deck)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 8)
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_row)


func _fill() -> void:
	for child in _row.get_children():
		child.queue_free()
	if _sim == null:
		return
	for card in Obituaries.next_waves(_sim):
		_row.add_child(_wave_column(card))


func _wave_column(card: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	var wave := Label.new()
	wave.text = "Wave %d" % int(card.get("wave", 0))
	wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.add_theme_font_size_override("font_size", 14)
	wave.add_theme_color_override("font_color", Color("2A1C16"))
	box.add_child(wave)
	var enemies: Array = card.get("enemies", [])
	if enemies.is_empty():
		var quiet := Label.new()
		quiet.text = "Fodder only"
		quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quiet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quiet.add_theme_font_size_override("font_size", 12)
		quiet.add_theme_color_override("font_color", Color("6B4A28"))
		box.add_child(quiet)
		return box
	var chips := HBoxContainer.new()
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 3)
	box.add_child(chips)
	var shown := 0
	for row in enemies:
		if shown >= 4:
			break
		shown += 1
		chips.add_child(_chip(row))
	return box


func _chip(row: Dictionary) -> Control:
	var wrap := VBoxContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_constant_override("separation", 0)
	var badge = _Badge.new()
	badge.set_compact(true)
	var tex: Texture2D = null
	if _art != null and _art.has_method("portrait"):
		tex = _art.portrait(str(row.get("id", "")))
	elif _art != null and _art.has_method("get_frames"):
		var frames = _art.get_frames(str(row.get("id", "")))
		if typeof(frames) == TYPE_DICTIONARY:
			var walk: Array = frames.get("walk", [])
			if not walk.is_empty():
				tex = walk[0]
	badge.setup(row, tex)
	wrap.add_child(badge)
	var tag := ""
	if bool(row.get("is_new", false)):
		tag = "NEW"
	elif bool(row.get("dangerous", false)):
		tag = "DANGER"
	if tag != "":
		var mark := Label.new()
		mark.text = tag
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_theme_font_size_override("font_size", 11)
		mark.add_theme_color_override("font_color", Color("8E2E2B") if tag == "NEW" else Color("8A4E16"))
		wrap.add_child(mark)
	return wrap
