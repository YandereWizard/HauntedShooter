extends Node

## Title, settings, and the private lobby. The full-screen UI root ignores the
## mouse so a backdrop cannot swallow clicks meant for the buttons.

const COAT_SWATCH: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]

class BrassDivider extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size * 0.5
		var brass := Color("C89B54")
		draw_line(Vector2(size.x * 0.28, mid.y), Vector2(mid.x - 18.0, mid.y), Color("120E18"), 5.0, true)
		draw_line(Vector2(mid.x + 18.0, mid.y), Vector2(size.x * 0.72, mid.y), Color("120E18"), 5.0, true)
		draw_line(Vector2(size.x * 0.28, mid.y), Vector2(mid.x - 18.0, mid.y), brass, 2.4, true)
		draw_line(Vector2(mid.x + 18.0, mid.y), Vector2(size.x * 0.72, mid.y), brass, 2.4, true)
		var diamond := PackedVector2Array([
			mid + Vector2(0, -8),
			mid + Vector2(8, 0),
			mid + Vector2(0, 8),
			mid + Vector2(-8, 0),
		])
		draw_colored_polygon(diamond, Color("F0C975"))
		draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color("120E18"), 2.0, true)


class TitleBanner extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.x < 32.0 or size.y < 16.0:
			return
		var plate_w := minf(size.x - 8.0, 700.0)
		var plate := Rect2(Vector2(4.0, 4.0), Vector2(plate_w, size.y - 8.0))
		draw_rect(plate.grow(5.0), Color("120E18"), true)
		draw_rect(plate, Color(0.10, 0.06, 0.12, 0.88), true)
		draw_rect(plate, Color("C89B54"), false, 3.0)
		draw_rect(plate.grow(-6.0), Color("F0C975", 0.28), false, 1.4)
		var left := plate.position + Vector2(22.0, plate.size.y * 0.52)
		var right := plate.position + Vector2(plate.size.x - 22.0, plate.size.y * 0.52)
		_flourish(left, true)
		_flourish(right, false)

	func _flourish(origin: Vector2, left: bool) -> void:
		var dir := -1.0 if left else 1.0
		var brass := Color("F0C975")
		draw_circle(origin, 5.0, Color("120E18"))
		draw_circle(origin, 3.4, brass)
		draw_line(origin + Vector2(dir * 10.0, 0.0), origin + Vector2(dir * 34.0, -10.0), brass, 2.2, true)
		draw_line(origin + Vector2(dir * 10.0, 0.0), origin + Vector2(dir * 34.0, 10.0), brass, 2.2, true)


class LanternGlow extends Control:
	var clock := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		clock += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.22 + 0.14 * (0.5 + 0.5 * sin(clock * TAU / 3.0))
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.62
		for i in 8:
			var t := float(i) / 7.0
			var alpha := pulse * (1.0 - t) * (1.0 - t)
			draw_circle(center, radius * (0.35 + t * 0.65), Color(0.96, 0.74, 0.34, alpha))


class CoatMedallion extends Control:
	var coat := Color("F08A24")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(40, 40)

	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center, 19.0, Color("120E18"))
		draw_circle(center, 16.0, coat)
		draw_arc(center, 18.0, 0.0, TAU, 28, Color("120E18"), 2.0, true)


var _db: ContentDB
var _ui: Control
var _title: Label
var _subtitle: Label
var _kicker: Label
var _banner: Control
var _divider: Control
var _glow: Control
var _entered := false
var _best_wave: Label
var _best_plaque: PanelContainer
var _notice: Label
var _panel: PanelContainer
var _body: VBoxContainer
var _screen := "title"
var _notice_text := ""
var _launching := false
var _capture := false
var _clock := 0.0
var _roster_key := ""
var _roster_box: GridContainer
var _host_status: Label
var _join_status: Label
var _port_edit: LineEdit
var _address_edit: LineEdit
var _name_edit: LineEdit
var _codex: Control
var _ledger: Control
var _ledger_sfx = null
var _testing_toast: Label
var _backdrop: Node2D
var _stage_box: Control
var _copy_button: Button
var _help_box: Control
var _help_toggle: Button
var _help_open := false
var _blood_moon = null
var _progression = null

func _ready() -> void:
	_db = ContentDB.load_default()
	_backdrop = preload("res://scripts/view/menu_backdrop.gd").new()
	_backdrop.name = "Backdrop"
	_backdrop.build(_db.config)
	add_child(_backdrop)
	_build_ui()
	if Net.notice != "":
		_notice_text = Net.notice
		Net.notice = ""
	if Net.open_ledger:
		Net.open_ledger = false
		_show_ledger()
	else:
		_show_title()
	if OS.get_environment("HAUNTED_CAPTURE") == "menu":
		_capture = true
		_tour()
	elif OS.get_environment("HAUNTED_CAPTURE") == "weapons":
		_capture = true
		_tour_weapons()
	elif OS.get_environment("HAUNTED_CAPTURE") == "best":
		_capture = true
		_tour_best()
	elif OS.get_environment("HAUNTED_CAPTURE") == "tesla_menu":
		_capture = true
		_tour_tesla()
	elif OS.get_environment("HAUNTED_CAPTURE") == "stages":
		_capture = true
		_tour_stages()
	elif OS.get_environment("HAUNTED_CAPTURE") == "bloodmoon":
		_capture = true
		_tour_blood_moon()
	elif OS.get_environment("HAUNTED_CAPTURE") == "meta":
		_capture = true
		_tour_meta()
	elif OS.get_environment("HAUNTED_CAPTURE") == "cemetery":
		Net.set_stage("cemetery")
		call_deferred("_play_solo")
	elif OS.get_environment("HAUNTED_CAPTURE") == "orchard":
		Net.set_stage("orchard")
		call_deferred("_play_solo")
	elif OS.get_environment("HAUNTED_CAPTURE") == "1" or OS.get_environment("HAUNTED_CAPTURE") == "late" or OS.get_environment("HAUNTED_CAPTURE") == "pace" or OS.get_environment("HAUNTED_CAPTURE") == "ui" or OS.get_environment("HAUNTED_CAPTURE") == "armory" or OS.get_environment("HAUNTED_CAPTURE") == "abilities" or OS.get_environment("HAUNTED_CAPTURE") == "accuracy" or OS.get_environment("HAUNTED_CAPTURE") == "survivors" or OS.get_environment("HAUNTED_CAPTURE") == "stats" or OS.get_environment("HAUNTED_CAPTURE") == "postrun" or OS.get_environment("HAUNTED_CAPTURE") == "meta_postrun" or OS.get_environment("HAUNTED_CAPTURE") == "loadout" or OS.get_environment("HAUNTED_CAPTURE") == "cards" or OS.get_environment("HAUNTED_CAPTURE") == "tesla" or OS.get_environment("HAUNTED_CAPTURE") == "offers" or OS.get_environment("HAUNTED_CAPTURE") == "boards" or OS.get_environment("HAUNTED_CAPTURE") == "smg" or OS.get_environment("HAUNTED_CAPTURE") == "finale" or OS.get_environment("HAUNTED_CAPTURE") == "testing" or OS.get_environment("HAUNTED_CAPTURE") == "batch1" or OS.get_environment("HAUNTED_CAPTURE") == "batch2" or OS.get_environment("HAUNTED_CAPTURE") == "warden" or OS.get_environment("HAUNTED_CAPTURE") == "holds" or OS.get_environment("HAUNTED_CAPTURE") == "survivor" or OS.get_environment("HAUNTED_CAPTURE") == "survivor_motion" or OS.get_environment("HAUNTED_CAPTURE") == "goth" or OS.get_environment("HAUNTED_CAPTURE") == "combined" or OS.get_environment("HAUNTED_CAPTURE") == "sky":
		call_deferred("_play_solo")

