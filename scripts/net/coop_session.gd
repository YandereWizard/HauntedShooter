extends RefCounted
class_name CoopSession

## One lobby member. The host owns the GameSimulation. Clients send inputs and
## render snapshots. Several of these can live in one process for loopback tests.

signal restarted

const PHASE_IDLE := "idle"
const PHASE_CONNECTING := "connecting"
const PHASE_LOBBY := "lobby"
const PHASE_PLAYING := "playing"
const DEFAULT_PORT := 24555
const MAX_PLAYERS := 4
const SNAP_HZ := 20.0
const INTERP_DELAY := 0.1
const SILENCE_SECONDS := 4.0

var link: NetLink
var is_host := false
var phase := PHASE_IDLE
var local_name := "Defender"
var local_slot := 0
var port := DEFAULT_PORT
var address_label := ""
var notice := ""
var close_reason := ""
var return_to_menu := false
var connect_timeout := 6.0
var slots: Array = []
var content: ContentDB
var sim: GameSimulation
var replica: GameSimulation
var match_seed := 0
var clock := 0.0
var latest_snapshot: Dictionary = {}
var latest_tick := 0
var snapshot_buffer: Array = []
var pending_events: Array = []

var _connecting := false
var _connect_elapsed := 0.0
var _was_connected := false
var _snapshot_tick := 0
var _snap_accum := 0.0
var _held_events: Array = []
var _heard := {}
var _last_snapshot_at := 0.0
var _ping_accum := 0.0
## Slot ids whose pause menu is open. The fight resumes only when this is empty.
var pause_slots: Array[int] = []
## Host-authoritative test speed. 1 or 2.
var sim_speed := 1
## Host-selected stage. Clients mirror this from the roster and the start packet.
var stage_id := "northgate"
## Host-selected Blood Moon mutators. Empty is the classic night.
var mutators: Array[String] = []

func host_lobby(port_value: int, player_name: String, db: ContentDB) -> String:
	leave()
	content = db
	local_name = clean_name(player_name)
	link = NetLink.new()
	link.peer_left.connect(_on_peer_left)
	var err := link.host(port_value)
	if err != OK:
		link = null
		return "Could not host on port %d. Another game may already be using it." % port_value
	is_host = true
	port = port_value
	phase = PHASE_LOBBY
	local_slot = 1
	notice = ""
	close_reason = ""
	return_to_menu = false
	slots = [_slot(1, 1, local_name, false, true, 0, 0)]
	slots[0]["meta"] = MetaProgression.run_loadout()
	stage_id = StageCatalog.resolve_id(stage_id)
	mutators = BloodMoon.sanitize(mutators)
	return ""

func join_lobby(address: String, port_value: int, player_name: String, db: ContentDB) -> String:
	leave()
	content = db
	local_name = clean_name(player_name)
	address_label = "%s:%d" % [address, port_value]
	link = NetLink.new()
	link.peer_left.connect(_on_peer_left)
	var err := link.join_address(address, port_value)
	if err != OK:
		link = null
		return "Could not start a connection to %s." % address_label
	is_host = false
	port = port_value
	phase = PHASE_CONNECTING
	_connecting = true
	_connect_elapsed = 0.0
	_was_connected = false
	notice = ""
	close_reason = ""
	return_to_menu = false
	return ""

func rebind(port_value: int) -> String:
	if not is_host:
		return "Only the host can change the port."
	var host_name := local_name
	var db := content
	var err := host_lobby(port_value, host_name, db)
	if err == "":
		notice = "Port changed to %d. Anyone already connected needs to join again." % port_value
	return err

