extends Node2D

## Boards sit on the mansion windows. An empty window is fully planked. A
## window with a neighbour is left open, so the helper is not standing on the
## planks. The gate stands on the same line the simulation uses, just in front
## of the steps.

var config: MatchConfig
var _boards: Node2D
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

func build(match_config: MatchConfig) -> void:
	config = match_config
	_boards = Node2D.new()
	_boards.name = "Boards"
	_boards.z_as_relative = false
	_boards.z_index = BOARD_Z
	_boards.set_script(_draw_script("boards"))
	add_child(_boards)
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
	_gate.queue_redraw()
	_bar.queue_redraw()


func _draw_script(kind: String) -> GDScript:
	var source := ""
	if kind == "boards":
		source = "extends Node2D\nfunc _draw():\n\tget_parent()._draw_boards()\n"
	elif kind == "gate":
		source = "extends Node2D\nfunc _draw():\n\tget_parent()._draw_gate()\n"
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
	return house_frame(config)


static func house_frame(match_config: MatchConfig) -> Dictionary:
	var tex := load("res://assets/art/mansion_v2.png") as Texture2D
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


func _draw_gate() -> void:
	var stage := _stage("gate")
	if stage < 0:
		return
	var left := DefenseLayout.gate_left(config)
	var right := DefenseLayout.gate_right(config)
	var feet := DefenseLayout.gate_feet_y(config)
	var top := feet - DefenseLayout.GATE_HEIGHT
	if stage == 2:
		_draw_gate_broken(left, right, feet, top)
		return
	_draw_gate_standing(left, right, feet, top, stage == 1)


func _arch_point(left: float, right: float, top: float, t: float) -> Vector2:
	var x := lerpf(left + 10.0, right - 10.0, t)
	var lift := sin(t * PI) * 26.0
	return Vector2(x, top + 8.0 - lift)


func _spike(at: Vector2, height: float, iron: Color, ink: Color) -> void:
	var tip := at + Vector2(0, -height)
	_gate.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-5, 2), tip, at + Vector2(5, 2)
	]), ink)
	_gate.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-3, 1), tip + Vector2(0, 3), at + Vector2(3, 1)
	]), iron)


func _iron_bar(x: float, y0: float, y1: float, iron: Color, ink: Color, bent: bool) -> void:
	if bent:
		var mid := Vector2(x + 16.0, (y0 + y1) * 0.55)
		_gate.draw_line(Vector2(x, y0), mid, ink, 8.0)
		_gate.draw_line(mid, Vector2(x + 28.0, y1 - 6.0), ink, 8.0)
		_gate.draw_line(Vector2(x, y0), mid, iron, 4.0)
		_gate.draw_line(mid, Vector2(x + 28.0, y1 - 6.0), Color("8A5A32"), 4.0)
		_gate.draw_line(mid, mid + Vector2(10, -8), Color("C9A27A"), 3.0)
		return
	_gate.draw_line(Vector2(x, y0), Vector2(x, y1), ink, 8.0)
	_gate.draw_line(Vector2(x, y0), Vector2(x, y1), iron, 4.0)
	_gate.draw_line(Vector2(x - 1, y0 + 4), Vector2(x - 1, y1 - 4), Color("9AA4B2"), 1.5)


