extends RefCounted
class_name DefenderPalettes

## Alternate cartoon-comic palettes. Each defender has three unlockable looks.
## Application tints sprite layers through a shared shader so modular IK rigs
## keep their bones, sheets, and muzzle anchors.

const PATH := "user://defender_palettes.json"
const SCHEMA_VERSION := 1
const SHADER_PATH := "res://shaders/palette_tint.gdshader"
const DEFAULT_ID := "classic"

static var store_path := PATH

const DEFENDERS: Array[String] = ["p1", "p2", "p3", "p4", "p5_agnes", "p6_barnaby"]


static func catalog() -> Array:
	return [
		_row("p1_crimson_choir", "p1", "Crimson Choir", Color("C4283A"), 0.02, 1.18, "first_blood"),
		_row("p1_midnight_gold", "p1", "Midnight Gold", Color("D4A017"), 0.08, 1.12, "hundred_graves"),
		_row("p1_pumpkin_spice", "p1", "Pumpkin Spice", Color("E07A2F"), 0.04, 1.16, "past_the_gate"),
		_row("p2_spectral_mint", "p2", "Spectral Mint", Color("3DDCB0"), -0.18, 1.20, "headhunter"),
		_row("p2_cobalt_dirge", "p2", "Cobalt Dirge", Color("2F5FBF"), -0.08, 1.10, "colossus_down"),
		_row("p2_lantern_rose", "p2", "Lantern Rose", Color("E06A8A"), 0.06, 1.14, "untouched_porch"),
		_row("p3_crimson_choir", "p3", "Crimson Choir", Color("B4233A"), 0.01, 1.16, "blood_moon_rising"),
		_row("p3_midnight_gold", "p3", "Midnight Gold", Color("C9A227"), 0.07, 1.12, "night_shift"),
		_row("p3_spectral_mint", "p3", "Spectral Mint", Color("49C9A8"), -0.16, 1.18, "daily_devotee"),
		_row("p4_pumpkin_spice", "p4", "Pumpkin Spice", Color("D9782C"), 0.05, 1.15, "harvest_moon"),
		_row("p4_violet_static", "p4", "Violet Static", Color("8A4FD6"), -0.04, 1.22, "double_feature"),
		_row("p4_midnight_gold", "p4", "Midnight Gold", Color("CFA43A"), 0.09, 1.10, "unending_hill"),
		_row("p5_crimson_choir", "p5_agnes", "Crimson Choir", Color("A81F38"), 0.00, 1.14, "choir_dismissed"),
		_row("p5_spectral_mint", "p5_agnes", "Spectral Mint", Color("3ECFB4"), -0.20, 1.18, "wax_museum"),
		_row("p5_candle_ivory", "p5_agnes", "Candle Ivory", Color("E8D7A8"), 0.10, 0.92, "broken_record"),
		_row("p6_pumpkin_spice", "p6_barnaby", "Pumpkin Spice", Color("E08434"), 0.03, 1.17, "toast_of_the_town"),
		_row("p6_midnight_gold", "p6_barnaby", "Midnight Gold", Color("D2A62A"), 0.08, 1.12, "gourd_season"),
		_row("p6_bog_lime", "p6_barnaby", "Bog Lime", Color("8FBF3A"), -0.12, 1.20, "weekly_encore"),
	]


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in catalog():
		out.append(str(row["id"]))
	return out


static func entry(id: String) -> Dictionary:
	for row in catalog():
		if str(row["id"]) == id:
			return row
	return {}


static func for_defender(defender_id: String) -> Array:
	var out: Array = []
	for row in catalog():
		if str(row["defender"]) == defender_id:
			out.append(row)
	return out


static func defender_id_for_slot(slot: int) -> String:
	if slot < 0 or slot >= DEFENDERS.size():
		return DEFENDERS[0]
	return DEFENDERS[slot]


