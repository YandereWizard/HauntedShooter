extends RefCounted
class_name KeybindRemapManager

## Persistent keyboard and gamepad binds. Saves under user://controls_config.json,
## reports conflicts, and can snap every action back to the comic defaults.

signal binds_changed
signal conflict_detected(action: String, other: String, device: String)

const DEVICE_KEYBOARD := "keyboard"
const DEVICE_GAMEPAD := "gamepad"

const ACTIONS: Array[String] = [
	"move_up",
	"move_down",
	"move_left",
	"move_right",
	"fire",
	"reload",
	"ability",
	"place_trap",
	"cycle_weapon_next",
	"cycle_weapon_prev",
	"cycle_trap_next",
	"cycle_trap_prev",
	"pause",
]

const ACTION_LABELS := {
	"move_up": "Move Up",
	"move_down": "Move Down",
	"move_left": "Move Left",
	"move_right": "Move Right",
	"fire": "Fire",
	"reload": "Reload",
	"ability": "Ability",
	"place_trap": "Place Trap",
	"cycle_weapon_next": "Next Weapon",
	"cycle_weapon_prev": "Prev Weapon",
	"cycle_trap_next": "Next Trap",
	"cycle_trap_prev": "Prev Trap",
	"pause": "Pause",
}

var binds: Dictionary = {}
var last_conflict: Dictionary = {}


func _init() -> void:
	binds = default_binds()


static func default_binds() -> Dictionary:
	return {
		"move_up": _pair(_key(KEY_W), _joy_axis(JOY_AXIS_LEFT_Y, -1.0)),
		"move_down": _pair(_key(KEY_S), _joy_axis(JOY_AXIS_LEFT_Y, 1.0)),
		"move_left": _pair(_key(KEY_A), _joy_axis(JOY_AXIS_LEFT_X, -1.0)),
		"move_right": _pair(_key(KEY_D), _joy_axis(JOY_AXIS_LEFT_X, 1.0)),
		"fire": _pair(_mouse(MOUSE_BUTTON_LEFT), _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)),
		"reload": _pair(_key(KEY_R), _joy_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)),
		"ability": _pair(_key(KEY_E), _joy_button(JOY_BUTTON_X)),
		"place_trap": _pair(_key(KEY_T), _joy_button(JOY_BUTTON_B)),
		"cycle_weapon_next": _pair(_key(KEY_BRACKETRIGHT), _joy_button(JOY_BUTTON_RIGHT_SHOULDER)),
		"cycle_weapon_prev": _pair(_key(KEY_BRACKETLEFT), _joy_button(JOY_BUTTON_LEFT_SHOULDER)),
		"cycle_trap_next": _pair(_key(KEY_G), _joy_button(JOY_BUTTON_DPAD_RIGHT)),
		"cycle_trap_prev": _pair(_key(KEY_F), _joy_button(JOY_BUTTON_DPAD_LEFT)),
		"pause": _pair(_key(KEY_ESCAPE), _joy_button(JOY_BUTTON_START)),
	}


func action_label(action: String) -> String:
	return str(ACTION_LABELS.get(action, action))


func binding(action: String, device: String) -> Dictionary:
	var row: Variant = binds.get(action, {})
	if typeof(row) != TYPE_DICTIONARY:
		return {}
	var slot: Variant = (row as Dictionary).get(device, {})
	if typeof(slot) != TYPE_DICTIONARY:
		return {}
	return (slot as Dictionary).duplicate(true)


func glyph_token(action: String, device: String) -> String:
	return token_for(binding(action, device))


func keyboard_glyph(action: String) -> String:
	return "[%s]" % glyph_token(action, DEVICE_KEYBOARD)


func gamepad_glyph(action: String) -> String:
	return "(%s)" % glyph_token(action, DEVICE_GAMEPAD)


func detect_conflict(action: String, device: String, event_bind: Dictionary) -> String:
	var needle := _conflict_key(event_bind)
	if needle == "":
		return ""
	for other in ACTIONS:
		if other == action:
			continue
		var current := binding(other, device)
		if _conflict_key(current) == needle:
			return other
	return ""


