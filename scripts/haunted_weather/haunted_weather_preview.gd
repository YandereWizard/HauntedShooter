extends Node2D

## Playable mid-wave haunted weather preview.
## 1-4 force a shift, Space starts a mock wave, T tears the wave down.

const RuntimeScript := preload("res://scripts/haunted_weather/haunted_weather_runtime.gd")
const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")
const Ink := preload("res://scripts/haunted_weather/haunted_weather_ink.gd")

const ROOF_Y := 292.0
const HOUSE_LEFT := 742.0
const HOUSE_RIGHT := 1178.0

var runtime
var sim: GameSimulation
var _status: Label
var _hint: Label
var _mock_clock: float = 0.0


func _ready() -> void:
	_boot_sim()
	runtime = RuntimeScript.new()
	runtime.name = "HauntedWeatherRuntime"
	add_child(runtime)
	runtime.setup(sim, 11)
	runtime.set_process(false)
	if runtime.fx != null:
		runtime.fx.roof_y = ROOF_Y
	_build_yard()
	_build_ui()
	_refresh()


func _process(delta: float) -> void:
	_mock_clock += delta
	_drive_mock(delta)
	if runtime != null:
		runtime.tick(delta)
	_refresh()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_force(Catalog.BLOOD_MOON)
			KEY_2:
				_force(Catalog.BAYOU_FOG)
			KEY_3:
				_force(Catalog.THUNDERBOLT)
			KEY_4:
				_force(Catalog.ACID_RAIN)
			KEY_SPACE:
				_start_wave()
			KEY_T:
				_end_wave()
			KEY_N:
				sim.wave_index += 1
				_end_wave()
				_start_wave()


func _draw() -> void:
	_draw_yard()
	_draw_cast()


func _boot_sim() -> void:
	var db := ContentDB.load_default()
	sim = GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 11, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	if sim.players.size() > 0:
		sim.players[0].x = 1100.0
	_plant(1, "regular_zombie", 760.0, 820.0, 80.0)
	_plant(2, "banshee", 1040.0, 740.0, 60.0)
	_plant(3, "fast_skeleton", 1280.0, 900.0, 50.0)
	sim.enemies[1].phase_left = 2.4


func _plant(id: int, type_id: String, x: float, y: float, hp: float) -> void:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	sim.enemies.append(foe)


func _force(id: String) -> void:
	if sim.phase != GameSimulation.Phase.COMBAT:
		_start_wave()
	runtime.force_shift(id)
	runtime.director.phase_left = 0.0
	runtime.director.tick(0.0, sim)


func _start_wave() -> void:
	sim.phase = GameSimulation.Phase.COMBAT
	runtime.director.begin_wave(sim.wave_index + 1, sim)


func _end_wave() -> void:
	sim.phase = GameSimulation.Phase.PREP
	runtime.director.end_wave(sim)


func _drive_mock(delta: float) -> void:
	if sim.phase != GameSimulation.Phase.COMBAT:
		return
	for enemy in sim.enemies:
		if enemy.hp <= 0.0 or enemy.stun_left > 0.0:
			enemy.stun_left = maxf(enemy.stun_left - delta, 0.0)
			continue
		enemy.y = maxf(enemy.y - 28.0 * delta, 540.0)
		if enemy.phase_left > 0.0:
			enemy.phase_left = maxf(enemy.phase_left - delta, 0.0)


func _build_yard() -> void:
	pass


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_status = Label.new()
	_status.position = Vector2(36, 1000)
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", Ink.CREAM)
	_status.add_theme_color_override("font_outline_color", Ink.INK)
	_status.add_theme_constant_override("outline_size", 6)
	layer.add_child(_status)
	_hint = Label.new()
	_hint.position = Vector2(36, 1032)
	_hint.text = "1 Blood Moon   2 Ghost Fog   3 Thunderbolt   4 Acid Rain   Space wave   T teardown"
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Ink.PAPER)
	_hint.add_theme_color_override("font_outline_color", Ink.INK)
	_hint.add_theme_constant_override("outline_size", 5)
	layer.add_child(_hint)


func _refresh() -> void:
	if _status == null or runtime == null or runtime.director == null:
		return
	var d = runtime.director
	_status.text = "Wave %d  ·  %s  ·  %s  ·  %.1fs" % [
		d.wave,
		_phase_name(d.phase),
		d.shift_id,
		d.timer_seconds(),
	]


