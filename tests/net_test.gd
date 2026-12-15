extends SceneTree

## Host and two clients in one process. Packets stay on localhost. Solo play is
## covered by smoke_test.gd and never opens a peer.

const STEP := 1.0 / 60.0

var _frame := 0
var _clicked := false
var _click_frame := 0

func _init() -> void:
	var err := _run_net()
	if err != "":
		push_error(err)
		quit(1)
		return
	print("NET LOGIC PASS")
	root.size = Vector2i(1920, 1080)
	process_frame.connect(_on_frame)

func _on_frame() -> void:
	_frame += 1
	root.size = Vector2i(1920, 1080)
	var scene := current_scene
	var path := scene.scene_file_path if scene != null else ""
	if path == "res://scenes/battlefield.tscn":
		print("NET PASS")
		quit(0)
		return
	if _frame == 1:
		change_scene_to_file("res://scenes/main_menu.tscn")
		return
	var menu := current_scene
	if menu == null or not menu.has_method("find_button"):
		if _frame > 40:
			push_error("main menu did not load")
			quit(1)
		return
	if menu.controls_block_clicks():
		push_error("a full-screen control is eating button clicks")
		quit(1)
		return
	var button: Button = menu.find_button("Play Solo")
	if button == null:
		push_error("Play Solo button is missing")
		quit(1)
		return
	var rect := button.get_global_rect()
	if rect.size.x < 20.0:
		if _frame > 40:
			push_error("Play Solo has no clickable size")
			quit(1)
		return
	if not _clicked:
		_clicked = true
		_click_frame = _frame
		_click_at(rect.get_center(), true)
		return
	if _frame == _click_frame + 1:
		_click_at(rect.get_center(), false)
		return
	if _frame > _click_frame + 20:
		push_error("Play Solo click did not start the match (scene %s)" % path)
		quit(1)

