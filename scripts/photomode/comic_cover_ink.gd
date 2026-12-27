extends RefCounted
class_name ComicCoverInk

## Shared cartoon-comic palette and burst geometry for the cover studio.
## Cream paper, thick ink, and punchy Halloween accents — never grimdark.

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const PAPER_DEEP := Color("E8C98A")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const MUTED := Color("6B4A28")
const NIGHT := Color("241433")
const MOON := Color("FFE9A0")
const GHOST := Color("E8F6FF")

const FILTERS: Array[String] = ["CLASSIC PULP", "NEON HORROR", "MIDNIGHT INK", "CLEAN"]
const MASTHEADS: Array[String] = [
	"HAUNTED SHOOTER",
	"TALES OF THE DEAD YARD",
	"NIGHT OF THE PUMPKIN KING",
	"CURSED NEIGHBORHOOD",
]
const STICKER_WORDS: Array[String] = ["KRAK!", "BLAM!", "CHOMP!", "ZAP!", "BOO!"]

const STICKER_FILLS := {
	"KRAK!": CHERRY,
	"BLAM!": PUMPKIN,
	"CHOMP!": MOSS,
	"ZAP!": GOLD,
	"BOO!": TEAL,
}


static func palette(filter_name: String) -> Dictionary:
	match filter_name:
		"NEON HORROR":
			return {
				"paper": Color("2A1040"),
				"paper_deep": Color("1A0828"),
				"sky_top": Color("3B0A5C"),
				"sky_bot": Color("12061F"),
				"moon": Color("FF4FD8"),
				"hill": Color("1B3A2A"),
				"house": Color("120814"),
				"window": Color("7CFF6B"),
				"masthead": Color("FF3D8A"),
				"masthead_text": Color("FFF4D6"),
				"banner": Color("2EF0E0"),
				"accent": Color("FFE14A"),
				"halftone": Color(1.0, 0.35, 0.85, 0.28),
				"frame": Color("140818"),
				"tag": Color("FFE14A"),
				"ink": Color("140818"),
			}
		"MIDNIGHT INK":
			return {
				"paper": Color("12182A"),
				"paper_deep": Color("0B1020"),
				"sky_top": Color("1A2744"),
				"sky_bot": Color("0A1020"),
				"moon": Color("F4E7B0"),
				"hill": Color("1A2430"),
				"house": Color("07090F"),
				"window": Color("F0C975"),
				"masthead": Color("F4E7B0"),
				"masthead_text": Color("12182A"),
				"banner": Color("C9D6F0"),
				"accent": Color("F0C975"),
				"halftone": Color(0.85, 0.90, 1.0, 0.18),
				"frame": Color("07090F"),
				"tag": Color("F4E7B0"),
				"ink": Color("07090F"),
			}
		"CLEAN":
			return {
				"paper": Color("FFF8E6"),
				"paper_deep": Color("F3E2B8"),
				"sky_top": Color("7EC8E3"),
				"sky_bot": Color("F7E4B8"),
				"moon": Color("FFF4D6"),
				"hill": Color("3FAE5A"),
				"house": Color("1A120C"),
				"window": Color("F5C542"),
				"masthead": Color("E23D3D"),
				"masthead_text": Color("FFF4D6"),
				"banner": Color("FFF4D6"),
				"accent": Color("1A120C"),
				"halftone": Color(0.10, 0.07, 0.05, 0.0),
				"frame": Color("1A120C"),
				"tag": Color("1A120C"),
				"ink": Color("1A120C"),
			}
		_:
			return {
				"paper": PAPER,
				"paper_deep": PAPER_DEEP,
				"sky_top": Color("3A2460"),
				"sky_bot": Color("F08A24"),
				"moon": MOON,
				"hill": Color("2F6B3A"),
				"house": Color("1A120C"),
				"window": GOLD,
				"masthead": CHERRY,
				"masthead_text": CREAM,
				"banner": GOLD,
				"accent": PUMPKIN,
				"halftone": Color(0.55, 0.18, 0.12, 0.22),
				"frame": INK,
				"tag": INK,
				"ink": INK,
			}


static func burst_points(center: Vector2, radius: float, spikes: int = 12, inner: float = 0.62) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var count := maxi(spikes, 6)
	for i in count * 2:
		var ang := -PI * 0.5 + TAU * float(i) / float(count * 2)
		var r := radius if i % 2 == 0 else radius * inner
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	return pts


static func sticker_fill(word: String) -> Color:
	return STICKER_FILLS.get(word, GOLD)


static func wrap_index(index: int, size: int) -> int:
	if size <= 0:
		return 0
	return posmod(index, size)
