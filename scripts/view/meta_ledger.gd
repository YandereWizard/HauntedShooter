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
var _sandbox: CheckButton
var _preview: PanelContainer
var _preview_icon: TextureRect
var _preview_name: Label
var _preview_unlock: Label
var _preview_blurb: Label
var _preview_paths: VBoxContainer
var _selected_weapon := "starter_pistol"
var _db: ContentDB


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_screen()
	_build()


func _fill_screen() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	var view := Vector2(1920, 1080)
	if get_viewport() != null:
		var seen := get_viewport().get_visible_rect().size
		if seen.x >= 8.0 and seen.y >= 8.0:
			view = seen
	if size.x < 8.0 or size.y < 8.0:
		position = Vector2.ZERO
		size = view


func bind_sfx(sfx) -> void:
	_sfx = sfx


func open() -> void:
	visible = true
	_fill_screen()
	refresh()
	if _back != null:
		_back.grab_focus()


func selected_weapon() -> String:
	return _selected_weapon


func select_weapon(weapon_id: String) -> void:
	if weapon_id == "":
		return
	_selected_weapon = weapon_id
	refresh()


func preview_snapshot() -> Dictionary:
	return {
		"weapon_id": _selected_weapon,
		"name": _preview_name.text if _preview_name != null else "",
		"unlock": _preview_unlock.text if _preview_unlock != null else "",
		"blurb": _preview_blurb.text if _preview_blurb != null else "",
		"paths": _path_text(),
		"icon": _preview_icon != null and _preview_icon.texture != null,
	}


func sandbox_toggle() -> CheckButton:
	return _sandbox


func refresh() -> void:
	if _db == null:
		_db = ContentDB.load_default()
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
	if _sandbox != null:
		_sandbox.set_pressed_no_signal(MetaProgression.sandbox_on())
	_fill_unlocks(profile)
	_fill_preview(profile)
	_fill_cards(profile)


