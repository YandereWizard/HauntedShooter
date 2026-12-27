extends RefCounted
class_name WaveSandboxConfig

## Custom wave composition, difficulty skulls, spawn timeline, and HSW share codes.

const VERSION := 1
const SHARE_PREFIX := "HSW-"
const MAX_COUNT := 24
const STORE_DEFAULT := "user://custom_waves.json"

const PACING_CALM := "CALM"
const PACING_NORMAL := "NORMAL"
const PACING_FRENZY := "FRENZY"
const PACINGS: Array[String] = [PACING_CALM, PACING_NORMAL, PACING_FRENZY]

const ENEMY_IDS: Array[String] = [
	"shambler",
	"runner",
	"pumpkin_brute",
	"chapel_ghost",
	"rindwalker",
	"choirless_bishop",
]

const MUTATOR_IDS: Array[String] = [
	"big_heads",
	"low_gravity",
	"turbo_speed",
	"infinite_ammo",
	"double_drops",
]

const ENEMIES := {
	"shambler": {
		"id": "shambler",
		"name": "Shambler",
		"game_id": "regular_zombie",
		"threat": 1.0,
		"blurb": "Slow porch-climber. Easy to line up, stubborn enough to keep coming.",
	},
	"runner": {
		"id": "runner",
		"name": "Runner",
		"game_id": "ghoul",
		"threat": 1.35,
		"blurb": "A clawed speedster that treats the lawn like a racetrack.",
	},
	"pumpkin_brute": {
		"id": "pumpkin_brute",
		"name": "Pumpkin Brute",
		"game_id": "heavy_zombie",
		"threat": 2.4,
		"blurb": "Chunky harvest muscle. Wide, armored, and fond of doorframes.",
	},
	"chapel_ghost": {
		"id": "chapel_ghost",
		"name": "Chapel Ghost",
		"game_id": "banshee",
		"threat": 2.1,
		"blurb": "A floating gossip from the chapel loft. Phases, shrieks, hurries friends.",
	},
	"rindwalker": {
		"id": "rindwalker",
		"name": "The Rindwalker",
		"game_id": "rindwalker",
		"threat": 3.8,
		"blurb": "Pumpkin paladin with a thick rind and a very serious headbutt.",
	},
	"choirless_bishop": {
		"id": "choirless_bishop",
		"name": "The Choirless Bishop",
		"game_id": "choirless_bishop",
		"threat": 9.5,
		"blurb": "Hovering chapel boss. Brass notes, empty choir, enormous health.",
	},
}

const MUTATORS := {
	"big_heads": {
		"id": "big_heads",
		"name": "Big Heads",
		"blurb": "Comic melon skulls. Easier bonks, sillier silhouettes.",
		"score": -1.2,
	},
	"low_gravity": {
		"id": "low_gravity",
		"name": "Low Gravity",
		"blurb": "The hill goes floaty. Climbers hang in the air a beat longer.",
		"score": -1.6,
	},
	"turbo_speed": {
		"id": "turbo_speed",
		"name": "Turbo Speed",
		"blurb": "Everyone zooms. The lawn becomes a cartoon stampede.",
		"score": 5.0,
	},
	"infinite_ammo": {
		"id": "infinite_ammo",
		"name": "Infinite Ammo",
		"blurb": "Magazines never empty. Reload is a rumor.",
		"score": -4.0,
	},
	"double_drops": {
		"id": "double_drops",
		"name": "Double Drops",
		"blurb": "Coins and candy rain twice as hard.",
		"score": -0.8,
	},
}

const PACING := {
	"CALM": {"id": "CALM", "name": "Calm", "interval": 1.15, "mult": 0.80, "blurb": "Wide gaps. Time to breathe and reload."},
	"NORMAL": {"id": "NORMAL", "name": "Normal", "interval": 0.80, "mult": 1.00, "blurb": "Classic hill cadence."},
	"FRENZY": {"id": "FRENZY", "name": "Frenzy", "interval": 0.42, "mult": 1.40, "blurb": "Tight bursts. The lawn fills fast."},
}