func poll(delta: float) -> void:
	clock += maxf(delta, 0.0)
	if link == null:
		return
	link.poll()
	for packet in link.drain():
		var from_id := int(packet["from"])
		_heard[from_id] = clock
		_on_message(from_id, packet["msg"])
	if is_host:
		_drop_silent_peers()
		return
	if link == null:
		return
	_ping_accum += delta
	if _ping_accum >= 0.5 and link.status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_ping_accum = 0.0
		link.send(1, {"type": "ping"}, true)
	var state := link.status()
	if _connecting:
		if state == MultiplayerPeer.CONNECTION_CONNECTED:
			_connecting = false
			_was_connected = true
			link.send(1, {"type": "hello", "name": local_name, "meta": MetaProgression.run_loadout()}, true)
		elif state == MultiplayerPeer.CONNECTION_DISCONNECTED:
			_fail("Could not connect to %s. Check the IP and port, and that the host is in a lobby." % address_label)
		else:
			_connect_elapsed += delta
			if _connect_elapsed >= connect_timeout:
				_fail("Timed out connecting to %s. Check the address and that the host's port is open." % address_label)
		return
	if _was_connected and phase != PHASE_IDLE and state == MultiplayerPeer.CONNECTION_DISCONNECTED:
		var reason := close_reason
		# A clean socket close is the host leaving. Silence while the socket is
		# still open uses the snapshot timeout below.
		if reason == "":
			reason = "The host returned to the menu."
		_remote_closed(reason)
		return
	if phase == PHASE_PLAYING and _last_snapshot_at > 0.0 and clock - _last_snapshot_at > SILENCE_SECONDS:
		_remote_closed("Lost the connection to the host.")

func rename_local(raw_name: String) -> void:
	local_name = clean_name(raw_name)
	for slot in slots:
		if int(slot["slot"]) == local_slot:
			slot["name"] = local_name
			break
	if is_host and sim != null:
		var player := sim.player_by_id(local_slot)
		if player != null:
			player.display_name = local_name
	if is_host:
		_send_roster()

func set_stage(next_id: String) -> void:
	if not is_host or phase != PHASE_LOBBY:
		return
	stage_id = StageCatalog.resolve_id(next_id)
	_send_roster()


func set_mutators(ids) -> void:
	if not is_host or phase != PHASE_LOBBY:
		return
	mutators = BloodMoon.sanitize(ids)
	_send_roster()


func cycle_skin(step: int = 1) -> void:
	if phase != PHASE_LOBBY:
		return
	var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
	var count := catalog.skin_count() if catalog != null else 6
	if is_host:
		_set_slot_skin(local_slot, step, count)
		_send_roster()
	elif link != null:
		link.send(1, {"type": "skin", "step": step}, true)


func _set_slot_skin(slot_id: int, step: int, count: int) -> void:
	for slot in slots:
		if int(slot["slot"]) != slot_id:
			continue
		var current := int(slot.get("skin", slot.get("coat", 0)))
		slot["skin"] = posmod(current + step, maxi(count, 1))
		return


func set_ready(ready: bool) -> void:
	if phase != PHASE_LOBBY and phase != PHASE_PLAYING:
		return
	if is_host:
		_mark_ready(local_slot, ready)
		_send_roster()
	elif link != null:
		link.send(1, {"type": "ready", "ready": ready}, true)

func local_ready() -> bool:
	for slot in slots:
		if int(slot["slot"]) == local_slot:
			return bool(slot["ready"])
	return false

func start_match(seed_value: int = -1) -> String:
	if not is_host:
		return "Only the host can start."
	if phase != PHASE_LOBBY:
		return "The match has already started."
	if slots.is_empty():
		return "Nobody is in the lobby."
	match_seed = seed_value if seed_value >= 0 else randi()
	sim_speed = _saved_test_speed()
	pause_slots.clear()
	if not slots.is_empty():
		slots[0]["meta"] = MetaProgression.run_loadout()
	_build_sim(match_seed)
	phase = PHASE_PLAYING
	_snap_accum = 0.0
	_held_events.clear()
	_broadcast({"type": "start", "seed": match_seed, "slots": _public_slots(), "speed": sim_speed, "stage": stage_id, "mutators": BloodMoon.packed(mutators)}, true)
	_broadcast_snapshot(true, [])
	restarted.emit()
	return ""

