extends Control

## Estate Ledger. Permanent gold upgrades and the account-level weapon roadmap.

signal back_pressed
signal purchased(upgrade_id: String)

const AMBER := Color("F5B951")
const INK := Color("2A1C16")
const INK_SOFT := Color("5C4030")
const PAPER := Color("F6E7C8")
const PAPER_HOT := Color("F0C36A")

var _gold: Label
var _level: Label
var _xp_label: Label
var _xp_bar: ProgressBar
var _unlock_row: HBoxContainer
var _cards: GridContainer
var _back: Button
var _status: Label
var _sfx = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func bind_sfx(sfx) -> void:
	_sfx = sfx


func open() -> void:
	visible = true
	refresh()
	if _back != null:
		_back.grab_focus()


func refresh() -> void:
	var profile := MetaProgression.load_profile()
	var bar := MetaProgression.xp_into_level(int(profile["account_xp"]))
	if _level != null:
		_level.text = "Account Level %d" % int(profile["account_level"])
	if _gold != null:
		_gold.text = "Gold  %d" % int(profile["gold"])
	if _xp_label != null:
		if int(profile["account_level"]) >= MetaProgression.MAX_LEVEL:
			_xp_label.text = "Account XP  %d  ·  Master of the estate" % int(profile["account_xp"])
		else:
			_xp_label.text = "Account XP  %d / %d" % [int(profile["account_xp"]), int(bar["next"])]
	if _xp_bar != null:
		_xp_bar.max_value = 1.0
		_xp_bar.value = float(bar["ratio"])
	_fill_unlocks(profile)
	_fill_cards(profile)


