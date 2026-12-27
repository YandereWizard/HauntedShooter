extends RefCounted
class_name WaveMilestoneCatalog

## Comic-strip copy for key wave moments. Unknown waves return an empty card.

const WAVE_1 := "wave_1"
const WAVE_5 := "wave_5"
const BLOOD_MOON := "blood_moon"
const FINAL := "final_wave"


static func ids() -> Array[String]:
	return [WAVE_1, WAVE_5, BLOOD_MOON, FINAL]


static func milestone_for(wave: int, blood_moon: bool = false, wave_count: int = 30) -> Dictionary:
	if blood_moon and wave <= 1:
		return card_for(BLOOD_MOON)
	if wave == 1:
		return card_for(WAVE_1)
	if wave == 5:
		return card_for(WAVE_5)
	if wave_count > 0 and wave == wave_count:
		return card_for(FINAL)
	if wave == 30:
		return card_for(FINAL)
	return {}


static func card_for(milestone_id: String) -> Dictionary:
	match milestone_id:
		WAVE_1:
			return {
				"id": WAVE_1,
				"title": "WAVE 1 — LOCK & LOAD!",
				"kicker": "OPENING VOLLEY",
				"fill": Color("F0C975"),
				"fill_deep": Color("C43A28"),
				"accent": Color("120E18"),
				"paper": Color("FFF6DE"),
			}
		WAVE_5:
			return {
				"id": WAVE_5,
				"title": "WAVE 5 — HALFWAY TO DAWN!",
				"kicker": "SHOP AHEAD",
				"fill": Color("5CE1E6"),
				"fill_deep": Color("245E78"),
				"accent": Color("120E18"),
				"paper": Color("E8FBFF"),
			}
		BLOOD_MOON:
			return {
				"id": BLOOD_MOON,
				"title": "BLOOD MOON RISING!",
				"kicker": "MUTATOR NIGHT",
				"fill": Color("FF5A3C"),
				"fill_deep": Color("8E241C"),
				"accent": Color("F8EBC8"),
				"paper": Color("FFE0D4"),
			}
		FINAL:
			return {
				"id": FINAL,
				"title": "FINAL WAVE — HOLD THE PORCH!",
				"kicker": "LAST STAND",
				"fill": Color("E23B7A"),
				"fill_deep": Color("4A2080"),
				"accent": Color("F0C975"),
				"paper": Color("FFE8F2"),
			}
		_:
			return {}
