extends Control
class_name WaveSandboxPanel

## Interactive bold cartoon-comic wave builder. Host scenes listen for
## [signal custom_wave_requested] and never need to edit the title screen.

signal custom_wave_requested(wave_dict: Dictionary)
signal playlist_saved(path: String)
signal playlist_loaded(path: String)
signal preset_applied(preset_id: String)

const Ink := preload("res://scripts/sandbox/wave_sandbox_ink.gd")
const ConfigScript := preload("res://scripts/sandbox/wave_sandbox_config.gd")
const StoreScript := preload("res://scripts/sandbox/wave_sandbox_store.gd")
const SkullScript := preload("res://scripts/sandbox/wave_sandbox_skulls.gd")
const TimelineScript := preload("res://scripts/sandbox/wave_sandbox_timeline.gd")

var store: WaveSandboxStore
var wave: WaveSandboxConfig

var _art: ArtBank
var _count_labels: Dictionary = {}
var _mutator_buttons: Dictionary = {}
var _pacing_buttons: Dictionary = {}
var _preset_buttons: Dictionary = {}
var _skulls: WaveSandboxSkullMeter
var _timeline: WaveSandboxTimeline
var _share_edit: LineEdit
var _name_edit: LineEdit
var _status: Label
var _playlist_box: VBoxContainer
var _difficulty_label: Label
var _launch_payload: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	if store == null:
		store = StoreScript.new()
		store.load_from_disk()
	if wave == null:
		wave = ConfigScript.new()
		_apply_dict(store.selected_wave())
	_art = ArtBank.new()
	_art.load_all()
	_build()
	_refresh()


func current_wave_dict() -> Dictionary:
	return wave.to_dict() if wave != null else {}


func last_launch_payload() -> Dictionary:
	return _launch_payload.duplicate(true)


func apply_preset(preset_id: String) -> void:
	var preset: WaveSandboxConfig = ConfigScript.preset(preset_id)
	if preset.wave_id != preset_id:
		return
	wave = preset
	store.select(preset_id)
	_refresh()
	preset_applied.emit(preset_id)


func set_enemy_count(enemy_id: String, value: int) -> void:
	wave.set_count(enemy_id, value)
	_mark_custom()
	_refresh()


func bump_enemy(enemy_id: String, delta: int) -> void:
	wave.bump_count(enemy_id, delta)
	_mark_custom()
	_refresh()


func set_pacing(pacing_id: String) -> void:
	wave.set_pacing(pacing_id)
	_mark_custom()
	_refresh()


func set_mutator(mutator_id: String, enabled: bool) -> void:
	wave.set_mutator(mutator_id, enabled)
	_mark_custom()
	_refresh()


func toggle_mutator(mutator_id: String) -> void:
	wave.toggle_mutator(mutator_id)
	_mark_custom()
	_refresh()


func export_share_code() -> String:
	var code := wave.export_share_code()
	if _share_edit != null:
		_share_edit.text = code
	return code


func import_share_code(code: String) -> bool:
	var imported: WaveSandboxConfig = ConfigScript.import_share_code(code)
	if imported == null:
		_set_status("That HSW code did not decode.")
		return false
	imported.wave_name = "Imported Wave"
	wave = imported
	_refresh()
	_set_status("Imported %s" % wave.export_share_code())
	return true


func save_playlist() -> bool:
	var named := wave.wave_name
	if _name_edit != null and _name_edit.text.strip_edges() != "":
		named = _name_edit.text.strip_edges()
	store.save_current(wave, named)
	var ok := store.save_to_disk()
	_refresh_playlist()
	_set_status("Saved playlist to custom_waves.json" if ok else "Could not write custom_waves.json")
	if ok:
		playlist_saved.emit(store.store_path)
	return ok


func load_playlist() -> bool:
	var ok := store.load_from_disk()
	if not ok and store.playlist.is_empty():
		store.reset_to_presets()
	_apply_dict(store.selected_wave())
	_refresh()
	_set_status("Loaded playlist" if ok else "No save yet — presets are ready")
	playlist_loaded.emit(store.store_path)
	return ok


func load_playlist_id(wave_id: String) -> bool:
	if not store.select(wave_id):
		return false
	_apply_dict(store.selected_wave())
	_refresh()
	return true


func request_launch() -> Dictionary:
	_launch_payload = wave.to_dict()
	custom_wave_requested.emit(_launch_payload)
	_set_status("Launching %s  ·  %d skulls" % [str(_launch_payload.get("name", "Custom Wave")), int(_launch_payload.get("difficulty", 1))])
	return _launch_payload


func _apply_dict(data: Dictionary) -> void:
	wave = ConfigScript.new()
	if data.is_empty():
		wave = ConfigScript.preset("pumpkin_panic")
	else:
		wave.from_dict(data)