func restart_match() -> void:
	if not is_host:
		if link != null:
			link.send(1, {"type": "retry"}, true)
		return
	if phase != PHASE_PLAYING:
		return
	match_seed = randi()
	sim_speed = _saved_test_speed()
	pause_slots.clear()
	if not slots.is_empty():
		slots[0]["meta"] = MetaProgression.run_loadout()
	_build_sim(match_seed)
	_snap_accum = 0.0
	_held_events.clear()
	snapshot_buffer.clear()
	_broadcast({"type": "start", "seed": match_seed, "slots": _public_slots(), "speed": sim_speed, "stage": stage_id, "mutators": BloodMoon.packed(mutators)}, true)
	_broadcast_snapshot(true, [])
	restarted.emit()

func tick_host(step: float) -> Array:
	if not is_host or sim == null or phase != PHASE_PLAYING:
		return []
	if paused():
		return []
	var before := sim.phase
	sim.tick(step)
	var ev: Array = sim.consume_events()
	_held_events.append_array(ev)
	_snap_accum += step
	if sim.phase != before or _snap_accum >= 1.0 / SNAP_HZ:
		# Full snapshots are larger than one UDP datagram, so they go reliably.
		_broadcast_snapshot(true, _held_events.duplicate())
		_held_events.clear()
		_snap_accum = 0.0
	return ev

func _saved_test_speed() -> int:
	# Read the autoload by node path. Naming Net here would cycle the parser:
	# the Net script already depends on this class.
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return 1
	var root := (loop as SceneTree).root
	if root == null:
		return 1
	var net := root.get_node_or_null("Net")
	if net == null:
		return 1
	return 2 if int(net.get("test_speed")) >= 2 else 1

func paused() -> bool:
	return not pause_slots.is_empty()

func set_local_pause(open: bool) -> void:
	if phase != PHASE_PLAYING:
		return
	if is_host:
		_set_pause_slot(local_slot, open)
		_broadcast_pause()
	elif link != null:
		link.send(1, {"type": "pause", "open": open}, true)

func set_sim_speed(scale: int) -> void:
	if not is_host:
		return
	sim_speed = 2 if scale >= 2 else 1
	if phase == PHASE_PLAYING or phase == PHASE_LOBBY:
		_broadcast({"type": "speed", "scale": sim_speed}, true)

func pause_names() -> PackedStringArray:
	var names := PackedStringArray()
	for id in pause_slots:
		var found := ""
		for slot in slots:
			if int(slot["slot"]) == int(id):
				found = str(slot["name"])
				break
		names.append(found if found != "" else "A player")
	return names

func pause_label() -> String:
	var names := pause_names()
	if names.is_empty():
		return ""
	if names.size() == 1:
		return "%s paused the game" % names[0]
	if names.size() == 2:
		return "%s and %s paused the game" % [names[0], names[1]]
	return "%s paused the game" % ", ".join(names)

func send_place_trap(x: float, y: float) -> void:
	if is_host:
		if sim != null and not paused() and sim.command_place_trap(local_slot, x, y):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "place_trap", "x": x, "y": y}, true)


func send_aim_gourd(trap_uid: int) -> void:
	if is_host:
		if sim != null and not paused() and sim.command_aim_gourd(local_slot, trap_uid):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "aim_gourd", "trap_id": trap_uid}, true)


func send_focus(enemy_id: int) -> void:
	if is_host:
		if sim != null and not paused():
			sim.command_priority(local_slot, enemy_id)
	elif link != null:
		link.send(1, {"type": "input", "kind": "focus", "enemy_id": enemy_id}, true)

func send_choose(index: int) -> void:
	if is_host:
		if sim != null and not paused() and sim.command_choose(local_slot, index):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "choose", "index": index}, true)

func send_reroll() -> void:
	if is_host:
		if sim != null and not paused() and sim.command_reroll(local_slot):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "reroll"}, true)

func send_shop(action: String, id: String, full: bool = true, slot: int = -1) -> void:
	if is_host:
		if sim != null and not paused() and sim.command_shop(local_slot, action, id, full, slot):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "shop", "action": action, "id": id, "full": full, "slot": slot}, true)

func send_ability(action: String, id: String = "") -> void:
	if is_host:
		if sim != null and not paused() and sim.command_ability(local_slot, action, id):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "ability", "action": action, "id": id}, true)