const PRESET_IDS: Array[String] = ["pumpkin_panic", "boss_rush", "ghost_town"]

const _ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const _PACING_INDEX := {"CALM": 0, "NORMAL": 1, "FRENZY": 2}

var wave_id: String = "custom"
var wave_name: String = "Custom Wave"
var counts: Dictionary = {}
var pacing: String = PACING_NORMAL
var mutators: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	wave_id = "custom"
	wave_name = "Custom Wave"
	counts = empty_counts()
	pacing = PACING_NORMAL
	mutators = empty_mutators()


static func empty_counts() -> Dictionary:
	var out := {}
	for enemy_id in ENEMY_IDS:
		out[enemy_id] = 0
	return out


static func empty_mutators() -> Dictionary:
	var out := {}
	for mutator_id in MUTATOR_IDS:
		out[mutator_id] = false
	return out


static func enemy_info(enemy_id: String) -> Dictionary:
	if ENEMIES.has(enemy_id):
		return ENEMIES[enemy_id]
	return {}


static func mutator_info(mutator_id: String) -> Dictionary:
	if MUTATORS.has(mutator_id):
		return MUTATORS[mutator_id]
	return {}


static func pacing_info(pacing_id: String) -> Dictionary:
	if PACING.has(pacing_id):
		return PACING[pacing_id]
	return PACING[PACING_NORMAL]


static func clamp_count(value: int) -> int:
	return clampi(value, 0, MAX_COUNT)


static func normalize_pacing(value: String) -> String:
	var key := value.strip_edges().to_upper()
	if key in PACINGS:
		return key
	return PACING_NORMAL


func set_count(enemy_id: String, value: int) -> void:
	if enemy_id not in ENEMY_IDS:
		return
	counts[enemy_id] = clamp_count(value)


func bump_count(enemy_id: String, delta: int) -> void:
	set_count(enemy_id, count_of(enemy_id) + delta)


func count_of(enemy_id: String) -> int:
	return clamp_count(int(counts.get(enemy_id, 0)))


func set_pacing(value: String) -> void:
	pacing = normalize_pacing(value)


func set_mutator(mutator_id: String, enabled: bool) -> void:
	if mutator_id not in MUTATOR_IDS:
		return
	mutators[mutator_id] = enabled


func toggle_mutator(mutator_id: String) -> void:
	set_mutator(mutator_id, not is_mutator_on(mutator_id))


func is_mutator_on(mutator_id: String) -> bool:
	return bool(mutators.get(mutator_id, false))


func total_count() -> int:
	var total := 0
	for enemy_id in ENEMY_IDS:
		total += count_of(enemy_id)
	return total


func spawn_interval() -> float:
	return float(pacing_info(pacing).get("interval", 0.80))


func threat_score() -> float:
	var raw := 0.0
	for enemy_id in ENEMY_IDS:
		raw += float(count_of(enemy_id)) * float(enemy_info(enemy_id).get("threat", 1.0))
	raw *= float(pacing_info(pacing).get("mult", 1.0))
	for mutator_id in MUTATOR_IDS:
		if is_mutator_on(mutator_id):
			raw += float(mutator_info(mutator_id).get("score", 0.0))
	return maxf(raw, 0.0)


## Estimated Difficulty Rating in 1–10 Skulls.
## Empty waves stay at 1. Score maps with 1 + round(threat / 8), then clamps.
func difficulty_rating() -> int:
	if total_count() <= 0:
		return 1
	var skulls := 1 + int(round(threat_score() / 8.0))
	return clampi(skulls, 1, 10)


