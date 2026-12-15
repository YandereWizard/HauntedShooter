extends RefCounted
class_name ProjectileState

var id: int = 0
var owner_id: int = 0
var x: float = 0.0
var y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var damage: float = 0.0
var age: float = 0.0

func to_dict() -> Dictionary:
	return {
		"id": id,
		"owner_id": owner_id,
		"x": x,
		"y": y,
		"vx": vx,
		"vy": vy,
		"damage": damage,
		"age": age,
	}

static func from_dict(data: Dictionary) -> ProjectileState:
	var state := ProjectileState.new()
	state.id = int(data["id"])
	state.owner_id = int(data["owner_id"])
	state.x = float(data["x"])
	state.y = float(data["y"])
	state.vx = float(data["vx"])
	state.vy = float(data["vy"])
	state.damage = float(data["damage"])
	state.age = float(data["age"])
	return state
