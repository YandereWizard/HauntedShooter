extends RefCounted
class_name EnemyState

var id: int = 0
var type_id: String = ""
var x: float = 0.0
var y: float = 0.0
var hp: float = 1.0
var attack_timer: float = 0.0
var attacking: bool = false

func to_dict() -> Dictionary:
	return {
		"id": id,
		"type_id": type_id,
		"x": x,
		"y": y,
		"hp": hp,
		"attack_timer": attack_timer,
		"attacking": attacking,
	}

static func from_dict(data: Dictionary) -> EnemyState:
	var state := EnemyState.new()
	state.id = int(data["id"])
	state.type_id = str(data["type_id"])
	state.x = float(data["x"])
	state.y = float(data["y"])
	state.hp = float(data["hp"])
	state.attack_timer = float(data["attack_timer"])
	state.attacking = bool(data["attacking"])
	return state
