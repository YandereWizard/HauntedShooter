extends Node

## Interactive Comic Cover Studio. Standalone host — does not touch the
## title screen, project autoloads, or the in-match HUD.
##   godot --path . res://scenes/photomode/comic_cover_demo.tscn

const ControllerScript := preload("res://scripts/photomode/comic_cover_controller.gd")
const FrameScript := preload("res://scripts/photomode/comic_cover_frame.gd")
const BackdropScript := preload("res://scripts/photomode/comic_cover_backdrop.gd")
const Ink := preload("res://scripts/photomode/comic_cover_ink.gd")

const ARTIFACTS := "/opt/cursor/artifacts"
const QA_SHOT := "comic_cover_photo_mode_qa.png"

var controller: ComicCoverController
var frame: ComicCoverFrame
var _status: Label
var _masthead_label: Label
var _filter_label: Label
var _sticker_label: Label
var _masthead_buttons: Dictionary = {}
var _filter_buttons: Dictionary = {}
var _sticker_buttons: Dictionary = {}


func _ready() -> void:
	controller = ControllerScript.new()
	controller.name = "ComicCoverController"
	add_child(controller)
	controller.seed_demo_cover()
	_build()
	_refresh_chrome()
	if OS.get_environment("HAUNTED_COVER_QA") == "1":
		call_deferred("_capture_qa")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		match key.keycode:
			KEY_Q:
				_rotate_selected(-0.18)
			KEY_E:
				_rotate_selected(0.18)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_scale_selected(-0.1)
			KEY_EQUAL, KEY_KP_ADD:
				_scale_selected(0.1)
			KEY_TAB:
				controller.cycle_masthead(1)
				_refresh_chrome()
			KEY_F:
				controller.cycle_filter(1)
				_refresh_chrome()
			KEY_ENTER, KEY_SPACE:
				_snap()


