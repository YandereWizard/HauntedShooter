extends RefCounted
class_name PlayerState

## Plain defender state. The simulation owns one of these per participant.
## Nothing here assumes which one is the local human.

var id: int = 0
var x: float = 0.0
var weapon_id: String = ""
var cooldown: float = 0.0
var priority_enemy_id: int = -1
var priority_time: float = 0.0

func to_dict() -> Dictionary:
	return {
		"id": id,
		"x": x,
		"weapon_id": weapon_id,
		"cooldown": cooldown,
		"priority_enemy_id": priority_enemy_id,
		"priority_time": priority_time,
	}

static func from_dict(data: Dictionary) -> PlayerState:
	var state := PlayerState.new()
	state.id = int(data["id"])
	state.x = float(data["x"])
	state.weapon_id = str(data["weapon_id"])
	state.cooldown = float(data["cooldown"])
	state.priority_enemy_id = int(data["priority_enemy_id"])
	state.priority_time = float(data["priority_time"])
	return state
