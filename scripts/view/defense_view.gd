extends Node2D

## Boards sit on the mansion windows. An empty window is fully planked. A
## window with a neighbour is left open, so the helper is not standing on the
## planks. The wrought-iron fence stands on the same line the simulation uses,
## wrapping the house, with the center gate just in front of the steps.

var config: MatchConfig
var stage: StageData
var _boards: Node2D
var _returns: Node2D
var _gate: Node2D
var _bar: Node2D
var _sim: GameSimulation

## Absolute draw order. Survivors, tracers, and muzzle flashes sit above this.
const BOARD_Z := 3
const PLANK_COUNT := 4
const PLANK_GAP := 3.0
const PLANK_OUTLINE := 1.5
## Occupied windows draw no planks. first == PLANK_COUNT means the window is open.
const WINDOW_OPEN := PLANK_COUNT

# Texture pixels on mansion_v2.png. Each rect covers one window, frame included.
const WINDOWS: Array[Rect2] = [
	Rect2(68, 360, 84, 160),
	Rect2(368, 392, 92, 148),
	Rect2(520, 392, 92, 148),
	Rect2(786, 392, 86, 148),
	Rect2(52, 618, 82, 176),
	Rect2(798, 640, 96, 160),
]

func build(match_config: MatchConfig, stage_data: StageData = null) -> void:
	config = match_config
	stage = stage_data if stage_data != null else StageCatalog.default_stage()
	_boards = Node2D.new()
	_boards.name = "Boards"
	_boards.z_as_relative = false
	_boards.z_index = BOARD_Z
	_boards.set_script(_draw_script("boards"))
	add_child(_boards)
	# Side returns sit behind the mansion so the house edge covers the wrap.
	_returns = Node2D.new()
	_returns.name = "FenceReturns"
	_returns.z_as_relative = false
	# Above the yard and the mansion base so the side wrap stays visible,
	# and still behind enemies standing on the front fence line.
	_returns.z_index = 4
	_returns.set_script(_draw_script("returns"))
	add_child(_returns)
	_gate = Node2D.new()
	_gate.name = "Gate"
	_gate.z_as_relative = false
	_gate.z_index = int(DefenseLayout.gate_feet_y(config)) - 8
	_gate.set_script(_draw_script("gate"))
	add_child(_gate)
	_bar = Node2D.new()
	_bar.name = "Bar"
	_bar.z_as_relative = false
	_bar.z_index = 3600
	_bar.set_script(_draw_script("bar"))
	add_child(_bar)


func sync(sim: GameSimulation) -> void:
	_sim = sim
	_boards.queue_redraw()
	_returns.queue_redraw()
	_gate.queue_redraw()
	_bar.queue_redraw()


func _draw_script(kind: String) -> GDScript:
	var source := ""
	if kind == "boards":
		source = "extends Node2D\nfunc _draw():\n\tget_parent()._draw_boards()\n"
	elif kind == "gate":
		source = "extends Node2D\nfunc _draw():\n\tget_parent()._draw_gate()\n"
	elif kind == "returns":
		source = "extends Node2D\nfunc _draw():\n\tget_parent()._draw_returns()\n"
	else:
		source = "extends Node2D\nfunc _draw():\n\tget_parent()._draw_bar()\n"
	var script := GDScript.new()
	script.source_code = source
	script.reload()
	return script


func _stage(id: String) -> int:
	if _sim == null or not _sim.defense_owned(id):
		return -1
	var hp := _sim.defense_hp(id)
	var max_hp := maxf(_sim.defense_max(id), 1.0)
	if hp <= 0.0:
		return 2
	if hp >= max_hp * 0.66:
		return 0
	return 1


func _mansion() -> Dictionary:
	return house_frame(config, stage)


static func house_frame(match_config: MatchConfig, stage_data: StageData = null) -> Dictionary:
	var path := "res://assets/art/mansion_v2.png"
	var stage := stage_data if stage_data != null else StageCatalog.default_stage()
	if stage != null and stage.structure_texture != "":
		path = stage.structure_texture
	var tex := load(path) as Texture2D
	var height := 963.0
	var width := 980.0
	if tex != null:
		height = float(tex.get_height())
		width = float(tex.get_width())
	var fitted := match_config.mansion_display_height / height
	var left := match_config.mansion_center_x - width * fitted * 0.5
	var top := match_config.mansion_bottom_y - match_config.mansion_display_height
	return {"left": left, "top": top, "scale": fitted}


