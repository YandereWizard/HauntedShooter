extends Control
class_name ComicTitleScreen

## Standalone ISSUE #1 comic-cover title screen. Does not replace the
## shipping main menu or touch project autoloads.

signal mode_requested(mode: String)
signal credits_opened
signal credits_closed

const Ink := preload("res://scripts/comic_title_screen/comic_title_ink.gd")
const CoverScript := preload("res://scripts/comic_title_screen/comic_cover_art.gd")
const ButtonScript := preload("res://scripts/comic_title_screen/comic_panel_button.gd")
const CreditsScene := preload("res://scenes/comic_title_screen/comic_credits_strip.tscn")

var cover: ComicCoverArt
var credits: ComicCreditsStrip
var buttons: Array[ComicPanelButton] = []
var focus_index: int = 0
var last_mode: String = ""

var _title: Label
var _issue: Label
var _price: Label
var _column: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	_build()
	_focus_button(0)


func mode_ids() -> Array[String]:
	var ids: Array[String] = []
	for row in Ink.MODES:
		ids.append(str(row["id"]))
	return ids


func button_for(caption: String) -> ComicPanelButton:
	var want := caption.strip_edges().to_upper()
	for button in buttons:
		if button.text.to_upper() == want:
			return button
	return null


func current_caption() -> String:
	if focus_index < 0 or focus_index >= buttons.size():
		return ""
	return buttons[focus_index].text


func credits_visible() -> bool:
	return credits != null and credits.is_open()


func lightning_state() -> Dictionary:
	if cover == null:
		return {}
	return cover.lightning_state()


func tick_cover(delta: float) -> void:
	if cover != null:
		cover.tick(delta)


func cue_lightning(power: float = 1.0) -> void:
	if cover != null:
		cover.cue_lightning(power)


func open_credits() -> void:
	if credits == null:
		return
	credits.open()
	credits_opened.emit()


func close_credits() -> void:
	if credits == null or not credits.is_open():
		return
	credits.close()


func navigate(step: int) -> void:
	if credits_visible() or buttons.is_empty():
		return
	_focus_button(posmod(focus_index + step, buttons.size()))


func activate_focused() -> void:
	if credits_visible():
		close_credits()
		return
	if focus_index < 0 or focus_index >= buttons.size():
		return
	_activate(buttons[focus_index])


func handle_key(event: InputEventKey) -> bool:
	if event == null or not event.pressed or event.echo:
		return false
	if credits_visible():
		if event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
			close_credits()
			return true
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE or event.is_action_pressed("ui_accept"):
			close_credits()
			return true
		return false
	if event.keycode == KEY_DOWN or event.keycode == KEY_S or event.is_action_pressed("ui_down"):
		navigate(1)
		return true
	if event.keycode == KEY_UP or event.keycode == KEY_W or event.is_action_pressed("ui_up"):
		navigate(-1)
		return true
	if event.keycode == KEY_TAB:
		navigate(-1 if event.shift_pressed else 1)
		return true
	if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE or event.is_action_pressed("ui_accept"):
		activate_focused()
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and handle_key(event as InputEventKey):
		get_viewport().set_input_as_handled()


func _build() -> void:
	cover = CoverScript.new()
	cover.name = "CoverArt"
	add_child(cover)

	_title = _stamp_label("HAUNTED SHOOTER — ISSUE #1", 28, Ink.CREAM)
	_title.name = "CoverTitle"
	_title.modulate.a = 0.0
	add_child(_title)

	_issue = _stamp_label("ISSUE #1", 22, Ink.GOLD)
	_issue.name = "IssueLabel"
	_issue.modulate.a = 0.0
	add_child(_issue)

	_price = _stamp_label("$0.75 · ISSUE #1 · OCT", 18, Ink.INK)
	_price.name = "PriceLabel"
	_price.modulate.a = 0.0
	add_child(_price)

	var rail := Panel.new()
	rail.name = "ModeRail"
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	rail.anchor_left = 1.0
	rail.anchor_right = 1.0
	rail.anchor_top = 0.5
	rail.anchor_bottom = 0.5
	rail.offset_left = -524.0
	rail.offset_right = -36.0
	rail.offset_top = -292.0
	rail.offset_bottom = 292.0
	var rail_style := StyleBoxFlat.new()
	rail_style.bg_color = Color(Ink.CREAM.r, Ink.CREAM.g, Ink.CREAM.b, 0.92)
	rail_style.border_color = Ink.INK
	rail_style.set_border_width_all(8)
	rail_style.set_corner_radius_all(12)
	rail_style.shadow_color = Color(0.07, 0.05, 0.08, 0.7)
	rail_style.shadow_size = 10
	rail_style.shadow_offset = Vector2(8, 10)
	rail.add_theme_stylebox_override("panel", rail_style)
	add_child(rail)

	_column = VBoxContainer.new()
	_column.name = "ModeButtons"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", 12)
	_column.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_column.anchor_left = 1.0
	_column.anchor_right = 1.0
	_column.anchor_top = 0.5
	_column.anchor_bottom = 0.5
	_column.offset_left = -500.0
	_column.offset_right = -56.0
	_column.offset_top = -268.0
	_column.offset_bottom = 268.0
	_column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_column)

	var lean := 1.0
	for row in Ink.MODES:
		var button: ComicPanelButton = ButtonScript.new()
		button.setup(str(row["caption"]), row["fill"], lean)
		button.name = str(row["caption"]).replace(" ", "")
		var mode_id := str(row["id"])
		button.pressed.connect(_on_mode.bind(mode_id, button))
		button.focus_entered.connect(_on_button_focus.bind(button))
		_column.add_child(button)
		buttons.append(button)
		lean *= -1.0

	credits = CreditsScene.instantiate()
	credits.name = "CreditsStrip"
	add_child(credits)
	credits.closed.connect(_on_credits_closed)


func _stamp_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Ink.INK)
	return label


func _focus_button(index: int) -> void:
	if buttons.is_empty():
		return
	focus_index = clampi(index, 0, buttons.size() - 1)
	buttons[focus_index].grab_focus()


func _on_button_focus(button: ComicPanelButton) -> void:
	var idx := buttons.find(button)
	if idx >= 0:
		focus_index = idx


func _on_mode(mode_id: String, button: ComicPanelButton) -> void:
	_activate_mode(mode_id, button)


func _activate(button: ComicPanelButton) -> void:
	for row in Ink.MODES:
		if str(row["caption"]) == button.text:
			_activate_mode(str(row["id"]), button)
			return


func _activate_mode(mode_id: String, button: ComicPanelButton) -> void:
	last_mode = mode_id
	var idx := buttons.find(button)
	if idx >= 0:
		focus_index = idx
	mode_requested.emit(mode_id)
	if mode_id == "credits":
		open_credits()


func _on_credits_closed() -> void:
	credits_closed.emit()
	_focus_button(focus_index)
