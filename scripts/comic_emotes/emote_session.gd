extends RefCounted
class_name ComicEmoteSession

## Wheel selection, emote cooldowns, speech-bubble timing, AI squad matching,
## and the brief 5% morale fire-rate buff.

const Catalog := preload("res://scripts/comic_emotes/emote_catalog.gd")

const EMOTE_COOLDOWN := 2.4
const BUBBLE_APPEAR := 0.18
const BUBBLE_HOLD := 2.35
const BUBBLE_FADE := 0.32
const BUBBLE_LIFE := BUBBLE_APPEAR + BUBBLE_HOLD + BUBBLE_FADE
const REACTION_DELAY := 0.22
const REACTION_STAGGER := 0.16
const MORALE_BONUS := 0.05
const MORALE_DURATION := 4.0
const MORALE_COOLDOWN := 9.0
const NEARBY_RADIUS := 780.0
const BASE_FIRE_RATE := 2.55

signal wheel_opened
signal wheel_closed
signal slot_hovered(index: int)
signal emote_fired(payload: Dictionary)
signal reaction_fired(payload: Dictionary)
signal morale_applied(hunter_ids: Array, multiplier: float)
signal bubble_expired(bubble_id: int)

var wheel_open: bool = false
var hovered_slot: int = -1
var selected_slot: int = -1
var last_emote_id: String = ""
var last_shout: String = ""
var emote_cooldown_left: float = 0.0
var morale_cooldown_left: float = 0.0
var g_held: bool = false

var hunters: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []
var pending_reactions: Array[Dictionary] = []
var _next_bubble_id: int = 1
var _morale_left: Dictionary = {}


func setup_default_squad() -> void:
	hunters = [
		_hunter(0, "You", false, Vector2(780, 910), BASE_FIRE_RATE),
		_hunter(1, "Agnes", true, Vector2(400, 918), BASE_FIRE_RATE),
		_hunter(2, "Barnaby", true, Vector2(1160, 918), BASE_FIRE_RATE),
		_hunter(3, "Goth", true, Vector2(1520, 926), BASE_FIRE_RATE),
	]
	_morale_left.clear()
	for hunter in hunters:
		_morale_left[int(hunter["id"])] = 0.0


func set_hunters(rows: Array) -> void:
	hunters.clear()
	_morale_left.clear()
	for row in rows:
		var hunter: Dictionary = row
		hunters.append(hunter.duplicate(true))
		_morale_left[int(hunter.get("id", hunters.size() - 1))] = 0.0


func hunter_by_id(hunter_id: int) -> Dictionary:
	for hunter in hunters:
		if int(hunter.get("id", -1)) == hunter_id:
			return hunter
	return {}


func player_hunter() -> Dictionary:
	for hunter in hunters:
		if not bool(hunter.get("ai", false)):
			return hunter
	if hunters.is_empty():
		return {}
	return hunters[0]


func open_wheel() -> bool:
	if wheel_open:
		return false
	wheel_open = true
	hovered_slot = -1
	wheel_opened.emit()
	return true


func close_wheel() -> bool:
	if not wheel_open:
		return false
	wheel_open = false
	hovered_slot = -1
	wheel_closed.emit()
	return true


func toggle_wheel() -> bool:
	if wheel_open:
		return close_wheel()
	return open_wheel()


func hover_slot(index: int) -> int:
	if not wheel_open:
		return -1
	if not Catalog.is_valid_slot(index):
		hovered_slot = -1
		slot_hovered.emit(-1)
		return -1
	hovered_slot = index
	slot_hovered.emit(index)
	return hovered_slot


func slot_from_direction(direction: Vector2, inner_radius: float = 78.0) -> int:
	if direction.length() < inner_radius:
		return -1
	var angle := direction.angle() + PI * 0.5
	if angle < 0.0:
		angle += TAU
	var slice := TAU / float(Catalog.SLOT_COUNT)
	return int(floor((angle + slice * 0.5) / slice)) % Catalog.SLOT_COUNT


func hold_g(pressed: bool) -> Dictionary:
	if pressed:
		g_held = true
		open_wheel()
		return {"ok": true, "action": "open"}
	g_held = false
	if wheel_open and Catalog.is_valid_slot(hovered_slot):
		var result := confirm_slot(hovered_slot)
		close_wheel()
		return result
	close_wheel()
	return {"ok": true, "action": "close"}