static func window_screen(match_config: MatchConfig, tex: Rect2) -> Rect2:
	var house := house_frame(match_config)
	var scale := float(house["scale"])
	var origin := Vector2(float(house["left"]), float(house["top"]))
	return Rect2(origin.x + tex.position.x * scale, origin.y + tex.position.y * scale, tex.size.x * scale, tex.size.y * scale)


## Slot whose frame is this window, or -1 for a window no neighbour can use.
static func occupant_slot(tex: Rect2) -> int:
	for i in SurvivorLayout.FRAMES.size():
		var frame: Rect2 = SurvivorLayout.FRAMES[i]
		if frame.position.is_equal_approx(tex.position) and frame.size.is_equal_approx(tex.size):
			return i
	return -1


static func _owns(owned_slots: Array, slot: int) -> bool:
	return owned_slots.has(slot)


static func plank_rect(window: Rect2, index: int) -> Rect2:
	var plank_h := (window.size.y - PLANK_GAP * float(PLANK_COUNT - 1)) / float(PLANK_COUNT)
	var y := window.position.y + float(index) * (plank_h + PLANK_GAP)
	return Rect2(window.position.x, y, window.size.x, plank_h)


static func planks_on(window: Rect2, first: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if first >= PLANK_COUNT:
		return out
	for i in range(first, PLANK_COUNT):
		out.append(plank_rect(window, i))
	return out


## Wood that actually gets drawn. An open window has no band, so cracks and
## splinters are not painted across a neighbour.
static func cover_band(window: Rect2, first: int) -> Rect2:
	if first >= PLANK_COUNT:
		return Rect2()
	var top := plank_rect(window, first).position.y
	return Rect2(window.position.x, top, window.size.x, window.end.y - top)


static func window_jobs(match_config: MatchConfig, owned_slots: Array) -> Array[Dictionary]:
	var jobs: Array[Dictionary] = []
	for tex in WINDOWS:
		var slot := occupant_slot(tex)
		var first := 0
		if slot >= 0 and _owns(owned_slots, slot):
			first = WINDOW_OPEN
		jobs.append({
			"screen": window_screen(match_config, tex),
			"first": first,
			"slot": slot,
		})
	return jobs


static func drawn_planks(match_config: MatchConfig, owned_slots: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for job in window_jobs(match_config, owned_slots):
		out.append_array(planks_on(job["screen"], int(job["first"])))
	return out


func _owned_slots() -> Array:
	var owned: Array = []
	if _sim == null:
		return owned
	for survivor in _sim.survivors:
		if survivor.owned:
			owned.append(survivor.slot)
	return owned


func _draw_boards() -> void:
	var stage := _stage("boards")
	if stage < 0:
		return
	for job in window_jobs(config, _owned_slots()):
		var screen: Rect2 = job["screen"]
		var first := int(job["first"])
		if first >= PLANK_COUNT:
			continue
		if stage == 2:
			_splinters(cover_band(screen, first))
		else:
			_planks(screen, stage == 1, first)


func _planks(rect: Rect2, cracked: bool, first: int = 0) -> void:
	for i in range(first, PLANK_COUNT):
		var plank := plank_rect(rect, i)
		_boards.draw_rect(plank.grow(PLANK_OUTLINE), Color("2A160C"))
		var shade := 0.92 - float(i) * 0.08
		_boards.draw_rect(plank, Color(0.62 * shade, 0.40 * shade, 0.18 * shade))
		_boards.draw_rect(Rect2(plank.position.x, plank.position.y, plank.size.x, 2.0), Color(0.86, 0.68, 0.40, 0.7))
		_boards.draw_circle(plank.position + Vector2(8, plank.size.y * 0.5), 2.2, Color("3A2414"))
		_boards.draw_circle(plank.end - Vector2(8, plank.size.y * 0.5), 2.2, Color("3A2414"))
	if cracked:
		_crack(cover_band(rect, first))


func _crack(rect: Rect2) -> void:
	var a := rect.position + Vector2(rect.size.x * 0.2, 4)
	var b := rect.position + Vector2(rect.size.x * 0.55, rect.size.y * 0.45)
	var c := rect.position + Vector2(rect.size.x * 0.35, rect.size.y - 4)
	_boards.draw_line(a, b, Color(0.18, 0.08, 0.04, 0.9), 2.0)
	_boards.draw_line(b, c, Color(0.18, 0.08, 0.04, 0.9), 2.0)
	_boards.draw_line(b, b + Vector2(rect.size.x * 0.28, 8), Color(0.18, 0.08, 0.04, 0.75), 1.5)


func _splinters(rect: Rect2) -> void:
	var mid := rect.get_center()
	_boards.draw_line(rect.position + Vector2(6, rect.size.y * 0.7), mid + Vector2(-4, 10), Color("6B3E1E"), 5.0)
	_boards.draw_line(rect.end + Vector2(-8, -rect.size.y * 0.2), mid + Vector2(10, 6), Color("8A5A32"), 4.0)
	_boards.draw_line(Vector2(rect.position.x + 10, rect.end.y - 6), Vector2(rect.end.x - 16, rect.end.y - 2), Color("4A2A14"), 3.0)


func _iron_palette(stage_level: int) -> Dictionary:
	var cemetery := stage != null and (stage.gate_style == "cemetery" or stage.gate_style == "clocktower")
	var orchard := stage != null and stage.gate_style == "orchard"
	var clocktower := stage != null and stage.gate_style == "clocktower"
	if stage_level == 1:
		if clocktower:
			return {
				"ink": Color("120E14"),
				"iron": Color("3A3430"),
				"mid": Color("5A5248"),
				"shine": Color("C4A06A"),
				"stone": Color("6A5E58"),
				"stone_hi": Color("8A7A70"),
			}
		if orchard:
			return {
				"ink": Color("140E0C"),
				"iron": Color("4A3428"),
				"mid": Color("6A4A34"),
				"shine": Color("C4A06A"),
				"stone": Color("6A5844"),
				"stone_hi": Color("8A7458"),
			}
		if cemetery:
			return {
				"ink": Color("10141A"),
				"iron": Color("3A3834"),
				"mid": Color("5C5850"),
				"shine": Color("9AA4A8"),
				"stone": Color("6A6E72"),
				"stone_hi": Color("8A9094"),
			}
		return {
			"ink": Color("10141A"),
			"iron": Color("3A342E"),
			"mid": Color("5A5248"),
			"shine": Color("8A8478"),
			"stone": Color("4E4A44"),
			"stone_hi": Color("6E6860"),
		}
	if orchard:
		return {
			"ink": Color("140E0C"),
			"iron": Color("3A2A22"),
			"mid": Color("5A4030"),
			"shine": Color("D4B078"),
			"stone": Color("6E5A44"),
			"stone_hi": Color("A08864"),
		}
	if clocktower:
		return {
			"ink": Color("120E14"),
			"iron": Color("2E2A28"),
			"mid": Color("4A4440"),
			"shine": Color("E0B060"),
			"stone": Color("6E645C"),
			"stone_hi": Color("A09080"),
		}
	if cemetery:
		return {
			"ink": Color("10141A"),
			"iron": Color("2C343C"),
			"mid": Color("46525C"),
			"shine": Color("B4C4D0"),
			"stone": Color("6E7478"),
			"stone_hi": Color("9AA2A6"),
		}
	return {
		"ink": Color("10141A"),
		"iron": Color("2A313A"),
		"mid": Color("3E4854"),
		"shine": Color("9AABBE"),
		"stone": Color("5C5850"),
		"stone_hi": Color("847E74"),
	}


func _draw_returns() -> void:
	var stage := _stage("gate")
	if stage < 0:
		return
	var palette := _iron_palette(stage)
	var feet := DefenseLayout.gate_feet_y(config)
	# Feet stay on the grass beside the house and stop at the rear ground line.
	_draw_side_return(DefenseLayout.fence_left(config), feet, 698.0, 508.0, stage, palette)
	_draw_side_return(DefenseLayout.fence_right(config), feet, 1262.0, 508.0, stage, palette)


func _draw_side_return(front_x: float, front_y: float, back_x: float, back_y: float, stage: int, palette: Dictionary) -> void:
	var steps := 7
	var feet: Array[Vector2] = []
	var tops: Array[Vector2] = []
	for i in steps + 1:
		var t := float(i) / float(steps)
		var foot := Vector2(lerpf(front_x, back_x, t), lerpf(front_y, back_y, t))
		var height := lerpf(DefenseLayout.FENCE_HEIGHT, 74.0, t)
		feet.append(foot)
		tops.append(foot + Vector2(0, -height))
	var ground := PackedVector2Array()
	for foot in feet:
		ground.append(foot + Vector2(0, 3))
	_returns.draw_polyline(ground, Color(0.05, 0.06, 0.07, 0.55), 8.0, true)
	if stage == 2:
		_returns.draw_line(feet[0], feet[2] + Vector2(0, -10), palette["ink"], 5.0)
		_returns.draw_line(feet[3], feet[4] + Vector2(10, -6), palette["iron"], 3.0)
		_returns.draw_rect(Rect2(feet[steps].x - 6, feet[steps].y - 18, 12, 18), palette["ink"])
		_returns.draw_rect(Rect2(feet[steps].x - 4, feet[steps].y - 16, 8, 14), palette["stone"])
		return
	for rail in [0.18, 0.52, 0.86]:
		var rail_pts := PackedVector2Array()
		for i in steps + 1:
			rail_pts.append(feet[i].lerp(tops[i], rail))
		_returns.draw_polyline(rail_pts, palette["ink"], 7.0, true)
		_returns.draw_polyline(rail_pts, palette["mid"], 3.4, true)
	for i in steps + 1:
		var bent := stage == 1 and (i == 2 or i == 5)
		var tip := tops[i]
		if bent:
			_returns.draw_line(feet[i], feet[i] + Vector2(14, -28), palette["ink"], 5.0)
			_returns.draw_line(feet[i] + Vector2(14, -28), tip + Vector2(18, 16), palette["iron"], 2.5)
			continue
		_returns.draw_line(feet[i], tip, palette["ink"], 6.5)
		_returns.draw_line(feet[i], tip, palette["iron"], 3.2)
		_returns.draw_line(tip + Vector2(-1, 0), tip + Vector2(-1, -8), palette["shine"], 1.4)
		_returns.draw_colored_polygon(PackedVector2Array([
			tip + Vector2(-3.5, 0), tip + Vector2(0, -11), tip + Vector2(3.5, 0)
		]), palette["ink"])
		_returns.draw_colored_polygon(PackedVector2Array([
			tip + Vector2(-1.8, 0), tip + Vector2(0, -8), tip + Vector2(1.8, 0)
		]), palette["shine"])
	_returns.draw_rect(Rect2(feet[steps].x - 8, tops[steps].y - 8, 16, feet[steps].y - tops[steps].y + 12), palette["ink"])
	_returns.draw_rect(Rect2(feet[steps].x - 6, tops[steps].y - 4, 12, feet[steps].y - tops[steps].y + 6), palette["stone"])
	_returns.draw_rect(Rect2(feet[steps].x - 6, tops[steps].y - 4, 4, feet[steps].y - tops[steps].y + 6), palette["stone_hi"])
	if stage == 1:
		_returns.draw_line(feet[1] + Vector2(0, -36), feet[4] + Vector2(8, -18), palette["shine"], 2.0)


func _draw_gate() -> void:
	var stage := _stage("gate")
	if stage < 0:
		return
	var palette := _iron_palette(stage)
	var feet := DefenseLayout.gate_feet_y(config)
	if stage == 2:
		_draw_fence_broken(feet, palette)
		return
	_draw_fence_wing(DefenseLayout.fence_left(config), DefenseLayout.gate_left(config), feet, stage == 1, palette)
	_draw_fence_wing(DefenseLayout.gate_right(config), DefenseLayout.fence_right(config), feet, stage == 1, palette)
	_draw_gate_standing(DefenseLayout.gate_left(config), DefenseLayout.gate_right(config), feet, stage == 1, palette)


func _arch_point(left: float, right: float, crown_y: float, t: float) -> Vector2:
	var x := lerpf(left + 18.0, right - 18.0, t)
	var lift := sin(t * PI) * 22.0
	return Vector2(x, crown_y - lift)


func _spike(at: Vector2, height: float, iron: Color, ink: Color) -> void:
	var tip := at + Vector2(0, -height)
	_gate.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-4, 1), tip, at + Vector2(4, 1)
	]), ink)
	_gate.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-2.2, 0), tip + Vector2(0, 2.5), at + Vector2(2.2, 0)
	]), iron)


