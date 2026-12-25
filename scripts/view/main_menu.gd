extends Node

## Title, settings, and the private lobby. The full-screen UI root ignores the
## mouse so a backdrop cannot swallow clicks meant for the buttons.

const COAT_SWATCH: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]

var _db: ContentDB
var _ui: Control
var _title: Label
var _subtitle: Label
var _best_wave: Label
var _notice: Label
var _panel: PanelContainer
var _body: VBoxContainer
var _screen := "title"
var _notice_text := ""
var _launching := false
var _capture := false
var _clock := 0.0
var _roster_key := ""
var _roster_box: VBoxContainer
var _host_status: Label
var _join_status: Label
var _port_edit: LineEdit
var _address_edit: LineEdit
var _name_edit: LineEdit
var _codex: Control
var _testing_toast: Label
var _backdrop: Node2D
var _stage_box: Control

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
	elif OS.get_environment("HAUNTED_CAPTURE") == "cemetery":
		Net.set_stage("cemetery")
		call_deferred("_play_solo")
	elif OS.get_environment("HAUNTED_CAPTURE") == "1" or OS.get_environment("HAUNTED_CAPTURE") == "late" or OS.get_environment("HAUNTED_CAPTURE") == "pace" or OS.get_environment("HAUNTED_CAPTURE") == "ui" or OS.get_environment("HAUNTED_CAPTURE") == "armory" or OS.get_environment("HAUNTED_CAPTURE") == "abilities" or OS.get_environment("HAUNTED_CAPTURE") == "accuracy" or OS.get_environment("HAUNTED_CAPTURE") == "survivors" or OS.get_environment("HAUNTED_CAPTURE") == "stats" or OS.get_environment("HAUNTED_CAPTURE") == "loadout" or OS.get_environment("HAUNTED_CAPTURE") == "cards" or OS.get_environment("HAUNTED_CAPTURE") == "tesla" or OS.get_environment("HAUNTED_CAPTURE") == "offers" or OS.get_environment("HAUNTED_CAPTURE") == "boards" or OS.get_environment("HAUNTED_CAPTURE") == "smg" or OS.get_environment("HAUNTED_CAPTURE") == "finale" or OS.get_environment("HAUNTED_CAPTURE") == "testing" or OS.get_environment("HAUNTED_CAPTURE") == "batch1" or OS.get_environment("HAUNTED_CAPTURE") == "batch2" or OS.get_environment("HAUNTED_CAPTURE") == "warden" or OS.get_environment("HAUNTED_CAPTURE") == "holds" or OS.get_environment("HAUNTED_CAPTURE") == "survivor" or OS.get_environment("HAUNTED_CAPTURE") == "survivor_motion" or OS.get_environment("HAUNTED_CAPTURE") == "goth" or OS.get_environment("HAUNTED_CAPTURE") == "combined" or OS.get_environment("HAUNTED_CAPTURE") == "sky":
		call_deferred("_play_solo")