func rebind(action: String, device: String, event_bind: Dictionary, allow_swap: bool = false) -> Dictionary:
	last_conflict = {}
	if not ACTIONS.has(action):
		return {"ok": false, "reason": "unknown_action"}
	if device != DEVICE_KEYBOARD and device != DEVICE_GAMEPAD:
		return {"ok": false, "reason": "unknown_device"}
	if event_bind.is_empty() or str(event_bind.get("kind", "")) == "":
		return {"ok": false, "reason": "empty_bind"}
	var other := detect_conflict(action, device, event_bind)
	if other != "":
		last_conflict = {"action": action, "other": other, "device": device}
		conflict_detected.emit(action, other, device)
		if not allow_swap:
			return {"ok": false, "reason": "conflict", "conflict_with": other}
		var previous := binding(action, device)
		_set_binding(other, device, previous)
	_set_binding(action, device, event_bind)
	binds_changed.emit()
	return {"ok": true, "swapped_with": other}


func remap_from_event(action: String, event: InputEvent, allow_swap: bool = false) -> Dictionary:
	var parsed := bind_from_event(event)
	if parsed.is_empty():
		return {"ok": false, "reason": "unsupported_event"}
	var device := DEVICE_GAMEPAD if str(parsed.get("kind", "")).begins_with("joy") else DEVICE_KEYBOARD
	return rebind(action, device, parsed, allow_swap)


func reset_to_defaults() -> void:
	binds = default_binds()
	last_conflict = {}
	binds_changed.emit()


func save() -> bool:
	return InputConfigStore.merge_section("binds", _serialize_binds())


func load_from_disk() -> bool:
	var stored := InputConfigStore.section("binds")
	if stored.is_empty():
		binds = default_binds()
		return false
	binds = default_binds()
	for action in ACTIONS:
		if not stored.has(action):
			continue
		var row: Variant = stored[action]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var incoming: Dictionary = row
		if typeof(incoming.get(DEVICE_KEYBOARD, {})) == TYPE_DICTIONARY:
			var kb: Dictionary = incoming[DEVICE_KEYBOARD]
			if not kb.is_empty():
				_set_binding(action, DEVICE_KEYBOARD, kb)
		if typeof(incoming.get(DEVICE_GAMEPAD, {})) == TYPE_DICTIONARY:
			var pad: Dictionary = incoming[DEVICE_GAMEPAD]
			if not pad.is_empty():
				_set_binding(action, DEVICE_GAMEPAD, pad)
	binds_changed.emit()
	return true


func apply_to_input_map() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		InputMap.action_erase_events(action)
		_add_event(action, binding(action, DEVICE_KEYBOARD))
		_add_event(action, binding(action, DEVICE_GAMEPAD))
	# Keep the project's original ability / trap names wired to the same defaults
	# when those actions already exist, without rewriting project.godot.
	_sync_legacy("ability")
	_sync_legacy("place_trap")


func bind_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return {}
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code == KEY_NONE:
			return {}
		return _key(code)
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if not mouse.pressed:
			return {}
		return _mouse(mouse.button_index)
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if not button.pressed:
			return {}
		return _joy_button(button.button_index)
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) < 0.6:
			return {}
		return _joy_axis(motion.axis, 1.0 if motion.axis_value > 0.0 else -1.0)
	return {}


static func token_for(event_bind: Dictionary) -> String:
	var kind := str(event_bind.get("kind", ""))
	var code := int(event_bind.get("code", 0))
	match kind:
		"key":
			match code:
				KEY_BRACKETLEFT:
					return "["
				KEY_BRACKETRIGHT:
					return "]"
				KEY_ESCAPE:
					return "ESC"
				KEY_SPACE:
					return "SPACE"
			var label := OS.get_keycode_string(code)
			if label == "":
				return str(code)
			return label.to_upper()
		"mouse":
			match code:
				MOUSE_BUTTON_LEFT:
					return "LMB"
				MOUSE_BUTTON_RIGHT:
					return "RMB"
				MOUSE_BUTTON_MIDDLE:
					return "MMB"
				MOUSE_BUTTON_WHEEL_UP:
					return "MWU"
				MOUSE_BUTTON_WHEEL_DOWN:
					return "MWD"
				_:
					return "M%d" % code
		"joy_button":
			return _joy_button_token(code)
		"joy_axis":
			return _joy_axis_token(code, float(event_bind.get("value", 1.0)))
		_:
			return "?"