func confirm_hovered() -> Dictionary:
	if not wheel_open:
		return {"ok": false, "reason": "closed"}
	if not Catalog.is_valid_slot(hovered_slot):
		return {"ok": false, "reason": "no_slot"}
	var result := confirm_slot(hovered_slot)
	close_wheel()
	return result


func confirm_slot(index: int) -> Dictionary:
	if not Catalog.is_valid_slot(index):
		return {"ok": false, "reason": "invalid_slot"}
	if emote_cooldown_left > 0.0:
		return {
			"ok": false,
			"reason": "cooldown",
			"cooldown_left": emote_cooldown_left,
		}
	var speaker := player_hunter()
	if speaker.is_empty():
		return {"ok": false, "reason": "no_speaker"}
	selected_slot = index
	last_emote_id = Catalog.id_at(index)
	last_shout = Catalog.shout_at(index)
	emote_cooldown_left = EMOTE_COOLDOWN
	var bubble := _spawn_bubble(int(speaker["id"]), last_shout, false, index)
	var reactions := _queue_reactions(index, speaker)
	var morale := _try_morale(speaker)
	var payload := {
		"ok": true,
		"slot": index,
		"id": last_emote_id,
		"shout": last_shout,
		"speaker_id": int(speaker["id"]),
		"bubble_id": int(bubble["id"]),
		"reactions": reactions,
		"morale": morale,
	}
	emote_fired.emit(payload)
	return payload


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	emote_cooldown_left = maxf(0.0, emote_cooldown_left - delta)
	morale_cooldown_left = maxf(0.0, morale_cooldown_left - delta)
	for hunter_id in _morale_left.keys():
		_morale_left[hunter_id] = maxf(0.0, float(_morale_left[hunter_id]) - delta)
	_tick_reactions(delta)
	_tick_bubbles(delta)


func is_on_cooldown() -> bool:
	return emote_cooldown_left > 0.0


func cooldown_remaining() -> float:
	return emote_cooldown_left


func morale_multiplier(hunter_id: int) -> float:
	if float(_morale_left.get(hunter_id, 0.0)) > 0.0:
		return 1.0 + MORALE_BONUS
	return 1.0


func morale_remaining(hunter_id: int) -> float:
	return float(_morale_left.get(hunter_id, 0.0))


func effective_fire_rate(hunter_id: int) -> float:
	var hunter := hunter_by_id(hunter_id)
	var base := float(hunter.get("fire_rate", BASE_FIRE_RATE))
	return base * morale_multiplier(hunter_id)


func morale_active_ids() -> Array[int]:
	var out: Array[int] = []
	for hunter in hunters:
		var hunter_id := int(hunter.get("id", -1))
		if morale_remaining(hunter_id) > 0.0:
			out.append(hunter_id)
	return out