func _process(delta: float) -> void:
	_clock += delta
	if _title != null and _screen == "title":
		# The title's ink starts well below the label origin, and the roof
		# railing begins near y=100. The bob stays small so the title outline
		# never crosses y=0 and the subtitle stays in the sky above the rail.
		var bob := sin(_clock * 1.3) * 2.5
		_title.position.y = -18.0 + bob
		if _subtitle != null:
			_subtitle.position.y = 62.0 + bob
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
	_title = _title_label("Haunted Shooter")
	_title.position = Vector2(160, -18)
	_title.size = Vector2(1600, 96)
	_ui.add_child(_title)
	_subtitle = UiKit.label(Net.current_stage().subtitle, 28, Color("FFF6E0"))
	_subtitle.position = Vector2(160, 62)
	_subtitle.size = Vector2(1600, 48)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_constant_override("outline_size", 6)
	_subtitle.add_theme_color_override("font_outline_color", Color(0.04, 0.012, 0.03, 0.96))
	_subtitle.add_theme_constant_override("shadow_offset_x", 0)
	_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_subtitle)
	_best_wave = UiKit.label("", 38, Color("FFF6E0"))
	_best_wave.position = Vector2(160, 968)
	_best_wave.size = Vector2(1600, 64)
	_best_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_wave.add_theme_constant_override("outline_size", 10)
	_best_wave.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.02, 0.96))
	_best_wave.add_theme_constant_override("shadow_offset_x", 0)
	_best_wave.add_theme_constant_override("shadow_offset_y", 2)
	_best_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_best_wave.visible = false
	_ui.add_child(_best_wave)
	_notice = UiKit.label("", 24, Color("F0D48A"))
	_notice.position = Vector2(200, 168)
	_notice.size = Vector2(1520, 64)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.visible = false
	_ui.add_child(_notice)
	_panel = UiKit.panel()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_panel)
	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", 14)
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
	if _screen == "stages":
		if event.is_action_pressed("ui_cancel"):
			_show_title()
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
	_best_wave.visible = _screen == "title" and wave > 0
	if wave > 0:
		_best_wave.text = "Best wave %d" % wave


func _show_title() -> void:
	_screen = "title"
	_title.visible = true
	_subtitle.visible = true
	_sync_best_wave()
	_panel.visible = true
	if _codex != null:
		_codex.visible = false
	_hide_stage_box()
	_notice.visible = _notice_text != ""
	_notice.text = _notice_text
	_hide_stage_box()
	_refresh_stage_copy()
	_fill([
		UiKit.button("Play Solo", _play_solo),
		UiKit.button("Host Co-op", _open_host),
		UiKit.button("Join Co-op", _show_join),
		UiKit.button("Stage Select", _show_stages),
		UiKit.button("Settings", _show_settings),
		UiKit.button("Weapons", _show_weapons),
		UiKit.button("Quit", _quit_game),
	])


func _show_weapons() -> void:
	_screen = "weapons"
	_title.visible = false
	_subtitle.visible = false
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
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null:
		focus.release_focus()

func _toggle_testing() -> void:
	Net.set_testing(not Net.testing)
	if _testing_toast != null:
		_testing_toast.call("flash", Net.testing)
	preload("res://scripts/view/settings_form.gd").sync_testing(self)


func _show_settings() -> void:
	_screen = "settings"
	_title.visible = false
	_subtitle.visible = false
	_sync_best_wave()
	_panel.visible = true
	if _codex != null:
		_codex.visible = false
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
	_show_host()