func _mark_custom() -> void:
	if wave.wave_id in ConfigScript.PRESET_IDS:
		wave.wave_id = "custom"
		if wave.wave_name in ["Pumpkin Panic", "Boss Rush", "Ghost Town"]:
			wave.wave_name = "Custom Wave"


func _build() -> void:
	var night := ColorRect.new()
	night.color = Ink.NIGHT
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(night)
	add_child(night)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(sheet)
	sheet.offset_left = 16
	sheet.offset_top = 12
	sheet.offset_right = -16
	sheet.offset_bottom = -12
	sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 20))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	sheet.add_child(column)

	column.add_child(_build_header())
	column.add_child(_build_body())
	_timeline = TimelineScript.new()
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_timeline)
	column.add_child(_build_footer())


func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	header.add_child(titles)
	titles.add_child(Ink.shout_label("WAVE SANDBOX", 30, Ink.CHERRY))
	titles.add_child(Ink.ink_label("Custom horde builder  ·  mutators  ·  share codes", 16, Ink.MUTED))

	var meter_card := PanelContainer.new()
	meter_card.add_theme_stylebox_override("panel", Ink.card_style(Ink.CREAM, false))
	header.add_child(meter_card)
	var meter_col := VBoxContainer.new()
	meter_col.add_theme_constant_override("separation", 2)
	meter_card.add_child(meter_col)
	_difficulty_label = Ink.ink_label("DIFFICULTY", 14, Ink.MUTED)
	_difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meter_col.add_child(_difficulty_label)
	_skulls = SkullScript.new()
	meter_col.add_child(_skulls)
	return header


func _build_body() -> Control:
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	body.add_child(_build_enemy_column())
	body.add_child(_build_side_column())
	return body


func _build_enemy_column() -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.35
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Ink.card_style(Ink.CREAM, false))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(Ink.ink_label("ENEMY STEPPERS", 18, Ink.INK))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for enemy_id in ConfigScript.ENEMY_IDS:
		grid.add_child(_enemy_card(enemy_id))
	return card


func _enemy_card(enemy_id: String) -> Control:
	var info: Dictionary = ConfigScript.enemy_info(enemy_id)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Ink.card_style(Ink.enemy_color(enemy_id).lightened(0.45), false))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)

	var well := PanelContainer.new()
	well.custom_minimum_size = Vector2(0, 78)
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var well_style := Ink.badge_style(Color("2A1C16"))
	well_style.content_margin_left = 6
	well_style.content_margin_right = 6
	well_style.content_margin_top = 4
	well_style.content_margin_bottom = 4
	well.add_theme_stylebox_override("panel", well_style)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(0, 70)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var game_id := str(info.get("game_id", ""))
	if _art != null:
		portrait.texture = _art.portrait(game_id)
	well.add_child(portrait)
	col.add_child(well)

	var name := Ink.ink_label(str(info.get("name", enemy_id)), 15, Ink.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	col.add_child(name)

	var stepper := HBoxContainer.new()
	stepper.alignment = BoxContainer.ALIGNMENT_CENTER
	stepper.add_theme_constant_override("separation", 6)
	col.add_child(stepper)
	var captured := enemy_id
	stepper.add_child(Ink.ink_button("-", func() -> void: bump_enemy(captured, -1), Ink.PAPER_DEEP, 40, 34))
	var count := Ink.ink_label("0", 22, Ink.INK)
	count.custom_minimum_size = Vector2(36, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stepper.add_child(count)
	_count_labels[enemy_id] = count
	stepper.add_child(Ink.ink_button("+", func() -> void: bump_enemy(captured, 1), Ink.GOLD, 40, 34))
	return panel


func _build_side_column() -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Ink.card_style(Ink.CREAM, false))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	col.add_child(Ink.ink_label("PACING", 16, Ink.INK))
	var pacing_row := HBoxContainer.new()
	pacing_row.add_theme_constant_override("separation", 6)
	col.add_child(pacing_row)
	for pacing_id in ConfigScript.PACINGS:
		var captured := pacing_id
		var button := Ink.ink_button(str(ConfigScript.pacing_info(pacing_id).get("name", pacing_id)).to_upper(), func() -> void:
			set_pacing(captured)
		, Ink.TEAL, 100, 36)
		pacing_row.add_child(button)
		_pacing_buttons[pacing_id] = button

	col.add_child(Ink.ink_label("MUTATOR PILLS", 16, Ink.INK))
	var pills := GridContainer.new()
	pills.columns = 2
	pills.add_theme_constant_override("h_separation", 6)
	pills.add_theme_constant_override("v_separation", 6)
	col.add_child(pills)
	for mutator_id in ConfigScript.MUTATOR_IDS:
		var captured := mutator_id
		var info: Dictionary = ConfigScript.mutator_info(mutator_id)
		var button := Ink.ink_button(str(info.get("name", mutator_id)), func() -> void:
			toggle_mutator(captured)
		, Ink.VIOLET, 160, 36)
		pills.add_child(button)
		_mutator_buttons[mutator_id] = button

	col.add_child(Ink.ink_label("PRESETS", 16, Ink.INK))
	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	col.add_child(preset_row)
	for preset_id in ConfigScript.PRESET_IDS:
		var captured := preset_id
		var preset_wave: WaveSandboxConfig = ConfigScript.preset(preset_id)
		var button := Ink.ink_button(preset_wave.wave_name, func() -> void:
			apply_preset(captured)
		, Ink.PUMPKIN, 110, 36)
		preset_row.add_child(button)
		_preset_buttons[preset_id] = button

	col.add_child(Ink.ink_label("PLAYLIST", 16, Ink.INK))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 72)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_playlist_box = VBoxContainer.new()
	_playlist_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_playlist_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_playlist_box)
	return card


