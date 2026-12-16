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
var pierce: int = 0
var max_range: float = 0.0
var origin_x: float = 0.0
var origin_y: float = 0.0
var hit_ids: Array[int] = []
## "pistol", "rifle", or "smg". The view picks the tracer from this.
var kind: String = "pistol"
## Ghost round from Spectral Rounds. Extra pierce and damage are already applied.
var spectral: bool = false
## Gun that fired this round. Empty for anything that is not a gunshot.
var weapon_id: String = ""
## Pellet, bat, stake, and moonbeam flags. Empty for a normal bullet.
var extra: Dictionary = {}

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
		"pierce": pierce,
		"max_range": max_range,
		"origin_x": origin_x,
		"origin_y": origin_y,
		"hit_ids": hit_ids.duplicate(),
		"kind": kind,
		"spectral": spectral,
		"weapon_id": weapon_id,
		"extra": extra.duplicate(),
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
	state.pierce = int(data.get("pierce", 0))
	state.max_range = float(data.get("max_range", 0.0))
	state.origin_x = float(data.get("origin_x", state.x))
	state.origin_y = float(data.get("origin_y", state.y))
	state.hit_ids = []
	for entry in data.get("hit_ids", []):
		state.hit_ids.append(int(entry))
	state.kind = str(data.get("kind", "pistol"))
	state.spectral = bool(data.get("spectral", false))
	state.weapon_id = str(data.get("weapon_id", ""))
	state.extra = (data.get("extra", {}) as Dictionary).duplicate()
	return state