func _show_host() -> void:
	_screen = "host"
	_title.visible = false
	_subtitle.visible = false
	_sync_best_wave()
	_notice.visible = false
	_roster_key = ""
	var heading := UiKit.label("Host a private lobby", 36)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit = UiKit.line_edit("Your name")
	_name_edit.text = Net.player_name
	_name_edit.text_submitted.connect(func(_text: String) -> void:
		_apply_host_name()
	)
	_port_edit = UiKit.line_edit("24555")
	_port_edit.text = str(Net.session.port)
	_port_edit.text_submitted.connect(func(_text: String) -> void:
		_apply_port()
	)
	var ips := UiKit.label(_address_block(), 22, Color("E7D3A1"))
	ips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ips.custom_minimum_size = Vector2(440, 0)
	var hint := UiKit.label(_forward_hint(), 20, Color("CDB892"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(440, 0)
	_roster_box = VBoxContainer.new()
	_roster_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster_box.add_theme_constant_override("separation", 8)
	_host_status = UiKit.label("", 22, Color("F0D48A"))
	_host_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_status.custom_minimum_size = Vector2(440, 0)
	var ready := UiKit.button("Ready", _toggle_ready)
	var start := UiKit.button("Start", _start_match)
	var back := UiKit.button("Back", _leave_lobby)
	_hide_stage_box()
	_fill([heading, _name_edit, _port_edit, ips, hint, _host_stage_row(), _roster_box, _host_status, ready, start, back])
	_sync_roster()

func _show_join() -> void:
	_screen = "join"
	_title.visible = false
	_subtitle.visible = false
	_sync_best_wave()
	_notice.visible = false
	if Net.session != null and Net.session.phase == CoopSession.PHASE_CONNECTING:
		Net.session.leave()
		Net.session = null
	var heading := UiKit.label("Join a private lobby", 36)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit = UiKit.line_edit("Your name")
	_name_edit.text = Net.player_name
	_address_edit = UiKit.line_edit("192.168.1.20:24555")
	_address_edit.text = Net.last_address
	_join_status = UiKit.label("", 22, Color("F0D48A"))
	_join_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_status.custom_minimum_size = Vector2(440, 0)
	var connect := UiKit.button("Connect", _connect)
	var back := UiKit.button("Back", _show_title)
	_hide_stage_box()
	_fill([heading, _name_edit, _address_edit, _join_status, connect, back])

func _show_client_lobby() -> void:
	_screen = "client"
	_title.visible = false
	_subtitle.visible = false
	_sync_best_wave()
	_notice.visible = false
	_roster_key = ""
	var heading := UiKit.label("Waiting for the host to start", 34)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.custom_minimum_size = Vector2(440, 0)
	_roster_box = VBoxContainer.new()
	_roster_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster_box.add_theme_constant_override("separation", 8)
	_host_status = UiKit.label("The host starts the match. Mark ready when you are.", 22, Color("E7D3A1"))
	_host_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_status.custom_minimum_size = Vector2(440, 0)
	_hide_stage_box()
	_fill([
		heading,
		_client_stage_label(),
		_roster_box,
		_host_status,
		UiKit.button("Ready", _toggle_ready),
		UiKit.button("Back", _leave_lobby),
	])
	_sync_roster()

func _quit_game() -> void:
	get_tree().quit()

func _play_solo() -> void:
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
		key += "%s|%s|%s|%s;" % [str(slot["slot"]), str(slot["name"]), "1" if slot["ready"] else "0", "1" if slot["active"] else "0"]
	if Net.session.notice != "":
		key += Net.session.notice
	key += "|%s" % Net.session.stage_id
	if key == _roster_key:
		return
	_roster_key = key
	for child in _roster_box.get_children():
		child.queue_free()
	for slot in Net.session.slots:
		_roster_box.add_child(_player_row(slot))
	if _host_status != null and _screen == "host" and Net.session.notice != "":
		_host_status.text = Net.session.notice
	_place_panel()

func _player_row(slot: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(22, 22)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = COAT_SWATCH[int(slot["coat"]) % 4]
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)
	var ready := "  ·  ready" if bool(slot["ready"]) else ""
	var away := "" if bool(slot["active"]) else "  (away)"
	var text := "%s  ·  %s%s%s" % [str(slot["name"]), CoopSession.coat_name(int(slot["coat"])), ready, away]
	row.add_child(UiKit.label(text, 24))
	return row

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
	_title.visible = true
	_subtitle.visible = true
	_sync_best_wave()
	_notice.visible = false
	_panel.visible = false
	if _codex != null:
		_codex.visible = false
	_refresh_stage_copy()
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
		_subtitle.text = stage.subtitle


func _rebuild_backdrop() -> void:
	if _backdrop != null:
		_backdrop.queue_free()
	_backdrop = preload("res://scripts/view/menu_backdrop.gd").new()
	_backdrop.name = "Backdrop"
	_backdrop.build(_db.config)
	add_child(_backdrop)
	move_child(_backdrop, 0)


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
	row.position = Vector2(220, 250)
	row.size = Vector2(1480, 520)
	_stage_box.add_child(row)
	var current := Net.current_stage()
	for stage in StageCatalog.all():
		row.add_child(_stage_card(stage, current != null and str(stage.id) == str(current.id), interactive))
	if interactive:
		var back := UiKit.button("Back", _show_title, 280.0)
		back.position = Vector2(820, 800)
		_stage_box.add_child(back)
		back.grab_focus()
	_stage_box.visible = true


func _stage_card(stage: StageData, selected: bool, interactive: bool) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(700, 420)
	card.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.05, 0.07, 0.90)
	style.border_color = Color("F0A030") if selected else Color("E7D3A1")
	style.set_border_width_all(4 if selected else 3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var kicker := UiKit.label(stage.card_kicker, 22, Color("F0D48A"))
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kicker)
	var name := UiKit.label(stage.display_name, 36, Color("FFF6E0"))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name)
	var flavor := UiKit.label(stage.flavor, 22, Color("E7D3A1"))
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor.custom_minimum_size = Vector2(620, 120)
	box.add_child(flavor)
	var state := "Selected" if selected else ("Choose this stage" if interactive else "Host picks the stage")
	box.add_child(UiKit.label(state, 22, Color("FFF6E0") if selected else Color("CDB892")))
	if interactive:
		var pick := UiKit.button("Play %s" % stage.display_name, _pick_stage.bind(str(stage.id)), 620.0)
		box.add_child(pick)
	return card


