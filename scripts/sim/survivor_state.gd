extends RefCounted
class_name SurvivorState

## One neighbour standing in an upper window. Shared by the team.
## The slot never changes, and nothing in the fight can hurt them.

const OWNER_BASE := -200

var slot: int = 0
var owned: bool = false
## Defender who paid. Their wallet receives this window's kills.
var buyer_id: int = 0
var cooldown: float = 0.0
var ammo: int = 0
var reload_left: float = 0.0
var reload_duration: float = 0.0
var no_target_time: float = 0.0
var bloom: float = 0.0

static func owner_id_for(slot_index: int) -> int:
	return OWNER_BASE - slot_index


static func slot_from_owner(owner_id: int) -> int:
	if owner_id > OWNER_BASE or owner_id < OWNER_BASE - 8:
		return -1
	return OWNER_BASE - owner_id


func to_dict() -> Dictionary:
	return {
		"slot": slot,
		"owned": owned,
		"buyer_id": buyer_id,
		"cooldown": cooldown,
		"ammo": ammo,
		"reload_left": reload_left,
		"reload_duration": reload_duration,
		"no_target_time": no_target_time,
		"bloom": bloom,
	}


static func from_dict(data: Dictionary) -> SurvivorState:
	var state := SurvivorState.new()
	state.slot = int(data.get("slot", 0))
	state.owned = bool(data.get("owned", false))
	state.buyer_id = int(data.get("buyer_id", 0))
	state.cooldown = float(data.get("cooldown", 0.0))
	state.ammo = int(data.get("ammo", 0))
	state.reload_left = float(data.get("reload_left", 0.0))
	state.reload_duration = float(data.get("reload_duration", 0.0))
	state.no_target_time = float(data.get("no_target_time", 0.0))
	state.bloom = float(data.get("bloom", 0.0))
	return state
