extends Resource
class_name ProgressionData

## Team XP curve. [member level_xp] entry 0 is the XP to leave level 1, entry 1
## leaves level 2, and so on. Past the end of the list there are no more level-ups.

@export var level_xp: PackedFloat32Array = PackedFloat32Array()
## Critical hits start at this multiplier. Crit Damage stacks add to it.
@export var base_crit_multiplier: float = 1.5

func xp_to_reach(target_level: int) -> float:
	if target_level <= 1:
		return 0.0
	var total := 0.0
	var steps := target_level - 1
	for i in steps:
		if i >= level_xp.size():
			return INF
		total += float(level_xp[i])
	return total
