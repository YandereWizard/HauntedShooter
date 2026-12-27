extends SceneTree

## Comic radial emote wheel, speech-bubble lifecycle, AI squad counters, and morale math.
##   godot --headless --path . -s res://tests/comic_emotes_test.gd

const Catalog := preload("res://scripts/comic_emotes/emote_catalog.gd")
const SessionScript := preload("res://scripts/comic_emotes/emote_session.gd")
const Ink := preload("res://scripts/comic_emotes/comic_emote_ink.gd")
const WheelScript := preload("res://scripts/comic_emotes/comic_radial_wheel.gd")
const BubbleScript := preload("res://scripts/comic_emotes/comic_speech_bubble.gd")
const StageScene := preload("res://scenes/comic_emotes/comic_emote_demo.tscn")

const EXPECTED_SHOUTS: Array[String] = [
	"EAT SILVER!",
	"NEED BACKUP!",
	"BOO-YAH!",
	"WATCH THE ROOF!",
	"RELOADIN'!",
	"BRING THE BOSS!",
	"NICE SHOT!",
	"SALT 'EM!",
]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	root.size = Vector2i(1920, 1080)
	var checks := [
		["catalog", _check_catalog()],
		["wheel_select", _check_wheel_select()],
		["hold_g", _check_hold_g()],
		["cooldown", _check_cooldown()],
		["bubbles", _check_bubble_lifecycle()],
		["squad", _check_squad_reactions()],
		["morale", _check_morale_math()],
		["range", _check_nearby_range()],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	var ui_message := await _check_ui()
	if ui_message != "":
		push_error(ui_message)
		print("FAIL ui: ", ui_message)
		failed = true
	else:
		print("PASS ui")
	if failed:
		quit(1)
		return
	print("COMIC EMOTES PASS")
	quit(0)


func _fresh() -> ComicEmoteSession:
	var session: ComicEmoteSession = SessionScript.new()
	session.setup_default_squad()
	return session


func _check_catalog() -> String:
	if Catalog.slot_count() != 8:
		return "catalog should expose 8 slots, got %d" % Catalog.slot_count()
	if Catalog.all_shouts() != EXPECTED_SHOUTS:
		return "catalog shouts mismatch: %s" % str(Catalog.all_shouts())
	for i in 8:
		if Catalog.shout_at(i) != EXPECTED_SHOUTS[i]:
			return "slot %d shout mismatch" % i
		if Catalog.wheel_label_at(i) == "":
			return "slot %d missing wheel label" % i
		if Catalog.counters_for(i).size() < 2:
			return "slot %d needs matching squad counters" % i
		if Catalog.id_at(i) == "":
			return "slot %d missing id" % i
	if Catalog.counter_for(1, 0) != "GOT YOUR SIX!":
		return "NEED BACKUP should call GOT YOUR SIX!"
	if Catalog.counter_for(1, 1) != "RIGHT BEHIND YA!":
		return "NEED BACKUP second counter should be RIGHT BEHIND YA!"
	if Catalog.counter_for(6, 0) != "RIGHT BEHIND YA!":
		return "NICE SHOT should call RIGHT BEHIND YA!"
	if Catalog.index_of("salt_em") != 7:
		return "salt_em should be slot 7"
	if Catalog.is_valid_slot(-1) or Catalog.is_valid_slot(8):
		return "invalid slots should be rejected"
	var counters := Catalog.all_counters()
	if "GOT YOUR SIX!" not in counters or "RIGHT BEHIND YA!" not in counters:
		return "squad counters must include GOT YOUR SIX! and RIGHT BEHIND YA!"
	return ""


func _check_wheel_select() -> String:
	var session := _fresh()
	if session.wheel_open:
		return "wheel should start closed"
	if not session.open_wheel():
		return "open_wheel should succeed"
	if session.open_wheel():
		return "opening an already open wheel should be a no-op"
	if session.hover_slot(3) != 3:
		return "hover_slot should store WATCH THE ROOF"
	if session.hovered_slot != 3:
		return "hovered slot not stored"
	if session.hover_slot(99) != -1:
		return "invalid hover should clear the slot"
	session.hover_slot(4)
	var up := session.slot_from_direction(Vector2(0, -120))
	if up != 0:
		return "up direction should select slot 0, got %d" % up
	var right := session.slot_from_direction(Vector2(120, 0))
	if right != 2:
		return "right direction should select slot 2, got %d" % right
	var down := session.slot_from_direction(Vector2(0, 120))
	if down != 4:
		return "down direction should select slot 4, got %d" % down
	var left := session.slot_from_direction(Vector2(-120, 0))
	if left != 6:
		return "left direction should select slot 6, got %d" % left
	if session.slot_from_direction(Vector2(8, 8)) != -1:
		return "dead-zone hover should select no slot"
	var fired := session.confirm_slot(4)
	if not bool(fired.get("ok", false)):
		return "confirm_slot 4 should fire RELOADIN'"
	if str(fired.get("shout", "")) != "RELOADIN'!":
		return "slot 4 shout mismatch"
	if session.last_emote_id != "reloadin":
		return "last emote id should be reloadin"
	if session.live_bubbles().is_empty():
		return "firing an emote should spawn a speech bubble"
	if str(session.live_bubbles()[0].get("text", "")) != "RELOADIN'!":
		return "player bubble text mismatch"
	var bad := session.confirm_slot(12)
	if bool(bad.get("ok", true)):
		return "invalid confirm should fail"
	session.close_wheel()
	if session.wheel_open:
		return "close_wheel should hide the wheel"
	if session.hover_slot(1) != -1:
		return "hover should fail while the wheel is closed"
	return ""


func _check_hold_g() -> String:
	var session := _fresh()
	var opened := session.hold_g(true)
	if str(opened.get("action", "")) != "open" or not session.wheel_open:
		return "pressing G should open the wheel"
	session.hover_slot(2)
	var released := session.hold_g(false)
	if not bool(released.get("ok", false)):
		return "releasing G on a hovered slot should fire"
	if str(released.get("shout", "")) != "BOO-YAH!":
		return "G release should fire the hovered shout"
	if session.wheel_open:
		return "releasing G should close the wheel"
	session.tick(SessionScript.EMOTE_COOLDOWN + 0.05)
	session.hold_g(true)
	var empty := session.hold_g(false)
	if str(empty.get("action", "")) != "close":
		return "releasing G with no hover should just close"
	if session.last_shout != "BOO-YAH!":
		return "empty G release should not fire a new emote"
	return ""


func _check_cooldown() -> String:
	var session := _fresh()
	var first := session.confirm_slot(0)
	if not bool(first.get("ok", false)):
		return "first emote should fire"
	if not session.is_on_cooldown():
		return "emote should enter cooldown"
	if session.cooldown_remaining() <= 0.0:
		return "cooldown remaining should be positive"
	var blocked := session.confirm_slot(1)
	if bool(blocked.get("ok", true)) or str(blocked.get("reason", "")) != "cooldown":
		return "second emote during cooldown should fail"
	if session.last_shout != "EAT SILVER!":
		return "blocked emote should not replace the last shout"
	session.tick(SessionScript.EMOTE_COOLDOWN * 0.5)
	if not session.is_on_cooldown():
		return "cooldown should still be active halfway through"
	session.tick(SessionScript.EMOTE_COOLDOWN)
	if session.is_on_cooldown():
		return "cooldown should expire after the full duration"
	var again := session.confirm_slot(7)
	if not bool(again.get("ok", false)):
		return "emote should fire again after cooldown"
	if session.last_shout != "SALT 'EM!":
		return "post-cooldown shout mismatch"
	return ""


func _check_bubble_lifecycle() -> String:
	var session := _fresh()
	var fired := session.confirm_slot(1)
	if not bool(fired.get("ok", false)):
		return "NEED BACKUP should fire for bubble lifecycle"
	var bubble_id := int(fired.get("bubble_id", -1))
	var bubble := session.bubble_by_id(bubble_id)
	if bubble.is_empty():
		return "spawned bubble missing from session"
	if str(bubble.get("phase", "")) != "appear":
		return "fresh bubble should start in appear"
	if float(bubble.get("alpha", 1.0)) > 0.05:
		return "fresh bubble should start nearly transparent"
	session.tick(SessionScript.BUBBLE_APPEAR + 0.02)
	bubble = session.bubble_by_id(bubble_id)
	if str(bubble.get("phase", "")) != "hold":
		return "bubble should enter hold after appear, got %s" % str(bubble.get("phase", ""))
	if not is_equal_approx(float(bubble.get("scale", 0.0)), 1.0):
		return "held bubble scale should settle at 1"
	if not is_equal_approx(float(bubble.get("alpha", 0.0)), 1.0):
		return "held bubble should be fully opaque"
	session.tick(SessionScript.BUBBLE_HOLD + 0.02)
	bubble = session.bubble_by_id(bubble_id)
	if str(bubble.get("phase", "")) != "fade":
		return "bubble should fade after hold, got %s" % str(bubble.get("phase", ""))
	if float(bubble.get("alpha", 1.0)) >= 1.0:
		return "fading bubble alpha should drop"
	session.tick(SessionScript.BUBBLE_FADE + 0.05)
	if not session.bubble_by_id(bubble_id).is_empty():
		return "expired bubble should leave the live list"
	session.force_reactions_now()
	session.tick(SessionScript.BUBBLE_LIFE + 0.05)
	if not session.live_bubbles().is_empty():
		return "all bubbles should expire after full lifetime"
	return ""


func _check_squad_reactions() -> String:
	var session := _fresh()
	var fired := session.confirm_slot(1)
	if not bool(fired.get("ok", false)):
		return "NEED BACKUP should fire for squad matching"
	var reactions: Array = fired.get("reactions", [])
	if reactions.size() != 3:
		return "three nearby AI hunters should queue reactions, got %d" % reactions.size()
	if str(reactions[0].get("text", "")) != "GOT YOUR SIX!":
		return "first AI should answer GOT YOUR SIX!"
	if str(reactions[1].get("text", "")) != "RIGHT BEHIND YA!":
		return "second AI should answer RIGHT BEHIND YA!"
	if str(reactions[2].get("text", "")) != "ON MY WAY!":
		return "third AI should answer ON MY WAY!"
	if session.live_bubbles().size() != 1:
		return "reactions should wait for their delay before popping"
	session.tick(SessionScript.REACTION_DELAY + 0.01)
	var texts := _bubble_texts(session)
	if "GOT YOUR SIX!" not in texts:
		return "first counter bubble missing after delay"
	session.tick(SessionScript.REACTION_STAGGER + 0.01)
	texts = _bubble_texts(session)
	if "RIGHT BEHIND YA!" not in texts:
		return "second counter bubble missing after stagger"
	session.force_reactions_now()
	texts = _bubble_texts(session)
	if "ON MY WAY!" not in texts:
		return "forced reactions should spawn remaining counters"
	for i in 8:
		var probe := _fresh()
		var result := probe.confirm_slot(i)
		var queued: Array = result.get("reactions", [])
		if queued.is_empty():
			return "slot %d queued no squad reactions" % i
		if str(queued[0].get("text", "")) != Catalog.counter_for(i, 0):
			return "slot %d first counter mismatch" % i
		if str(queued[0].get("emote_id", "")) != Catalog.id_at(i):
			return "slot %d reaction emote id mismatch" % i
	return ""


func _check_morale_math() -> String:
	var session := _fresh()
	if not is_equal_approx(session.morale_multiplier(0), 1.0):
		return "morale should start at 1.0"
	if not is_equal_approx(session.effective_fire_rate(0), SessionScript.BASE_FIRE_RATE):
		return "base fire rate mismatch"
	var fired := session.confirm_slot(2)
	var morale: Dictionary = fired.get("morale", {})
	if not bool(morale.get("applied", false)):
		return "first emote should apply morale"
	if not is_equal_approx(float(morale.get("multiplier", 0.0)), 1.05):
		return "morale multiplier should be 1.05"
	if not is_equal_approx(SessionScript.MORALE_BONUS, 0.05):
		return "morale bonus constant should be 5%"
	for hunter_id in [0, 1, 2, 3]:
		if not is_equal_approx(session.morale_multiplier(hunter_id), 1.05):
			return "hunter %d should receive the 5%% morale buff" % hunter_id
		var expected := SessionScript.BASE_FIRE_RATE * 1.05
		if not is_equal_approx(session.effective_fire_rate(hunter_id), expected):
			return "hunter %d fire rate should be base * 1.05" % hunter_id
	session.tick(SessionScript.EMOTE_COOLDOWN + 0.05)
	var second := session.confirm_slot(3)
	var blocked: Dictionary = second.get("morale", {})
	if bool(blocked.get("applied", true)):
		return "morale should refuse to stack while on cooldown"
	if str(blocked.get("reason", "")) != "cooldown":
		return "morale cooldown reason missing"
	if not is_equal_approx(session.morale_multiplier(0), 1.05):
		return "active morale should stay at 5% during its duration"
	session.tick(SessionScript.MORALE_DURATION + 0.05)
	if not is_equal_approx(session.morale_multiplier(0), 1.0):
		return "morale should expire after its duration"
	if not is_equal_approx(session.effective_fire_rate(0), SessionScript.BASE_FIRE_RATE):
		return "fire rate should return to base after morale expires"
	if session.morale_cooldown_left <= 0.0:
		return "morale cooldown should still be running after the buff ends"
	session.tick(SessionScript.EMOTE_COOLDOWN + 0.05)
	var third := session.confirm_slot(5)
	if bool(third.get("morale", {}).get("applied", true)):
		return "morale should stay locked until its cooldown ends"
	session.tick(SessionScript.MORALE_COOLDOWN)
	session.tick(SessionScript.EMOTE_COOLDOWN + 0.05)
	var fourth := session.confirm_slot(6)
	if not bool(fourth.get("morale", {}).get("applied", false)):
		return "morale should reapply after cooldown"
	if not is_equal_approx(session.effective_fire_rate(1), SessionScript.BASE_FIRE_RATE * 1.05):
		return "reapplied morale fire-rate math mismatch"
	return ""


func _check_nearby_range() -> String:
	var session := _fresh()
	session.set_hunters([
		{"id": 0, "name": "You", "ai": false, "pos": Vector2(100, 100), "fire_rate": 2.55},
		{"id": 1, "name": "Near", "ai": true, "pos": Vector2(180, 120), "fire_rate": 2.55},
		{"id": 2, "name": "Far", "ai": true, "pos": Vector2(1800, 900), "fire_rate": 2.55},
	])
	var fired := session.confirm_slot(0)
	var reactions: Array = fired.get("reactions", [])
	if reactions.size() != 1:
		return "only the nearby AI should react, got %d" % reactions.size()
	if int(reactions[0].get("speaker_id", -1)) != 1:
		return "far AI should not answer the callout"
	var morale_ids: Array = fired.get("morale", {}).get("hunter_ids", [])
	if 2 in morale_ids:
		return "far AI should not receive the morale buff"
	if 1 not in morale_ids or 0 not in morale_ids:
		return "player and nearby AI should receive morale"
	if not is_equal_approx(session.morale_multiplier(2), 1.0):
		return "far hunter morale should stay at 1.0"
	return ""


func _check_ui() -> String:
	var wheel: ComicRadialWheel = WheelScript.new()
	root.add_child(wheel)
	wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	await process_frame
	wheel.open_wheel()
	await process_frame
	await process_frame
	if wheel.slot_count() != 8:
		wheel.queue_free()
		return "wheel should have 8 slots"
	for i in 8:
		if wheel.slot_shout(i) != EXPECTED_SHOUTS[i]:
			wheel.queue_free()
			return "wheel slot %d shout mismatch" % i
		if wheel.slot_label_text(i) != Catalog.wheel_label_at(i):
			wheel.queue_free()
			return "wheel slot %d label mismatch" % i
		if not wheel.label_fits(i):
			wheel.queue_free()
			return "wheel slot %d label is clipped" % i
	wheel.set_hovered(1)
	await process_frame
	if wheel.hub_text() != "NEED BACKUP!":
		wheel.queue_free()
		return "hub should show the hovered shout"
	if not wheel.hub_fits():
		wheel.queue_free()
		return "hub shout is clipped"
	if not wheel.all_labels_fit():
		wheel.queue_free()
		return "one or more wheel labels are clipped"
	var hover_up := wheel.hover_at_global(wheel.center_point + Vector2(0, -180) + wheel.global_position)
	if hover_up != 0:
		wheel.queue_free()
		return "wheel hover up should be slot 0, got %d" % hover_up
	wheel.queue_free()
	await process_frame

	var bubble: ComicSpeechBubble = BubbleScript.new()
	root.add_child(bubble)
	await process_frame
	bubble.setup({"id": 9, "speaker_id": 0, "text": "WATCH THE ROOF!", "reaction": false})
	await process_frame
	bubble.point_tail_at(bubble.global_position + Vector2(bubble.size.x * 0.5, bubble.size.y + 80.0))
	if bubble.shout != "WATCH THE ROOF!":
		bubble.queue_free()
		return "bubble shout mismatch"
	if not bubble.text_fits():
		bubble.queue_free()
		return "speech bubble text is clipped: %s" % bubble.shout
	if bubble.fitted_size().x < 220.0:
		bubble.queue_free()
		return "speech bubble is narrower than its shout"
	bubble.setup({"id": 10, "speaker_id": 1, "text": "RIGHT BEHIND YA!", "reaction": true})
	await process_frame
	if not bubble.text_fits():
		bubble.queue_free()
		return "reaction bubble text is clipped"
	bubble.queue_free()
	await process_frame

	var packed := StageScene.instantiate()
	root.add_child(packed)
	await process_frame
	await process_frame
	var stage: ComicEmoteStage = packed
	if stage.session == null or stage.wheel == null:
		stage.queue_free()
		return "stage failed to build session and wheel"
	stage.open_wheel()
	await process_frame
	if not stage.session.wheel_open or not stage.wheel.wheel_open:
		stage.queue_free()
		return "stage toggle/open should show the wheel"
	stage.session.hover_slot(1)
	stage.wheel.set_hovered(1)
	var fired := stage.fire_slot(1)
	if not bool(fired.get("ok", false)):
		stage.queue_free()
		return "stage fire_slot should succeed"
	stage.session.force_reactions_now()
	stage.session.freeze_bubbles_visible()
	await process_frame
	await process_frame
	var nodes := stage.live_bubble_nodes()
	if nodes.size() < 4:
		stage.queue_free()
		return "stage should show player bubble plus three squad replies, got %d" % nodes.size()
	for node in nodes:
		var bubble_node: ComicSpeechBubble = node
		if not bubble_node.text_fits():
			stage.queue_free()
			return "stage bubble clipped: %s" % bubble_node.shout
	if stage.hunter_actor(0) == null or stage.hunter_actor(3) == null:
		stage.queue_free()
		return "stage should spawn four hunters"
	stage.prepare_qa_shot()
	await process_frame
	if not stage.wheel.wheel_open:
		stage.queue_free()
		return "QA shot should keep the radial wheel open"
	if stage.live_bubble_nodes().size() < 4:
		stage.queue_free()
		return "QA shot should keep speech bubbles visible"
	stage.queue_free()
	return ""


func _bubble_texts(session: ComicEmoteSession) -> Array[String]:
	var out: Array[String] = []
	for bubble in session.live_bubbles():
		out.append(str(bubble.get("text", "")))
	return out