static func load_state() -> Dictionary:
	var empty := {"schema": SCHEMA_VERSION, "unlocked": [], "equipped": {}}
	if not FileAccess.file_exists(store_path):
		return empty
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return empty
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return empty
	var data: Dictionary = parsed
	var unlocked: Array[String] = []
	for item in data.get("unlocked", []):
		var id := str(item)
		if ids().has(id) and not unlocked.has(id):
			unlocked.append(id)
	var equipped: Dictionary = data.get("equipped", {}) if typeof(data.get("equipped", {})) == TYPE_DICTIONARY else {}
	return {"schema": SCHEMA_VERSION, "unlocked": unlocked, "equipped": equipped}


static func is_unlocked(id: String) -> bool:
	if id == "" or id == DEFAULT_ID:
		return true
	return load_state()["unlocked"].has(id)


static func unlock(id: String) -> bool:
	if not ids().has(id):
		return false
	var state := load_state()
	if state["unlocked"].has(id):
		return false
	state["unlocked"].append(id)
	_write(state)
	return true


static func equipped_for(defender_id: String) -> String:
	var state := load_state()
	var chosen := str(state["equipped"].get(defender_id, DEFAULT_ID))
	if chosen != DEFAULT_ID and not is_unlocked(chosen):
		return DEFAULT_ID
	if chosen != DEFAULT_ID and str(entry(chosen).get("defender", "")) != defender_id:
		return DEFAULT_ID
	return chosen if chosen != "" else DEFAULT_ID


static func equip(defender_id: String, palette_id: String) -> bool:
	if palette_id != DEFAULT_ID and not is_unlocked(palette_id):
		return false
	if palette_id != DEFAULT_ID and str(entry(palette_id).get("defender", "")) != defender_id:
		return false
	var state := load_state()
	var equipped: Dictionary = state["equipped"]
	equipped[defender_id] = palette_id
	state["equipped"] = equipped
	_write(state)
	return true


static func sync_unlocks_from_achievements() -> bool:
	var opened := false
	for row in catalog():
		var need := str(row.get("achievement", ""))
		if need != "" and Achievements.is_unlocked(need):
			if unlock(str(row["id"])):
				opened = true
	return opened


static func make_material(palette_id: String) -> ShaderMaterial:
	if palette_id == "" or palette_id == DEFAULT_ID:
		return null
	var row := entry(palette_id)
	if row.is_empty():
		return null
	var shader := load(SHADER_PATH) as Shader
	if shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var tint: Color = row.get("tint", Color.WHITE)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("hue_shift", float(row.get("hue_shift", 0.0)))
	mat.set_shader_parameter("sat_boost", float(row.get("sat_boost", 1.0)))
	mat.set_shader_parameter("amount", 0.72)
	return mat


## Walk sprite layers and modular rig parts. Bones stay untouched; only the
## drawn canvas items receive the tint material.
static func apply_to_node(root: Node, palette_id: String) -> int:
	if root == null:
		return 0
	return paint_with(root, make_material(palette_id))


static func paint_with(root: Node, mat: ShaderMaterial) -> int:
	if root == null:
		return 0
	return _paint(root, mat)


static func clear() -> void:
	_write({"schema": SCHEMA_VERSION, "unlocked": [], "equipped": {}})


static func _row(id: String, defender: String, name: String, tint: Color, hue: float, sat: float, achievement: String) -> Dictionary:
	return {
		"id": id,
		"defender": defender,
		"name": name,
		"tint": tint,
		"hue_shift": hue,
		"sat_boost": sat,
		"achievement": achievement,
	}


static func _paint(node: Node, mat: ShaderMaterial) -> int:
	var painted := 0
	if node is CanvasItem:
		var item := node as CanvasItem
		if node is Sprite2D or node is AnimatedSprite2D or node is Polygon2D:
			item.material = mat
			painted += 1
	for child in node.get_children():
		painted += _paint(child, mat)
	if node is CanvasItem and painted == 0 and mat != null:
		(node as CanvasItem).material = mat
		painted = 1
	elif node is CanvasItem and mat == null and (node is Sprite2D or node is AnimatedSprite2D):
		(node as CanvasItem).material = null
	return painted


static func _write(state: Dictionary) -> void:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state, "\t"))
