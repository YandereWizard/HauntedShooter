extends Control
class_name ComicEmoteStage

## Playable comic emote stage: hold G or tap the wheel toggle, shout a taunt,
## and watch nearby AI hunters answer with matching speech-bubble callouts.

const Ink := preload("res://scripts/comic_emotes/comic_emote_ink.gd")
const Catalog := preload("res://scripts/comic_emotes/emote_catalog.gd")
const SessionScript := preload("res://scripts/comic_emotes/emote_session.gd")
const WheelScript := preload("res://scripts/comic_emotes/comic_radial_wheel.gd")
const BubbleScript := preload("res://scripts/comic_emotes/comic_speech_bubble.gd")
const HunterScript := preload("res://scripts/comic_emotes/comic_hunter_actor.gd")
const BackdropScript := preload("res://scripts/comic_emotes/comic_emote_backdrop.gd")

const COATS: Array[Color] = [Ink.CHERRY, Ink.TEAL, Ink.GOLD, Ink.VIOLET]
const HATS: Array[Color] = [Ink.GOLD, Ink.PUMPKIN, Ink.CHERRY, Ink.PINK]

var session: ComicEmoteSession
var wheel: ComicRadialWheel
var qa_freeze: bool = false

var _world: Node2D
var _backdrop: ComicEmoteBackdrop
var _hunters: Dictionary = {}
var _bubbles: Dictionary = {}
var _bubble_layer: Control
var _toggle: Button
var _status: Label
var _morale: Label
var _built: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	clip_contents = false
	_build()
	set_process(true)
	set_process_unhandled_input(true)


func _build() -> void:
	if _built:
		return
	_built = true
	session = SessionScript.new()
	session.setup_default_squad()
	session.emote_fired.connect(_on_emote_fired)
	session.reaction_fired.connect(_on_reaction_fired)
	session.morale_applied.connect(_on_morale_applied)

	_world = Node2D.new()
	add_child(_world)
	_backdrop = BackdropScript.new()
	_world.add_child(_backdrop)
	_spawn_hunters()

	wheel = WheelScript.new()
	add_child(wheel)
	wheel.slot_hovered.connect(_on_wheel_hovered)
	wheel.slot_confirmed.connect(_on_wheel_confirmed)
	wheel.closed.connect(_on_wheel_closed)

	_bubble_layer = Control.new()
	_bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_layer.clip_contents = false
	_bubble_layer.z_index = 8
	Ink.fill_rect(_bubble_layer)
	add_child(_bubble_layer)

	_toggle = Ink.ink_button("WHEEL  [G]", _on_toggle_pressed, Ink.GOLD, 220, 54)
	_toggle.position = Vector2(36, 990)
	add_child(_toggle)

	_status = Ink.shout_label("HOLD G TO OPEN THE TAUNT WHEEL", 22, Ink.CREAM)
	_status.position = Vector2(280, 1000)
	_status.size = Vector2(900, 36)
	add_child(_status)

	_morale = Ink.shout_label("", 22, Ink.GOLD)
	_morale.position = Vector2(1480, 36)
	_morale.size = Vector2(400, 40)
	_morale.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_morale)


func hunter_actor(hunter_id: int) -> ComicHunterActor:
	return _hunters.get(hunter_id, null)


func live_bubble_nodes() -> Array:
	return _bubbles.values()


func open_wheel() -> void:
	session.open_wheel()
	wheel.open_wheel()
	_status.text = "PICK A TAUNT"


func close_wheel() -> void:
	session.close_wheel()
	if wheel.wheel_open:
		wheel.close_wheel()
	_status.text = "HOLD G TO OPEN THE TAUNT WHEEL"


func fire_slot(index: int) -> Dictionary:
	var result := session.confirm_slot(index)
	if bool(result.get("ok", false)):
		close_wheel()
		_status.text = str(result.get("shout", ""))
	elif str(result.get("reason", "")) == "cooldown":
		_status.text = "TAUNT COOLING DOWN"
	return result


func prepare_qa_shot() -> void:
	qa_freeze = true
	open_wheel()
	session.hover_slot(1)
	wheel.set_hovered(1)
	var result := session.confirm_slot(1)
	session.force_reactions_now()
	session.freeze_bubbles_visible()
	_sync_bubbles()
	wheel.open_wheel()
	wheel.set_hovered(1)
	session.wheel_open = true
	if bool(result.get("ok", false)):
		_status.text = "NEED BACKUP!"
	_morale.text = "MORALE +5% FIRE RATE"
	for hunter_id in session.morale_active_ids():
		var actor: ComicHunterActor = hunter_actor(hunter_id)
		if actor != null:
			actor.set_morale_glow(true)