func spawn_timeline() -> Array:
	var events: Array = []
	var interval := spawn_interval()
	var t := 0.0
	# Interleave archetypes so the preview strip shows a mixed climb, not six clumps.
	var remaining := {}
	var live: Array[String] = []
	for enemy_id in ENEMY_IDS:
		var n := count_of(enemy_id)
		remaining[enemy_id] = n
		if n > 0:
			live.append(enemy_id)
	while not live.is_empty():
		var next_live: Array[String] = []
		for enemy_id in live:
			if int(remaining[enemy_id]) <= 0:
				continue
			events.append({
				"t": snappedf(t, 0.001),
				"id": enemy_id,
				"name": str(enemy_info(enemy_id).get("name", enemy_id)),
				"game_id": str(enemy_info(enemy_id).get("game_id", enemy_id)),
			})
			remaining[enemy_id] = int(remaining[enemy_id]) - 1
			t += interval
			if int(remaining[enemy_id]) > 0:
				next_live.append(enemy_id)
		live = next_live
	return events


func duration_seconds() -> float:
	var n := total_count()
	if n <= 1:
		return 0.0
	return spawn_interval() * float(n - 1)


func to_dict() -> Dictionary:
	var enemy_rows: Array = []
	for enemy_id in ENEMY_IDS:
		enemy_rows.append({
			"id": enemy_id,
			"name": str(enemy_info(enemy_id).get("name", enemy_id)),
			"game_id": str(enemy_info(enemy_id).get("game_id", enemy_id)),
			"count": count_of(enemy_id),
		})
	var mutator_rows := {}
	for mutator_id in MUTATOR_IDS:
		mutator_rows[mutator_id] = is_mutator_on(mutator_id)
	var count_map := {}
	for enemy_id in ENEMY_IDS:
		count_map[enemy_id] = count_of(enemy_id)
	return {
		"id": wave_id,
		"name": wave_name,
		"counts": count_map,
		"enemies": enemy_rows,
		"pacing": pacing,
		"spawn_interval": spawn_interval(),
		"mutators": mutator_rows,
		"difficulty": difficulty_rating(),
		"threat": threat_score(),
		"total": total_count(),
		"duration": duration_seconds(),
		"share_code": export_share_code(),
		"timeline": spawn_timeline(),
	}


func from_dict(data: Dictionary) -> void:
	reset()
	wave_id = str(data.get("id", "custom"))
	wave_name = str(data.get("name", "Custom Wave"))
	if wave_name.strip_edges() == "":
		wave_name = "Custom Wave"
	var incoming_counts: Variant = data.get("counts", {})
	if incoming_counts is Dictionary:
		for enemy_id in ENEMY_IDS:
			set_count(enemy_id, int(incoming_counts.get(enemy_id, 0)))
	elif data.get("enemies", []) is Array:
		for row in data.get("enemies", []):
			if row is Dictionary:
				set_count(str(row.get("id", "")), int(row.get("count", 0)))
	set_pacing(str(data.get("pacing", PACING_NORMAL)))
	var incoming_mutators: Variant = data.get("mutators", {})
	if incoming_mutators is Dictionary:
		for mutator_id in MUTATOR_IDS:
			set_mutator(mutator_id, bool(incoming_mutators.get(mutator_id, false)))
	elif incoming_mutators is Array:
		for mutator_id in incoming_mutators:
			set_mutator(str(mutator_id), true)


func duplicate_config() -> WaveSandboxConfig:
	var copy := WaveSandboxConfig.new()
	copy.from_dict(to_dict())
	return copy


func export_share_code() -> String:
	var bytes := PackedByteArray()
	bytes.append(VERSION)
	for enemy_id in ENEMY_IDS:
		bytes.append(count_of(enemy_id))
	bytes.append(int(_PACING_INDEX.get(pacing, 1)))
	var bits := 0
	for i in MUTATOR_IDS.size():
		if is_mutator_on(MUTATOR_IDS[i]):
			bits |= 1 << i
	bytes.append(bits)
	bytes.append(_checksum(bytes))
	return SHARE_PREFIX + _encode32(bytes)