func _iron_bar(x: float, y0: float, y1: float, palette: Dictionary, bent: bool, crook: float = 0.0) -> void:
	if bent:
		var mid := Vector2(x + 12.0, (y0 + y1) * 0.55)
		_gate.draw_line(Vector2(x, y0), mid, palette["ink"], 6.0)
		_gate.draw_line(mid, Vector2(x + 22.0, y1 - 4.0), palette["ink"], 6.0)
		_gate.draw_line(Vector2(x, y0), mid, palette["iron"], 3.0)
		_gate.draw_line(mid, Vector2(x + 22.0, y1 - 4.0), palette["mid"], 3.0)
		return
	if absf(crook) > 0.4:
		var kink := Vector2(x + crook * 0.55, (y0 + y1) * 0.48)
		var foot := Vector2(x + crook, y1)
		_gate.draw_line(Vector2(x, y0), kink, palette["ink"], 6.0)
		_gate.draw_line(kink, foot, palette["ink"], 6.0)
		_gate.draw_line(Vector2(x, y0), kink, palette["iron"], 3.0)
		_gate.draw_line(kink, foot, palette["mid"], 3.0)
		return
	_gate.draw_line(Vector2(x, y0), Vector2(x, y1), palette["ink"], 6.0)
	_gate.draw_line(Vector2(x, y0), Vector2(x, y1), palette["iron"], 3.0)
	_gate.draw_line(Vector2(x - 1, y0 + 3), Vector2(x - 1, y1 - 3), palette["shine"], 1.2)