func _build_footer() -> Control:
	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)

	var share_row := HBoxContainer.new()
	share_row.add_theme_constant_override("separation", 6)
	footer.add_child(share_row)
	_name_edit = Ink.line_edit("Wave name")
	_name_edit.custom_minimum_size = Vector2(180, 40)
	share_row.add_child(_name_edit)
	_share_edit = Ink.line_edit("HSW- share code")
	_share_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_row.add_child(_share_edit)
	share_row.add_child(Ink.ink_button("Copy Code", func() -> void:
		export_share_code()
		_set_status("Share code ready")
	, Ink.GOLD, 110, 40))
	share_row.add_child(Ink.ink_button("Import", func() -> void:
		import_share_code(_share_edit.text)
	, Ink.TEAL, 90, 40))

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	footer.add_child(action_row)
	action_row.add_child(Ink.ink_button("Save Playlist", save_playlist, Ink.MOSS, 150, 44))
	action_row.add_child(Ink.ink_button("Load Playlist", load_playlist, Ink.TEAL, 150, 44))
	_status = Ink.ink_label("Pick a preset or tap the steppers.", 15, Ink.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_row.add_child(_status)
	action_row.add_child(Ink.ink_button("LAUNCH CUSTOM WAVE", request_launch, Ink.CHERRY, 240, 48))
	return footer


func _refresh() -> void:
	if wave == null:
		return
	for enemy_id in ConfigScript.ENEMY_IDS:
		if _count_labels.has(enemy_id):
			(_count_labels[enemy_id] as Label).text = str(wave.count_of(enemy_id))
	for mutator_id in ConfigScript.MUTATOR_IDS:
		if _mutator_buttons.has(mutator_id):
			_paint_toggle(_mutator_buttons[mutator_id], wave.is_mutator_on(mutator_id), Ink.VIOLET)
	for pacing_id in ConfigScript.PACINGS:
		if _pacing_buttons.has(pacing_id):
			_paint_toggle(_pacing_buttons[pacing_id], wave.pacing == pacing_id, Ink.TEAL)
	for preset_id in ConfigScript.PRESET_IDS:
		if _preset_buttons.has(preset_id):
			_paint_toggle(_preset_buttons[preset_id], wave.wave_id == preset_id, Ink.PUMPKIN)
	if _skulls != null:
		_skulls.set_rating(wave.difficulty_rating())
	if _difficulty_label != null:
		_difficulty_label.text = "DIFFICULTY  ·  %d / 10" % wave.difficulty_rating()
	if _timeline != null:
		_timeline.set_wave(wave)
	if _share_edit != null:
		_share_edit.text = wave.export_share_code()
	if _name_edit != null:
		_name_edit.text = wave.wave_name
	_refresh_playlist()


func _refresh_playlist() -> void:
	if _playlist_box == null or store == null:
		return
	for child in _playlist_box.get_children():
		child.queue_free()
	for row in store.playlist:
		if not (row is Dictionary):
			continue
		var wave_id := str(row.get("id", ""))
		var caption := "%s  ·  %d skulls" % [str(row.get("name", "Wave")), int(row.get("difficulty", 1))]
		var captured := wave_id
		var button := Ink.ink_button(caption, func() -> void:
			load_playlist_id(captured)
		, Ink.GOLD if wave_id == store.selected_id else Ink.PAPER, 300, 32)
		_playlist_box.add_child(button)


func _paint_toggle(button: Button, on: bool, fill: Color) -> void:
	if button == null:
		return
	var style := Ink.pill_style(fill, on)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", Ink.pill_style(fill.lightened(0.1), true))
	button.add_theme_stylebox_override("pressed", Ink.pill_style(fill.darkened(0.1), true))


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text