func send_weapon_slot(slot: int) -> void:
	if is_host:
		if sim != null and not paused() and sim.command_weapon_slot(local_slot, slot):
			_flush_state()
	elif link != null:
		link.send(1, {"type": "input", "kind": "weapon", "slot": slot}, true)

func take_events() -> Array:
	var out := pending_events.duplicate()
	pending_events.clear()
	return out

func presentation_snapshot() -> Dictionary:
	if snapshot_buffer.is_empty():
		return latest_snapshot
	if snapshot_buffer.size() == 1:
		return latest_snapshot
	var render_t := clock - INTERP_DELAY / float(maxi(sim_speed, 1))
	var older: Dictionary = snapshot_buffer[0]
	var newer: Dictionary = snapshot_buffer[snapshot_buffer.size() - 1]
	var found := false
	for i in snapshot_buffer.size() - 1:
		var a: Dictionary = snapshot_buffer[i]
		var b: Dictionary = snapshot_buffer[i + 1]
		if float(a["t"]) <= render_t and render_t <= float(b["t"]):
			older = a
			newer = b
			found = true
			break
	if not found:
		return latest_snapshot
	var span := float(newer["t"]) - float(older["t"])
	var u := 1.0 if span <= 0.0001 else clampf((render_t - float(older["t"])) / span, 0.0, 1.0)
	return _blend(older["data"], newer["data"], u)

func leave() -> void:
	var closing := link
	if closing != null and closing.peer_left.is_connected(_on_peer_left):
		closing.peer_left.disconnect(_on_peer_left)
	if is_host and closing != null and phase != PHASE_IDLE:
		closing.broadcast({"type": "host_closing", "reason": "The host returned to the menu."}, true)
		# Flush before the socket goes away so clients can still read the reason.
		for _i in 4:
			closing.poll()
			OS.delay_msec(10)
	if closing != null:
		closing.close()
	_reset_quiet()

static func clean_name(raw: String) -> String:
	var trimmed := raw.strip_edges()
	if trimmed.length() > 18:
		trimmed = trimmed.substr(0, 18)
	if trimmed == "":
		return "Defender"
	return trimmed

static func parse_address(raw: String, default_port: int = DEFAULT_PORT) -> Dictionary:
	var text := raw.strip_edges()
	if text == "":
		return {"ok": false}
	var host := text
	var parsed_port := default_port
	if text.count(":") == 1:
		var parts := text.split(":")
		host = parts[0].strip_edges()
		if not parts[1].is_valid_int():
			return {"ok": false}
		parsed_port = int(parts[1])
	if host == "" or parsed_port < 1 or parsed_port > 65535:
		return {"ok": false}
	return {"ok": true, "host": host, "port": parsed_port}

static func local_ipv4() -> PackedStringArray:
	var out := PackedStringArray()
	for raw in IP.get_local_addresses():
		var address := str(raw)
		if address.contains(":"):
			continue
		if address.begins_with("127.") or address.begins_with("169.254.") or address == "0.0.0.0":
			continue
		if not out.has(address):
			out.append(address)
	return out

static func coat_name(index: int) -> String:
	match index % 4:
		0:
			return "orange coat"
		1:
			return "blue coat"
		2:
			return "green coat"
		_:
			return "purple coat"

