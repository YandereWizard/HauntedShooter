extends RefCounted
class_name TrapWorkshopTrigger

## Headless test-trigger simulation. The sandbox VFX reads the same result.

const Catalog := preload("res://scripts/traps_workshop/trap_workshop_catalog.gd")


static func make_dummy(kind: String = "haunted_dummy") -> Dictionary:
	return {
		"id": "yard_dummy",
		"name": "Yard Dummy",
		"kind": kind,
		"tags": ["zombie", "vampire", "ghost"],
		"hp": 120.0,
		"max_hp": 120.0,
		"x": 0.0,
		"y": 0.0,
		"airborne": false,
		"slowed": false,
		"weakened": false,
		"fire_mult": 1.0,
		"push": 0.0,
	}


static func fire(trap_id: String, tier: int, dummy: Dictionary = {}, extras: Array = []) -> Dictionary:
	var stats := Catalog.tier_row(trap_id, tier)
	if stats.is_empty():
		return {"ok": false, "error": "unknown trap"}
	var target := dummy.duplicate(true) if not dummy.is_empty() else make_dummy()
	var trap := Catalog.trap_row(trap_id)
	var damage := float(stats.get("damage", 0.0))
	var tags: Array = target.get("tags", [])
	var result := {
		"ok": true,
		"trap_id": trap_id,
		"tier": Catalog.clamp_tier(tier),
		"name": str(trap.get("name", trap_id)),
		"kind": str(trap.get("kind", "")),
		"burst": str(trap.get("burst", "POW!")),
		"damage": damage,
		"radius": float(stats.get("radius", 0.0)),
		"cooldown": float(stats.get("cooldown", 0.0)),
		"launched": false,
		"launch": 0.0,
		"pushed": 0.0,
		"weakened": false,
		"weaken": 0.0,
		"chained": 0,
		"slowed": false,
		"slow": 0.0,
		"fire_mult": 1.0,
		"hits": 1,
		"vfx": str(trap.get("kind", "")),
	}
	match str(trap.get("kind", "")):
		"launch":
			result["launched"] = true
			result["launch"] = float(stats.get("launch", 0.0))
			target["airborne"] = true
		"cone":
			result["pushed"] = float(stats.get("push", 0.0))
			target["push"] = result["pushed"]
			if _is_undead_special(tags):
				result["weakened"] = true
				result["weaken"] = float(stats.get("weaken", 0.0))
				target["weakened"] = true
				damage *= 1.0 + float(result["weaken"])
				result["damage"] = damage
		"chain":
			var chain_n := int(stats.get("chains", 1))
			var hops := 1
			for extra in extras:
				if hops >= chain_n:
					break
				if typeof(extra) == TYPE_DICTIONARY:
					hops += 1
			result["chained"] = hops
			result["hits"] = hops
		"slow":
			result["slowed"] = true
			result["slow"] = float(stats.get("slow", 0.0))
			result["fire_mult"] = float(stats.get("fire_mult", 2.0))
			target["slowed"] = true
			target["fire_mult"] = result["fire_mult"]
	target["hp"] = maxf(float(target.get("hp", 0.0)) - damage, 0.0)
	result["dummy"] = target
	result["dummy_hp"] = float(target.get("hp", 0.0))
	return result


static func fire_from_store(store: TrapWorkshopStore, trap_id: String, dummy: Dictionary = {}, extras: Array = []) -> Dictionary:
	if store == null:
		return {"ok": false, "error": "missing store"}
	return fire(trap_id, store.tier_of(trap_id), dummy, extras)


static func _is_undead_special(tags: Array) -> bool:
	for tag in tags:
		var word := str(tag)
		if word == "vampire" or word == "ghost":
			return true
	return false