func _run_net() -> String:
	var parsed := CoopSession.parse_address("192.168.1.20:24555")
	if not bool(parsed.get("ok", false)) or str(parsed["host"]) != "192.168.1.20" or int(parsed["port"]) != 24555:
		return "address with a port did not parse"
	var bare := CoopSession.parse_address("10.0.0.8")
	if not bool(bare.get("ok", false)) or int(bare["port"]) != CoopSession.DEFAULT_PORT:
		return "address without a port did not use %d" % CoopSession.DEFAULT_PORT
	if bool(CoopSession.parse_address("nope:abc").get("ok", false)):
		return "a bad port was accepted"
	if bool(CoopSession.parse_address("").get("ok", false)):
		return "an empty address was accepted"
	var db := ContentDB.load_default()
	var port := CoopSession.DEFAULT_PORT
	var host := CoopSession.new()
	var opened := host.host_lobby(port, "Host", db)
	if opened != "":
		port = 27771
		opened = host.host_lobby(port, "Host", db)
	if opened != "":
		return opened
	var ada := CoopSession.new()
	var bo := CoopSession.new()
	var sessions: Array = [host, ada, bo]
	var join_a := ada.join_lobby("127.0.0.1", port, "Ada", db)
	var join_b := bo.join_lobby("127.0.0.1", port, "Bo", db)
	if join_a != "" or join_b != "":
		_close_all(sessions)
		return "join failed to start (%s / %s)" % [join_a, join_b]
	if not _until(sessions, func() -> bool:
		return ada.phase == CoopSession.PHASE_LOBBY and bo.phase == CoopSession.PHASE_LOBBY and host.slots.size() == 3
	, 3.0):
		var why := "lobby did not fill (ada=%s bo=%s slots=%d ada_notice=%s bo_notice=%s)" % [ada.phase, bo.phase, host.slots.size(), ada.notice, bo.notice]
		_close_all(sessions)
		return why
	ada.set_ready(true)
	if not _until(sessions, func() -> bool:
		return _slot_ready(host, "Ada")
	, 1.0):
		_close_all(sessions)
		return "ready flag did not reach the host"
	var started := host.start_match(42)
	if started != "":
		_close_all(sessions)
		return started
	if not _until(sessions, func() -> bool:
		return ada.phase == CoopSession.PHASE_PLAYING and bo.phase == CoopSession.PHASE_PLAYING and ada.latest_tick > 0 and bo.latest_tick > 0
	, 2.0):
		var why := "match did not start (ada=%s tick=%d bo=%s tick=%d)" % [ada.phase, ada.latest_tick, bo.phase, bo.latest_tick]
		_close_all(sessions)
		return why
	host.sim.phase_time = host.sim.config.prep_seconds
	for i in 90:
		host.tick_host(STEP)
		if i % 2 == 1:
			_pump_once(sessions)
	if host.sim.enemies.is_empty():
		var bait := EnemyState.new()
		bait.id = 70
		bait.type_id = "regular_zombie"
		bait.x = host.sim.config.walk_center()
		bait.y = host.sim.config.attack_line_y + 80.0
		bait.hp = 5000.0
		bait.attacking = true
		bait.attack_timer = 30.0
		host.sim.enemies.append(bait)
		for _i in 3:
			host.tick_host(STEP)
	if not _until(sessions, func() -> bool:
		return ada.latest_tick == host.latest_tick and bo.latest_tick == host.latest_tick and ada.latest_tick > 0
	, 1.0):
		_close_all(sessions)
		return "clients did not reach host tick %d (ada %d bo %d)" % [host.latest_tick, ada.latest_tick, bo.latest_tick]
	var sync_err := _compare_world(host, ada)
	if sync_err != "":
		_close_all(sessions)
		return sync_err
	var bo_err := _compare_world(host, bo)
	if bo_err != "":
		_close_all(sessions)
		return bo_err
	if host.sim.enemies.is_empty():
		var bait := EnemyState.new()
		bait.id = 80
		bait.type_id = "regular_zombie"
		bait.x = host.sim.config.walk_center()
		bait.y = host.sim.config.attack_line_y + 40.0
		bait.hp = 5000.0
		bait.attacking = true
		bait.attack_timer = 30.0
		host.sim.enemies.append(bait)
	host.sim.phase = GameSimulation.Phase.COMBAT
	if host.sim.spawn_queue.is_empty():
		host.sim.spawn_queue.append("regular_zombie")
	host.sim.pending_level_ups = 1
	for _i in 4:
		host.tick_host(STEP)
		if host.sim.phase == GameSimulation.Phase.LEVEL_UP:
			break
	_pump_once(sessions)
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP:
		_close_all(sessions)
		return "shared level-up did not pause the match"
	for player in host.sim.players:
		if not player.choosing or player.offer_ids.size() != 3 or not player.reroll_available:
			_close_all(sessions)
			return "defender %d did not get a private 3-card offer" % player.id
	for _i in 5:
		host.tick_host(STEP)
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP:
		_close_all(sessions)
		return "the match advanced before every player picked"
	host.send_choose(0)
	_pump_once(sessions)
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP:
		_close_all(sessions)
		return "the match resumed after only the host picked"
	ada.send_choose(0)
	if not _until(sessions, func() -> bool:
		var player := host.sim.player_by_id(ada.local_slot)
		return player != null and not player.choosing
	, 1.0):
		_close_all(sessions)
		return "Ada's card did not reach the host"
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP:
		_close_all(sessions)
		return "the match resumed while Bo was still choosing"
	bo.send_choose(0)
	if not _until(sessions, func() -> bool:
		return host.sim.phase != GameSimulation.Phase.LEVEL_UP
	, 1.0):
		_close_all(sessions)
		return "the match stayed paused after every player picked"
	if not _until(sessions, func() -> bool:
		return int(ada.latest_snapshot.get("phase", -1)) != GameSimulation.Phase.LEVEL_UP
	, 1.0):
		_close_all(sessions)
		return "Ada's snapshot stayed on the level-up pause"
	var ada_slot := ada.local_slot
	ada.leave()
	if not _until(sessions, func() -> bool:
		var player := host.sim.player_by_id(ada_slot)
		return player != null and not player.active
	, 1.5):
		_close_all(sessions)
		return "a dropped client stayed active"
	var dropped := host.sim.player_by_id(ada_slot)
	host.sim.phase = GameSimulation.Phase.COMBAT
	for player in host.sim.players:
		player.cooldown = 100.0
	dropped.cooldown = 0.0
	dropped.ammo = 8
	dropped.reload_left = 0.0
	dropped.reload_duration = 0.0
	if host.sim.enemies.is_empty():
		var bait := EnemyState.new()
		bait.id = 81
		bait.type_id = "regular_zombie"
		bait.x = dropped.x
		bait.y = host.sim.config.attack_line_y + 30.0
		bait.hp = 5000.0
		bait.attacking = true
		bait.attack_timer = 30.0
		host.sim.enemies.append(bait)
	var stray := 0
	for _i in 20:
		for event in host.tick_host(STEP):
			if str(event.get("kind", "")) == "shot" and int(event.get("player_id", -1)) == ada_slot:
				stray += 1
	if stray != 0:
		_close_all(sessions)
		return "inactive defender fired %d shots" % stray
	var returning := CoopSession.new()
	sessions.append(returning)
	var rejoined := returning.join_lobby("127.0.0.1", port, "Ada", db)
	if rejoined != "":
		_close_all(sessions)
		return rejoined
	if not _until(sessions, func() -> bool:
		var player := host.sim.player_by_id(ada_slot)
		return returning.phase == CoopSession.PHASE_PLAYING and returning.local_slot == ada_slot and player != null and player.active
	, 2.0):
		var player := host.sim.player_by_id(ada_slot)
		var why := "rejoin failed (phase=%s slot=%d active=%s notice=%s)" % [returning.phase, returning.local_slot, player.active if player != null else "missing", returning.notice]
		_close_all(sessions)
		return why
	var stranger := CoopSession.new()
	sessions.append(stranger)
	stranger.join_lobby("127.0.0.1", port, "Newcomer", db)
	if not _until(sessions, func() -> bool:
		return stranger.notice != ""
	, 1.5):
		_close_all(sessions)
		return "a new name was allowed into a running match"
	if not stranger.notice.to_lower().contains("already started"):
		var why := "unexpected reject: %s" % stranger.notice
		_close_all(sessions)
		return why
	returning.set_local_pause(true)
	if not _until(sessions, func() -> bool:
		return host.pause_slots.has(returning.local_slot) and bo.pause_slots.has(returning.local_slot) and bo.pause_label().contains("Ada")
	, 1.5):
		_close_all(sessions)
		return "pause did not reach the other players (host=%s bo=%s)" % [str(host.pause_slots), bo.pause_label()]
	var frozen := host.sim.phase_time
	host.tick_host(STEP)
	if not is_equal_approx(host.sim.phase_time, frozen):
		_close_all(sessions)
		return "the host ticked while a player had the menu open"
	host.sim.phase = GameSimulation.Phase.LEVEL_UP
	var bo_player := host.sim.player_by_id(bo.local_slot)
	if bo_player != null:
		bo_player.choosing = true
		bo_player.offer_ids = ["damage"]
	bo.send_choose(0)
	for _i in 25:
		_pump_once(sessions)
	var still := host.sim.player_by_id(bo.local_slot)
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP or (still != null and not still.choosing):
		_close_all(sessions)
		return "a card pick landed while the match was paused"
	host.tick_host(STEP)
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP:
		_close_all(sessions)
		return "a menu pause advanced a level-up"
	returning.set_local_pause(false)
	if not _until(sessions, func() -> bool:
		return host.pause_slots.is_empty()
	, 1.5):
		_close_all(sessions)
		return "closing the menu did not resume the match"
	host.tick_host(STEP)
	if host.sim.phase != GameSimulation.Phase.LEVEL_UP:
		_close_all(sessions)
		return "closing the menu skipped the level-up"
	bo.send_choose(0)
	if not _until(sessions, func() -> bool:
		var picker := host.sim.player_by_id(bo.local_slot)
		return picker != null and not picker.choosing
	, 1.5):
		_close_all(sessions)
		return "a card pick was ignored after the menu closed"
	host.sim.phase = GameSimulation.Phase.COMBAT
	if still != null:
		still.choosing = false
		still.offer_ids = []
	returning.set_local_pause(true)
	if not _until(sessions, func() -> bool:
		return host.paused()
	, 1.5):
		_close_all(sessions)
		return "could not pause again before a disconnect"
	var ada_slot_now := returning.local_slot
	returning.leave()
	if not _until(sessions, func() -> bool:
		return not host.pause_slots.has(ada_slot_now)
	, 1.5):
		_close_all(sessions)
		return "a disconnect left the match paused"
	var resumed := host.sim.phase_time
	host.tick_host(STEP)
	if is_equal_approx(host.sim.phase_time, resumed):
		_close_all(sessions)
		return "the match stayed frozen after the pauser left"
	host.set_sim_speed(2)
	if not _until(sessions, func() -> bool:
		return bo.sim_speed == 2 and host.sim_speed == 2
	, 1.5):
		_close_all(sessions)
		return "2x did not replicate to the client"
	bo.set_sim_speed(1)
	for _i in 15:
		_pump_once(sessions)
	if host.sim_speed != 2 or bo.sim_speed != 2:
		_close_all(sessions)
		return "a client changed the match speed"
	host.set_sim_speed(1)
	if not _until(sessions, func() -> bool:
		return bo.sim_speed == 1
	, 1.5):
		_close_all(sessions)
		return "the host could not return the match to 1x"
	host.leave()
	if not _until(sessions, func() -> bool:
		return bo.notice.to_lower().contains("menu")
	, 1.5):
		_close_all(sessions)
		return "clients were not told the host left (notice=%s)" % bo.notice
	var bad := CoopSession.new()
	bad.connect_timeout = 0.4
	bad.join_lobby("127.0.0.1", 1, "Nope", db)
	var bad_sessions: Array = [bad]
	if not _until(bad_sessions, func() -> bool:
		return bad.notice != ""
	, 1.5):
		bad.leave()
		_close_all(sessions)
		return "a failed connection produced no message"
	var lower := bad.notice.to_lower()
	if not lower.contains("connect") and not lower.contains("timed out"):
		var why := "unclear connection error: %s" % bad.notice
		bad.leave()
		_close_all(sessions)
		return why
	bad.leave()
	_close_all(sessions)
	return ""