func _phase_name(phase: int) -> String:
	match phase:
		1:
			return "TELEGRAPH"
		2:
			return "ACTIVE"
		3:
			return "TEARDOWN"
		_:
			return "IDLE"


func _draw_yard() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color("243056"), true)
	draw_rect(Rect2(0, 0, 1920, 430), Color("1B2444"), true)
	draw_circle(Vector2(430, 210), 124.0, Color("F3E2B0"))
	draw_circle(Vector2(430, 210), 124.0, Ink.INK, false, 8.0)
	draw_circle(Vector2(392, 188), 16.0, Color("E2C98A"))
	draw_circle(Vector2(468, 236), 22.0, Color("E2C98A"))
	for i in 18:
		var star := Vector2(70.0 + float(i) * 102.0, 54.0 + float(i % 3) * 22.0)
		draw_circle(star, 2.4, Color("FFF4D6"))
	_draw_tree(Vector2(210, 690), 1.15)
	_draw_tree(Vector2(1680, 710), 1.28)
	_draw_tree(Vector2(1540, 760), 0.92)
	var hill := PackedVector2Array([
		Vector2(0, 1080), Vector2(0, 790), Vector2(380, 720), Vector2(960, 612),
		Vector2(1520, 730), Vector2(1920, 800), Vector2(1920, 1080),
	])
	draw_colored_polygon(hill, Color("3E6A3A"))
	var hill_ink := hill.duplicate()
	hill_ink.append(hill[0])
	draw_polyline(hill_ink, Ink.INK, 7.0)
	_draw_house()


func _draw_house() -> void:
	var wall := Color("6B3F78")
	var wall_deep := Color("4A2A58")
	var roof := Color("3A2248")
	var trim := Color("C9A36A")
	# Chimney
	_ink_box(Rect2(1088, 168, 42, 92), Color("5A3348"))
	draw_rect(Rect2(1082, 160, 54, 16), Ink.INK, true)
	draw_rect(Rect2(1086, 164, 46, 10), Color("7A4A58"), true)
	# Main block
	_ink_box(Rect2(HOUSE_LEFT, 318, HOUSE_RIGHT - HOUSE_LEFT, 292), wall)
	draw_rect(Rect2(HOUSE_LEFT + 10, 328, HOUSE_RIGHT - HOUSE_LEFT - 20, 18), wall_deep, true)
	# Peaked roof
	var peak := PackedVector2Array([
		Vector2(HOUSE_LEFT - 28, 328),
		Vector2(960, 188),
		Vector2(HOUSE_RIGHT + 28, 328),
	])
	draw_colored_polygon(peak, Ink.INK)
	var peak_in := PackedVector2Array([
		Vector2(HOUSE_LEFT - 12, 322),
		Vector2(960, 204),
		Vector2(HOUSE_RIGHT + 12, 322),
	])
	draw_colored_polygon(peak_in, roof)
	draw_polyline(PackedVector2Array([peak_in[0], peak_in[1], peak_in[2]]), Ink.INK, 5.0)
	# Attic window
	_glow_window(Rect2(930, 248, 60, 52), true)
	# Side towers
	_ink_box(Rect2(688, 292, 70, 318), wall_deep)
	_ink_box(Rect2(1162, 292, 70, 318), wall_deep)
	_draw_turret_cap(Vector2(723, 292))
	_draw_turret_cap(Vector2(1197, 292))
	# Windows
	_glow_window(Rect2(790, 368, 70, 86), true)
	_glow_window(Rect2(890, 368, 70, 86), false)
	_glow_window(Rect2(990, 368, 70, 86), true)
	_glow_window(Rect2(1090, 368, 70, 86), false)
	_glow_window(Rect2(790, 478, 70, 78), false)
	_glow_window(Rect2(1090, 478, 70, 78), true)
	# Door and porch
	_ink_box(Rect2(918, 498, 84, 112), Color("3A2418"))
	draw_circle(Vector2(986, 556), 5.0, Ink.GOLD)
	draw_rect(Rect2(900, 604, 120, 16), trim, true)
	draw_rect(Rect2(900, 604, 120, 16), Ink.INK, false, 4.0)
	# Rooftop deck / rail
	_ink_box(Rect2(760, ROOF_Y - 18, 400, 28), trim)
	for i in 9:
		var post_x := 776.0 + float(i) * 46.0
		draw_rect(Rect2(post_x, ROOF_Y - 46, 8, 30), Ink.INK, true)
		draw_rect(Rect2(post_x + 2, ROOF_Y - 44, 4, 26), Color("E8C98A"), true)
	draw_rect(Rect2(768, ROOF_Y - 50, 384, 8), Ink.INK, true)
	draw_rect(Rect2(772, ROOF_Y - 48, 376, 4), Color("E8C98A"), true)


