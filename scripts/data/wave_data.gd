extends Resource
class_name WaveData

## One fixed wave. [member enemy_ids] and [member enemy_counts] are parallel arrays.

@export var enemy_ids: PackedStringArray = PackedStringArray()
@export var enemy_counts: PackedInt32Array = PackedInt32Array()
@export var spawn_interval: float = 0.8
## Multiplier on this wave's enemy health, before the co-op player-count scale.
## 1.0 leaves the authored health alone. Later waves raise it a little.
@export var health_scale: float = 1.0
## If set, this enemy id is released as a block before the rest of the wave,
## so those monsters are already up the hill when the faster ones spawn.
@export var lead_with: String = ""
## Multiplier on move speed. 1.0 keeps the authored speed. Waves 1–20 stay at 1.
@export var speed_scale: float = 1.0
## 0 uses MatchConfig.max_live_enemies. A set piece can pack the hill tighter.
@export var live_cap: int = 0
## Empty for a normal wave. "choir" and "finale" mark the scripted set pieces.
@export var set_piece: String = ""
## Scales kill XP so this wave still pays about what it paid before the count cut.
@export var xp_mult: float = 1.0
## Scales kill coins so this wave still pays about what it paid before the count cut.
@export var coin_mult: float = 1.0

func total_count() -> int:
	var total := 0
	for count in enemy_counts:
		total += count
	return total