func _spawn_hunters() -> void:
	for i in session.hunters.size():
		var row: Dictionary = session.hunters[i]
		var actor: ComicHunterActor = HunterScript.new()
		actor.position = row.get("pos", Vector2.ZERO)
		actor.setup({
			"id": int(row.get("id", i)),
			"name": str(row.get("name", "Hunter")),
			"coat": COATS[i % COATS.size()],
			"hat": HATS[i % HATS.size()],
			"facing": -1.0 if i >= 2 else 1.0,
		})
		_world.add_child(actor)
		_hunters[int(row.get("id", i))] = actor


func _process(delta: float) -> void:
	if session == null:
		return
	if not qa_freeze:
		session.tick(delta)
	_sync_bubbles()
	if wheel.wheel_open:
		wheel.set_cooldown_ratio(session.cooldown_remaining() / SessionScript.EMOTE_COOLDOWN)
	_refresh_morale_chip()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_G and not event.echo:
		var held: bool = event.pressed
		if held:
			open_wheel()
		else:
			if Catalog.is_valid_slot(session.hovered_slot):
				fire_slot(session.hovered_slot)
			else:
				close_wheel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var slot := _slot_from_key(event.keycode)
		if slot >= 0:
			if not session.wheel_open:
				open_wheel()
			session.hover_slot(slot)
			wheel.set_hovered(slot)
			fire_slot(slot)
			get_viewport().set_input_as_handled()


func _slot_from_key(keycode: Key) -> int:
	match keycode:
		KEY_1:
			return 0
		KEY_2:
			return 1
		KEY_3:
			return 2
		KEY_4:
			return 3
		KEY_5:
			return 4
		KEY_6:
			return 5
		KEY_7:
			return 6
		KEY_8:
			return 7
		_:
			return -1


func _on_toggle_pressed() -> void:
	if session.wheel_open:
		close_wheel()
	else:
		open_wheel()


func _on_wheel_hovered(index: int) -> void:
	session.hover_slot(index)


func _on_wheel_confirmed(index: int) -> void:
	fire_slot(index)


func _on_wheel_closed() -> void:
	if session.wheel_open:
		session.close_wheel()


func _on_emote_fired(_payload: Dictionary) -> void:
	_sync_bubbles()


func _on_reaction_fired(_payload: Dictionary) -> void:
	_sync_bubbles()


func _on_morale_applied(hunter_ids: Array, _multiplier: float) -> void:
	_morale.text = "MORALE +5% FIRE RATE"
	for hunter_id in hunter_ids:
		var actor: ComicHunterActor = hunter_actor(int(hunter_id))
		if actor != null:
			actor.set_morale_glow(true)


func _refresh_morale_chip() -> void:
	if session.morale_active_ids().is_empty():
		if not qa_freeze:
			_morale.text = ""
			for hunter_id in _hunters.keys():
				var actor: ComicHunterActor = hunter_actor(int(hunter_id))
				if actor != null:
					actor.set_morale_glow(false)
	else:
		_morale.text = "MORALE +5% FIRE RATE"


func _sync_bubbles() -> void:
	var live_ids: Dictionary = {}
	for bubble in session.live_bubbles():
		var bubble_id := int(bubble.get("id", -1))
		live_ids[bubble_id] = true
		var node: ComicSpeechBubble = _bubbles.get(bubble_id, null)
		if node == null:
			node = BubbleScript.new()
			_bubble_layer.add_child(node)
			node.setup(bubble)
			_bubbles[bubble_id] = node
		var actor: ComicHunterActor = hunter_actor(int(bubble.get("speaker_id", -1)))
		var anchor := Vector2(960, 700)
		if actor != null:
			anchor = actor.bubble_anchor()
		node.apply_life(float(bubble.get("scale", 1.0)), float(bubble.get("alpha", 1.0)), float(bubble.get("bounce", 0.0)))
		var fitted := node.fitted_size()
		var pos := Vector2(anchor.x - fitted.x * 0.5, anchor.y - fitted.y - 10.0 + float(bubble.get("bounce", 0.0)))
		pos.x = clampf(pos.x, 18.0, 1920.0 - fitted.x - 18.0)
		pos.y = clampf(pos.y, 118.0, 860.0)
		node.position = pos
		node.point_tail_at(anchor)
	var stale: Array = []
	for bubble_id in _bubbles.keys():
		if not live_ids.has(bubble_id):
			stale.append(bubble_id)
	for bubble_id in stale:
		var node: ComicSpeechBubble = _bubbles[bubble_id]
		node.queue_free()
		_bubbles.erase(bubble_id)