func _draw_cast() -> void:
	if sim == null:
		return
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		var at := Vector2(enemy.x, enemy.y)
		var revealed: bool = runtime != null and runtime.director != null and runtime.director.is_revealed(enemy)
		var phased: bool = enemy.phase_left > 0.0 and not revealed
		if enemy.type_id == "banshee":
			_draw_ghost(at, phased, revealed)
		elif enemy.type_id == "fast_skeleton":
			_draw_skeleton(at, phased)
		else:
			_draw_zombie(at, phased)
		if enemy.stun_left > 0.0:
			Ink.outlined_text(self, "STUN!", at + Vector2(-28, -58), 16, Ink.GOLD, Ink.INK, 4)
	for player in sim.players:
		_draw_defender(Vector2(player.x, ROOF_Y - 8.0))
		if runtime != null and runtime.director != null and runtime.director.player_sizzle.has(player.id):
			Ink.outlined_text(self, "SIZZLE!", Vector2(player.x - 36.0, ROOF_Y - 62.0), 16, Ink.ACID, Ink.INK, 4)


func _draw_tree(at: Vector2, scale: float) -> void:
	draw_rect(Rect2(at.x - 10.0 * scale, at.y - 70.0 * scale, 20.0 * scale, 78.0 * scale), Ink.INK, true)
	draw_rect(Rect2(at.x - 6.0 * scale, at.y - 66.0 * scale, 12.0 * scale, 70.0 * scale), Color("4A3020"), true)
	var crown := PackedVector2Array([
		at + Vector2(0, -168) * scale,
		at + Vector2(58, -78) * scale,
		at + Vector2(28, -86) * scale,
		at + Vector2(72, -18) * scale,
		at + Vector2(-72, -18) * scale,
		at + Vector2(-28, -86) * scale,
		at + Vector2(-58, -78) * scale,
	])
	draw_colored_polygon(crown, Ink.INK)
	var crown_in := PackedVector2Array([
		at + Vector2(0, -154) * scale,
		at + Vector2(48, -80) * scale,
		at + Vector2(22, -86) * scale,
		at + Vector2(60, -28) * scale,
		at + Vector2(-60, -28) * scale,
		at + Vector2(-22, -86) * scale,
		at + Vector2(-48, -80) * scale,
	])
	draw_colored_polygon(crown_in, Color("245C38"))


func _draw_turret_cap(at: Vector2) -> void:
	var cap := PackedVector2Array([
		at + Vector2(-42, 8),
		at + Vector2(0, -46),
		at + Vector2(42, 8),
	])
	draw_colored_polygon(cap, Ink.INK)
	var cap_in := PackedVector2Array([
		at + Vector2(-32, 6),
		at + Vector2(0, -34),
		at + Vector2(32, 6),
	])
	draw_colored_polygon(cap_in, Color("3A2248"))


func _glow_window(rect: Rect2, lit: bool) -> void:
	draw_rect(rect.grow(6.0), Ink.INK, true)
	draw_rect(rect, Color("F2C14E") if lit else Color("2A2038"), true)
	if lit:
		draw_rect(rect.grow(10.0), Color(1.0, 0.78, 0.28, 0.16), true)
		draw_rect(rect, Color("FFE08A"), true)
	draw_line(rect.position + Vector2(rect.size.x * 0.5, 0), rect.position + Vector2(rect.size.x * 0.5, rect.size.y), Ink.INK, 3.0)
	draw_line(rect.position + Vector2(0, rect.size.y * 0.5), rect.position + Vector2(rect.size.x, rect.size.y * 0.5), Ink.INK, 3.0)


func _ink_box(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(6.0), Ink.INK, true)
	draw_rect(rect, fill, true)