func _build() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 24.0
	panel.offset_top = 12.0
	panel.offset_right = -24.0
	panel.offset_bottom = -12.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var title := _label("Estate Ledger", 42, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("outline_size", 0)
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

	var note := _label("Spend gold from finished nights on permanent ranks. Account XP unlocks new guns for the Armory.", 20, INK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)

	var sandbox_row := HBoxContainer.new()
	sandbox_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sandbox_row.add_theme_constant_override("separation", 12)
	column.add_child(sandbox_row)
	_sandbox = CheckButton.new()
	_sandbox.name = "SandboxToggle"
	_sandbox.text = "Sandbox Mode (Unlock All Guns)"
	_sandbox.focus_mode = Control.FOCUS_ALL
	_sandbox.add_theme_font_size_override("font_size", 20)
	_sandbox.add_theme_color_override("font_color", INK)
	_sandbox.add_theme_color_override("font_pressed_color", INK)
	_sandbox.add_theme_color_override("font_hover_color", INK)
	_sandbox.toggled.connect(_on_sandbox_toggled)
	sandbox_row.add_child(_sandbox)
	var sandbox_note := _label("Test any gun from the first shop. Your saved level, XP, gold, and ranks stay as they are.", 17, INK_SOFT)
	sandbox_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sandbox_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sandbox_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sandbox_row.add_child(sandbox_note)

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
	unlock_scroll.custom_minimum_size = Vector2(0, 142)
	unlock_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	unlock_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	unlock_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(unlock_scroll)
	_unlock_row = HBoxContainer.new()
	_unlock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_row.add_theme_constant_override("separation", 6)
	unlock_scroll.add_child(_unlock_row)

	_preview = PanelContainer.new()
	_preview.name = "WeaponPreview"
	_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview.custom_minimum_size = Vector2(0, 218)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.add_theme_stylebox_override("panel", _card_style())
	column.add_child(_preview)
	var preview_row := HBoxContainer.new()
	preview_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_row.add_theme_constant_override("separation", 14)
	_preview.add_child(preview_row)
	_preview_icon = WeaponIcons.portrait("starter_pistol", 84.0)
	_preview_icon.name = "PreviewIcon"
	preview_row.add_child(_preview_icon)
	var preview_copy := VBoxContainer.new()
	preview_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_copy.add_theme_constant_override("separation", 2)
	preview_row.add_child(preview_copy)
	var preview_head := HBoxContainer.new()
	preview_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_head.add_theme_constant_override("separation", 12)
	preview_copy.add_child(preview_head)
	_preview_name = _label("Pistol", 26, INK)
	_preview_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_head.add_child(_preview_name)
	_preview_unlock = _label("Unlocked", 20, Color("8A4E16"))
	_preview_unlock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview_head.add_child(_preview_unlock)
	_preview_blurb = _label("", 16, INK_SOFT)
	_preview_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_copy.add_child(_preview_blurb)
	var path_scroll := ScrollContainer.new()
	path_scroll.custom_minimum_size = Vector2(0, 132)
	path_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	path_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	path_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	path_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	preview_copy.add_child(path_scroll)
	_preview_paths = VBoxContainer.new()
	_preview_paths.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_paths.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_paths.add_theme_constant_override("separation", 1)
	path_scroll.add_child(_preview_paths)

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


func _on_sandbox_toggled(on: bool) -> void:
	MetaProgression.set_sandbox(on)
	if on:
		_status.text = "Sandbox Mode is on. Every gun is open for testing."
	else:
		_status.text = "Sandbox Mode is off. Account unlocks are back."
	if _sfx != null and _sfx.has_method("play"):
		_sfx.play("meta_buy")
	refresh()


func _fill_unlocks(profile: Dictionary) -> void:
	for child in _unlock_row.get_children():
		_unlock_row.remove_child(child)
		child.queue_free()
	var level := int(profile.get("account_level", 1))
	if _db == null:
		_db = ContentDB.load_default()
	if not MetaProgression.WEAPON_ORDER.has(_selected_weapon):
		_selected_weapon = "starter_pistol"
	for id in MetaProgression.WEAPON_ORDER:
		var open := MetaProgression.weapon_open(id, level)
		var chip := Button.new()
		chip.name = "UnlockChip_%s" % id
		chip.focus_mode = Control.FOCUS_ALL
		chip.custom_minimum_size = Vector2(124, 134)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.add_theme_stylebox_override("normal", _chip_style(open, id == _selected_weapon))
		chip.add_theme_stylebox_override("hover", _chip_style(true, true))
		chip.add_theme_stylebox_override("pressed", _chip_style(open, true))
		chip.add_theme_stylebox_override("focus", _chip_style(open, true))
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 6.0
		box.offset_top = 6.0
		box.offset_right = -6.0
		box.offset_bottom = -6.0
		box.add_theme_constant_override("separation", 2)
		chip.add_child(box)
		var wacky := WeaponPreview.WACKY.has(id)
		box.add_child(WeaponIcons.portrait_box(id, Vector2(64, 64) if wacky else Vector2(108, 48)))
		var data: WeaponData = _db.weapons.get(id)
		var name := data.display_name if data != null else id
		var title := _label(name, 12, INK if open else Color("5C4030"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size = Vector2(112, 28)
		box.add_child(title)
		var badge := _label(WeaponPreview.unlock_label(id, level), 13, Color("8A4E16") if open else Color("8A3A12"))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(badge)
		var picked := id
		chip.pressed.connect(func() -> void:
			select_weapon(picked)
		)
		_unlock_row.add_child(chip)


func _fill_preview(profile: Dictionary) -> void:
	if _db == null:
		_db = ContentDB.load_default()
	var data: WeaponData = _db.weapons.get(_selected_weapon)
	var level := int(profile.get("account_level", 1))
	if _preview_icon != null:
		_preview_icon.texture = WeaponIcons.texture(_selected_weapon)
	if data == null:
		_preview_name.text = _selected_weapon
		_preview_unlock.text = ""
		_preview_blurb.text = ""
		_clear_paths()
		return
	_preview_name.text = data.display_name
	_preview_unlock.text = WeaponPreview.unlock_label(data.id, level)
	_preview_blurb.text = WeaponPreview.blurb(data)
	_clear_paths()
	var wacky := WeaponPreview.WACKY.has(data.id)
	for line in WeaponPreview.path_lines(_db, data.id):
		var hot := wacky and (line.find("Rank 3") >= 0 or line.find("Rank 5") >= 0)
		var row := _label(line, 14 if not hot else 15, Color("8A4E16") if hot else INK)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_preview_paths.add_child(row)


func _clear_paths() -> void:
	if _preview_paths == null:
		return
	for child in _preview_paths.get_children():
		_preview_paths.remove_child(child)
		child.queue_free()


func _path_text() -> String:
	if _preview_paths == null:
		return ""
	var bits: PackedStringArray = PackedStringArray()
	for child in _preview_paths.get_children():
		if child is Label:
			bits.append((child as Label).text)
	return "\n".join(bits)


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
	var blurb := _label(str(row["blurb"]), 16, INK)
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
		pip.color = Color("E08A10") if i < rank else Color("C8B48A")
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
	style.bg_color = Color("F6E7C8")
	style.border_color = Color("2A1C16")
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 16
	style.content_margin_bottom = 14
	style.shadow_size = 16
	style.shadow_color = Color(0.18, 0.08, 0.04, 0.48)
	style.shadow_offset = Vector2(0, 6)
	return style


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = Color("2A1C16")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _chip_style(open: bool, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER_HOT if open else Color("E4D3AE")
	style.border_color = Color("8E2E2B") if selected else (Color("2A1C16") if open else Color("8C7250"))
	style.set_border_width_all(3 if selected else 2)
	style.set_corner_radius_all(12)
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
	button.add_theme_stylebox_override("normal", _button_style(fill, Color("2A1C16")))
	button.add_theme_stylebox_override("hover", _button_style(fill.lightened(0.08), Color("F0C975")))
	button.add_theme_stylebox_override("pressed", _button_style(fill.darkened(0.08), Color("2A1C16")))
	button.add_theme_stylebox_override("disabled", _button_style(Color("D8C7A4"), Color("8C7250")))
	button.add_theme_stylebox_override("focus", _button_style(fill.lightened(0.1), Color("F0C975")))


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _paint_bar(bar: ProgressBar) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color("E4D3AE")
	back.border_color = Color("2A1C16")
	back.set_border_width_all(2)
	back.set_corner_radius_all(8)
	var front := StyleBoxFlat.new()
	front.bg_color = Color("E08A10")
	front.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", front)


func _label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node
