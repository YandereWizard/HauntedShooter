extends Node2D

## Playable mid-wave haunted weather preview.
## 1-4 force a shift, Space starts a mock wave, T tears the wave down.

const RuntimeScript := preload("res://scripts/haunted_weather/haunted_weather_runtime.gd")
const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")
const Ink := preload("res://scripts/haunted_weather/haunted_weather_ink.gd")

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
	draw_rect(Rect2(0, 0, 1920, 390), Color("1B2444"), true)
	draw_circle(Vector2(470, 188), 118.0, Color("F3E2B0"))
	draw_circle(Vector2(470, 188), 118.0, Ink.INK, false, 7.0)
	var hill := PackedVector2Array([
		Vector2(0, 1080), Vector2(0, 760), Vector2(420, 690), Vector2(980, 560),
		Vector2(1500, 700), Vector2(1920, 780), Vector2(1920, 1080),
	])
	draw_colored_polygon(hill, Color("3E6A3A"))
	draw_polyline(hill, Ink.INK, 6.0)
	draw_rect(Rect2(734, 250, 492, 270), Color("6A4A78"), true)
	draw_rect(Rect2(734, 250, 492, 270), Ink.INK, false, 7.0)
	draw_rect(Rect2(846, 118, 508, 48), Color("C9A36A"), true)
	draw_rect(Rect2(846, 118, 508, 48), Ink.INK, false, 6.0)
	for i in 6:
		draw_circle(Vector2(180.0 + i * 90.0, 70.0 + float(i % 2) * 16.0), 2.2, Color("FFF4D6"))


func _draw_cast() -> void:
	if sim == null:
		return
	for enemy in sim.enemies:
		if enemy.hp <= 0.0:
			continue
		var at := Vector2(enemy.x, enemy.y)
		var revealed: bool = runtime != null and runtime.director != null and runtime.director.is_revealed(enemy)
		var phased: bool = enemy.phase_left > 0.0 and not revealed
		var body := Color("7BC96F") if enemy.type_id != "banshee" else Color("C9B6FF")
		if phased:
			body.a = 0.28
		draw_circle(at, 26.0, Ink.INK)
		draw_circle(at, 22.0, body)
		draw_circle(at + Vector2(-7, -6), 4.0, Ink.CREAM)
		draw_circle(at + Vector2(7, -6), 4.0, Ink.CREAM)
		if enemy.stun_left > 0.0:
			Ink.outlined_text(self, "STUN!", at + Vector2(-28, -36), 16, Ink.GOLD, Ink.INK, 4)
	for player in sim.players:
		var at := Vector2(player.x, 136.0)
		draw_circle(at, 24.0, Ink.INK)
		draw_circle(at, 20.0, Color("F08A24"))
		if runtime != null and runtime.director != null and runtime.director.player_sizzle.has(player.id):
			Ink.outlined_text(self, "SIZZLE!", at + Vector2(-36, -34), 16, Ink.ACID, Ink.INK, 4)
