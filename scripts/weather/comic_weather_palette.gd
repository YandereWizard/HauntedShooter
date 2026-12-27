extends RefCounted
class_name ComicWeatherPalette

## Bold cartoon-comic night colors. Moonlight cream, haunted amber, and
## playful purple — never muddy grimdark greys.

const INK := Color("120E18")
const SKY_TOP := Color("0B1028")
const SKY_MID := Color("1A1844")
const SKY_LOW := Color("3A2468")
const MOON := Color("F6E7B8")
const MOON_GLOW := Color("F0C975")
const HILL := Color("243044")
const HILL_RIM := Color("4A6A78")
const GRASS := Color("2E4A3C")
const MANSION := Color("1A1424")
const WINDOW := Color("F0C975")
const WINDOW_HOT := Color("FFE7A0")
const TOMB := Color("8A90A8")
const TOMB_INK := Color("2A2438")
const TREE := Color("16202C")
const MIST := Color("C9D4F0")
const MIST_PURPLE := Color("B7A6E0")
const MIST_INK := Color("6E78A8")
const RAIN := Color("D7E6FF")
const RAIN_HEAD := Color("F4F8FF")
const LIGHTNING := Color("FFF4C8")
const LIGHTNING_CORE := Color("FFFFFF")
const LIGHTNING_AMBER := Color("F0C975")
const LEAF_GOLD := Color("F0B43A")
const LEAF_ORANGE := Color("E06A28")
const LEAF_CRIMSON := Color("C43A28")
const LEAF_INK := Color("5A2418")
const DUST := Color("E8C98A")
const EMBER := Color("FF8A2A")
const EMBER_HOT := Color("FFE08A")
const ASH := Color("C8B8D8")
const FIREFLY := Color("FFE27A")
const FIREFLY_CORE := Color("FFF6C8")
const PANEL := Color("241C2B")
const PANEL_INK := Color("120E18")
const BRASS := Color("C89B54")
const BRASS_HOT := Color("F0C975")
const TEXT := Color("F5E9D3")
const TEXT_MUTED := Color("A89BB3")
const CTA := Color("C43A28")


static func atmosphere_accent(id: int) -> Color:
	match id:
		0:
			return MIST
		1:
			return LIGHTNING_AMBER
		2:
			return LEAF_ORANGE
		3:
			return EMBER
		_:
			return FIREFLY