func nearby_ai(speaker: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var origin: Vector2 = speaker.get("pos", Vector2.ZERO)
	for hunter in hunters:
		if not bool(hunter.get("ai", false)):
			continue
		if int(hunter.get("id", -1)) == int(speaker.get("id", -2)):
			continue
		var pos: Vector2 = hunter.get("pos", Vector2.ZERO)
		if origin.distance_to(pos) <= NEARBY_RADIUS:
			out.append(hunter)
	return out


func live_bubbles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bubble in bubbles:
		if str(bubble.get("phase", "")) != "gone":
			out.append(bubble)
	return out


func bubble_by_id(bubble_id: int) -> Dictionary:
	for bubble in bubbles:
		if int(bubble.get("id", -1)) == bubble_id:
			return bubble
	return {}


func force_reactions_now() -> void:
	var queued := pending_reactions.duplicate(true)
	pending_reactions.clear()
	for row in queued:
		_fire_reaction(row)


func freeze_bubbles_visible() -> void:
	for bubble in bubbles:
		if str(bubble.get("phase", "")) == "gone":
			continue
		bubble["phase"] = "hold"
		bubble["age"] = BUBBLE_APPEAR + 0.05
		bubble["scale"] = 1.0
		bubble["alpha"] = 1.0
		bubble["bounce"] = 0.0


func _hunter(hunter_id: int, hunter_name: String, ai: bool, pos: Vector2, fire_rate: float) -> Dictionary:
	return {
		"id": hunter_id,
		"name": hunter_name,
		"ai": ai,
		"pos": pos,
		"fire_rate": fire_rate,
	}


func _spawn_bubble(speaker_id: int, text: String, reaction: bool, slot: int) -> Dictionary:
	var bubble := {
		"id": _next_bubble_id,
		"speaker_id": speaker_id,
		"text": text,
		"reaction": reaction,
		"slot": slot,
		"age": 0.0,
		"phase": "appear",
		"scale": 0.18,
		"alpha": 0.0,
		"bounce": 18.0,
	}
	_next_bubble_id += 1
	bubbles.append(bubble)
	return bubble


func _queue_reactions(slot: int, speaker: Dictionary) -> Array[Dictionary]:
	var queued: Array[Dictionary] = []
	var mates := nearby_ai(speaker)
	for i in mates.size():
		var mate: Dictionary = mates[i]
		var row := {
			"slot": slot,
			"speaker_id": int(mate["id"]),
			"text": Catalog.counter_for(slot, i),
			"delay": REACTION_DELAY + REACTION_STAGGER * float(i),
			"emote_id": Catalog.id_at(slot),
		}
		pending_reactions.append(row)
		queued.append(row.duplicate(true))
	return queued


func _try_morale(speaker: Dictionary) -> Dictionary:
	var ids: Array[int] = [int(speaker.get("id", 0))]
	for mate in nearby_ai(speaker):
		ids.append(int(mate.get("id", -1)))
	if morale_cooldown_left > 0.0:
		return {
			"applied": false,
			"reason": "cooldown",
			"multiplier": 1.0,
			"hunter_ids": ids,
			"cooldown_left": morale_cooldown_left,
		}
	for hunter_id in ids:
		_morale_left[hunter_id] = MORALE_DURATION
	morale_cooldown_left = MORALE_COOLDOWN
	morale_applied.emit(ids, 1.0 + MORALE_BONUS)
	return {
		"applied": true,
		"reason": "",
		"multiplier": 1.0 + MORALE_BONUS,
		"hunter_ids": ids,
		"duration": MORALE_DURATION,
		"cooldown": MORALE_COOLDOWN,
	}


func _tick_reactions(delta: float) -> void:
	var remain: Array[Dictionary] = []
	for row in pending_reactions:
		row["delay"] = float(row.get("delay", 0.0)) - delta
		if float(row["delay"]) <= 0.0:
			_fire_reaction(row)
		else:
			remain.append(row)
	pending_reactions = remain


func _fire_reaction(row: Dictionary) -> void:
	var bubble := _spawn_bubble(int(row.get("speaker_id", -1)), str(row.get("text", "")), true, int(row.get("slot", -1)))
	var payload := row.duplicate(true)
	payload["bubble_id"] = int(bubble["id"])
	reaction_fired.emit(payload)


func _tick_bubbles(delta: float) -> void:
	var remain: Array[Dictionary] = []
	for bubble in bubbles:
		bubble["age"] = float(bubble.get("age", 0.0)) + delta
		_refresh_bubble_pose(bubble)
		if str(bubble.get("phase", "")) == "gone":
			bubble_expired.emit(int(bubble.get("id", -1)))
		else:
			remain.append(bubble)
	bubbles = remain


func _refresh_bubble_pose(bubble: Dictionary) -> void:
	var age := float(bubble.get("age", 0.0))
	if age < BUBBLE_APPEAR:
		var t := clampf(age / BUBBLE_APPEAR, 0.0, 1.0)
		var overshoot := 1.18 if t > 0.62 else lerpf(0.18, 1.18, t / 0.62)
		if t > 0.62:
			overshoot = lerpf(1.18, 1.0, (t - 0.62) / 0.38)
		bubble["phase"] = "appear"
		bubble["scale"] = overshoot
		bubble["alpha"] = clampf(t * 1.4, 0.0, 1.0)
		bubble["bounce"] = lerpf(22.0, 0.0, t)
		return
	if age < BUBBLE_APPEAR + BUBBLE_HOLD:
		bubble["phase"] = "hold"
		bubble["scale"] = 1.0
		bubble["alpha"] = 1.0
		bubble["bounce"] = 0.0
		return
	if age < BUBBLE_LIFE:
		var fade_t := (age - BUBBLE_APPEAR - BUBBLE_HOLD) / BUBBLE_FADE
		bubble["phase"] = "fade"
		bubble["scale"] = lerpf(1.0, 0.86, fade_t)
		bubble["alpha"] = 1.0 - fade_t
		bubble["bounce"] = lerpf(0.0, -10.0, fade_t)
		return
	bubble["phase"] = "gone"
	bubble["scale"] = 0.0
	bubble["alpha"] = 0.0
	bubble["bounce"] = 0.0