func _compare_world(host: CoopSession, client: CoopSession) -> String:
	var left: Dictionary = host.latest_snapshot
	var right: Dictionary = client.latest_snapshot
	if absf(float(left.get("house_hp", -1.0)) - float(right.get("house_hp", -2.0))) > 0.5:
		return "house HP drifted (%.2f vs %.2f)" % [float(left.get("house_hp", 0)), float(right.get("house_hp", 0))]
	var by_id := {}
	for row in right.get("enemies", []):
		by_id[int(row.get("id", -1))] = row
	var seen := 0
	for row in left.get("enemies", []):
		var other = by_id.get(int(row.get("id", -1)))
		if typeof(other) != TYPE_DICTIONARY:
			return "client is missing enemy %s" % str(row.get("id", ""))
		if absf(float(row.get("x", 0.0)) - float(other.get("x", 0.0))) > 1.5:
			return "enemy x drifted"
		if absf(float(row.get("y", 0.0)) - float(other.get("y", 0.0))) > 1.5:
			return "enemy y drifted"
		seen += 1
	if seen == 0:
		return "no enemies to compare"
	return ""

func _slot_ready(host: CoopSession, pname: String) -> bool:
	for slot in host.slots:
		if str(slot["name"]) == pname and bool(slot["ready"]):
			return true
	return false

func _until(sessions: Array, pred: Callable, seconds: float) -> bool:
	var elapsed := 0.0
	while elapsed < seconds:
		_pump_once(sessions)
		if pred.call():
			return true
		OS.delay_msec(16)
		elapsed += 0.016
	return false

func _pump_once(sessions: Array) -> void:
	for session in sessions:
		if session != null:
			session.poll(STEP)

func _close_all(sessions: Array) -> void:
	for session in sessions:
		if session != null:
			session.leave()

func _click_at(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = point
	event.global_position = point
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event)