func _draw_fence_wing(x0: float, x1: float, feet: float, cracked: bool, palette: Dictionary) -> void:
	var top := feet - DefenseLayout.FENCE_HEIGHT
	_gate.draw_line(Vector2(x0, top + 16), Vector2(x1, top + 16), palette["ink"], 6.0)
	_gate.draw_line(Vector2(x0, top + 16), Vector2(x1, top + 16), palette["mid"], 3.0)
	_gate.draw_line(Vector2(x0, feet - 28), Vector2(x1, feet - 28), palette["ink"], 6.0)
	_gate.draw_line(Vector2(x0, feet - 28), Vector2(x1, feet - 28), palette["iron"], 3.0)
	_gate.draw_line(Vector2(x0, feet - 8), Vector2(x1, feet - 8), palette["ink"], 5.0)
	_gate.draw_line(Vector2(x0, feet - 8), Vector2(x1, feet - 8), palette["mid"], 2.5)
	var span := x1 - x0
	var count := maxi(int(span / 14.0), 2)
	for i in count + 1:
		var x := lerpf(x0, x1, float(i) / float(count))
		var bent := cracked and (i % 4 == 1)
		var missing := cracked and (i % 5 == 3)
		var crook := 0.0
		if stage != null and stage.gate_style == "clocktower" and not bent:
			crook = 9.0 if i % 2 == 0 else -7.0
		if missing:
			_gate.draw_line(Vector2(x - 6, feet - 6), Vector2(x + 16, feet - 22), palette["iron"], 3.0)
			_gate.draw_line(Vector2(x + 4, top + 20), Vector2(x + 18, top + 48), palette["mid"], 2.5)
			continue
		_iron_bar(x, top + 8.0, feet - 6.0, palette, bent, crook)
		if not bent:
			_spike(Vector2(x, top + 8.0), 13.0 if i % 3 != 0 else 18.0, palette["shine"], palette["ink"])
	_draw_corner_post(x0 if x0 < x1 else x1, feet, palette)
	if cracked:
		_gate.draw_line(Vector2(x0 + 18, top + 22), Vector2(x0 + 70, top + 46), palette["shine"], 2.0)
		_gate.draw_line(Vector2(x1 - 80, feet - 40), Vector2(x1 - 28, feet - 18), palette["ink"], 3.0)


