extends RefCounted
class_name ComicMasteryPalette

## Comic skin palettes unlocked by weapon mastery tiers.
## Each row is a clean set of shader / tint parameters plus a bold ink outline.

const SHADER_PATH := "res://scripts/mastery/comic_mastery_skin.gdshader"

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const CREAM := Color("FFF4D6")
const BRONZE := Color("C47A3A")
const SILVER := Color("C5D0DC")
const GOLD := Color("F5C542")
const CHROME := Color("B388FF")
const CHERRY := Color("E23D3D")
const TEAL := Color("2EC4B6")

const TIER_NONE := 0

static var _shader: Shader


static func palettes() -> Array[Dictionary]:
	return [
		_row(0, "Factory Ink", "INK", Color("F4E2B8"), INK, 2.0, 0.0, 0.0, 0.0, 0.18, Color("FFF8E6")),
		_row(1, "Bronze Ink", "BRZ", Color("D0894A"), Color("5A2E12"), 3.4, 0.08, 0.22, 0.0, 0.42, Color("F0C48A")),
		_row(2, "Silver Halftone", "DOT", Color("D5DEE8"), Color("2A3340"), 3.6, 0.72, 0.04, 0.08, 0.38, Color("E8EEF4")),
		_row(3, "Golden Pulp", "GLD", Color("F0C84A"), Color("6A3A08"), 3.8, 0.18, 0.78, 0.0, 0.48, Color("FFE08A")),
		_row(4, "Cursed Comic Chrome", "CHR", Color("C9A6FF"), Color("2A1048"), 4.2, 0.28, 0.10, 0.82, 0.62, Color("E4D4FF")),
	]


static func palette_for(tier_index: int) -> Dictionary:
	var rows := palettes()
	var index := clampi(tier_index, 0, rows.size() - 1)
	return rows[index].duplicate(true)


static func shader_params(tier_index: int) -> Dictionary:
	var row := palette_for(tier_index)
	return {
		"tint": row["tint"],
		"tint_amount": row["tint_amount"],
		"outline_color": row["outline_color"],
		"outline_width": row["outline_width"],
		"halftone": row["halftone"],
		"pulp": row["pulp"],
		"chrome": row["chrome"],
		"ink_boost": row["ink_boost"],
	}


static func apply_to(node: CanvasItem, tier_index: int) -> void:
	if node == null:
		return
	if tier_index <= TIER_NONE:
		node.material = null
		node.modulate = Color.WHITE
		return
	var material := ShaderMaterial.new()
	material.shader = _load_shader()
	var params := shader_params(tier_index)
	for key in params.keys():
		material.set_shader_parameter(str(key), params[key])
	node.material = material
	node.modulate = Color.WHITE


static func stamp_fill(tier_index: int) -> Color:
	return palette_for(tier_index).get("stamp_fill", PAPER)


static func stamp_label(tier_index: int) -> String:
	return str(palette_for(tier_index).get("stamp", "INK"))


static func _load_shader() -> Shader:
	if _shader == null:
		_shader = load(SHADER_PATH) as Shader
	return _shader


static func _row(
	index: int,
	tier_name: String,
	stamp: String,
	tint: Color,
	outline: Color,
	outline_width: float,
	halftone: float,
	pulp: float,
	chrome: float,
	tint_amount: float,
	stamp_fill: Color
) -> Dictionary:
	return {
		"tier_index": index,
		"tier_name": tier_name,
		"stamp": stamp,
		"tint": tint,
		"tint_amount": tint_amount,
		"outline_color": outline,
		"outline_width": outline_width,
		"halftone": halftone,
		"pulp": pulp,
		"chrome": chrome,
		"ink_boost": 0.35 + float(index) * 0.12,
		"stamp_fill": stamp_fill,
	}
