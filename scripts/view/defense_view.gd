extends Node2D

## Boards sit on the mansion windows. The gate stands on the same line the
## simulation uses, just in front of the steps.

var config: MatchConfig
var _boards: Node2D
var _gate: Node2D
var _bar: Node2D
var _sim: GameSimulation

# Texture pixels on mansion.png. Each rect covers one window, frame included.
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
	_boards.z_as_relative = false
	_boards.z_index = 3
	_boards.set_script(_draw_script("boards"))
	add_child(_boards)
	_gate = Node2D.new()
	_gate.z_as_relative = false
	_gate.z_index = int(DefenseLayout.gate_feet_y(config)) - 8
	_gate.set_script(_draw_script("gate"))
	add_child(_gate)
	_bar = Node2D.new()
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
	var tex := load("res://assets/art/mansion.png") as Texture2D
	var height := 963.0
	var width := 980.0
	if tex != null:
		height = float(tex.get_height())
		width = float(tex.get_width())
	var fitted := config.mansion_display_height / height
	var left := config.mansion_center_x - width * fitted * 0.5
	var top := config.mansion_bottom_y - config.mansion_display_height
	return {"left": left, "top": top, "scale": fitted}


func _draw_boards() -> void:
	var stage := _stage("boards")
	if stage < 0:
		return
	var house := _mansion()
	var scale := float(house["scale"])
	var origin := Vector2(float(house["left"]), float(house["top"]))
	for rect in WINDOWS:
		var screen := Rect2(origin.x + rect.position.x * scale, origin.y + rect.position.y * scale, rect.size.x * scale, rect.size.y * scale)
		if stage == 2:
			_splinters(screen)
		else:
			_planks(screen, stage == 1)


func _planks(rect: Rect2, cracked: bool) -> void:
	var count := 4
	var gap := 3.0
	var plank_h := (rect.size.y - gap * float(count - 1)) / float(count)
	for i in count:
		var y := rect.position.y + float(i) * (plank_h + gap)
		var plank := Rect2(rect.position.x, y, rect.size.x, plank_h)
		_boards.draw_rect(plank.grow(1.5), Color("2A160C"))
		var shade := 0.92 - float(i) * 0.08
		_boards.draw_rect(plank, Color(0.62 * shade, 0.40 * shade, 0.18 * shade))
		_boards.draw_rect(Rect2(plank.position.x, plank.position.y, plank.size.x, 2.0), Color(0.86, 0.68, 0.40, 0.7))
		_boards.draw_circle(plank.position + Vector2(8, plank_h * 0.5), 2.2, Color("3A2414"))
		_boards.draw_circle(plank.end - Vector2(8, plank_h * 0.5), 2.2, Color("3A2414"))
	if cracked:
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
		_gate.draw_rect(Rect2(left, feet - 10, 16, 14), Color("4A3018"))
		_gate.draw_rect(Rect2(right - 18, feet - 8, 18, 12), Color("3A2818"))
		_gate.draw_line(Vector2(left + 20, feet - 6), Vector2(left + 90, feet - 18), Color("6A4628"), 6.0)
		_gate.draw_line(Vector2(right - 30, feet - 4), Vector2(right - 110, feet - 16), Color("5C6A78"), 4.0)
		return
	var wood := Color("6B4424")
	var iron := Color("3E4652")
	var edge := Color("24160C")
	_gate.draw_rect(Rect2(left, top, 16, DefenseLayout.GATE_HEIGHT), edge)
	_gate.draw_rect(Rect2(left + 2, top + 2, 12, DefenseLayout.GATE_HEIGHT - 4), wood)
	_gate.draw_rect(Rect2(right - 16, top, 16, DefenseLayout.GATE_HEIGHT), edge)
	_gate.draw_rect(Rect2(right - 14, top + 2, 12, DefenseLayout.GATE_HEIGHT - 4), wood)
	_gate.draw_rect(Rect2(left, top, right - left, 14), edge)
	_gate.draw_rect(Rect2(left + 2, top + 2, right - left - 4, 10), wood)
	_gate.draw_rect(Rect2(left, top + 48, right - left, 10), edge)
	_gate.draw_rect(Rect2(left + 2, top + 50, right - left - 4, 6), wood)
	var bars := 7
	var span := right - left - 36.0
	for i in bars:
		var x := left + 22.0 + span * float(i) / float(bars - 1)
		_gate.draw_rect(Rect2(x, top + 14, 6, DefenseLayout.GATE_HEIGHT - 22), iron)
		_gate.draw_rect(Rect2(x + 1, top + 16, 2, DefenseLayout.GATE_HEIGHT - 28), Color("8A94A2"))
	if stage == 1:
		_gate.draw_line(Vector2(left + 30, top + 20), Vector2(left + 70, feet - 16), Color(0.1, 0.08, 0.07, 0.85), 2.0)
		_gate.draw_line(Vector2(right - 80, top + 30), Vector2(right - 40, top + 70), Color(0.1, 0.08, 0.07, 0.75), 2.0)
		var bent := right - 70.0
		_gate.draw_line(Vector2(bent, top + 16), Vector2(bent + 10, feet - 20), Color("2A3038"), 5.0)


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