func _draw_corner_post(x: float, feet: float, palette: Dictionary) -> void:
	var top := feet - DefenseLayout.FENCE_HEIGHT - 10.0
	_gate.draw_rect(Rect2(x - 7, top, 14, feet - top), palette["ink"])
	_gate.draw_rect(Rect2(x - 5, top + 2, 10, feet - top - 4), palette["stone"])
	_gate.draw_rect(Rect2(x - 5, top + 2, 3, feet - top - 4), palette["stone_hi"])
	_spike(Vector2(x, top + 2), 14.0, palette["shine"], palette["ink"])


func _draw_pillar(x: float, feet: float, palette: Dictionary) -> void:
	var top := feet - DefenseLayout.GATE_HEIGHT + 8.0
	_gate.draw_rect(Rect2(x - 11, top, 22, feet - top + 2), palette["ink"])
	_gate.draw_rect(Rect2(x - 8, top + 8, 16, feet - top - 8), palette["stone"])
	_gate.draw_rect(Rect2(x - 8, top + 8, 4, feet - top - 8), palette["stone_hi"])
	_gate.draw_rect(Rect2(x - 10, top, 20, 10), palette["iron"])
	_gate.draw_rect(Rect2(x - 10, top, 20, 10), palette["ink"], false, 1.5)
	_spike(Vector2(x, top + 2), 16.0, palette["shine"], palette["ink"])


