extends RefCounted
class_name HoldBank

## Gun-less pose sheets, the per-weapon gun cells, and the shot strips.
## Loaded once from res://assets/data/hold_types.json. Gameplay never reads this.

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


static func overlay_texture(hold: String) -> Texture2D:
	return _texture(str(doc().get("types", {}).get(hold, {}).get("overlay", "")))


static func gun_texture() -> Texture2D:
	return _texture(str(doc().get("gun_sheet", "")))


static func gun_texture_for(weapon_id: String) -> Texture2D:
	var spec := gun_spec(weapon_id)
	var path := str(spec.get("sheet", ""))
	if path != "":
		return _texture(path)
	return gun_texture()


static func gun_spec(weapon_id: String) -> Dictionary:
	var key := str(weapon(weapon_id).get("gun", ""))
	var row = doc().get("guns", {}).get(key, {})
	if row is Dictionary:
		return row
	return {}


static func frame_pose(hold: String, index: int) -> Dictionary:
	var frames: Array = doc().get("types", {}).get(hold, {}).get("frames", [])
	if frames.is_empty():
		return {}
	var row = frames[clampi(index, 0, frames.size() - 1)]
	if row is Dictionary:
		return row
	return {}


static func fx_spec(fx: String) -> Dictionary:
	var row = doc().get("fx", {}).get(fx, {})
	if row is Dictionary:
		return row
	return {}


static func fx_texture(fx: String) -> Texture2D:
	return _texture(str(fx_spec(fx).get("texture", "")))


static func flash_spec() -> Dictionary:
	var row = doc().get("flash", {})
	if row is Dictionary:
		return row
	return {}


static func flash_texture() -> Texture2D:
	return _texture(str(flash_spec().get("texture", "")))


static func projectile_scale(row: Dictionary) -> float:
	return float(fx_spec(str(row.get("fx", ""))).get("projectile_scale", 0.12))


static func shows_bullet(weapon_id: String) -> bool:
	return bool(weapon(weapon_id).get("projectile", false))


static func impact_mode(weapon_id: String) -> String:
	return str(weapon(weapon_id).get("impact", ""))


static func cell() -> Vector2:
	var size: Array = doc().get("cell", [800, 1000])
	return Vector2(float(size[0]), float(size[1]))


static func gun_cell() -> Vector2:
	var size: Array = doc().get("gun_cell", [512, 256])
	return Vector2(float(size[0]), float(size[1]))


static func clip_index(kind: String) -> int:
	match kind:
		"aim":
			return 1
		"fire":
			return 2
		"reload":
			return 3
		_:
			return 0


static func anchor_x(hold: String, index: int) -> float:
	var anchors: Array = doc().get("types", {}).get(hold, {}).get("anchors_x", [400])
	if anchors.is_empty():
		return 400.0
	return float(anchors[clampi(index, 0, anchors.size() - 1)])


static func recoil_px(kind: String) -> float:
	if kind != "fire":
		return 0.0
	return float(doc().get("recoil", 0.0))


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
		shift = cell * 0.5 - float(spec.get("nose_x", cell * 0.5))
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