func _draw_zombie(at: Vector2, phased: bool) -> void:
	var body := Color("7BC96F")
	var shade := Color("4E8A48")
	if phased:
		body.a = 0.30
		shade.a = 0.30
	draw_circle(at + Vector2(0, -46), 18.0, Ink.INK)
	draw_circle(at + Vector2(0, -46), 14.0, body)
	draw_rect(Rect2(at.x - 18, at.y - 34, 36, 40), Ink.INK, true)
	draw_rect(Rect2(at.x - 14, at.y - 30, 28, 34), shade, true)
	draw_rect(Rect2(at.x - 26, at.y - 26, 12, 28), Ink.INK, true)
	draw_rect(Rect2(at.x + 14, at.y - 26, 12, 28), Ink.INK, true)
	draw_rect(Rect2(at.x - 16, at.y + 4, 12, 22), Ink.INK, true)
	draw_rect(Rect2(at.x + 4, at.y + 4, 12, 22), Ink.INK, true)
	draw_circle(at + Vector2(-5, -48), 3.2, Ink.CREAM)
	draw_circle(at + Vector2(6, -48), 3.2, Ink.CREAM)
	draw_circle(at + Vector2(-4, -47), 1.6, Ink.INK)
	draw_circle(at + Vector2(7, -47), 1.6, Ink.INK)


func _draw_skeleton(at: Vector2, phased: bool) -> void:
	var bone := Color("F3E6C4")
	if phased:
		bone.a = 0.30
	draw_circle(at + Vector2(0, -50), 16.0, Ink.INK)
	draw_circle(at + Vector2(0, -50), 12.0, bone)
	draw_rect(Rect2(at.x - 4, at.y - 36, 8, 40), Ink.INK, true)
	draw_rect(Rect2(at.x - 2, at.y - 34, 4, 36), bone, true)
	draw_line(at + Vector2(-20, -24), at + Vector2(20, -18), Ink.INK, 6.0)
	draw_line(at + Vector2(-16, 8), at + Vector2(-8, 28), Ink.INK, 6.0)
	draw_line(at + Vector2(16, 8), at + Vector2(8, 28), Ink.INK, 6.0)
	draw_circle(at + Vector2(-4, -52), 2.4, Ink.INK)
	draw_circle(at + Vector2(5, -52), 2.4, Ink.INK)


func _draw_ghost(at: Vector2, phased: bool, revealed: bool) -> void:
	var sheet := Color("D9CCFF")
	if phased and not revealed:
		sheet.a = 0.32
	var hem := PackedVector2Array([
		at + Vector2(-22, -8),
		at + Vector2(-24, -48),
		at + Vector2(0, -72),
		at + Vector2(24, -48),
		at + Vector2(22, -8),
		at + Vector2(12, 6),
		at + Vector2(0, -4),
		at + Vector2(-12, 6),
	])
	var outline := PackedVector2Array()
	for p in hem:
		outline.append(at + (p - at) * 1.12)
	draw_colored_polygon(outline, Ink.INK)
	draw_colored_polygon(hem, sheet)
	draw_circle(at + Vector2(-7, -50), 4.0, Ink.INK)
	draw_circle(at + Vector2(8, -50), 4.0, Ink.INK)
	draw_circle(at + Vector2(-7, -50), 2.0, Ink.TEAL)
	draw_circle(at + Vector2(8, -50), 2.0, Ink.TEAL)


func _draw_defender(at: Vector2) -> void:
	draw_circle(at + Vector2(0, -52), 18.0, Ink.INK)
	draw_circle(at + Vector2(0, -52), 14.0, Color("F0C9A0"))
	draw_rect(Rect2(at.x - 20, at.y - 38, 40, 38), Ink.INK, true)
	draw_rect(Rect2(at.x - 16, at.y - 34, 32, 32), Color("F08A24"), true)
	draw_rect(Rect2(at.x - 22, at.y - 68, 44, 12), Ink.INK, true)
	draw_rect(Rect2(at.x - 18, at.y - 66, 36, 8), Color("3A2418"), true)
	draw_rect(Rect2(at.x + 16, at.y - 30, 28, 8), Ink.INK, true)
	draw_rect(Rect2(at.x + 18, at.y - 28, 24, 4), Color("C9A36A"), true)
	draw_rect(Rect2(at.x - 14, at.y - 2, 10, 16), Ink.INK, true)
	draw_rect(Rect2(at.x + 4, at.y - 2, 10, 16), Ink.INK, true)