func _draw_gate_standing(left: float, right: float, feet: float, cracked: bool, palette: Dictionary) -> void:
	_draw_pillar(left, feet, palette)
	_draw_pillar(right, feet, palette)
	var crown_y := feet - DefenseLayout.GATE_HEIGHT + 28.0
	var arch: PackedVector2Array = []
	for i in 15:
		arch.append(_arch_point(left, right, crown_y, float(i) / 14.0))
	_gate.draw_polyline(arch, palette["ink"], 8.0, true)
	_gate.draw_polyline(arch, palette["mid"], 4.0, true)
	_gate.draw_polyline(arch, palette["shine"], 1.4, true)
	for i in 7:
		var at := _arch_point(left, right, crown_y, float(i + 1) / 8.0)
		var spike_h := 14.0
		if cracked and i == 5:
			spike_h = 5.0
		_spike(at, spike_h, palette["shine"], palette["ink"])
	var rail_y := feet - 46.0
	_gate.draw_line(Vector2(left + 12, rail_y), Vector2(right - 12, rail_y), palette["ink"], 6.0)
	_gate.draw_line(Vector2(left + 12, rail_y), Vector2(right - 12, rail_y), palette["iron"], 3.0)
	_gate.draw_line(Vector2(left + 12, feet - 10), Vector2(right - 12, feet - 10), palette["ink"], 6.0)
	_gate.draw_line(Vector2(left + 12, feet - 10), Vector2(right - 12, feet - 10), palette["mid"], 3.0)
	var mid := (left + right) * 0.5
	_gate.draw_line(Vector2(mid, crown_y - 4), Vector2(mid, feet - 8), palette["ink"], 5.0)
	_gate.draw_line(Vector2(mid, crown_y - 4), Vector2(mid, feet - 8), palette["shine"], 1.5)
	var bars := 10
	for i in bars:
		var t := float(i + 1) / float(bars + 1)
		var x := lerpf(left + 20.0, right - 20.0, t)
		if absf(x - mid) < 6.0:
			continue
		var crown := _arch_point(left, right, crown_y, t)
		var missing := cracked and (i == 3 or i == 7)
		var bent := cracked and (i == 1 or i == 5 or i == 8)
		var crook := 0.0
		if stage != null and stage.gate_style == "clocktower" and not bent:
			crook = 11.0 if i % 2 == 0 else -8.0
		if missing:
			_gate.draw_line(Vector2(x - 8, feet - 6), Vector2(x + 16, feet - 18), palette["iron"], 3.0)
			continue
		_iron_bar(x, crown.y + 4.0, feet - 8.0, palette, bent, crook)
		if not bent:
			_spike(Vector2(x, crown.y + 2.0), 10.0, palette["shine"], palette["ink"])
	if cracked:
		_gate.draw_line(Vector2(left + 36, rail_y - 2), Vector2(left + 88, rail_y + 14), palette["ink"], 3.0)
		_gate.draw_line(Vector2(right - 96, crown_y + 8), Vector2(right - 52, crown_y + 36), palette["shine"], 2.0)