func _on_message(from_id: int, msg: Dictionary) -> void:
	var kind := str(msg.get("type", ""))
	if is_host:
		match kind:
			"hello":
				_host_hello(from_id, str(msg.get("name", "")), msg.get("meta", {}))
			"ping":
				pass
			"ready":
				_host_ready(from_id, bool(msg.get("ready", false)))
			"skin":
				var skin_slot := _slot_of_peer(from_id)
				if skin_slot >= 0 and phase == PHASE_LOBBY:
					var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
					var count := catalog.skin_count() if catalog != null else 6
					_set_slot_skin(skin_slot, int(msg.get("step", 1)), count)
					_send_roster()
			"input":
				_host_input(from_id, msg)
			"pause":
				var slot_id := _slot_of_peer(from_id)
				if slot_id >= 0 and phase == PHASE_PLAYING:
					_set_pause_slot(slot_id, bool(msg.get("open", false)))
					_broadcast_pause()
			"retry":
				if phase == PHASE_PLAYING and sim != null and (sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST):
					restart_match()
		return
	match kind:
		"welcome":
			local_slot = int(msg.get("slot", local_slot))
			if phase == PHASE_CONNECTING or phase == PHASE_IDLE:
				phase = PHASE_LOBBY
			_connecting = false
			_was_connected = true
		"reject":
			_fail(str(msg.get("reason", "The host refused the connection.")))
		"roster":
			_apply_roster(msg.get("slots", []))
			if msg.has("stage"):
				stage_id = StageCatalog.resolve_id(str(msg.get("stage", stage_id)))
			if msg.has("mutators"):
				mutators = BloodMoon.sanitize(msg.get("mutators", []))
			if phase == PHASE_CONNECTING:
				phase = PHASE_LOBBY
		"start":
			_client_start(msg)
		"snapshot":
			_client_snapshot(msg)
		"pause_state":
			_apply_pause_slots(msg.get("slots", []))
		"speed":
			sim_speed = 2 if int(msg.get("scale", 1)) >= 2 else 1
		"host_closing":
			close_reason = str(msg.get("reason", "The host returned to the menu."))
			notice = close_reason

func _host_hello(peer_id: int, raw_name: String, meta = {}) -> void:
	var pname := clean_name(raw_name)
	for slot in slots:
		if int(slot["peer"]) == peer_id and bool(slot["active"]):
			_send(peer_id, {"type": "welcome", "slot": int(slot["slot"])})
			_send_roster_to(peer_id)
			if phase == PHASE_PLAYING:
				_send(peer_id, {"type": "start", "seed": match_seed, "slots": _public_slots(), "speed": sim_speed, "stage": stage_id, "mutators": BloodMoon.packed(mutators)})
				_send_snapshot_to(peer_id, true, [])
			return
	if phase == PHASE_PLAYING:
		for slot in slots:
			if str(slot["name"]) == pname and not bool(slot["active"]):
				slot["peer"] = peer_id
				slot["active"] = true
				if sim != null:
					var player := sim.player_by_id(int(slot["slot"]))
					if player != null:
						player.display_name = pname
						player.coat = int(slot["coat"])
						player.skin = int(slot.get("skin", slot["coat"]))
					sim.set_player_active(int(slot["slot"]), true)
				_send(peer_id, {"type": "welcome", "slot": int(slot["slot"])})
				_send(peer_id, {"type": "start", "seed": match_seed, "slots": _public_slots(), "speed": sim_speed, "stage": stage_id, "mutators": BloodMoon.packed(mutators)})
				_send_roster()
				_broadcast_snapshot(true, [])
				return
		_reject(peer_id, "The match has already started. Rejoin with the same name to reclaim your defender.")
		return
	for slot in slots:
		if str(slot["name"]) == pname:
			_reject(peer_id, "That name is already in the lobby.")
			return
	if slots.size() >= MAX_PLAYERS:
		_reject(peer_id, "The lobby is full (4 players).")
		return
	var slot_id := slots.size() + 1
	var joined := _slot(slot_id, peer_id, pname, false, true, (slot_id - 1) % 4, (slot_id - 1) % 4)
	if typeof(meta) == TYPE_DICTIONARY and not meta.is_empty():
		joined["meta"] = meta
	slots.append(joined)
	_send(peer_id, {"type": "welcome", "slot": slot_id})
	_send_roster()

func _host_ready(peer_id: int, ready: bool) -> void:
	var slot_id := _slot_of_peer(peer_id)
	if slot_id < 0:
		return
	_mark_ready(slot_id, ready)
	_send_roster()