func _host_stage_row() -> Control:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	var stage := Net.current_stage()
	var label := UiKit.label("Stage  ·  %s" % (stage.display_name if stage != null else "Northgate Mansion"), 22, Color("E7D3A1"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(440, 0)
	box.add_child(label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	for entry in StageCatalog.all():
		var id := str(entry.id)
		var caption := "Level 1" if id == "northgate" else ("Level 2" if id == "cemetery" else str(entry.card_kicker))
		row.add_child(UiKit.button(caption, _pick_stage.bind(id), 210.0))
	box.add_child(row)
	return box


func _client_stage_label() -> Label:
	var stage := Net.current_stage()
	var text := "Stage  ·  %s" % (stage.display_name if stage != null else "Northgate Mansion")
	var label := UiKit.label(text, 22, Color("E7D3A1"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(440, 0)
	return label


func _fill(nodes: Array) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	for node in nodes:
		_body.add_child(node)
	_wire_button_focus()
	_place_panel()


func _wire_button_focus() -> void:
	var buttons: Array[Button] = []
	for child in _body.get_children():
		if child is Button:
			buttons.append(child)
	for i in buttons.size():
		var prev := buttons[(i - 1 + buttons.size()) % buttons.size()]
		var nxt := buttons[(i + 1) % buttons.size()]
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(prev)
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(nxt)
		buttons[i].focus_neighbor_left = buttons[i].get_path()
		buttons[i].focus_neighbor_right = buttons[i].get_path()


func _first_button(node: Node) -> Button:
	if node is Button:
		return node
	for child in node.get_children():
		var found := _first_button(child)
		if found != null:
			return found
	return null

func _place_panel() -> void:
	var min_size := _panel.get_combined_minimum_size()
	var width := clampf(maxf(min_size.x, 512.0), 512.0, 680.0)
	var height := maxf(min_size.y, 80.0)
	var x := 1920.0 - 72.0 - width
	var top := 188.0 if _title.visible else 28.0
	var y := (1080.0 - height) * 0.5
	var limit := 1080.0 - 36.0 - height
	y = clampf(y, top, maxf(top, limit))
	_panel.position = Vector2(x, y)
	_panel.size = Vector2(width, height)

func _title_label(text: String) -> Label:
	var node := UiKit.label(text, 84)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_constant_override("outline_size", 8)
	node.add_theme_color_override("font_outline_color", Color("4A1428"))
	return node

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

func _tour_stages() -> void:
	_frame_window()
	await _frames(10)
	_show_stages()
	await _frames(4)
	await _shot_artifact("stage_select")
	_pick_stage("cemetery")
	_show_title()
	await _frames(6)
	await _shot_artifact("stage_select_cemetery_title")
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
