extends RefCounted
class_name HoldBank

## Pose sheets and the projectile / impact strips. Loaded once from
## res://assets/data/hold_types.json. Gameplay never reads this.

const DATA_PATH := "res://assets/data/hold_types.json"
const IMPACT_CAP := 12
const GROUND_CAP := 4

static var _doc: Dictionary = {}
static var _tex: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_doc = parsed
		else:
			push_error("hold_types.json did not parse")
	return _doc


static func weapon(id: String) -> Dictionary:
	var row = doc().get("weapons", {}).get(id, {})
	if row is Dictionary:
		return row
	return {}


static func hold_id(weapon_id: String) -> String:
	return str(weapon(weapon_id).get("hold", ""))


static func fx_id(weapon_id: String) -> String:
	return str(weapon(weapon_id).get("fx", ""))


static func pose_texture(hold: String) -> Texture2D:
	return _texture(str(doc().get("types", {}).get(hold, {}).get("sheet", "")))


static func fx_spec(fx: String) -> Dictionary:
	var row = doc().get("fx", {}).get(fx, {})
	if row is Dictionary:
		return row
	return {}


static func fx_texture(fx: String) -> Texture2D:
	return _texture(str(fx_spec(fx).get("texture", "")))


static func tint_of(row: Dictionary) -> Color:
	var raw: Array = row.get("tint", [1, 1, 1])
	if raw.size() < 3:
		return Color.WHITE
	return Color(float(raw[0]), float(raw[1]), float(raw[2]), 1.0)


static func projectile_scale(row: Dictionary) -> float:
	if row.has("projectile_scale"):
		return float(row["projectile_scale"])
	return float(fx_spec(fx_id_from_row(row)).get("projectile_scale", 0.16))


static func fx_id_from_row(row: Dictionary) -> String:
	return str(row.get("fx", ""))


static func shows_bullet(weapon_id: String) -> bool:
	return bool(weapon(weapon_id).get("projectile", false))


static func impact_mode(weapon_id: String) -> String:
	return str(weapon(weapon_id).get("impact", ""))


static func cell() -> Vector2:
	var size: Array = doc().get("cell", [800, 1000])
	return Vector2(float(size[0]), float(size[1]))


static func clip_index(kind: String) -> int:
	return int(doc().get("clips", {}).get(kind, 0))


static func anchor_x(index: int) -> float:
	var anchors: Array = doc().get("anchors_x", [400])
	if anchors.is_empty():
		return 400.0
	return float(anchors[clampi(index, 0, anchors.size() - 1)])


static func draw_fx(canvas: CanvasItem, fx: String, frame: int, at: Vector2, rotation: float, scale: float, tint: Color, nose: bool) -> void:
	var tex := fx_texture(fx)
	var spec := fx_spec(fx)
	if tex == null or spec.is_empty() or scale <= 0.0:
		return
	var cell := float(spec.get("cell", 256))
	var frames := int(spec.get("frames", 1))
	var used := clampi(frame, 0, maxi(frames, 1) - 1)
	var shift := 0.0
	if nose:
		shift = cell * 0.5 - float(spec.get("nose_x", cell - 8.0))
	canvas.draw_set_transform(at, rotation, Vector2(scale, scale))
	canvas.draw_texture_rect_region(tex, Rect2(-cell * 0.5 + shift, -cell * 0.5, cell, cell), Rect2(used * cell, 0, cell, cell), tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex.has(path):
		return _tex[path]
	var tex := load(path) as Texture2D
	_tex[path] = tex
	return tex