func _host_input(peer_id: int, msg: Dictionary) -> void:
	var slot_id := _slot_of_peer(peer_id)
	if slot_id < 0 or sim == null or phase != PHASE_PLAYING or paused():
		return
	var kind := str(msg.get("kind", ""))
	var changed := false
	match kind:
		"focus":
			sim.command_priority(slot_id, int(msg.get("enemy_id", -1)))
			changed = true
		"place_trap":
			changed = sim.command_place_trap(slot_id, float(msg.get("x", 0.0)), float(msg.get("y", 0.0)))
		"aim_gourd":
			changed = sim.command_aim_gourd(slot_id, int(msg.get("trap_id", -1)))
		"choose":
			changed = sim.command_choose(slot_id, int(msg.get("index", -1)))
		"reroll":
			changed = sim.command_reroll(slot_id)
		"shop":
			changed = sim.command_shop(slot_id, str(msg.get("action", "")), str(msg.get("id", "")), bool(msg.get("full", true)), int(msg.get("slot", -1)))
		"weapon":
			changed = sim.command_weapon_slot(slot_id, int(msg.get("slot", -1)))
		"ability":
			changed = sim.command_ability(slot_id, str(msg.get("action", "")), str(msg.get("id", "")))
	if changed:
		_flush_state()

func _on_peer_left(peer_id: int) -> void:
	if not is_host:
		return
	if phase == PHASE_LOBBY:
		var kept: Array = []
		for slot in slots:
			if int(slot["peer"]) == peer_id and int(slot["slot"]) != 1:
				continue
			kept.append(slot)
		slots = kept
		_compact_lobby()
		_send_roster()
		return
	for slot in slots:
		if int(slot["peer"]) != peer_id:
			continue
		slot["peer"] = 0
		slot["active"] = false
		slot["ready"] = false
		var dropped := int(slot["slot"])
		if sim != null:
			sim.set_player_active(dropped, false)
		_set_pause_slot(dropped, false)
		_send_roster()
		_broadcast_pause()
		return

func _compact_lobby() -> void:
	var host_row: Dictionary = slots[0] if not slots.is_empty() else _slot(1, 1, local_name, false, true, 0)
	var others: Array = []
	for slot in slots:
		if int(slot["slot"]) == int(host_row["slot"]) and int(slot.get("peer", 0)) == 1:
			continue
		others.append(slot)
	host_row["slot"] = 1
	host_row["coat"] = 0
	host_row["peer"] = 1
	slots = [host_row]
	var number := 2
	for slot in others:
		slot["slot"] = number
		slot["coat"] = (number - 1) % 4
		slots.append(slot)
		number += 1

func _client_start(msg: Dictionary) -> void:
	match_seed = int(msg.get("seed", 1))
	sim_speed = 2 if int(msg.get("speed", 1)) >= 2 else 1
	pause_slots.clear()
	_apply_roster(msg.get("slots", []))
	if msg.has("stage"):
		stage_id = StageCatalog.resolve_id(str(msg.get("stage", stage_id)))
	if msg.has("mutators"):
		mutators = BloodMoon.sanitize(msg.get("mutators", []))
	replica = GameSimulation.new()
	var count := maxi(slots.size(), 1)
	replica.setup(content.config, content.enemies, content.weapons, content.waves_for_stage(StageCatalog.by_id(stage_id)), match_seed, count, content.upgrades, content.progression, content.weapon_upgrades, content.defenses, content.abilities, content.ability_upgrades)
	replica.configure_run(mutators, stage_id)
	phase = PHASE_PLAYING
	_was_connected = true
	_connecting = false
	# The snapshot that follows this message fills the replica. Applying the
	# previous match's snapshot here would flash the wrong fight.
	latest_snapshot = {}
	latest_tick = 0
	snapshot_buffer.clear()
	restarted.emit()

func _client_snapshot(msg: Dictionary) -> void:
	var tick := int(msg.get("tick", 0))
	if tick < latest_tick:
		return
	latest_tick = tick
	_last_snapshot_at = clock
	latest_snapshot = msg.get("state", {})
	if msg.has("pause_slots"):
		_apply_pause_slots(msg.get("pause_slots", []))
	if msg.has("speed"):
		sim_speed = 2 if int(msg.get("speed", sim_speed)) >= 2 else 1
	snapshot_buffer.append({"t": clock, "data": latest_snapshot})
	while snapshot_buffer.size() > 8:
		snapshot_buffer.pop_front()
	for event in msg.get("events", []):
		if typeof(event) == TYPE_DICTIONARY:
			pending_events.append(event)