static func import_share_code(code: String) -> WaveSandboxConfig:
	var cleaned := code.strip_edges().to_upper().replace(" ", "")
	if cleaned.begins_with(SHARE_PREFIX):
		cleaned = cleaned.substr(SHARE_PREFIX.length())
	cleaned = cleaned.replace("-", "")
	var bytes := _decode32(cleaned)
	if bytes.size() != 10:
		return null
	if int(bytes[0]) != VERSION:
		return null
	if int(bytes[9]) != _checksum(bytes.slice(0, 9)):
		return null
	var wave := WaveSandboxConfig.new()
	wave.wave_id = "imported"
	wave.wave_name = "Imported Wave"
	for i in ENEMY_IDS.size():
		wave.set_count(ENEMY_IDS[i], int(bytes[1 + i]))
	var pacing_i := int(bytes[7])
	if pacing_i < 0 or pacing_i >= PACINGS.size():
		return null
	wave.set_pacing(PACINGS[pacing_i])
	var bits := int(bytes[8])
	for i in MUTATOR_IDS.size():
		wave.set_mutator(MUTATOR_IDS[i], (bits & (1 << i)) != 0)
	return wave


static func preset(preset_id: String) -> WaveSandboxConfig:
	var wave := WaveSandboxConfig.new()
	match preset_id:
		"pumpkin_panic":
			wave.wave_id = "pumpkin_panic"
			wave.wave_name = "Pumpkin Panic"
			wave.set_count("shambler", 6)
			wave.set_count("runner", 4)
			wave.set_count("pumpkin_brute", 10)
			wave.set_count("rindwalker", 5)
			wave.set_pacing(PACING_FRENZY)
			wave.set_mutator("big_heads", true)
			wave.set_mutator("turbo_speed", true)
		"boss_rush":
			wave.wave_id = "boss_rush"
			wave.wave_name = "Boss Rush"
			wave.set_count("runner", 2)
			wave.set_count("pumpkin_brute", 2)
			wave.set_count("chapel_ghost", 2)
			wave.set_count("rindwalker", 4)
			wave.set_count("choirless_bishop", 2)
			wave.set_pacing(PACING_NORMAL)
			wave.set_mutator("infinite_ammo", true)
		"ghost_town":
			wave.wave_id = "ghost_town"
			wave.wave_name = "Ghost Town"
			wave.set_count("shambler", 8)
			wave.set_count("chapel_ghost", 10)
			wave.set_pacing(PACING_CALM)
			wave.set_mutator("low_gravity", true)
		_:
			wave.wave_id = "custom"
			wave.wave_name = "Custom Wave"
	return wave


static func presets() -> Array:
	var out: Array = []
	for preset_id in PRESET_IDS:
		out.append(preset(preset_id).to_dict())
	return out


static func _checksum(bytes: PackedByteArray) -> int:
	var acc := 0x5A
	for i in bytes.size():
		acc = (acc + int(bytes[i]) * (i + 3) + 17) & 0xFF
		acc = ((acc << 1) | (acc >> 7)) & 0xFF
	return acc


static func _encode32(bytes: PackedByteArray) -> String:
	var buffer := 0
	var bits := 0
	var out := ""
	for i in bytes.size():
		buffer = (buffer << 8) | int(bytes[i])
		bits += 8
		while bits >= 5:
			bits -= 5
			out += _ALPHABET[(buffer >> bits) & 31]
	if bits > 0:
		out += _ALPHABET[(buffer << (5 - bits)) & 31]
	return out


static func _decode32(text: String) -> PackedByteArray:
	var buffer := 0
	var bits := 0
	var out := PackedByteArray()
	for i in text.length():
		var ch := text.substr(i, 1)
		var value := _ALPHABET.find(ch)
		if value < 0:
			# Accept Crockford aliases.
			if ch == "O":
				value = 0
			elif ch == "I" or ch == "L":
				value = 1
			else:
				return PackedByteArray()
		buffer = (buffer << 5) | value
		bits += 5
		if bits >= 8:
			bits -= 8
			out.append((buffer >> bits) & 0xFF)
	return out