func _process(delta: float) -> void:
	_clock += delta
	if _title != null and _screen == "title":
		# Keep the lockup in the sky. The roof railing begins near y=100, so the
		# bob stays small and the subtitle sits just above that rail.
		var bob := sin(_clock * 1.3) * 2.0
		if _banner != null:
			_banner.position.y = 10.0 + bob
		if _kicker != null:
			_kicker.position.y = 18.0 + bob
		_title.position.y = 36.0 + bob
		if _subtitle != null:
			_subtitle.position.y = 102.0 + bob
		if _divider != null:
			_divider.position.y = 140.0 + bob
		if _glow != null:
			_glow.position.y = 18.0 + bob
	if _capture:
		return
	var session: CoopSession = Net.session
	if session != null and session.phase == CoopSession.PHASE_PLAYING and not _launching:
		_launching = true
		get_tree().call_deferred("change_scene_to_file", Net.BATTLE_SCENE)
		return
	if _screen == "join" and session != null:
		if session.phase == CoopSession.PHASE_LOBBY:
			_show_client_lobby()
		elif session.phase == CoopSession.PHASE_IDLE and session.notice != "":
			_set_join_status(session.notice)
	if _screen == "host" or _screen == "client":
		_sync_roster()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "UILayer"
	add_child(layer)
	_ui = Control.new()
	_ui.name = "UI"
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var vignette := ColorRect.new()
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.039, 0.027, 0.063, 0.10)
	_ui.add_child(vignette)
	_glow = LanternGlow.new()
	_glow.position = Vector2(40, 18)
	_glow.size = Vector2(700, 120)
	_ui.add_child(_glow)
	_banner = TitleBanner.new()
	_banner.position = Vector2(28, 10)
	_banner.size = Vector2(680, 122)
	_ui.add_child(_banner)
	_kicker = UiKit.label("A MOONLIT HILL DEFENSE", 16, Color("F0C975"))
	_kicker.position = Vector2(28, 18)
	_kicker.size = Vector2(680, 20)
	_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kicker.add_theme_constant_override("outline_size", 6)
	_kicker.add_theme_color_override("font_outline_color", Color("120E18"))
	_ui.add_child(_kicker)
	_title = _title_label("HAUNTED SHOOTER")
	_title.position = Vector2(28, 36)
	_title.size = Vector2(680, 64)
	_ui.add_child(_title)
	var stage := Net.current_stage()
	var subtitle_text := stage.subtitle if stage != null else "Hold the rooftop."
	_subtitle = UiKit.label(subtitle_text.to_upper(), 20, Color("F5E9D3"))
	_subtitle.position = Vector2(28, 102)
	_subtitle.size = Vector2(680, 26)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_constant_override("outline_size", 6)
	_subtitle.add_theme_color_override("font_outline_color", Color("120E18"))
	_subtitle.add_theme_constant_override("shadow_offset_x", 0)
	_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_subtitle)
	_divider = BrassDivider.new()
	_divider.position = Vector2(36, 140)
	_divider.size = Vector2(700, 14)
	_divider.visible = false
	_ui.add_child(_divider)
	_best_plaque = PanelContainer.new()
	_best_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plaque_style := StyleBoxFlat.new()
	plaque_style.bg_color = Color("18121E")
	plaque_style.border_color = Color("F0C975")
	plaque_style.set_border_width_all(3)
	plaque_style.set_corner_radius_all(22)
	plaque_style.content_margin_left = 18
	plaque_style.content_margin_right = 18
	plaque_style.content_margin_top = 8
	plaque_style.content_margin_bottom = 8
	plaque_style.shadow_size = 8
	plaque_style.shadow_color = Color(0, 0, 0, 0.4)
	plaque_style.shadow_offset = Vector2(0, 4)
	_best_plaque.add_theme_stylebox_override("panel", plaque_style)
	_best_plaque.position = Vector2(48, 1004)
	_best_plaque.visible = false
	_ui.add_child(_best_plaque)
	_best_wave = UiKit.label("", 26, Color("F5E9D3"))
	_best_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_best_plaque.add_child(_best_wave)
	_notice = UiKit.label("", 24, Color("F0C975"))
	_notice.position = Vector2(200, 176)
	_notice.size = Vector2(1520, 64)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.visible = false
	_ui.add_child(_notice)
	_panel = UiKit.panel()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_panel)
	UiKit.decorate_gothic_panel(_panel)
	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(_body)
	_testing_toast = preload("res://scripts/view/testing_toast.gd").new()
	_testing_toast.name = "TestingToast"
	_ui.add_child(_testing_toast)