func _build_sim(seed_value: int) -> void:
	sim = GameSimulation.new()
	var count := maxi(slots.size(), 1)
	sim.setup(content.config, content.enemies, content.weapons, content.waves_for_stage(StageCatalog.by_id(stage_id)), seed_value, count, content.upgrades, content.progression, content.weapon_upgrades, content.defenses, content.abilities, content.ability_upgrades)
	sim.configure_run(mutators, stage_id)
	var loadouts: Array = []
	for i in mini(slots.size(), sim.players.size()):
		var slot: Dictionary = slots[i]
		var player := sim.players[i]
		player.display_name = str(slot["name"])
		player.coat = int(slot["coat"])
		player.skin = int(slot.get("skin", slot["coat"]))
		player.active = bool(slot["active"])
		if slot.has("meta") and typeof(slot["meta"]) == TYPE_DICTIONARY:
			loadouts.append(slot["meta"])
		else:
			loadouts.append(MetaProgression.isolated_loadout())
	sim.apply_meta_loadouts(loadouts)
	replica = null
	latest_snapshot.clear()
	latest_tick = 0
	_snapshot_tick = 0

func _flush_state() -> void:
	_broadcast_snapshot(true, _held_events.duplicate())
	_held_events.clear()
	_snap_accum = 0.0

func _broadcast_snapshot(reliable: bool, ev: Array) -> void:
	if sim == null:
		return
	_snapshot_tick += 1
	var state := sim.snapshot()
	latest_snapshot = state
	latest_tick = _snapshot_tick
	_broadcast({
		"type": "snapshot",
		"tick": _snapshot_tick,
		"state": state,
		"events": ev,
		"pause_slots": pause_slots.duplicate(),
		"speed": sim_speed,
	}, reliable)

func _send_snapshot_to(peer_id: int, reliable: bool, ev: Array) -> void:
	if sim == null or link == null:
		return
	_snapshot_tick += 1
	var state := sim.snapshot()
	latest_snapshot = state
	latest_tick = _snapshot_tick
	_send(peer_id, {
		"type": "snapshot",
		"tick": _snapshot_tick,
		"state": state,
		"events": ev,
		"pause_slots": pause_slots.duplicate(),
		"speed": sim_speed,
	}, reliable)

func _send_roster() -> void:
	_broadcast({"type": "roster", "slots": _public_slots(), "stage": stage_id, "mutators": BloodMoon.packed(mutators)}, true)

func _send_roster_to(peer_id: int) -> void:
	_send(peer_id, {"type": "roster", "slots": _public_slots(), "stage": stage_id, "mutators": BloodMoon.packed(mutators)}, true)

func _public_slots() -> Array:
	var rows: Array = []
	for slot in slots:
		rows.append({
			"slot": int(slot["slot"]),
			"name": str(slot["name"]),
			"ready": bool(slot["ready"]),
			"active": bool(slot["active"]),
			"coat": int(slot["coat"]),
			"skin": int(slot.get("skin", slot["coat"])),
		})
	return rows

func _apply_roster(rows: Array) -> void:
	var next: Array = []
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var slot := {
			"slot": int(row.get("slot", 0)),
			"name": str(row.get("name", "")),
			"ready": bool(row.get("ready", false)),
			"active": bool(row.get("active", true)),
			"coat": int(row.get("coat", 0)),
			"skin": int(row.get("skin", row.get("coat", 0))),
			"peer": 0,
		}
		next.append(slot)
		if str(slot["name"]) == local_name:
			local_slot = int(slot["slot"])
	slots = next

func _slot_of_peer(peer_id: int) -> int:
	for slot in slots:
		if int(slot.get("peer", 0)) == peer_id and bool(slot["active"]):
			return int(slot["slot"])
	return -1

func _mark_ready(slot_id: int, ready: bool) -> void:
	for slot in slots:
		if int(slot["slot"]) == slot_id:
			slot["ready"] = ready
			return