func _draw_gate_standing(left: float, right: float, feet: float, top: float, cracked: bool) -> void:
	var ink := Color("1A120C")
	var iron := Color("6A5648") if cracked else Color("3A414C")
	var wood := Color("6B4424")
	_gate.draw_rect(Rect2(left - 2, top + 6, 18, feet - top - 4), ink)
	_gate.draw_rect(Rect2(left, top + 8, 14, feet - top - 8), wood)
	_gate.draw_rect(Rect2(right - 16, top + 6, 18, feet - top - 4), ink)
	_gate.draw_rect(Rect2(right - 14, top + 8, 14, feet - top - 8), wood)
	var arch: PackedVector2Array = []
	for i in 13:
		arch.append(_arch_point(left, right, top, float(i) / 12.0))
	_gate.draw_polyline(arch, ink, 10.0, true)
	_gate.draw_polyline(arch, iron, 5.0, true)
	for i in 6:
		var at := _arch_point(left, right, top, float(i + 1) / 7.0)
		var spike_h := 16.0
		if cracked and i == 4:
			spike_h = 6.0
		_spike(at, spike_h, iron, ink)
	var rail_y := top + 46.0
	_gate.draw_line(Vector2(left + 8, rail_y), Vector2(right - 8, rail_y), ink, 8.0)
	_gate.draw_line(Vector2(left + 8, rail_y), Vector2(right - 8, rail_y), wood, 4.0)
	_gate.draw_line(Vector2(left + 8, feet - 8), Vector2(right - 8, feet - 8), ink, 8.0)
	_gate.draw_line(Vector2(left + 8, feet - 8), Vector2(right - 8, feet - 8), wood, 4.0)
	var bars := 8
	for i in bars:
		var t := float(i + 1) / float(bars + 1)
		var x := lerpf(left + 16.0, right - 16.0, t)
		var crown := _arch_point(left, right, top, t)
		var missing := cracked and i == 5
		var bent := cracked and i == 2
		if missing:
			_gate.draw_line(Vector2(x - 10, feet - 4), Vector2(x + 18, feet - 16), iron, 5.0)
			_gate.draw_line(Vector2(x - 8, feet - 4), Vector2(x + 16, feet - 16), ink, 2.0)
			continue
		_iron_bar(x, crown.y + 6.0, feet - 10.0, iron, ink, bent)
		if not bent:
			_spike(Vector2(x, crown.y + 4.0), 11.0, iron, ink)
	if cracked:
		_gate.draw_line(Vector2(left + 28, rail_y - 2), Vector2(left + 78, rail_y + 16), ink, 4.0)
		_gate.draw_line(Vector2(right - 90, top + 18), Vector2(right - 48, top + 52), Color("C9A27A"), 3.0)


func _draw_gate_broken(left: float, right: float, feet: float, top: float) -> void:
	var ink := Color("1A120C")
	var iron := Color("5C5148")
	var wood := Color("6B4424")
	_gate.draw_line(Vector2(left + 6, top + 20), Vector2(left + 18, feet), ink, 16.0)
	_gate.draw_line(Vector2(left + 6, top + 20), Vector2(left + 18, feet), wood, 10.0)
	_gate.draw_rect(Rect2(right - 8, feet - 16, 22, 16), ink)
	_gate.draw_rect(Rect2(right - 6, feet - 14, 18, 12), wood)
	_gate.draw_line(Vector2(left + 24, feet - 6), Vector2(left + 150, feet - 28), ink, 8.0)
	_gate.draw_line(Vector2(left + 24, feet - 6), Vector2(left + 150, feet - 28), iron, 4.0)
	_gate.draw_line(Vector2(left + 70, feet - 4), Vector2(left + 130, feet - 36), ink, 6.0)
	_gate.draw_line(Vector2(left + 90, feet - 8), Vector2(left + 40, feet - 22), wood, 5.0)
	var hang := Vector2((left + right) * 0.5, top + 24.0)
	_gate.draw_line(Vector2(left + 16, top + 18), hang, ink, 8.0)
	_gate.draw_line(hang, Vector2(hang.x + 36, feet - 20), ink, 7.0)
	_gate.draw_line(Vector2(left + 16, top + 18), hang, iron, 4.0)
	_gate.draw_line(hang, Vector2(hang.x + 36, feet - 20), iron, 4.0)
	_gate.draw_line(Vector2(right - 40, feet - 10), Vector2(right - 120, feet - 34), ink, 7.0)
	_gate.draw_line(Vector2(right - 40, feet - 10), Vector2(right - 120, feet - 34), wood, 4.0)
	_spike(Vector2(left + 150, feet - 30), 14.0, iron, ink)


func _draw_bar() -> void:
	if _stage("gate") < 0 or _stage("gate") == 2:
		return
	var left := DefenseLayout.gate_left(config)
	var right := DefenseLayout.gate_right(config)
	var top := DefenseLayout.gate_feet_y(config) - DefenseLayout.GATE_HEIGHT - 36.0
	var width := right - left
	var bar := Rect2(left, top, width, 10)
	_bar.draw_rect(bar, Color(0.08, 0.05, 0.04, 0.9))
	var ratio := clampf(_sim.defense_hp("gate") / maxf(_sim.defense_max("gate"), 1.0), 0.0, 1.0)
	var fill := bar
	fill.size.x = width * ratio
	var color := Color("7FA0B8")
	if ratio <= 0.35:
		color = Color("C4553A")
	elif ratio <= 0.66:
		color = Color("E0A03A")
	_bar.draw_rect(fill, color)
	_bar.draw_rect(bar, Color("E7D3A1"), false, 1.0)
	var font := ThemeDB.fallback_font
	_bar.draw_string(font, Vector2(left, top - 4), "Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("F6EBD4"))