static func _joy_button_token(code: int) -> String:
	match code:
		JOY_BUTTON_A:
			return "A"
		JOY_BUTTON_B:
			return "B"
		JOY_BUTTON_X:
			return "X"
		JOY_BUTTON_Y:
			return "Y"
		JOY_BUTTON_LEFT_SHOULDER:
			return "LB"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "RB"
		JOY_BUTTON_BACK:
			return "Back"
		JOY_BUTTON_START:
			return "Start"
		JOY_BUTTON_LEFT_STICK:
			return "LS"
		JOY_BUTTON_RIGHT_STICK:
			return "RS"
		JOY_BUTTON_DPAD_UP:
			return "D-Up"
		JOY_BUTTON_DPAD_DOWN:
			return "D-Down"
		JOY_BUTTON_DPAD_LEFT:
			return "D-Left"
		JOY_BUTTON_DPAD_RIGHT:
			return "D-Right"
		_:
			return "B%d" % code


static func _joy_axis_token(code: int, value: float) -> String:
	match code:
		JOY_AXIS_LEFT_X:
			return "LS-L" if value < 0.0 else "LS-R"
		JOY_AXIS_LEFT_Y:
			return "LS-U" if value < 0.0 else "LS-D"
		JOY_AXIS_RIGHT_X:
			return "RS-L" if value < 0.0 else "RS-R"
		JOY_AXIS_RIGHT_Y:
			return "RS-U" if value < 0.0 else "RS-D"
		JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		_:
			return "Ax%d" % code


func _set_binding(action: String, device: String, event_bind: Dictionary) -> void:
	if not binds.has(action) or typeof(binds[action]) != TYPE_DICTIONARY:
		binds[action] = {}
	var row: Dictionary = binds[action]
	row[device] = event_bind.duplicate(true)
	binds[action] = row


func _serialize_binds() -> Dictionary:
	var out := {}
	for action in ACTIONS:
		out[action] = {
			DEVICE_KEYBOARD: binding(action, DEVICE_KEYBOARD),
			DEVICE_GAMEPAD: binding(action, DEVICE_GAMEPAD),
		}
	return out


func _add_event(action: String, event_bind: Dictionary) -> void:
	var event := event_from_bind(event_bind)
	if event != null:
		InputMap.action_add_event(action, event)


func event_from_bind(event_bind: Dictionary) -> InputEvent:
	var kind := str(event_bind.get("kind", ""))
	var code := int(event_bind.get("code", 0))
	match kind:
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = code as Key
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = code as MouseButton
			return mouse
		"joy_button":
			var button := InputEventJoypadButton.new()
			button.button_index = code as JoyButton
			return button
		"joy_axis":
			var motion := InputEventJoypadMotion.new()
			motion.axis = code as JoyAxis
			motion.axis_value = float(event_bind.get("value", 1.0))
			return motion
		_:
			return null


func _sync_legacy(action: String) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	_add_event(action, binding(action, DEVICE_KEYBOARD))
	_add_event(action, binding(action, DEVICE_GAMEPAD))


func _conflict_key(event_bind: Dictionary) -> String:
	var kind := str(event_bind.get("kind", ""))
	if kind == "":
		return ""
	if kind == "joy_axis":
		return "%s:%d:%s" % [kind, int(event_bind.get("code", 0)), str(signf(float(event_bind.get("value", 1.0))))]
	return "%s:%d" % [kind, int(event_bind.get("code", 0))]


static func _pair(keyboard: Dictionary, gamepad: Dictionary) -> Dictionary:
	return {DEVICE_KEYBOARD: keyboard, DEVICE_GAMEPAD: gamepad}


static func _key(code: int) -> Dictionary:
	return {"kind": "key", "code": code}


static func _mouse(code: int) -> Dictionary:
	return {"kind": "mouse", "code": code}


static func _joy_button(code: int) -> Dictionary:
	return {"kind": "joy_button", "code": code}


static func _joy_axis(code: int, value: float) -> Dictionary:
	return {"kind": "joy_axis", "code": code, "value": value}