func _set_pause_slot(slot_id: int, open: bool) -> void:
	if open:
		if not pause_slots.has(slot_id):
			pause_slots.append(slot_id)
	else:
		pause_slots.erase(slot_id)

func _apply_pause_slots(rows: Array) -> void:
	var next: Array[int] = []
	for row in rows:
		var id := int(row)
		if id > 0 and not next.has(id):
			next.append(id)
	pause_slots = next

func _broadcast_pause() -> void:
	_broadcast({"type": "pause_state", "slots": pause_slots.duplicate()}, true)
	if phase == PHASE_PLAYING:
		_broadcast_snapshot(true, [])

func _send(peer_id: int, msg: Dictionary, reliable: bool = true) -> void:
	if link != null:
		link.send(peer_id, msg, reliable)

func _broadcast(msg: Dictionary, reliable: bool) -> void:
	if link != null:
		link.broadcast(msg, reliable)

func _reject(peer_id: int, reason: String) -> void:
	_send(peer_id, {"type": "reject", "reason": reason})
	# Leave the socket up until the client reads the reason and closes.
	# disconnect_peer was dropping that packet.

func _drop_silent_peers() -> void:
	if link == null or phase == PHASE_IDLE:
		return
	var stale: Array[int] = []
	for slot in slots:
		var peer_id := int(slot.get("peer", 0))
		if peer_id <= 1 or not bool(slot.get("active", false)):
			continue
		var heard := float(_heard.get(peer_id, clock))
		if clock - heard > SILENCE_SECONDS:
			stale.append(peer_id)
	for peer_id in stale:
		_on_peer_left(peer_id)
		if link != null:
			link.disconnect_id(peer_id)

func _fail(reason: String) -> void:
	notice = reason
	close_reason = ""
	return_to_menu = false
	phase = PHASE_IDLE
	_connecting = false
	_was_connected = false
	if link != null:
		link.close()
		link = null

func _remote_closed(reason: String) -> void:
	notice = reason
	return_to_menu = true
	phase = PHASE_IDLE
	_connecting = false
	_was_connected = false
	sim = null
	replica = null
	if link != null:
		link.close()
		link = null

func _reset_quiet() -> void:
	link = null
	is_host = false
	phase = PHASE_IDLE
	_connecting = false
	_was_connected = false
	sim = null
	replica = null
	slots = []
	pending_events.clear()
	snapshot_buffer.clear()
	pause_slots.clear()
	sim_speed = 1

func _blend(older: Dictionary, newer: Dictionary, u: float) -> Dictionary:
	if typeof(older) != TYPE_DICTIONARY or typeof(newer) != TYPE_DICTIONARY:
		return newer
	if int(older.get("phase", -1)) != int(newer.get("phase", -2)):
		return newer.duplicate(true)
	var out: Dictionary = newer.duplicate(true)
	_blend_axis(out, older, "players", "x", u)
	_blend_axis(out, older, "enemies", "x", u)
	_blend_axis(out, older, "enemies", "y", u)
	_blend_axis(out, older, "projectiles", "x", u)
	_blend_axis(out, older, "projectiles", "y", u)
	return out

func _blend_axis(out: Dictionary, older: Dictionary, key: String, field: String, u: float) -> void:
	var previous := {}
	for row in older.get(key, []):
		if typeof(row) == TYPE_DICTIONARY:
			previous[int(row.get("id", -1))] = row
	var rows: Array = out.get(key, [])
	for i in rows.size():
		var row: Dictionary = rows[i]
		var prev = previous.get(int(row.get("id", -1)))
		if typeof(prev) != TYPE_DICTIONARY:
			continue
		row[field] = lerpf(float(prev.get(field, row[field])), float(row[field]), u)
		rows[i] = row
	out[key] = rows

func _slot(slot_id: int, peer_id: int, pname: String, ready: bool, active: bool, coat: int, skin: int = -1) -> Dictionary:
	return {
		"slot": slot_id,
		"peer": peer_id,
		"name": pname,
		"ready": ready,
		"active": active,
		"coat": coat,
		"skin": coat if skin < 0 else skin,
	}
