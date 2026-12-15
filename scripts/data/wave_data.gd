extends Resource
class_name WaveData

## One fixed wave. [member enemy_ids] and [member enemy_counts] are parallel arrays.

@export var enemy_ids: PackedStringArray = PackedStringArray()
@export var enemy_counts: PackedInt32Array = PackedInt32Array()
@export var spawn_interval: float = 0.8
## If set, this enemy id is released as a block before the rest of the wave,
## so those monsters are already up the hill when the faster ones spawn.
@export var lead_with: String = ""

func total_count() -> int:
	var total := 0
	for count in enemy_counts:
		total += count
	return total
