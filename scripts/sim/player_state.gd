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
## Rounds left in the magazine. Reserve ammo is not tracked.
var ammo: int = 0
## Seconds left on the current reload. 0 means the defender is not reloading.
var reload_left: float = 0.0
## Full length of the reload that is in progress, for the progress bar.
var reload_duration: float = 0.0
## How long the defender has gone without a target. Drives the idle reload.
var no_target_time: float = 0.0

func to_dict() -> Dictionary:
	return {
		"id": id,
		"x": x,
		"weapon_id": weapon_id,
		"cooldown": cooldown,
		"priority_enemy_id": priority_enemy_id,
		"priority_time": priority_time,
		"ammo": ammo,
		"reload_left": reload_left,
		"reload_duration": reload_duration,
		"no_target_time": no_target_time,
	}

static func from_dict(data: Dictionary) -> PlayerState:
	var state := PlayerState.new()
	state.id = int(data["id"])
	state.x = float(data["x"])
	state.weapon_id = str(data["weapon_id"])
	state.cooldown = float(data["cooldown"])
	state.priority_enemy_id = int(data["priority_enemy_id"])
	state.priority_time = float(data["priority_time"])
	state.ammo = int(data.get("ammo", 0))
	state.reload_left = float(data.get("reload_left", 0.0))
	state.reload_duration = float(data.get("reload_duration", 0.0))
	state.no_target_time = float(data.get("no_target_time", 0.0))
	return state