func _build() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24.0
	panel.offset_top = 12.0
	panel.offset_right = -24.0
	panel.offset_bottom = -12.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var title := _label("Estate Ledger", 42, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_gold = _label("Gold  0", 28, Color("8A4E16"))
	_gold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_gold)
	_back = Button.new()
	_back.text = "Back"
	_back.focus_mode = Control.FOCUS_ALL
	_back.custom_minimum_size = Vector2(180, 52)
	_back.add_theme_font_size_override("font_size", 24)
	_style_button(_back, false)
	_back.pressed.connect(func() -> void:
		back_pressed.emit()
	)
	header.add_child(_back)

	var note := _label("Spend gold from finished nights on permanent ranks. Account XP unlocks new guns for the Armory.", 20, INK_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)

	var progress := HBoxContainer.new()
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.add_theme_constant_override("separation", 16)
	column.add_child(progress)
	_level = _label("Account Level 1", 26, INK)
	_level.custom_minimum_size = Vector2(280, 0)
	progress.add_child(_level)
	var xp_col := VBoxContainer.new()
	xp_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_col.add_theme_constant_override("separation", 4)
	progress.add_child(xp_col)
	_xp_label = _label("Account XP  0 / 80", 18, INK_SOFT)
	xp_col.add_child(_xp_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(0, 18)
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint_bar(_xp_bar)
	xp_col.add_child(_xp_bar)

	var unlock_title := _label("Weapon Unlocks", 24, INK)
	column.add_child(unlock_title)
	var unlock_scroll := ScrollContainer.new()
	unlock_scroll.custom_minimum_size = Vector2(0, 108)
	unlock_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	unlock_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	unlock_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(unlock_scroll)
	_unlock_row = HBoxContainer.new()
	_unlock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_row.add_theme_constant_override("separation", 8)
	unlock_scroll.add_child(_unlock_row)

	var upgrade_title := _label("Permanent Upgrades", 24, INK)
	column.add_child(upgrade_title)
	var card_scroll := ScrollContainer.new()
	card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	card_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(card_scroll)
	_cards = GridContainer.new()
	_cards.columns = 3
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("h_separation", 14)
	_cards.add_theme_constant_override("v_separation", 12)
	card_scroll.add_child(_cards)

	_status = _label("", 18, Color("8A3A12"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)


func _fill_unlocks(profile: Dictionary) -> void:
	for child in _unlock_row.get_children():
		_unlock_row.remove_child(child)
		child.queue_free()
	var level := int(profile.get("account_level", 1))
	var db := ContentDB.load_default()
	for id in MetaProgression.WEAPON_ORDER:
		var need := MetaProgression.weapon_unlock_level(id)
		var open := level >= need
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.custom_minimum_size = Vector2(156, 96)
		chip.add_theme_stylebox_override("panel", _chip_style(open))
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 2)
		chip.add_child(box)
		var data: WeaponData = db.weapons.get(id)
		var name := data.display_name if data != null else id
		var title := _label(name, 15, INK if open else Color("6B5A48"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size = Vector2(140, 48)
		box.add_child(title)
		var badge := _label("Unlocked" if open else "Level %d" % need, 15, Color("8A4E16") if open else Color("8A3A12"))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(badge)
		_unlock_row.add_child(chip)


func _fill_cards(profile: Dictionary) -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	var gold := int(profile.get("gold", 0))
	for id in MetaProgression.UPGRADE_ORDER:
		_cards.add_child(_upgrade_card(id, profile, gold))


func _upgrade_card(upgrade_id: String, profile: Dictionary, gold: int) -> Control:
	var row: Dictionary = MetaProgression.UPGRADES[upgrade_id]
	var rank := MetaProgression.upgrade_rank(profile, upgrade_id)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(280, 148)
	card.add_theme_stylebox_override("panel", _card_style())
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var title := _label(str(row["name"]), 22, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var blurb := _label(str(row["blurb"]), 16, INK_SOFT)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(blurb)
	box.add_child(_pips(rank))
	var now := MetaProgression.bonus_text(upgrade_id, rank)
	var next := "Max rank" if rank >= MetaProgression.MAX_RANK else MetaProgression.bonus_text(upgrade_id, rank + 1)
	var bonus := _label("Now  %s     Next  %s" % [now, next], 16, INK)
	bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(bonus)
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 10)
	box.add_child(foot)
	var cost := MetaProgression.upgrade_cost(upgrade_id, rank)
	var price := _label("Maxed" if rank >= MetaProgression.MAX_RANK else "%d gold" % cost, 18, Color("8A4E16"))
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(price)
	var buy := Button.new()
	buy.text = "Buy"
	buy.focus_mode = Control.FOCUS_ALL
	buy.custom_minimum_size = Vector2(120, 40)
	buy.add_theme_font_size_override("font_size", 20)
	buy.disabled = rank >= MetaProgression.MAX_RANK or gold < cost
	_style_button(buy, true)
	var picked := upgrade_id
	buy.pressed.connect(func() -> void:
		_buy(picked)
	)
	foot.add_child(buy)
	return card


func _pips(rank: int) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	for i in MetaProgression.MAX_RANK:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(22, 10)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.color = AMBER if i < rank else Color("C8B48A")
		row.add_child(pip)
	return row


func _buy(upgrade_id: String) -> void:
	var result := MetaProgression.buy_upgrade(upgrade_id)
	if bool(result.get("ok", false)):
		_status.text = "%s is now rank %d." % [str(MetaProgression.UPGRADES[upgrade_id]["name"]), int(result["rank"])]
		if _sfx != null and _sfx.has_method("play"):
			_sfx.play("meta_buy")
		purchased.emit(upgrade_id)
	elif str(result.get("reason", "")) == "gold":
		_status.text = "Not enough gold for that rank."
	elif str(result.get("reason", "")) == "max":
		_status.text = "That upgrade is already at its last rank."
	else:
		_status.text = "That upgrade is not in the ledger."
	refresh()


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F3E2B8")
	style.border_color = Color("8A4E16")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 20
	style.content_margin_bottom = 18
	style.shadow_size = 12
	style.shadow_color = Color(0, 0, 0, 0.4)
	return style


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = Color("8A4E16")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _chip_style(open: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER_HOT if open else Color("E4D3AE")
	style.border_color = Color("8A4E16") if open else Color("8C7250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _style_button(button: Button, buy: bool) -> void:
	var fill := Color("8E2E2B") if buy else Color("E7D3A1")
	var font := Color("F5E9D3") if buy else INK
	button.add_theme_color_override("font_color", font)
	button.add_theme_color_override("font_hover_color", font)
	button.add_theme_color_override("font_focus_color", font)
	button.add_theme_color_override("font_pressed_color", font)
	button.add_theme_color_override("font_disabled_color", Color("8A7A88"))
	button.add_theme_stylebox_override("normal", _button_style(fill, Color("8A4E16")))
	button.add_theme_stylebox_override("hover", _button_style(fill.lightened(0.08), AMBER))
	button.add_theme_stylebox_override("pressed", _button_style(fill.darkened(0.08), Color("8A4E16")))
	button.add_theme_stylebox_override("disabled", _button_style(Color("D8C7A4"), Color("8C7250")))
	button.add_theme_stylebox_override("focus", _button_style(fill.lightened(0.1), AMBER))


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _paint_bar(bar: ProgressBar) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color("E4D3AE")
	back.border_color = Color("8A4E16")
	back.set_border_width_all(1)
	back.set_corner_radius_all(7)
	var front := StyleBoxFlat.new()
	front.bg_color = AMBER
	front.set_corner_radius_all(7)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", front)


func _label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node