func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var backdrop: Control = BackdropScript.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var title := _label("COMIC COVER STUDIO", 42, Ink.CREAM, 10)
	title.position = Vector2(48, 24)
	title.size = Vector2(900, 56)
	root.add_child(title)
	var subtitle := _label("Frame the hill. Stamp the issue. Snap the cover.", 22, Ink.GOLD, 4)
	subtitle.position = Vector2(52, 78)
	subtitle.size = Vector2(800, 32)
	root.add_child(subtitle)

	frame = FrameScript.new()
	frame.position = Vector2(48, 112)
	frame.size = Vector2(720, 960)
	frame.bind(controller)
	root.add_child(frame)

	var panel := Panel.new()
	panel.position = Vector2(792, 112)
	panel.size = Vector2(1080, 920)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Ink.PAPER
	style.border_color = Ink.INK
	style.set_border_width_all(8)
	style.set_corner_radius_all(18)
	style.shadow_size = 0
	style.shadow_offset = Vector2(10, 10)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.55)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var y := 22.0
	panel.add_child(_section("MASTHEAD", Vector2(28, y)))
	y += 40.0
	_masthead_label = _label(controller.masthead(), 26, Ink.CHERRY, 0)
	_masthead_label.position = Vector2(28, y)
	_masthead_label.size = Vector2(1000, 34)
	panel.add_child(_masthead_label)
	y += 42.0
	var mast_row := HBoxContainer.new()
	mast_row.position = Vector2(28, y)
	mast_row.add_theme_constant_override("separation", 10)
	panel.add_child(mast_row)
	mast_row.add_child(_ink_button("◀ PREV", func() -> void:
		controller.cycle_masthead(-1)
		_refresh_chrome()
	, Ink.GOLD, 140, 48))
	mast_row.add_child(_ink_button("NEXT ▶", func() -> void:
		controller.cycle_masthead(1)
		_refresh_chrome()
	, Ink.GOLD, 140, 48))
	y += 62.0
	var mast_grid := GridContainer.new()
	mast_grid.columns = 2
	mast_grid.position = Vector2(28, y)
	mast_grid.add_theme_constant_override("h_separation", 10)
	mast_grid.add_theme_constant_override("v_separation", 10)
	panel.add_child(mast_grid)
	for title_text in ControllerScript.MASTHEADS:
		var captured := title_text
		var button := _ink_button(captured, func() -> void:
			controller.set_masthead(captured)
			_refresh_chrome()
		, Ink.CREAM, 490, 46)
		_masthead_buttons[captured] = button
		mast_grid.add_child(button)
	y += 120.0

	panel.add_child(_section("INK FILTER", Vector2(28, y)))
	y += 40.0
	_filter_label = _label(controller.filter_name(), 24, Ink.VIOLET, 0)
	_filter_label.position = Vector2(28, y)
	_filter_label.size = Vector2(1000, 32)
	panel.add_child(_filter_label)
	y += 40.0
	var filter_row := HBoxContainer.new()
	filter_row.position = Vector2(28, y)
	filter_row.add_theme_constant_override("separation", 10)
	panel.add_child(filter_row)
	for filter_name in ControllerScript.FILTERS:
		var captured_filter := filter_name
		var button := _ink_button(captured_filter, func() -> void:
			controller.set_filter(captured_filter)
			_refresh_chrome()
		, Ink.TEAL, 240, 48)
		_filter_buttons[captured_filter] = button
		filter_row.add_child(button)
	y += 70.0

	panel.add_child(_section("SFX STICKERS", Vector2(28, y)))
	y += 40.0
	_sticker_label = _label("Click a burst, then click the cover. Drag to move.", 20, Ink.MUTED, 0)
	_sticker_label.position = Vector2(28, y)
	_sticker_label.size = Vector2(1000, 28)
	panel.add_child(_sticker_label)
	y += 36.0
	var sticker_row := HBoxContainer.new()
	sticker_row.position = Vector2(28, y)
	sticker_row.add_theme_constant_override("separation", 10)
	panel.add_child(sticker_row)
	for word in ControllerScript.STICKER_WORDS:
		var captured_word := word
		var button := _ink_button(captured_word, func() -> void:
			controller.set_pending_sticker(captured_word)
			_refresh_chrome()
		, Ink.sticker_fill(captured_word), 150, 52)
		_sticker_buttons[captured_word] = button
		sticker_row.add_child(button)
	y += 70.0
	var transform_row := HBoxContainer.new()
	transform_row.position = Vector2(28, y)
	transform_row.add_theme_constant_override("separation", 10)
	panel.add_child(transform_row)
	transform_row.add_child(_ink_button("ROTATE ◀", func() -> void: _rotate_selected(-0.18), Ink.PUMPKIN, 160, 48))
	transform_row.add_child(_ink_button("ROTATE ▶", func() -> void: _rotate_selected(0.18), Ink.PUMPKIN, 160, 48))
	transform_row.add_child(_ink_button("SMALLER", func() -> void: _scale_selected(-0.1), Ink.GOLD, 150, 48))
	transform_row.add_child(_ink_button("BIGGER", func() -> void: _scale_selected(0.1), Ink.GOLD, 150, 48))
	transform_row.add_child(_ink_button("POP STICKER", func() -> void:
		if controller.selected_sticker >= 0:
			controller.remove_sticker(controller.selected_sticker)
			_refresh_chrome()
	, Ink.CHERRY, 170, 48))
	y += 78.0

	var corner := _label(controller.corner_box_text(), 22, Ink.INK, 0)
	corner.name = "CornerPreview"
	corner.position = Vector2(28, y)
	corner.size = Vector2(700, 30)
	panel.add_child(corner)
	var stamp := _label(controller.stamp_text(), 20, Ink.CHERRY, 0)
	stamp.position = Vector2(28, y + 32)
	stamp.size = Vector2(700, 28)
	panel.add_child(stamp)
	y += 78.0

	var snap := _ink_button("SNAP COVER!", _snap, Ink.CHERRY, 420, 72)
	snap.position = Vector2(28, y)
	snap.add_theme_font_size_override("font_size", 32)
	snap.add_theme_color_override("font_color", Ink.CREAM)
	snap.add_theme_color_override("font_hover_color", Ink.CREAM)
	snap.add_theme_color_override("font_pressed_color", Ink.CREAM)
	panel.add_child(snap)

	_status = _label("Ready to print ISSUE #13.", 20, Ink.INK, 0)
	_status.position = Vector2(470, y + 18)
	_status.size = Vector2(560, 48)
	panel.add_child(_status)

	var hint := _label("Q/E rotate   ·   +/- scale   ·   Tab masthead   ·   F filter   ·   Enter snap", 18, Ink.MUTED, 0)
	hint.position = Vector2(28, 868)
	hint.size = Vector2(1000, 28)
	panel.add_child(hint)