func _draw_fence_broken(feet: float, palette: Dictionary) -> void:
	var left := DefenseLayout.gate_left(config)
	var right := DefenseLayout.gate_right(config)
	_draw_pillar(left, feet, palette)
	_gate.draw_rect(Rect2(right - 16, feet - 22, 30, 20), palette["ink"])
	_gate.draw_rect(Rect2(right - 12, feet - 18, 22, 14), palette["stone"])
	# Leaves hang open off the pillars so the porch steps stay clear.
	_draw_fallen_leaf(left + 16, feet, 1.0, palette)
	_draw_fallen_leaf(right - 16, feet, -1.0, palette)
	_draw_broken_wing(DefenseLayout.fence_left(config), left, feet, palette)
	_draw_broken_wing(right, DefenseLayout.fence_right(config), feet, palette)


func _draw_fallen_leaf(hinge_x: float, feet: float, dir: float, palette: Dictionary) -> void:
	var hinge := Vector2(hinge_x, feet - 78)
	var tip := Vector2(hinge_x + dir * 54, feet - 16)
	_gate.draw_line(hinge, tip, palette["ink"], 7.0)
	_gate.draw_line(hinge, tip, palette["iron"], 3.5)
	for i in 4:
		var t := float(i + 1) / 5.0
		var at := hinge.lerp(tip, t)
		_gate.draw_line(at, at + Vector2(dir * 8, 22), palette["ink"], 4.0)
		_gate.draw_line(at, at + Vector2(dir * 8, 22), palette["mid"], 2.0)
	_spike(tip + Vector2(0, 4), 10.0, palette["shine"], palette["ink"])


func _draw_broken_wing(x0: float, x1: float, feet: float, palette: Dictionary) -> void:
	var outer := x0 if x0 < x1 else x1
	var inner := x1 if x0 < x1 else x0
	_draw_corner_post(outer, feet, palette)
	# A short standing stub at each end, then a collapsed panel in the gap.
	_gate.draw_line(Vector2(outer + 8, feet - 54), Vector2(inner - 8, feet - 50), palette["ink"], 4.0)
	_gate.draw_line(Vector2(outer + 10, feet - 28), Vector2(outer + 46, feet - 26), palette["mid"], 3.0)
	for i in 3:
		var x := lerpf(outer + 16, outer + 48, float(i) / 2.0)
		_gate.draw_line(Vector2(x, feet - 6), Vector2(x, feet - 52), palette["ink"], 4.0)
		_gate.draw_line(Vector2(x, feet - 6), Vector2(x, feet - 52), palette["iron"], 2.0)
	var panel_a := Vector2((outer + inner) * 0.5 - 28, feet - 8)
	var panel_b := Vector2((outer + inner) * 0.5 + 36, feet - 26)
	_gate.draw_line(panel_a, panel_b, palette["ink"], 6.0)
	_gate.draw_line(panel_a, panel_b, palette["iron"], 3.0)
	_gate.draw_line(panel_a + Vector2(8, -2), panel_a + Vector2(18, -24), palette["mid"], 2.5)
	_gate.draw_line(panel_b + Vector2(-10, 2), panel_b + Vector2(-2, -20), palette["mid"], 2.5)


func _draw_bar() -> void:
	if _stage("gate") < 0 or _stage("gate") == 2:
		return
	var left := DefenseLayout.gate_left(config) + 28.0
	var right := DefenseLayout.gate_right(config) - 28.0
	# Above the gate arch and the door threshold, clear of the porch rail.
	var top := config.house_door_y - 34.0
	var width := right - left
	var bar := Rect2(left, top, width, 10)
	_bar.draw_rect(bar, Color(0.06, 0.07, 0.09, 0.92))
	var ratio := clampf(_sim.defense_hp("gate") / maxf(_sim.defense_max("gate"), 1.0), 0.0, 1.0)
	var fill := bar
	fill.size.x = width * ratio
	var color := Color("7FA0B8")
	if ratio <= 0.35:
		color = Color("C4553A")
	elif ratio <= 0.66:
		color = Color("E0A03A")
	_bar.draw_rect(fill, color)
	_bar.draw_rect(bar, Color("D5DDE6"), false, 1.0)
	var font := ThemeDB.fallback_font
	_bar.draw_string(font, Vector2(left, top - 4), "Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("F6EBD4"))
