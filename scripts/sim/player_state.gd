extends RefCounted
class_name PlayerState

## Plain defender state. The simulation owns one of these per participant.
## Nothing here assumes which one is sitting at this machine.

var id: int = 0
var x: float = 0.0
## Where the defender is walking. The view reads this so the walk cycle matches.
var goal_x: float = 0.0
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
## False when their client has dropped. They stay on the roof but do not shoot.
var active: bool = true
var display_name: String = ""
## Index into the coat palette. 0 keeps the painted orange coat.
var coat: int = 0
## Character upgrades. Stacks are per defender, not shared.
var stacks: Dictionary = {}
var offer_ids: Array[String] = []
var reroll_available: bool = false
## True while this defender still owes a card for the current level-up.
var choosing: bool = false
## True once they have picked (or had no card left) for the current level-up.
var resolved: bool = false

func to_dict() -> Dictionary:
	var ids: Array = []
	for stack_id in stacks.keys():
		ids.append(str(stack_id))
	ids.sort()
	var counts: Array = []
	for stack_id in ids:
		counts.append(int(stacks.get(stack_id, 0)))
	var offers: Array = []
	for offer_id in offer_ids:
		offers.append(offer_id)
	return {
		"id": id,
		"x": x,
		"goal_x": goal_x,
		"weapon_id": weapon_id,
		"cooldown": cooldown,
		"priority_enemy_id": priority_enemy_id,
		"priority_time": priority_time,
		"ammo": ammo,
		"reload_left": reload_left,
		"reload_duration": reload_duration,
		"no_target_time": no_target_time,
		"active": active,
		"display_name": display_name,
		"coat": coat,
		"choosing": choosing,
		"resolved": resolved,
		"reroll_available": reroll_available,
		"offer_ids": offers,
		"upgrade_ids": ids,
		"upgrade_stacks": counts,
	}

static func from_dict(data: Dictionary) -> PlayerState:
	var state := PlayerState.new()
	state.id = int(data["id"])
	state.x = float(data["x"])
	state.goal_x = float(data.get("goal_x", state.x))
	state.weapon_id = str(data["weapon_id"])
	state.cooldown = float(data["cooldown"])
	state.priority_enemy_id = int(data["priority_enemy_id"])
	state.priority_time = float(data["priority_time"])
	state.ammo = int(data.get("ammo", 0))
	state.reload_left = float(data.get("reload_left", 0.0))
	state.reload_duration = float(data.get("reload_duration", 0.0))
	state.no_target_time = float(data.get("no_target_time", 0.0))
	state.active = bool(data.get("active", true))
	state.display_name = str(data.get("display_name", ""))
	state.coat = int(data.get("coat", 0))
	state.choosing = bool(data.get("choosing", false))
	state.resolved = bool(data.get("resolved", false))
	state.reroll_available = bool(data.get("reroll_available", false))
	state.offer_ids = []
	for entry in data.get("offer_ids", []):
		state.offer_ids.append(str(entry))
	state.stacks = {}
	var stack_ids: Array = data.get("upgrade_ids", [])
	var stack_counts: Array = data.get("upgrade_stacks", [])
	for i in stack_ids.size():
		state.stacks[str(stack_ids[i])] = int(stack_counts[i])
	return state