func _unhandled_input(event: InputEvent) -> void:
	if _capture:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F3:
		_toggle_testing()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F4:
		get_tree().change_scene_to_file("res://scenes/firing_gallery.tscn")
		get_viewport().set_input_as_handled()
		return
	if _screen == "stages":
		if event.is_action_pressed("ui_cancel"):
			_show_title()
			get_viewport().set_input_as_handled()
			return
		var stage_pad := event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
		if stage_pad and get_viewport().gui_get_focus_owner() == null and _stage_box != null:
			var stage_button := _first_button(_stage_box)
			if stage_button != null:
				stage_button.grab_focus()
				get_viewport().set_input_as_handled()
		return
	if _screen == "weapons":
		if event.is_action_pressed("ui_cancel"):
			_show_title()
			get_viewport().set_input_as_handled()
			return
		var pad := event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
		if pad and get_viewport().gui_get_focus_owner() == null and _codex != null:
			_codex.call("focus_current")
			get_viewport().set_input_as_handled()
		return
	if _screen == "ledger":
		if event.is_action_pressed("ui_cancel"):
			_show_title()
			get_viewport().set_input_as_handled()
			return
		return
	if _screen == "progression":
		if event.is_action_pressed("ui_cancel"):
			_show_title()
			get_viewport().set_input_as_handled()
			return
		return
	var navigating := event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
	if navigating and get_viewport().gui_get_focus_owner() == null:
		var button := _first_button(_body)
		if button != null:
			button.grab_focus()
			get_viewport().set_input_as_handled()


func _sync_best_wave() -> void:
	if _best_wave == null:
		return
	var best := MatchRecords.load_best()
	var wave := int(best["wave"])
	var show := _screen == "title" and wave > 0
	_best_wave.visible = show
	if _best_plaque != null:
		_best_plaque.visible = show
	if wave > 0:
		_best_wave.text = "★ Best wave %d" % wave
		if _best_plaque != null:
			_best_plaque.reset_size()


func _set_title_chrome(on: bool) -> void:
	_title.visible = on
	_subtitle.visible = on
	if _kicker != null:
		_kicker.visible = on
	if _banner != null:
		_banner.visible = on
	if _divider != null:
		_divider.visible = false
	if _glow != null:
		_glow.visible = on


func _show_title() -> void:
	_screen = "title"
	_set_title_chrome(true)
	_sync_best_wave()
	_panel.visible = true
	if _codex != null:
		_codex.visible = false
	if _ledger != null:
		_ledger.visible = false
	_hide_stage_box()
	if _progression != null:
		_progression.visible = false
	_notice.visible = _notice_text != ""
	_notice.text = _notice_text
	_refresh_stage_copy()
	_refresh_menu_defender()
	var play := UiKit.primary_button("Play Solo", _play_solo, 440, 72)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var defender := UiKit.button(_defender_caption(), _cycle_solo_skin, 440, 52)
	defender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defender.name = "DefenderCycle"
	var coop := _pair_row(
		UiKit.button("Host Co-op", _open_host, 200, 56),
		UiKit.button("Join Co-op", _show_join, 200, 56)
	)
	var stages := UiKit.button("Stage Select", _show_stages, 440, 52)
	stages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var watch := UiKit.button("Night Watch", _show_progression, 440, 52)
	watch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ledger := UiKit.button("Estate Ledger", _show_ledger, 440, 52)
	ledger.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var utils := _pair_row(
		UiKit.utility_button("Weapons", _show_weapons, 200, 48),
		UiKit.utility_button("Settings", _show_settings, 200, 48)
	)
	var quit := UiKit.ghost_button("Quit", _quit_game, 160, 44, true)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fill([play, defender, coop, stages, watch, ledger, utils, quit])
	_play_title_entrance()


