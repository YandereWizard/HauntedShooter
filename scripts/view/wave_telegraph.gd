extends RefCounted
class_name WaveTelegraph

## Pre-wave special roster. Regular zombies stay off the strip so the badges
## only name the bodies that change a swap or an Armory buy. Any other id on
## the wave, including a later addition, shows up from the wave file alone.

const FODDER := "regular_zombie"


static func showing(sim: GameSimulation) -> bool:
	if sim == null:
		return false
	if sim.phase == GameSimulation.Phase.PREP:
		return not badges(sim).is_empty()
	return boss_quiet(sim) and not badges(sim).is_empty()


static func boss_quiet(sim: GameSimulation) -> bool:
	if sim == null or sim.phase != GameSimulation.Phase.COMBAT:
		return false
	if sim.boss_quiet_done or sim.spawn_queue.is_empty():
		return false
	var type_id := str(sim.spawn_queue[0])
	var data: EnemyData = sim.enemy_defs.get(type_id)
	return data != null and data.is_boss


static func caption(sim: GameSimulation) -> String:
	if boss_quiet(sim):
		return "The hill goes quiet"
	return "Coming up the hill"


static func wave_for(sim: GameSimulation) -> WaveData:
	if sim == null or sim.waves.is_empty():
		return null
	var index := clampi(sim.wave_index, 0, sim.waves.size() - 1)
	return sim.waves[index]


static func badges(sim: GameSimulation) -> Array:
	if sim == null:
		return []
	return specials_from_wave(wave_for(sim), sim.enemy_defs)


## Unique specials in wave order. Counts come from the authored roster, not
## the co-op scaled spawn queue, so the strip stays readable.
static func specials_from_wave(wave: WaveData, enemy_defs: Dictionary) -> Array:
	var out: Array = []
	if wave == null:
		return out
	var seen := {}
	for i in wave.enemy_ids.size():
		var type_id := str(wave.enemy_ids[i])
		var count := int(wave.enemy_counts[i]) if i < wave.enemy_counts.size() else 0
		_push(out, seen, type_id, count, enemy_defs)
	if wave.lead_with != "":
		_push(out, seen, wave.lead_with, 1, enemy_defs)
	return out


static func _push(out: Array, seen: Dictionary, type_id: String, count: int, enemy_defs: Dictionary) -> void:
	if type_id == "" or type_id == FODDER or count <= 0 or seen.has(type_id):
		return
	seen[type_id] = true
	var data: EnemyData = enemy_defs.get(type_id)
	var title := type_id.replace("_", " ").capitalize()
	var boss := false
	if data != null:
		if data.display_name != "":
			title = data.display_name
		boss = data.is_boss
	out.append({
		"id": type_id,
		"name": title,
		"count": count,
		"boss": boss,
	})