func _snap() -> void:
	var result: Dictionary = controller.export_cover()
	if bool(result.get("ok", false)):
		_status.text = "Saved %s" % str(result.get("png_path", ""))
	else:
		_status.text = "Cover export failed."
	_refresh_chrome()


func _rotate_selected(delta: float) -> void:
	if controller.selected_sticker >= 0:
		controller.nudge_rotation(controller.selected_sticker, delta)
		_refresh_chrome()


func _scale_selected(delta: float) -> void:
	if controller.selected_sticker >= 0:
		controller.nudge_scale(controller.selected_sticker, delta)
		_refresh_chrome()


func _refresh_chrome() -> void:
	if _masthead_label != null:
		_masthead_label.text = controller.masthead()
	if _filter_label != null:
		_filter_label.text = controller.filter_name()
	if _sticker_label != null:
		var selected := ""
		if controller.selected_sticker >= 0:
			selected = "  ·  selected %s" % str(controller.sticker_at(controller.selected_sticker).get("text", ""))
		_sticker_label.text = "Pending %s%s  ·  click the cover to slap it down." % [controller.pending_sticker, selected]
	if frame != null:
		frame.queue_redraw()
	_tint_toggles()


func _tint_toggles() -> void:
	for title_text in _masthead_buttons.keys():
		_mark_button(_masthead_buttons[title_text], str(title_text) == controller.masthead(), Ink.CHERRY, Ink.CREAM)
	for filter_name in _filter_buttons.keys():
		_mark_button(_filter_buttons[filter_name], str(filter_name) == controller.filter_name(), Ink.VIOLET, Ink.TEAL)
	for word in _sticker_buttons.keys():
		_mark_button(_sticker_buttons[word], str(word) == controller.pending_sticker, Ink.GOLD, Ink.sticker_fill(str(word)))


func _mark_button(button: Button, on: bool, on_fill: Color, off_fill: Color) -> void:
	if button == null:
		return
	var fill := on_fill if on else off_fill
	var style := _badge_style(fill)
	if on:
		style.set_border_width_all(7)
		style.border_color = Ink.CHERRY
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", _badge_style(fill.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", _badge_style(fill.darkened(0.12)))


func _capture_qa() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	get_window().size = Vector2i(1920, 1080)
	controller.seed_demo_cover()
	controller.set_masthead("HAUNTED SHOOTER")
	controller.set_filter("CLASSIC PULP")
	_refresh_chrome()
	for _i in 16:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("QA viewport image missing")
		get_tree().quit(1)
		return
	var path := ARTIFACTS.path_join(QA_SHOT)
	image.save_png(path)
	print("saved ", path)
	get_tree().quit(0)


func _section(text: String, pos: Vector2) -> Label:
	var label := _label(text, 22, Ink.INK, 0)
	label.position = pos
	label.size = Vector2(400, 30)
	return label


func _label(text: String, font_size: int, color: Color, outline: int) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	if outline > 0:
		node.add_theme_constant_override("outline_size", outline)
		node.add_theme_color_override("font_outline_color", Ink.INK)
	return node


func _ink_button(text: String, on_pressed: Callable, fill: Color, width: float, height: float) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 18)
	node.add_theme_color_override("font_color", Ink.INK)
	node.add_theme_color_override("font_hover_color", Ink.INK)
	node.add_theme_color_override("font_pressed_color", Ink.INK)
	node.add_theme_stylebox_override("normal", _badge_style(fill))
	node.add_theme_stylebox_override("hover", _badge_style(fill.lightened(0.12)))
	node.add_theme_stylebox_override("pressed", _badge_style(fill.darkened(0.12)))
	node.add_theme_stylebox_override("focus", _badge_style(fill.lightened(0.08)))
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


func _badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Ink.INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