func _pair_row(left: Button, right: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(right)
	return row


func _show_weapons() -> void:
	_screen = "weapons"
	_set_title_chrome(false)
	_sync_best_wave()
	_notice.visible = false
	_panel.visible = false
	if _codex == null:
		_codex = preload("res://scripts/view/weapons_codex.gd").new()
		_codex.back_pressed.connect(_show_title)
		_ui.add_child(_codex)
	_hide_stage_box()
	_codex.visible = true
	_codex.call("open", _db)
	if _ledger != null:
		_ledger.visible = false
	if _progression != null:
		_progression.visible = false
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null:
		focus.release_focus()


func _show_ledger() -> void:
	_screen = "ledger"
	_set_title_chrome(false)
	_sync_best_wave()
	_notice.visible = false
	_panel.visible = false
	if _codex != null:
		_codex.visible = false
	if _progression != null:
		_progression.visible = false
	_hide_stage_box()
	if _ledger == null:
		_ledger = preload("res://scripts/view/meta_ledger.gd").new()
		_ledger.back_pressed.connect(_show_title)
		_ui.add_child(_ledger)
		_ledger_sfx = preload("res://scripts/view/sfx_player.gd").new()
		_ledger_sfx.name = "LedgerSFX"
		add_child(_ledger_sfx)
		_ledger_sfx.setup()
		_ledger.call("bind_sfx", _ledger_sfx)
	_ledger.visible = true
	_ledger.call("open")
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and focus != _ledger:
		focus.release_focus()

func _toggle_testing() -> void:
	Net.set_testing(not Net.testing)
	if _testing_toast != null:
		_testing_toast.call("flash", Net.testing)
	preload("res://scripts/view/settings_form.gd").sync_testing(self)


func _show_settings() -> void:
	_screen = "settings"
	_set_title_chrome(false)
	_sync_best_wave()
	_panel.visible = true
	if _codex != null:
		_codex.visible = false
	if _ledger != null:
		_ledger.visible = false
	_notice.visible = false
	var heading := UiKit.label("Settings", 40)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var form := VBoxContainer.new()
	form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preload("res://scripts/view/settings_form.gd").populate(form, false, Net.test_speed)
	_hide_stage_box()
	_fill([heading, form, UiKit.button("Back", _show_title)])

func _open_host() -> void:
	_remember_name()
	var port := Net.last_port
	if Net.session == null or not Net.session.is_host or Net.session.phase != CoopSession.PHASE_LOBBY:
		var session := CoopSession.new()
		var err := session.host_lobby(port, Net.player_name, _db)
		if err != "":
			_notice_text = err
			_show_title()
			return
		Net.session = session
		Net.session.set_stage(Net.stage_id)
		Net.session.set_mutators(Net.mutators)
		if not Net.session.slots.is_empty():
			Net.session.slots[0]["skin"] = Net.solo_skin
			Net.session._send_roster()
	_show_host()

func _show_host() -> void:
	_screen = "host"
	_set_title_chrome(false)
	_sync_best_wave()
	_notice.visible = false
	_roster_key = ""
	_help_open = false
	var split := HBoxContainer.new()
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(360, 0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.4
	var heading := UiKit.label("Host Co-op", 34, Color("F0C975"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.add_child(heading)
	left.add_child(_field_label("Your name"))
	_name_edit = UiKit.line_edit("Your name")
	_name_edit.custom_minimum_size = Vector2(320, 52)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text = Net.player_name
	_name_edit.text_submitted.connect(func(_text: String) -> void:
		_apply_host_name()
	)
	left.add_child(_name_edit)
	left.add_child(_field_label("Port"))
	_port_edit = UiKit.line_edit("24555")
	_port_edit.custom_minimum_size = Vector2(320, 52)
	_port_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_port_edit.text = str(Net.session.port)
	_port_edit.text_submitted.connect(func(_text: String) -> void:
		_apply_port()
	)
	left.add_child(_port_edit)
	left.add_child(_ip_readout())
	_help_toggle = UiKit.ghost_button("▸ Network help", _toggle_help, 220, 40)
	_help_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_help_toggle)
	_help_box = _help_inset()
	_help_box.visible = false
	left.add_child(_help_box)
	_host_status = UiKit.label("", 20, Color("F0C975"))
	_host_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_status.custom_minimum_size = Vector2(320, 0)
	left.add_child(_host_stage_row())
	left.add_child(_blood_moon_panel(true))
	left.add_child(_host_status)
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 0.6
	var survivors := UiKit.label("Survivors (1/4)", 28, Color("F0C975"))
	survivors.name = "SurvivorCount"
	right.add_child(survivors)
	_roster_box = _survivor_grid()
	right.add_child(_roster_box)
	split.add_child(left)
	split.add_child(right)
	var ready := UiKit.button("Ready", _toggle_ready, 180, 56)
	var start := UiKit.primary_button("Start", _start_match, 220, 64)
	var back := UiKit.ghost_button("Back", _leave_lobby, 140, 48)
	var skin := UiKit.button("Cycle Defender", _cycle_lobby_skin, 200, 56)
	_hide_stage_box()
	_fill([split, skin, _action_bar(back, ready, start)])
	_sync_roster()

func _show_join() -> void:
	_screen = "join"
	_set_title_chrome(false)
	_sync_best_wave()
	_notice.visible = false
	if Net.session != null and Net.session.phase == CoopSession.PHASE_CONNECTING:
		Net.session.leave()
		Net.session = null
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 14)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	var heading := UiKit.label("Join Co-op", 36, Color("F0C975"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	var form := VBoxContainer.new()
	form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	form.add_theme_constant_override("separation", 8)
	form.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	form.custom_minimum_size = Vector2(560, 0)
	form.add_child(_field_label("Your name"))
	_name_edit = UiKit.line_edit("Your name")
	_name_edit.custom_minimum_size = Vector2(560, 56)
	_name_edit.text = Net.player_name
	form.add_child(_name_edit)
	form.add_child(_field_label("Host address"))
	_address_edit = UiKit.line_edit("192.168.1.20:24555")
	_address_edit.custom_minimum_size = Vector2(560, 56)
	_address_edit.text = Net.last_address
	form.add_child(_address_edit)
	stack.add_child(form)
	_join_status = UiKit.label("", 22, Color("F0C975"))
	_join_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_status.custom_minimum_size = Vector2(560, 28)
	_join_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_join_status)
	var connect := UiKit.primary_button("Connect", _connect, 240, 64)
	var back := UiKit.ghost_button("Back", _show_title, 140, 48)
	stack.add_child(_action_bar(back, null, connect))
	_hide_stage_box()
	_fill([stack])

func _show_client_lobby() -> void:
	_screen = "client"
	_set_title_chrome(false)
	_sync_best_wave()
	_notice.visible = false
	_roster_key = ""
	var heading := UiKit.label("Waiting for the host to start", 32, Color("F0C975"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var survivors := UiKit.label("Survivors (1/4)", 26, Color("F5E9D3"))
	survivors.name = "SurvivorCount"
	survivors.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roster_box = _survivor_grid()
	_host_status = UiKit.label("The host starts the match. Mark ready when you are.", 20, Color("A89BB3"))
	_host_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ready := UiKit.primary_button("Ready", _toggle_ready, 240, 64)
	var back := UiKit.ghost_button("Back", _leave_lobby, 140, 48)
	_hide_stage_box()
	_fill([
		heading,
		_client_stage_label(),
		_blood_moon_panel(false),
		survivors,
		_roster_box,
		_host_status,
		_action_bar(back, UiKit.button("Cycle Defender", _cycle_lobby_skin, 200, 56), ready),
	])
	_sync_roster()

func _field_label(text: String) -> Label:
	var node := UiKit.label(text, 18, Color("A89BB3"))
	node.add_theme_constant_override("shadow_offset_x", 0)
	node.add_theme_constant_override("shadow_offset_y", 1)
	return node

func _ip_readout() -> Control:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("120E18")
	style.border_color = Color("8C7250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var ip := UiKit.label(_primary_address(), 20, Color("F5E9D3"))
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(ip)
	_copy_button = UiKit.utility_button("Copy", _copy_address, 92, 40)
	row.add_child(_copy_button)
	return box

func _help_inset() -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("120E18")
	style.border_color = Color("8C7250")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", style)
	var hint := UiKit.label(_forward_hint(), 16, Color("A89BB3"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(320, 0)
	box.add_child(hint)
	return box

func _toggle_help() -> void:
	_help_open = not _help_open
	if _help_box != null:
		_help_box.visible = _help_open
	if _help_toggle != null:
		_help_toggle.text = "▾ Network help" if _help_open else "▸ Network help"
	_place_panel()

func _primary_address() -> String:
	var port := Net.session.port if Net.session != null else Net.last_port
	var addresses := CoopSession.local_ipv4()
	var ip := addresses[0] if not addresses.is_empty() else "127.0.0.1"
	return "%s:%d" % [ip, port]

func _copy_address() -> void:
	DisplayServer.clipboard_set(_primary_address())
	if _copy_button == null:
		return
	_copy_button.text = "Copied ✓"
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void:
		if is_instance_valid(_copy_button):
			_copy_button.text = "Copy"
	)

func _survivor_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return grid

func _action_bar(back: Button, mid: Button, cta: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	if back != null:
		row.add_child(back)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	if mid != null:
		row.add_child(mid)
	if cta != null:
		row.add_child(cta)
	return row

func _quit_game() -> void:
	get_tree().quit()

func _defender_caption() -> String:
	return "Defender  ·  %s" % _skin_name(Net.solo_skin)


func _skin_name(index: int) -> String:
	var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
	if catalog == null:
		return "Pistol Guard"
	return catalog.display_name_at(index)


func _cycle_solo_skin() -> void:
	var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
	var count := catalog.skin_count() if catalog != null else 6
	Net.solo_skin = posmod(Net.solo_skin + 1, maxi(count, 1))
	Net.save_settings()
	_show_title()


func _cycle_lobby_skin() -> void:
	if Net.session == null:
		return
	Net.session.cycle_skin(1)
	_roster_key = ""
	_sync_roster()


func _play_solo() -> void:
	_remember_name()
	_notice_text = ""
	if Net.session != null:
		Net.session.leave()
		Net.session = null
	Net.extras.clear()
	Net.run_mode = "classic"
	Net.challenge_card = {}
	_launching = true
	get_tree().change_scene_to_file(Net.BATTLE_SCENE)


func _show_progression() -> void:
	_screen = "progression"
	_set_title_chrome(false)
	_notice.visible = false
	_panel.visible = false
	if _codex != null:
		_codex.visible = false
	if _ledger != null:
		_ledger.visible = false
	_hide_stage_box()
	if _progression == null:
		_progression = preload("res://scripts/view/progression_hub.gd").new()
		_progression.back_pressed.connect(_show_title)
		_progression.play_endless.connect(_play_endless)
		_progression.play_daily.connect(_play_daily)
		_progression.play_weekly.connect(_play_weekly)
		_ui.add_child(_progression)
	_progression.visible = true
	_progression.call("open")


func _play_endless() -> void:
	Net.run_mode = EndlessMode.MODE
	Net.challenge_card = {}
	_launch_mode_run()


func _play_daily() -> void:
	Net.run_mode = ChallengeRuns.DAILY
	Net.challenge_card = ChallengeRuns.daily_card()
	_launch_mode_run()


func _play_weekly() -> void:
	Net.run_mode = ChallengeRuns.WEEKLY
	Net.challenge_card = ChallengeRuns.weekly_card()
	_launch_mode_run()


func _launch_mode_run() -> void:
	_remember_name()
	_notice_text = ""
	if Net.session != null:
		Net.session.leave()
		Net.session = null
	Net.extras.clear()
	_launching = true
	get_tree().change_scene_to_file(Net.BATTLE_SCENE)

func _connect() -> void:
	_remember_name()
	var parsed := CoopSession.parse_address(_address_edit.text if _address_edit != null else "")
	if not bool(parsed.get("ok", false)):
		_set_join_status("Enter an address like 192.168.1.20:24555.")
		return
	var host := str(parsed["host"])
	var port := int(parsed["port"])
	Net.last_address = "%s:%d" % [host, port]
	Net.last_port = port
	Net.save_settings()
	var session := CoopSession.new()
	var err := session.join_lobby(host, port, Net.player_name, _db)
	if err != "":
		_set_join_status(err)
		return
	Net.session = session
	_set_join_status("Connecting to %s…" % Net.last_address)

func _start_match() -> void:
	if Net.session == null:
		return
	_apply_host_name()
	_apply_port()
	if Net.session == null or Net.session.phase != CoopSession.PHASE_LOBBY:
		return
	var err := Net.session.start_match()
	if err != "" and _host_status != null:
		_host_status.text = err

func _toggle_ready() -> void:
	if Net.session == null:
		return
	Net.session.set_ready(not Net.session.local_ready())
	_roster_key = ""
	_sync_roster()

func _leave_lobby() -> void:
	if Net.session != null:
		Net.session.leave()
		Net.session = null
	_show_title()

func _apply_host_name() -> void:
	if _name_edit == null or Net.session == null:
		return
	Net.player_name = CoopSession.clean_name(_name_edit.text)
	Net.save_settings()
	Net.session.rename_local(Net.player_name)
	_roster_key = ""

func _apply_port() -> void:
	if _port_edit == null or Net.session == null or not Net.session.is_host:
		return
	if not _port_edit.text.is_valid_int():
		if _host_status != null:
			_host_status.text = "Use a port from 1 to 65535."
		return
	var port := int(_port_edit.text)
	if port < 1 or port > 65535:
		if _host_status != null:
			_host_status.text = "Use a port from 1 to 65535."
		return
	if port == Net.session.port:
		return
	var err := Net.session.rebind(port)
	if err != "":
		if _host_status != null:
			_host_status.text = err
		_port_edit.text = str(Net.last_port)
		return
	Net.last_port = port
	Net.save_settings()
	_roster_key = ""
	_show_host()

func _remember_name() -> void:
	if _name_edit != null:
		Net.player_name = CoopSession.clean_name(_name_edit.text)
		Net.save_settings()

func _sync_roster() -> void:
	if _roster_box == null or Net.session == null:
		return
	var key := ""
	for slot in Net.session.slots:
		key += "%s|%s|%s|%s|%s;" % [str(slot["slot"]), str(slot["name"]), "1" if slot["ready"] else "0", "1" if slot["active"] else "0", str(slot.get("skin", slot.get("coat", 0)))]
	if Net.session.notice != "":
		key += Net.session.notice
	key += "|%s" % Net.session.stage_id
	if key == _roster_key:
		return
	_roster_key = key
	for child in _roster_box.get_children():
		_roster_box.remove_child(child)
		child.queue_free()
	var filled := 0
	for slot in Net.session.slots:
		_roster_box.add_child(_slot_card(slot, filled == 0))
		filled += 1
	while filled < 4:
		_roster_box.add_child(_empty_slot())
		filled += 1
	var count := _find_named(_body, "SurvivorCount")
	if count is Label:
		(count as Label).text = "Survivors (%d/4)" % Net.session.slots.size()
	if _host_status != null and _screen == "host" and Net.session.notice != "":
		_host_status.text = Net.session.notice
	_place_panel()

func _slot_card(slot: Dictionary, host_slot: bool) -> Control:
	var coat := COAT_SWATCH[int(slot["coat"]) % 4]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(240, 118)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241C2B")
	style.border_color = coat
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var medal := CoatMedallion.new()
	medal.coat = coat
	row.add_child(medal)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_theme_constant_override("separation", 8)
	col.add_child(name_row)
	var away := "" if bool(slot["active"]) else " (away)"
	name_row.add_child(UiKit.label("%s%s" % [str(slot["name"]), away], 20, Color("F5E9D3")))
	if host_slot:
		name_row.add_child(_badge("HOST", Color("F0C975"), Color("120E18")))
	col.add_child(UiKit.label("%s  ·  %s" % [CoopSession.coat_name(int(slot["coat"])), _skin_name(int(slot.get("skin", slot["coat"])))], 16, Color("A89BB3")))
	var ready := bool(slot["ready"])
	var status := _badge("READY" if ready else "NOT READY", Color("F5E9D3"), Color("2E7D4F") if ready else Color("6E4F28"))
	col.add_child(status)
	return card

func _empty_slot() -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(240, 118)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.078, 0.059, 0.102, 0.72)
	style.border_color = Color("8C7250", 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", style)
	var label := UiKit.label("Open slot", 20, Color("A89BB3"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(label)
	return card

func _badge(text: String, fg: Color, bg: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = bg.lightened(0.15)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", style)
	pill.add_child(UiKit.label(text, 14, fg))
	return pill

func _find_named(node: Node, named: String) -> Node:
	if node.name == named:
		return node
	for child in node.get_children():
		var found := _find_named(child, named)
		if found != null:
			return found
	return null

func _address_block() -> String:
	var port := Net.session.port if Net.session != null else Net.last_port
	var lines: PackedStringArray = PackedStringArray()
	for address in CoopSession.local_ipv4():
		lines.append("%s:%d" % [address, port])
	lines.append("127.0.0.1:%d" % port)
	return "Your address\n" + "\n".join(lines)

func _forward_hint() -> String:
	var port := Net.session.port if Net.session != null else Net.last_port
	return "Friends on your network use one of these addresses. Over the internet, forward UDP %d on your router, or use a VPN such as Tailscale or ZeroTier. There is no public matchmaking." % port

func _set_join_status(text: String) -> void:
	if _join_status != null:
		_join_status.text = text

func _show_stages() -> void:
	_screen = "stages"
	_set_title_chrome(false)
	_sync_best_wave()
	_notice.visible = false
	_panel.visible = false
	if _codex != null:
		_codex.visible = false
	if _ledger != null:
		_ledger.visible = false
	if _progression != null:
		_progression.visible = false
	_build_stage_box(true)


func _pick_stage(stage_id: String) -> void:
	Net.set_stage(stage_id)
	_refresh_stage_copy()
	_rebuild_backdrop()
	if _screen == "stages":
		_build_stage_box(true)
	elif _screen == "host":
		_show_host()


func _refresh_stage_copy() -> void:
	var stage := Net.current_stage()
	if _subtitle != null and stage != null:
		_subtitle.text = str(stage.subtitle).to_upper()


func _rebuild_backdrop() -> void:
	if _backdrop != null:
		_backdrop.queue_free()
	_backdrop = preload("res://scripts/view/menu_backdrop.gd").new()
	_backdrop.name = "Backdrop"
	_backdrop.build(_db.config)
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_refresh_menu_defender()


func _hide_stage_box() -> void:
	if _stage_box != null:
		_stage_box.visible = false


func _build_stage_box(interactive: bool) -> void:
	if _stage_box != null:
		_stage_box.queue_free()
		_stage_box = null
	_stage_box = Control.new()
	_stage_box.name = "StageSelect"
	_stage_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_stage_box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 28)
	var stage_count := StageCatalog.all().size()
	var card_w := 700.0 if stage_count <= 2 else (520.0 if stage_count == 3 else 430.0)
	var gap := 28.0 if stage_count <= 2 else (22.0 if stage_count == 3 else 16.0)
	var row_w := card_w * float(stage_count) + gap * float(maxi(stage_count - 1, 0))
	var card_h := 400.0 if stage_count > 2 else 340.0
	row.add_theme_constant_override("separation", int(gap))
	row.position = Vector2((1920.0 - row_w) * 0.5, 156.0)
	row.size = Vector2(row_w, card_h)
	_stage_box.add_child(row)
	var current := Net.current_stage()
	for stage in StageCatalog.all():
		row.add_child(_stage_card(stage, current != null and str(stage.id) == str(current.id), interactive, card_w))
	var moon := _blood_moon_panel(interactive)
	var moon_w := minf(maxi(row_w, 1480.0), 1680.0)
	moon.position = Vector2((1920.0 - moon_w) * 0.5, 156.0 + card_h + 16.0)
	moon.custom_minimum_size = Vector2(moon_w, 248)
	moon.size = Vector2(moon_w, 256)
	_stage_box.add_child(moon)
	if interactive:
		var back := UiKit.ghost_button("Back", _show_title, 180, 48)
		back.position = Vector2(870, 980)
		_stage_box.add_child(back)
		back.grab_focus()
		_wire_stage_focus()
	_stage_box.visible = true


func _stage_card(stage: StageData, selected: bool, interactive: bool, card_w: float = 700.0) -> Control:
	var compact := card_w < 640.0
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(card_w, 400.0 if compact else 340.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.094, 0.071, 0.118, 0.94)
	style.border_color = Color("F0C975") if selected else Color("C89B54")
	style.set_border_width_all(4 if selected else 3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 20 if compact else 28
	style.content_margin_right = 20 if compact else 28
	style.content_margin_top = 18 if compact else 24
	style.content_margin_bottom = 18 if compact else 24
	style.shadow_size = 12
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_offset = Vector2(0, 6)
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8 if compact else 10)
	card.add_child(box)
	var kicker := UiKit.label(stage.card_kicker, 20 if compact else 22, Color("F0C975"))
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kicker)
	var preview := TextureRect.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.custom_minimum_size = Vector2(card_w - 48.0, 92.0 if compact else 0.0)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if compact and stage.structure_texture != "":
		preview.texture = load(stage.structure_texture) as Texture2D
		box.add_child(preview)
	var name := UiKit.label(stage.display_name, 26 if compact else 34, Color("F5E9D3"))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name)
	var flavor := UiKit.label(stage.flavor, 18 if compact else 22, Color("D4C8DC"))
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor.custom_minimum_size = Vector2(card_w - 56.0, 84.0 if compact else 72.0)
	box.add_child(flavor)
	var state := "Selected" if selected else ("Choose this stage" if interactive else "Host picks the stage")
	var state_label := UiKit.label(state, 18 if compact else 20, Color("F0C975") if selected else Color("A89BB3"))
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(state_label)
	if interactive:
		var caption := "Choose this stage" if compact else ("Choose %s" % stage.display_name)
		var pick: Button
		var btn_w := card_w - 56.0
		if selected:
			pick = UiKit.button(caption, _pick_stage.bind(str(stage.id)), btn_w, 52 if compact else 56)
		else:
			pick = UiKit.primary_button(caption, _pick_stage.bind(str(stage.id)), btn_w, 52 if compact else 56)
		box.add_child(pick)
	return card


func _host_stage_row() -> Control:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	var stage := Net.current_stage()
	var label := UiKit.label("Stage  ·  %s" % (stage.display_name if stage != null else "Northgate Mansion"), 18, Color("A89BB3"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(320, 0)
	box.add_child(label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var current_id := str(stage.id) if stage != null else "northgate"
	for entry in StageCatalog.all():
		var id := str(entry.id)
		var caption := str(entry.card_kicker) if str(entry.card_kicker) != "" else id
		var pick: Button
		var stage_n := StageCatalog.all().size()
		var btn_w := 150.0 if stage_n <= 2 else (108.0 if stage_n == 3 else 86.0)
		if id == current_id:
			pick = UiKit.primary_button(caption, _pick_stage.bind(id), btn_w, 44)
		else:
			pick = UiKit.button(caption, _pick_stage.bind(id), btn_w, 44)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pick)
	box.add_child(row)
	return box


func _blood_moon_panel(interactive: bool) -> Control:
	var panel = preload("res://scripts/view/blood_moon_panel.gd").new()
	panel.name = "BloodMoonPanel"
	panel.build(interactive, Net.current_mutators())
	if interactive:
		panel.selection_changed.connect(func(ids: Array) -> void:
			Net.set_mutators(ids)
		)
	_blood_moon = panel
	return panel


func _client_stage_label() -> Label:
	var stage := Net.current_stage()
	var text := "Stage  ·  %s" % (stage.display_name if stage != null else "Northgate Mansion")
	var label := UiKit.label(text, 20, Color("F0C975"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(440, 0)
	return label


func _wire_stage_focus() -> void:
	if _stage_box == null:
		return
	var buttons := _all_buttons(_stage_box)
	if buttons.is_empty():
		return
	for button in buttons:
		var left := _neighbor(buttons, button, Vector2.LEFT)
		var right := _neighbor(buttons, button, Vector2.RIGHT)
		var up := _neighbor(buttons, button, Vector2.UP)
		var down := _neighbor(buttons, button, Vector2.DOWN)
		button.focus_neighbor_left = button.get_path_to(left)
		button.focus_neighbor_right = button.get_path_to(right)
		button.focus_neighbor_top = button.get_path_to(up)
		button.focus_neighbor_bottom = button.get_path_to(down)


func _fill(nodes: Array) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	for node in nodes:
		_body.add_child(node)
	_wire_button_focus()
	_place_panel()
	call_deferred("_wire_button_focus")


func _wire_button_focus() -> void:
	var buttons := _all_buttons(_body)
	if buttons.is_empty():
		return
	for button in buttons:
		var left := _neighbor(buttons, button, Vector2.LEFT)
		var right := _neighbor(buttons, button, Vector2.RIGHT)
		var up := _neighbor(buttons, button, Vector2.UP)
		var down := _neighbor(buttons, button, Vector2.DOWN)
		button.focus_neighbor_left = button.get_path_to(left)
		button.focus_neighbor_right = button.get_path_to(right)
		button.focus_neighbor_top = button.get_path_to(up)
		button.focus_neighbor_bottom = button.get_path_to(down)


func _neighbor(buttons: Array[Button], from: Button, dir: Vector2) -> Button:
	var origin := from.get_global_rect().get_center()
	if from.size.x < 2.0:
		origin = from.position + from.custom_minimum_size * 0.5
	var best: Button = from
	var best_score := INF
	for other in buttons:
		if other == from:
			continue
		var point := other.get_global_rect().get_center()
		if other.size.x < 2.0:
			point = other.position + other.custom_minimum_size * 0.5
		var delta := point - origin
		var along := delta.dot(dir)
		if along <= 8.0:
			continue
		var side := absf(delta.dot(Vector2(-dir.y, dir.x)))
		var score := along + side * 2.4
		if score < best_score:
			best_score = score
			best = other
	if best != from:
		return best
	# Wrap so a row or column never dead-ends.
	var wrap: Button = from
	var wrap_score := INF
	for other in buttons:
		if other == from:
			continue
		var point := other.get_global_rect().get_center()
		var delta := point - origin
		var along := -delta.dot(dir)
		if along <= 8.0:
			continue
		var side := absf(delta.dot(Vector2(-dir.y, dir.x)))
		var score := along + side * 2.4
		if score < wrap_score:
			wrap_score = score
			wrap = other
	return wrap


func _all_buttons(node: Node) -> Array[Button]:
	var out: Array[Button] = []
	_collect_buttons(node, out)
	return out


func _collect_buttons(node: Node, out: Array[Button]) -> void:
	if node is Button:
		out.append(node)
	for child in node.get_children():
		_collect_buttons(child, out)


func _first_button(node: Node) -> Button:
	if node is Button:
		return node
	for child in node.get_children():
		var found := _first_button(child)
		if found != null:
			return found
	return null

func _war_room() -> bool:
	return _screen == "host" or _screen == "join" or _screen == "client"

func _place_panel() -> void:
	var min_size := _panel.get_combined_minimum_size()
	if _war_room():
		var width := clampf(maxf(min_size.x, 1000.0), 1000.0, 1120.0)
		var height := clampf(maxf(min_size.y, 560.0), 560.0, 820.0)
		if _screen == "host" or _screen == "client":
			width = clampf(maxf(min_size.x, 1180.0), 1180.0, 1480.0)
			height = clampf(maxf(min_size.y, 720.0), 720.0, 980.0)
		_panel.position = Vector2((1920.0 - width) * 0.5, (1080.0 - height) * 0.5)
		_panel.size = Vector2(width, height)
		return
	var dock_width := clampf(maxf(min_size.x, 512.0), 512.0, 680.0)
	var dock_height := maxf(min_size.y, 80.0)
	var x := 1920.0 - 72.0 - dock_width
	var top := 168.0 if _title.visible else 28.0
	var y := (1080.0 - dock_height) * 0.5
	var limit := 1080.0 - 36.0 - dock_height
	y = clampf(y, top, maxf(top, limit))
	_panel.position = Vector2(x, y)
	_panel.size = Vector2(dock_width, dock_height)

func _title_label(text: String) -> Label:
	var node := UiKit.label(text, 52, Color("FFE7A3"))
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 1.15
	node.add_theme_font_override("font", face)
	node.add_theme_constant_override("outline_size", 14)
	node.add_theme_color_override("font_outline_color", Color("120E18"))
	node.add_theme_constant_override("shadow_offset_x", 0)
	node.add_theme_constant_override("shadow_offset_y", 6)
	node.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.04, 0.82))
	return node


func _refresh_menu_defender() -> void:
	if _backdrop != null and _backdrop.has_method("refresh_defender"):
		_backdrop.call("refresh_defender", Net.solo_skin)


func _play_title_entrance() -> void:
	if _entered or _capture or OS.get_environment("HAUNTED_CAPTURE") != "":
		_entered = true
		return
	if DisplayServer.get_name() == "headless":
		_entered = true
		return
	_entered = true
	var buttons := _all_buttons(_body)
	var delay := 0.0
	for button in buttons:
		button.modulate.a = 0.0
		var tween := button.create_tween()
		tween.tween_interval(delay)
		tween.tween_property(button, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		delay += 0.035
	if _title != null:
		_title.modulate.a = 0.0
		var title_tween := _title.create_tween()
		title_tween.tween_property(_title, "modulate:a", 1.0, 0.22)

func find_button(text: String) -> Button:
	return _find_button(self, text)

func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node
	for child in node.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null

func controls_block_clicks() -> bool:
	if _ui == null or _ui.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return true
	return _buttons_eat_input(self)

func _buttons_eat_input(node: Node) -> bool:
	if node is Button and (node as Button).mouse_filter != Control.MOUSE_FILTER_STOP:
		return true
	for child in node.get_children():
		if _buttons_eat_input(child):
			return true
	return false

func _tour_meta() -> void:
	_frame_window()
	await _frames(8)
	MetaProgression.store_path = "user://meta_profile_capture.json"
	var profile := MetaProgression.default_profile()
	profile["account_xp"] = 210
	profile["gold"] = 186
	profile["upgrades"] = {
		"foundations": 2,
		"powder": 1,
		"loader": 1,
		"tithe": 0,
		"lantern": 1,
		"coffers": 2,
	}
	MetaProgression.save_profile(profile)
	_show_ledger()
	await _frames(8)
	await _shot_artifact("meta_upgrades_screen")
	print("META_CAPTURE_DONE")
	get_tree().quit(0)


func _tour_blood_moon() -> void:
	_frame_window()
	await _frames(10)
	Net.set_mutators(["crimson_tide", "endless_fog", "iron_harvest"])
	_show_stages()
	await _frames(6)
	await _shot_artifact("blood_moon_stage_select")
	_show_title()
	Net.player_name = "Host"
	_open_host()
	await _frames(6)
	_place_panel()
	await _shot_artifact("blood_moon_lobby")
	print("BLOOD_MOON_CAPTURE_DONE")
	get_tree().quit(0)


func _tour_stages() -> void:
	_frame_window()
	await _frames(10)
	_show_stages()
	await _frames(4)
	await _shot_artifact("stage_select")
	_pick_stage("orchard")
	_show_title()
	await _frames(6)
	await _shot_artifact("stage_select_orchard_title")
	print("STAGE_SELECT_CAPTURE_DONE")
	get_tree().quit(0)


func _shot_artifact(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "/opt/cursor/artifacts/%s.png" % name
	var err := image.save_png(path)
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err)


func _tour_best() -> void:
	_frame_window()
	await _frames(8)
	_show_title()
	_place_panel()
	await _shot("title_best")
	var best := MatchRecords.load_best()
	print("BEST_CAPTURE_DONE wave=", int(best["wave"]))
	get_tree().quit(0)


func _tour_tesla() -> void:
	_frame_window()
	await _frames(8)
	_show_weapons()
	await _frames(3)
	_codex.call("select_weapon", "tesla")
	await _frames(3)
	await _shot("weapons_tesla")
	print("TESLA_MENU_CAPTURE_DONE")
	get_tree().quit(0)


func _tour_weapons() -> void:
	_frame_window()
	await _frames(8)
	_show_weapons()
	await _frames(3)
	await _shot("weapons_stats")
	_codex.call("select_weapon", "smg")
	await _frames(2)
	await _shot("weapons_upgrades")
	_codex.call("select_weapon", "rifle")
	await _frames(2)
	await _shot("weapons_rifle")
	print("WEAPONS_CAPTURE_DONE")
	get_tree().quit(0)


func _tour() -> void:
	_frame_window()
	await _frames(10)
	_place_panel()
	await _shot("menu_main")
	_show_settings()
	await _frames(2)
	_place_panel()
	await _shot("menu_settings")
	Net.player_name = "Ada"
	_show_join()
	await _frames(2)
	_place_panel()
	await _shot("menu_join")
	_name_edit = null
	_screen = "title"
	Net.player_name = "Host"
	_open_host()
	if Net.session == null:
		print("capture host failed")
		get_tree().quit(1)
		return
	var ada := CoopSession.new()
	var bo := CoopSession.new()
	var port := Net.session.port
	ada.join_lobby("127.0.0.1", port, "Ada", _db)
	bo.join_lobby("127.0.0.1", port, "Bo", _db)
	Net.extras = [ada, bo]
	var spins := 0
	while spins < 180 and Net.session.slots.size() < 3:
		await get_tree().process_frame
		spins += 1
	ada.set_ready(true)
	await _frames(8)
	_roster_key = ""
	_sync_roster()
	_place_panel()
	await _shot("menu_lobby")
	print("lobby slots ", Net.session.slots.size(), " after ", spins)
	if Net.session.slots.size() < 3:
		get_tree().quit(1)
		return
	Net.capture_coop = true
	var err := Net.session.start_match(11)
	print("capture start ", err)
	get_tree().change_scene_to_file(Net.BATTLE_SCENE)

func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame

func _frame_window() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i(0, 0)

func _shot(name: String) -> void:
	_place_panel()
	await get_tree().process_frame
	_place_panel()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://docs/screenshots/%s.png" % name
	var err := image.save_png(ProjectSettings.globalize_path(path))
	print("shot ", name, " ", image.get_width(), "x", image.get_height(), " err=", err)
