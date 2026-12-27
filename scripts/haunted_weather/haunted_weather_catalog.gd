extends RefCounted
class_name HauntedWeatherCatalog

## Four mid-wave haunted weather shifts. Empty / NONE is the classic night.

const NONE := "none"
const BLOOD_MOON := "blood_moon"
const BAYOU_FOG := "bayou_fog"
const THUNDERBOLT := "thunderbolt"
const ACID_RAIN := "acid_rain"

const IDS: Array[String] = [BLOOD_MOON, BAYOU_FOG, THUNDERBOLT, ACID_RAIN]

const BLOOD_SPEED := 1.15
const BLOOD_DROP := 1.50
const TELEGRAPH_SECONDS := 1.15
const SHIFT_SECONDS := 14.0
const MID_WAVE_AT := 6.0
const LIGHTNING_GAP := 2.35
const LIGHTNING_LIFE := 0.55
const LIGHTNING_RADIUS := 118.0
const LIGHTNING_STUN := 1.35
const PUDDLE_RADIUS := 54.0
const PUDDLE_LIFE := 5.4
const PUDDLE_MOB_DPS := 7.0
const PUDDLE_PLAYER_SLOW := 0.38
const PUDDLE_PLAYER_SLOW_TIME := 0.85
const LANTERN_RADIUS := 210.0
const AMBUSH_TELEGRAPH := 1.05


static func catalog() -> Array:
	return [
		{
			"id": BLOOD_MOON,
			"name": "Blood Moon Rising",
			"banner": "WEATHER ALERT: BLOOD MOON!",
			"kicker": "MID-WAVE HAUNT",
			"shout": "AWOOO-RISE!",
			"risk": "Enemies move 15% faster",
			"reward": "+50% Souls / Ectoplasm",
			"fill": Color("E23D3D"),
			"deep": Color("8B1028"),
			"paper": Color("FFE1C4"),
		},
		{
			"id": BAYOU_FOG,
			"name": "Bayou Ghost Fog",
			"banner": "WEATHER ALERT: GHOST FOG!",
			"kicker": "MID-WAVE HAUNT",
			"shout": "FOG-WHOOSH!",
			"risk": "Ambush eyes in the teal murk",
			"reward": "Lantern radius keeps the porch lit",
			"fill": Color("2EC4B6"),
			"deep": Color("14665F"),
			"paper": Color("E7FFF8"),
		},
		{
			"id": THUNDERBOLT,
			"name": "Thunderbolt Surge",
			"banner": "WEATHER ALERT: THUNDERBOLT!",
			"kicker": "MID-WAVE HAUNT",
			"shout": "KRACK-OOM!",
			"risk": "Lightning zones stun the hill",
			"reward": "Flashes reveal phasing haunts",
			"fill": Color("F5C542"),
			"deep": Color("C47A12"),
			"paper": Color("FFF6D0"),
		},
		{
			"id": ACID_RAIN,
			"name": "Cursed Acid Rain",
			"banner": "WEATHER ALERT: ACID RAIN!",
			"kicker": "MID-WAVE HAUNT",
			"shout": "PITTER-ZAP!",
			"risk": "Glowing puddles sizzle mobs and careless boots",
			"reward": "Puddles chew the horde if you kite them in",
			"fill": Color("B6F04A"),
			"deep": Color("4E8A12"),
			"paper": Color("F3FFD4"),
		},
	]


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id in IDS:
		out.append(id)
	return out


static func is_shift(id: String) -> bool:
	return IDS.has(id)


static func card_for(id: String) -> Dictionary:
	for row in catalog():
		if str(row["id"]) == id:
			return row.duplicate(true)
	return {}


static func banner_for(id: String) -> String:
	var card := card_for(id)
	return str(card.get("banner", ""))


static func shout_for(id: String) -> String:
	var card := card_for(id)
	return str(card.get("shout", ""))


static func pick_for_wave(wave: int, seed_value: int) -> String:
	if IDS.is_empty():
		return NONE
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_value) * 9176 + int(wave) * 131 + 44021
	return IDS[rng.randi_range(0, IDS.size() - 1)]


static func speed_scale(id: String) -> float:
	return BLOOD_SPEED if id == BLOOD_MOON else 1.0


static func drop_scale(id: String) -> float:
	return BLOOD_DROP if id == BLOOD_MOON else 1.0


static func scaled_drop(base: float, id: String) -> float:
	return base * drop_scale(id)


static func scaled_speed(base: float, id: String) -> float:
	return base * speed_scale(id)
