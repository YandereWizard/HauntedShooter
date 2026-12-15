extends Resource
class_name WaveData

## One fixed wave. [member enemy_ids] and [member enemy_counts] are parallel arrays.

@export var enemy_ids: PackedStringArray = PackedStringArray()
@export var enemy_counts: PackedInt32Array = PackedInt32Array()
@export var spawn_interval: float = 0.8

func total_count() -> int:
	var total := 0
	for count in enemy_counts:
		total += count
	return total
