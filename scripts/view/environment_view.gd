extends Node2D

## Night sky, hill, moon, trees, and the mansion. Layout numbers come from MatchConfig
## so the rooftop deck the defender walks is the same line the art is drawn on.

var config: MatchConfig
var stage: StageData
var mansion: Sprite2D
var flash: float = 0.0

var _window_glow: Sprite2D
var _porch_lantern: Sprite2D
var _fanlight: Sprite2D
var _attic_pulse: Sprite2D
## Seconds the warm porch lights stay dimmed after a banshee shriek.
var porch_dim_left: float = 0.0
var _porch_dim_clock: float = 0.0
## Endless Fog mutator. Off leaves the classic porch light and hill haze.
var blood_fog := false
## Blood Moon atmosphere. Off leaves the classic cream moon and twilight sky.
var blood_moon := false
var _blood_moon_mix: float = 0.0
var _damage_w5: Sprite2D
var _damage_w6: Sprite2D
var _damage_door: Sprite2D
var _light_clock: float = 0.0
var _damage_stage: int = 0
var _house_hp_seen: float = -1.0
var _scar_shown: float = 0.0
var _repair_left: float = 0.0
var _scar_layer
var _rail_scar_layer
const _SCAR_FADE := 2.4
const _REPAIR_BURST := 0.48
const _BLOOD_MOON_FADE := 1.15
const _HouseScar := preload("res://scripts/view/house_scar_layer.gd")
const _HOUSE_DIR := "res://assets/art/house/"
const _WINDOW_GLOW_FPS := 9.0
const _PORCH_LANTERN_FPS := 8.0
const _ATTIC_PULSE_FPS := 4.0
const _LIGHT_FRAMES := 6

var _stars: PackedVector2Array = PackedVector2Array()
var _star_size: PackedFloat32Array = PackedFloat32Array()
var _star_phase: PackedFloat32Array = PackedFloat32Array()
var _star_span: PackedFloat32Array = PackedFloat32Array()
var _moon: Sprite2D
var _moon_half := Vector2(137.0, 140.0)
var _moon_shown: float = 0.0
var _moon_target: float = 0.0
var _moon_vel: float = 0.0
var _moon_live: bool = false
var _moon_resetting: bool = false
var _sky_clock: float = 0.0
var _meteors: Array = []
var _bats: Array = []
var _wisps: Array = []
var _meteor_rng := RandomNumberGenerator.new()
var _bat_rng := RandomNumberGenerator.new()
var _lightning_rng := RandomNumberGenerator.new()
var _next_meteor: float = 0.0
var _next_bat: float = 0.0
var _next_lightning: float = 0.0
var _lightning: Array = []
var _lightning_flash: float = 0.0

# Shop cycle: five waves, then the Armory. The moon starts on the left and
# eases toward the right edge as that shop approaches.
const _MOON_CYCLE_WAVES := 5
const _MOON_EDGE_PAD := 22.0
const _MOON_ARC_LIFT := 26.0
const _MOON_RESET_LIFT := 18.0
# Critically damped follow, plus a calm speed cap. Kill-sized target jumps
# used to yank the exponential lerp, and a burst yanked it harder because
# that lerp's speed scaled with the remaining gap.
const _MOON_SMOOTH := 1.40
const _MOON_MAX_SPEED := 0.030
const _MOON_RESET_SMOOTH := 1.70
const _MOON_RESET_MAX_SPEED := 0.36
const _MOON_IDLE_BOB := 5.0
const _MOON_SKY_FLOOR := 392.0
const _MOON_STEP_CAP := 0.05

# Sky life is drawn in this node, so the mansion, roof, and later siblings stay in front.
# Seeds keep a seek on the same clock as a frame-by-frame advance.
const _METEOR_SEED := 73
const _BAT_SEED := 89
const _METEOR_FIRST := 5.4
const _METEOR_GAP_MIN := 11.0
const _METEOR_GAP_MAX := 17.5
const _BAT_FIRST := 7.2
const _BAT_GAP_MIN := 18.5
const _BAT_GAP_MAX := 28.0
const _LIGHTNING_SEED := 131
const _LIGHTNING_FIRST := 3.6
const _LIGHTNING_GAP_MIN := 8.8
const _LIGHTNING_GAP_MAX := 14.2
const _LIGHTNING_LIFE := 0.28
const _BLOOD_MOON_TINT := Color(1.0, 0.40, 0.26, 1.0)
const _BLOOD_HALO := Color(0.96, 0.38, 0.22, 1.0)

const _BAT_WINGS: Array = [
	[
		Vector2(-3, -2), Vector2(-2, -2), Vector2(2, -2), Vector2(3, -2),
		Vector2(-2, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(2, -1),
		Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0),
		Vector2(0, 1),
	],
	[
		Vector2(-4, 0), Vector2(-3, 0), Vector2(-2, -1), Vector2(-1, 0),
		Vector2(0, 0), Vector2(1, 0), Vector2(2, -1), Vector2(3, 0), Vector2(4, 0),
		Vector2(0, 1),
	],
	[
		Vector2(-3, 1), Vector2(-2, 1), Vector2(2, 1), Vector2(3, 1),
		Vector2(-2, 0), Vector2(2, 0),
		Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1),
		Vector2(0, 0),
	],
]

func build(match_config: MatchConfig, stage_data: StageData = null) -> void:
	config = match_config
	stage = stage_data if stage_data != null else StageCatalog.default_stage()
	modulate = stage.ambient_tint
	_build_stars()
	_build_wisps()
	_add_moon()
	_add_trees()
	_add_cemetery_props()
	_add_orchard_props()
	_add_clocktower_props()
	_add_mansion()
	_add_roof_deck()
	_add_roof_rail()
	_add_house_scars()
	_reset_sky_clock()

func ridge_y(x: float) -> float:
	# Skyline of the hill. The crest tucks under the foundation. It stays above
	# the attack line across the spawn range, so enemy feet stay on grass.
	var crest := config.mansion_bottom_y - 22.0
	var flat_left := config.mansion_center_x - 340.0
	var flat_right := config.mansion_center_x + 340.0
	if x >= flat_left and x <= flat_right:
		return crest
	if x < flat_left:
		var t := clampf((flat_left - x) / 700.0, 0.0, 1.0)
		return crest + t * t * 110.0
	var t2 := clampf((x - flat_right) / 700.0, 0.0, 1.0)
	return crest + t2 * t2 * 110.0

func hurt() -> void:
	flash = 0.22

func set_blood_fog(on: bool) -> void:
	if blood_fog == on:
		return
	blood_fog = on
	_apply_porch_dim()
	queue_redraw()


func set_blood_moon(on: bool) -> void:
	blood_moon = on
	if on and _next_lightning <= 0.0:
		_arm_lightning()
	queue_redraw()


func sync_blood_moon(sim: GameSimulation) -> void:
	if sim == null:
		set_blood_moon(false)
		return
	var piece := ""
	if sim.wave_index >= 0 and sim.wave_index < sim.waves.size():
		var wave: WaveData = sim.waves[sim.wave_index]
		if wave != null:
			piece = str(wave.set_piece)
	set_blood_moon(BloodMoon.atmosphere_on(sim.mutators, sim.reached_wave(), piece))


func blood_moon_mix() -> float:
	return _blood_moon_mix


func moon_look() -> Color:
	if _moon == null:
		return Color.WHITE
	return _moon.modulate


func blood_moon_active() -> bool:
	return blood_moon or _blood_moon_mix > 0.02


func lightning_flash() -> float:
	return _lightning_flash


func lightning_live() -> bool:
	return _lightning_flash > 0.02 or not _live_lightning().is_empty()


func cue_lightning() -> void:
	_spawn_lightning(_sky_clock, 0.92)
	_lightning_flash = 0.92
	queue_redraw()


func snap_blood_moon() -> void:
	_blood_moon_mix = 1.0 if blood_moon else 0.0
	_apply_moon_look()
	queue_redraw()


func dim_porch(seconds: float = 1.35) -> void:
	var starting := porch_dim_left <= 0.0
	porch_dim_left = maxf(porch_dim_left, seconds)
	if starting:
		_porch_dim_clock = 0.0
	_apply_porch_dim()

func porch_dimmed() -> bool:
	return porch_dim_left > 0.0

func porch_light_level() -> float:
	if _porch_lantern == null:
		return 1.0
	return _porch_lantern.modulate.a * (_porch_lantern.modulate.r + _porch_lantern.modulate.g + _porch_lantern.modulate.b) / 3.0

func sync_house(hp: float, max_hp: float) -> void:
	var next := MatchConfig.house_damage_stage(hp, max_hp)
	if _house_hp_seen >= 0.0 and hp > _house_hp_seen + 0.45:
		_begin_repair()
	_house_hp_seen = hp
	if next == _damage_stage and _damage_w5 != null:
		_push_scars()
		return
	_damage_stage = next
	_apply_damage_stage()
	_push_scars()

func damage_stage() -> int:
	return _damage_stage


func house_scar_shown() -> float:
	return _scar_shown


func repair_burst_left() -> float:
	return _repair_left


func snap_house_scars() -> void:
	_scar_shown = float(_damage_stage)
	_repair_left = 0.0
	_push_scars()


func _begin_repair() -> void:
	_repair_left = _REPAIR_BURST
	_push_scars()

func _pace() -> float:
	# Preloaded tests compile this file before the autoload name exists.
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return 1.0
	var net := (loop as SceneTree).root.get_node_or_null("Net")
	if net == null:
		return 1.0
	return float(net.get("presentation_scale"))

func _process(delta: float) -> void:
	var step := delta * _pace()
	if flash > 0.0:
		flash = maxf(flash - step, 0.0)
		if mansion != null:
			mansion.modulate = Color(1.35, 0.62, 0.5) if flash > 0.0 else Color.WHITE
	if step > 0.0:
		_light_clock += step
		_advance_lights()
		_advance_porch_dim(step)
		if _moon != null:
			_advance_moon(step)
			_place_moon()
		_advance_sky(step)
		_advance_blood_moon(step)
		_advance_scars(step)
	queue_redraw()

func _draw() -> void:
	var width := 1920.0
	var height := 1080.0
	var sky_top := _blood_sky(stage.sky_top if stage != null else Color("070914"))
	var sky_mid := _blood_sky(stage.sky_mid if stage != null else Color("141833"))
	var sky_low := _blood_sky(stage.sky_low if stage != null else Color("2C2154"))
	var bands := 28
	for i in bands:
		var t := float(i) / float(bands - 1)
		var color := sky_top.lerp(sky_mid, clampf(t * 1.3, 0.0, 1.0)).lerp(sky_low, clampf((t - 0.45) * 1.6, 0.0, 1.0))
		color = _lightning_sky(color)
		var y := height * float(i) / float(bands)
		var band_h := height / float(bands) + 1.0
		draw_rect(Rect2(0.0, y, width, band_h), color)
	var moon_at := _moon_point()
	var breath := _moon_breath()
	var glow_r := config.moon_display_height * lerpf(0.76, 0.90, breath)
	var glow := stage.moon_glow if stage != null else Color(1, 0.94, 0.75, 1)
	glow = glow.lerp(_BLOOD_HALO, _blood_moon_mix)
	draw_circle(moon_at, glow_r, Color(glow.r, glow.g, glow.b, _moon_glow_alpha()))
	_draw_blood_halo(moon_at, breath)
	_draw_lightning_bolts()
	_draw_wisps()
	for i in _stars.size():
		_draw_star(i)
	_draw_meteors()
	_draw_bats()
	_draw_hill(width, height)
	if _blood_moon_mix > 0.01:
		_draw_blood_moon_mist(width, height)
	if blood_fog:
		_draw_blood_fog(width, height)

func _draw_hill(width: float, height: float) -> void:
	# Moonlit graveyard slope: desaturated slate-moss, darker toward the camera.
	# Columns keep the ridge smooth. Texture is layered on top at low contrast
	# so the ground reads as earth without competing with the sprites.
	var columns := 72
	var left := -40.0
	var right := width + 40.0
	var bottom := height + 30.0
	for i in columns:
		var x0 := lerpf(left, right, float(i) / float(columns))
		var x1 := lerpf(left, right, float(i + 1) / float(columns))
		var y0 := ridge_y(x0)
		var y1 := ridge_y(x1)
		var quad := PackedVector2Array([
			Vector2(x0, y0),
			Vector2(x1, y1),
			Vector2(x1, bottom),
			Vector2(x0, bottom),
		])
		draw_polygon(quad, PackedColorArray([
			_hill_tone(x0, y0, y0, bottom),
			_hill_tone(x1, y1, y1, bottom),
			_hill_tone(x1, bottom, y1, bottom),
			_hill_tone(x0, bottom, y0, bottom),
		]))
	_draw_hill_crest(left, right, bottom)
	_draw_dirt_path(bottom)
	_draw_hill_wear()
	_draw_grass_blades(width, height)
	_draw_foreground_falloff(width, height)
	DrawUtil.ellipse(self, Vector2(config.mansion_center_x, config.mansion_bottom_y + 4.0), 260.0, 14.0, Color(0.02, 0.03, 0.03, 0.28))

func _hill_tone(x: float, y: float, ridge: float, bottom: float) -> Color:
	var depth := clampf((y - ridge) / maxf(bottom - ridge, 1.0), 0.0, 1.0)
	var crest := stage.hill_crest if stage != null else Color("3A4742")
	var mid := stage.hill_mid if stage != null else Color("27332F")
	var low := stage.hill_low if stage != null else Color("121817")
	var tone := crest.lerp(mid, clampf(depth * 1.28, 0.0, 1.0))
	tone = tone.lerp(low, clampf((depth - 0.34) * 1.42, 0.0, 1.0))
	# Cool moon wash follows the disc, strongest on the crest.
	var moon := _moon_wash(x) * (1.0 - depth) * 0.10
	var wash := stage.hill_moon if stage != null else Color("4C5A56")
	return tone.lerp(wash, moon)

func _draw_hill_crest(left: float, right: float, _bottom: float) -> void:
	var steps := 64
	var ribbon := PackedVector2Array()
	var colors := PackedColorArray()
	for i in steps + 1:
		var x := lerpf(left, right, float(i) / float(steps))
		ribbon.append(Vector2(x, ridge_y(x)))
	for i in range(steps, -1, -1):
		var x := lerpf(left, right, float(i) / float(steps))
		ribbon.append(Vector2(x, ridge_y(x) + 26.0))
	for i in ribbon.size():
		var along := float(i if i <= steps else ribbon.size() - 1 - i) / float(steps)
		var moon := _moon_wash(lerpf(left, right, along))
		var fade := 0.11 if i <= steps else 0.0
		var wash := stage.crest_wash if stage != null else Color(0.62, 0.70, 0.72, 1.0)
		colors.append(Color(wash.r, wash.g, wash.b, fade * lerpf(0.55, 1.0, moon)))
	draw_polygon(ribbon, colors)

func _draw_dirt_path(bottom: float) -> void:
	# Worn track from the porch down the middle of the hill. Nested bands
	# feather the edge so it reads as packed earth instead of a hard wedge.
	var top_y := config.mansion_bottom_y + 8.0
	var outer := stage.path_outer if stage != null else Color(0.20, 0.19, 0.16, 0.16)
	var mid := stage.path_mid if stage != null else Color(0.18, 0.16, 0.14, 0.22)
	var inner := stage.path_inner if stage != null else Color(0.14, 0.13, 0.11, 0.26)
	_path_band(top_y, bottom, 78.0, 360.0, outer)
	_path_band(top_y, bottom, 48.0, 280.0, mid)
	_path_band(top_y + 6.0, bottom, 28.0, 150.0, inner)
	if stage != null and stage.path_style == "cobble":
		_draw_cobbles(top_y, bottom)
	elif stage != null and stage.path_style == "orchard":
		_draw_orchard_litter(top_y, bottom)
	elif stage != null and stage.path_style == "moss":
		_draw_moss_path(top_y, bottom)

func _draw_cobbles(top_y: float, bottom: float) -> void:
	# Packed stones down the chapel walk. Seeded so a redraw does not crawl.
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var cx := config.mansion_center_x
	var rows := 18
	for row in rows:
		var t := float(row) / float(rows - 1)
		var y := lerpf(top_y + 10.0, bottom - 20.0, t)
		var half := lerpf(26.0, 140.0, t)
		var cols := 3 + int(t * 5.0)
		for col in cols:
			var u := (float(col) + 0.5) / float(cols)
			var x := cx + lerpf(-half, half, u) + rng.randf_range(-4.0, 4.0)
			var rx := lerpf(7.0, 16.0, t) * rng.randf_range(0.85, 1.1)
			var ry := rx * 0.42
			var shade := 0.22 + rng.randf_range(0.0, 0.10)
			DrawUtil.ellipse(self, Vector2(x, y + rng.randf_range(-3.0, 3.0)), rx, ry, Color(shade, shade + 0.02, shade + 0.03, 0.28), 10)
			DrawUtil.ellipse(self, Vector2(x - 1.0, y - 1.0), rx * 0.55, ry * 0.45, Color(0.46, 0.50, 0.54, 0.16), 8)


func _path_band(top_y: float, bottom: float, top_half: float, bot_half: float, color: Color) -> void:
	var cx := config.mansion_center_x
	var path := PackedVector2Array([
		Vector2(cx - top_half, top_y),
		Vector2(cx + top_half, top_y),
		Vector2(cx + bot_half, bottom),
		Vector2(cx - bot_half, bottom),
	])
	draw_polygon(path, PackedColorArray([color, color, color, color]))

func _draw_hill_wear() -> void:
	# A few quiet moss hollows. Seeded so a seek or a redraw does not crawl.
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for _i in 11:
		var x := rng.randf_range(180.0, 1740.0)
		var y := rng.randf_range(ridge_y(x) + 36.0, 980.0)
		var rx := rng.randf_range(28.0, 74.0)
		var ry := rng.randf_range(7.0, 16.0)
		var wear := stage.wear_color if stage != null else Color(0.06, 0.08, 0.07, 1.0)
		DrawUtil.ellipse(self, Vector2(x, y), rx, ry, Color(wear.r, wear.g, wear.b, rng.randf_range(0.08, 0.14)), 16)

func _draw_grass_blades(width: float, height: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for _i in 90:
		var x := rng.randf_range(48.0, width - 48.0)
		var ridge := ridge_y(x)
		var y := rng.randf_range(ridge + 14.0, height - 22.0)
		# Keep the porch track quieter than the open moss.
		if absf(x - config.mansion_center_x) < 86.0 and y > config.mansion_bottom_y + 20.0 and rng.randf() < 0.7:
			continue
		var depth := clampf((y - ridge) / maxf(height - ridge, 1.0), 0.0, 1.0)
		var alpha := lerpf(0.42, 0.18, depth)
		var grass := stage.grass_tip if stage != null else Color(0.52, 0.60, 0.54, 1.0)
		var tip := Color(grass.r, grass.g, grass.b, alpha)
		for blade_i in 4:
			var ox := float(blade_i - 1) * 2.2
			var blade := rng.randf_range(5.0, 9.0) - float(blade_i) * 0.4
			var lean := rng.randf_range(-2.4, 2.4)
			draw_line(Vector2(x + ox, y), Vector2(x + ox + lean, y - blade), tip, 1.35, true)

func _draw_foreground_falloff(width: float, height: float) -> void:
	var bands := 10
	var start := height * 0.78
	for i in bands:
		var t := float(i) / float(bands - 1)
		var y := lerpf(start, height + 8.0, float(i) / float(bands))
		var band_h := (height + 8.0 - start) / float(bands) + 1.0
		var fall := stage.falloff_color if stage != null else Color(0.03, 0.04, 0.04, 1.0)
		draw_rect(Rect2(0.0, y, width, band_h), Color(fall.r, fall.g, fall.b, t * 0.28))

func _build_stars() -> void:
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = 41
	for _i in 70:
		var point := Vector2(star_rng.randf_range(10.0, 1910.0), star_rng.randf_range(12.0, 380.0))
		_stars.append(point)
		_star_size.append(star_rng.randf_range(1.1, 2.4))
	# Phases come after the field so the seeded positions stay where they were.
	for _i in _stars.size():
		_star_phase.append(star_rng.randf_range(0.0, TAU))
		_star_span.append(star_rng.randf_range(3.8, 7.4))

func _build_wisps() -> void:
	# A few short pixel dashes, not a soft ellipse. They sit in the open band
	# under the shooting stars and above the roof.
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 3:
		var dashes: Array = []
		var span := 0.0
		for _d in rng.randi_range(5, 7):
			var length := float(rng.randi_range(4, 10))
			dashes.append({
				"x": span,
				"y": 0.0 if rng.randf() > 0.4 else 1.0,
				"w": length,
			})
			span += length + float(rng.randi_range(2, 4))
		_wisps.append({
			"x": rng.randf_range(40.0, 1500.0),
			"y": 70.0 + float(i) * 12.0,
			"speed": rng.randf_range(6.0, 11.0),
			"alpha": rng.randf_range(0.11, 0.16),
			"dashes": dashes,
			"width": span,
		})

func _reset_sky_clock() -> void:
	_sky_clock = 0.0
	_meteors.clear()
	_bats.clear()
	_lightning.clear()
	_lightning_flash = 0.0
	_meteor_rng.seed = _METEOR_SEED
	_bat_rng.seed = _BAT_SEED
	_lightning_rng.seed = _LIGHTNING_SEED
	_next_meteor = _METEOR_FIRST
	_next_bat = _BAT_FIRST
	_next_lightning = _LIGHTNING_FIRST

func seek_sky(time: float) -> void:
	_reset_sky_clock()
	var left := maxf(time, 0.0)
	while left > 0.00001:
		var step := minf(left, 0.25)
		_advance_sky(step)
		left -= step
	_place_moon()
	queue_redraw()

func sky_time() -> float:
	return _sky_clock

func sky_star_alpha(index: int) -> float:
	if index < 0 or index >= _stars.size():
		return 0.0
	return _star_alpha(index)

func sky_meteor_count() -> int:
	return _live_meteors().size()

func sky_bat_count() -> int:
	return _live_bats().size() * 2

func sky_meteor_head() -> Vector2:
	var rows := _live_meteors()
	if rows.is_empty():
		return Vector2(-1.0, -1.0)
	return _meteor_head(rows[0])

func sky_bat_anchor() -> Vector2:
	var rows := _live_bats()
	if rows.is_empty():
		return Vector2(-1.0, -1.0)
	var spec: Dictionary = rows[0]
	var age := _sky_clock - float(spec["t"])
	return Vector2(float(spec["x"]) + float(spec["vx"]) * age, float(spec["y"]))

func sky_glow() -> float:
	return _moon_glow_alpha()

func sky_moon_at() -> Vector2:
	return _moon_point()

func sky_moon_progress() -> float:
	return _moon_shown

func sky_moon_target() -> float:
	return _moon_target

func moon_half_size() -> Vector2:
	return _moon_half

## Title and idle menus keep the painted moon. A match drives it from the shop cycle.
func sync_moon(sim: GameSimulation) -> void:
	if sim == null:
		_moon_live = false
		_moon_resetting = false
		_moon_target = 0.0
		_moon_shown = 0.0
		_moon_vel = 0.0
		_place_moon()
		return
	var next := shop_moon_progress(sim)
	if not _moon_live:
		_moon_shown = next
		_moon_resetting = false
		_moon_vel = 0.0
		_moon_target = next
	elif next + 0.08 < _moon_target:
		# Shop cycle wrapped. Ease back to the left instead of snapping.
		_moon_resetting = true
		_moon_target = next
	elif _moon_resetting:
		_moon_target = next
	else:
		# Hold the higher mark if a coffin spill inflates wave_size and the
		# kill fraction dips. The moon stays on its left-to-right arc.
		_moon_target = maxf(_moon_target, next)
	_moon_live = true
	_place_moon()

func snap_moon() -> void:
	_moon_shown = _moon_target
	_moon_vel = 0.0
	_moon_resetting = false
	_place_moon()

## 0 at the first wave of a shop cycle, 1 as that shop wave wraps up.
func shop_moon_progress(sim: GameSimulation) -> float:
	if sim == null:
		return 0.0
	if sim.phase == GameSimulation.Phase.SHOP or sim.phase == GameSimulation.Phase.WON:
		return 1.0
	var wave := maxi(sim.reached_wave(), 1)
	var slot := (wave - 1) % _MOON_CYCLE_WAVES
	var intra := 0.0
	if sim.phase == GameSimulation.Phase.COMBAT or sim.phase == GameSimulation.Phase.LEVEL_UP:
		var total := maxi(sim.wave_size, 1)
		intra = clampf(float(sim.wave_killed) / float(total), 0.0, 1.0)
	return clampf((float(slot) + intra) / float(_MOON_CYCLE_WAVES), 0.0, 1.0)

func sky_wisp_x(index: int) -> float:
	if index < 0 or index >= _wisps.size():
		return 0.0
	return _wisp_screen_x(index)

## Four in-game moments: a quiet twinkle, a meteor, a bat crossing, then a later quiet sky.
func sky_shot_times() -> PackedFloat32Array:
	var meteor := _foresee_meteor(0)
	var bat := _foresee_bat(0)
	var meteor_mid := float(meteor["t"]) + float(meteor["life"]) * 0.4
	# Early in the crossing, so the pair is still out in open sky and not on the spire.
	var bat_mid := float(bat["t"]) + float(bat["life"]) * 0.22
	var late := float(bat["t"]) + float(bat["life"]) + 2.4
	for i in 5:
		var spec := _foresee_meteor(i)
		var start := float(spec["t"])
		var end := start + float(spec["life"])
		if late >= start - 0.4 and late <= end + 0.4:
			late = end + 1.4
	var times: Array[float] = [0.55, meteor_mid, bat_mid, late]
	times.sort()
	return PackedFloat32Array(times)

func _advance_sky(step: float) -> void:
	if step <= 0.0:
		return
	_sky_clock += step
	var guard := 0
	while _sky_clock >= _next_meteor and guard < 32:
		_meteors.append(_make_meteor(_meteor_rng, _next_meteor))
		_next_meteor += _meteor_rng.randf_range(_METEOR_GAP_MIN, _METEOR_GAP_MAX)
		guard += 1
	guard = 0
	while _sky_clock >= _next_bat and guard < 32:
		_bats.append(_make_bat(_bat_rng, _next_bat))
		_next_bat += _bat_rng.randf_range(_BAT_GAP_MIN, _BAT_GAP_MAX)
		guard += 1
	if _blood_moon_mix > 0.45:
		guard = 0
		while _sky_clock >= _next_lightning and guard < 16:
			_spawn_lightning(_next_lightning, _lightning_rng.randf_range(0.72, 1.0))
			_next_lightning += _lightning_rng.randf_range(_LIGHTNING_GAP_MIN, _LIGHTNING_GAP_MAX)
			guard += 1
	_prune_sky()

func _prune_sky() -> void:
	var meteors: Array = []
	for spec in _meteors:
		if float(spec["t"]) + float(spec["life"]) >= _sky_clock - 0.05:
			meteors.append(spec)
	_meteors = meteors
	var bats: Array = []
	for spec in _bats:
		if float(spec["t"]) + float(spec["life"]) >= _sky_clock - 0.05:
			bats.append(spec)
	_bats = bats
	var bolts: Array = []
	for spec in _lightning:
		if float(spec["t"]) + float(spec["life"]) >= _sky_clock - 0.02:
			bolts.append(spec)
	_lightning = bolts
	_lightning_flash = 0.0
	for spec in _live_lightning():
		_lightning_flash = maxf(_lightning_flash, _bolt_peak(spec) * float(spec["power"]))

func _foresee_meteor(index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _METEOR_SEED
	var t := _METEOR_FIRST
	var spec := {}
	for _i in index + 1:
		spec = _make_meteor(rng, t)
		t += rng.randf_range(_METEOR_GAP_MIN, _METEOR_GAP_MAX)
	return spec

func _foresee_bat(index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _BAT_SEED
	var t := _BAT_FIRST
	var spec := {}
	for _i in index + 1:
		spec = _make_bat(rng, t)
		t += rng.randf_range(_BAT_GAP_MIN, _BAT_GAP_MAX)
	return spec

func _make_meteor(rng: RandomNumberGenerator, t: float) -> Dictionary:
	var leftward := rng.randf() < 0.5
	var speed := rng.randf_range(560.0, 760.0)
	return {
		"t": t,
		# Stay in the open band above the roof, clear of the top-left HUD.
		"x": rng.randf_range(1180.0, 1560.0) if leftward else rng.randf_range(520.0, 900.0),
		"y": rng.randf_range(16.0, 32.0),
		"vx": -speed if leftward else speed,
		"vy": rng.randf_range(8.0, 20.0),
		"life": rng.randf_range(0.64, 0.82),
		"length": rng.randf_range(42.0, 68.0),
	}

func _make_bat(rng: RandomNumberGenerator, t: float) -> Dictionary:
	var leftward := rng.randf() < 0.5
	var speed := rng.randf_range(120.0, 156.0)
	return {
		"t": t,
		"x": 1960.0 if leftward else -48.0,
		"y": rng.randf_range(42.0, 58.0),
		"vx": -speed if leftward else speed,
		"life": 1900.0 / speed,
		"flap": rng.randi_range(0, 2),
	}

func _live_meteors() -> Array:
	var rows: Array = []
	for spec in _meteors:
		var age := _sky_clock - float(spec["t"])
		if age >= 0.0 and age <= float(spec["life"]):
			rows.append(spec)
	return rows

func _live_bats() -> Array:
	var rows: Array = []
	for spec in _bats:
		var age := _sky_clock - float(spec["t"])
		if age >= 0.0 and age <= float(spec["life"]):
			rows.append(spec)
	return rows

func _meteor_head(spec: Dictionary) -> Vector2:
	var age := _sky_clock - float(spec["t"])
	return Vector2(float(spec["x"]), float(spec["y"])) + Vector2(float(spec["vx"]), float(spec["vy"])) * age

func _moon_breath() -> float:
	return 0.5 + 0.5 * sin(_sky_clock * 0.28)

func _moon_glow_alpha() -> float:
	return lerpf(0.045, 0.082, _moon_breath())

func _star_pulse(i: int) -> float:
	var wave := sin(_sky_clock / _star_span[i] * TAU + _star_phase[i])
	return 0.5 + 0.5 * wave

func _star_alpha(i: int) -> float:
	return lerpf(0.46, 0.96, _star_pulse(i))

func _wisp_screen_x(index: int) -> float:
	var wisp: Dictionary = _wisps[index]
	var span := float(wisp["width"]) + 2100.0
	return fposmod(float(wisp["x"]) + _sky_clock * float(wisp["speed"]), span) - 80.0

func _draw_star(i: int) -> void:
	var pulse := _star_pulse(i)
	var radius := _star_size[i] * lerpf(0.84, 1.0, pulse)
	var star := stage.star_tint if stage != null else Color(1, 1, 0.92, 1)
	draw_circle(_stars[i], radius, Color(star.r, star.g, star.b, _star_alpha(i)))
	if _star_size[i] < 1.9 or pulse < 0.84:
		return
	var spark := clampf((pulse - 0.84) / 0.16, 0.0, 1.0)
	var arm := 1.5 + spark * 1.5
	var col := Color(1.0, 0.98, 0.9, 0.28 * spark)
	var at := _stars[i]
	draw_line(at + Vector2(-arm, 0.0), at + Vector2(arm, 0.0), col, 1.0)
	draw_line(at + Vector2(0.0, -arm), at + Vector2(0.0, arm), col, 1.0)

func _draw_wisps() -> void:
	for i in _wisps.size():
		var wisp: Dictionary = _wisps[i]
		var origin := Vector2(_wisp_screen_x(i), float(wisp["y"]))
		var wisp_col := stage.wisp_tint if stage != null else Color(0.56, 0.60, 0.74, 1.0)
		var tint := Color(wisp_col.r, wisp_col.g, wisp_col.b, float(wisp["alpha"]))
		for dash in wisp["dashes"]:
			draw_rect(Rect2(origin.x + float(dash["x"]), origin.y + float(dash["y"]), float(dash["w"]), 1.0), tint)

func _draw_meteors() -> void:
	for spec in _live_meteors():
		var age := _sky_clock - float(spec["t"])
		var life := float(spec["life"])
		var head := _meteor_head(spec)
		if head.y < 6.0 or head.y > 78.0:
			continue
		var vel := Vector2(float(spec["vx"]), float(spec["vy"]))
		if vel.length_squared() < 1.0:
			continue
		var dir := vel.normalized()
		var fade_in := clampf(age / 0.09, 0.0, 1.0)
		var fade_out := clampf((life - age) / 0.2, 0.0, 1.0)
		var alpha := fade_in * fade_out * 0.7
		if alpha <= 0.02:
			continue
		var tail := head - dir * float(spec["length"])
		draw_line(tail, head, Color(0.62, 0.7, 0.9, alpha * 0.4), 1.0)
		draw_line(tail.lerp(head, 0.5), head, Color(0.98, 0.96, 0.88, alpha), 1.0)
		draw_rect(Rect2(floorf(head.x), floorf(head.y), 2.0, 2.0), Color(1.0, 0.98, 0.92, alpha))

func _draw_bats() -> void:
	for spec in _live_bats():
		var age := _sky_clock - float(spec["t"])
		var dir := 1.0 if float(spec["vx"]) >= 0.0 else -1.0
		var at := Vector2(float(spec["x"]) + float(spec["vx"]) * age, float(spec["y"]))
		var frame := posmod(int(floor(_sky_clock / 0.2)) + int(spec["flap"]), 3)
		_draw_bat(at, frame, dir < 0.0)
		_draw_bat(at + Vector2(16.0 * dir, 5.0), posmod(frame + 1, 3), dir < 0.0)

func _draw_bat(at: Vector2, frame: int, flip: bool) -> void:
	var cells: Array = _BAT_WINGS[frame % _BAT_WINGS.size()]
	var dir := -1.0 if flip else 1.0
	var color := Color("24304A")
	for cell in cells:
		var spot: Vector2 = cell
		var px := floorf(at.x + spot.x * dir * 2.0)
		var py := floorf(at.y + spot.y * 2.0)
		draw_rect(Rect2(px, py, 2.0, 2.0), color)

func _add_moon() -> void:
	var tex := load("res://assets/art/moon.png") as Texture2D
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	var fitted := config.moon_display_height / float(tex.get_height())
	sprite.scale = Vector2(fitted, fitted)
	sprite.z_index = 0
	if stage != null:
		sprite.modulate = stage.moon_modulate
	_moon = sprite
	_apply_moon_look()
	_moon_half = Vector2(float(tex.get_width()) * fitted * 0.5, config.moon_display_height * 0.5)
	_moon_shown = 0.0
	_moon_target = 0.0
	_moon_vel = 0.0
	_moon_live = false
	_moon_resetting = false
	add_child(sprite)
	_place_moon()

func _advance_moon(step: float) -> void:
	if not _moon_live or step <= 0.0:
		return
	# Match the simulation hitch clamp so a long frame cannot skip the glide.
	step = minf(step, _MOON_STEP_CAP)
	var smooth := _MOON_RESET_SMOOTH if _moon_resetting else _MOON_SMOOTH
	var max_speed := _MOON_RESET_MAX_SPEED if _moon_resetting else _MOON_MAX_SPEED
	var damped := _moon_smooth_damp(_moon_shown, _moon_target, _moon_vel, smooth, max_speed, step)
	_moon_shown = damped.x
	_moon_vel = damped.y
	if absf(_moon_shown - _moon_target) <= 0.001:
		_moon_shown = _moon_target
		_moon_vel = 0.0
		_moon_resetting = false

## Critically damped follow with a speed cap. Framerate-independent, and a
## multi-kill burst cannot outrun the cap the way a gap-scaled lerp would.
func _moon_smooth_damp(current: float, target: float, vel: float, smooth_time: float, max_speed: float, dt: float) -> Vector2:
	smooth_time = maxf(smooth_time, 0.0001)
	var omega := 2.0 / smooth_time
	var x := omega * dt
	var exp_term := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var original_to := target
	var max_change := max_speed * smooth_time
	change = clampf(change, -max_change, max_change)
	target = current - change
	var temp := (vel + omega * change) * dt
	vel = (vel - omega * temp) * exp_term
	var output := target + (change + temp) * exp_term
	if (original_to - current > 0.0) == (output > original_to):
		output = original_to
		vel = 0.0
	return Vector2(output, vel)

func _moon_start_x() -> float:
	return maxf(config.moon_x, _moon_half.x + _MOON_EDGE_PAD)

func _moon_end_x() -> float:
	return minf(1920.0 - _moon_half.x - _MOON_EDGE_PAD, 1920.0 - _MOON_EDGE_PAD)

func _moon_ease(progress: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _moon_point() -> Vector2:
	if config == null:
		return Vector2.ZERO
	if not _moon_live:
		var idle_bob := sin(_sky_clock * 0.35) * _MOON_IDLE_BOB
		return Vector2(config.moon_x, config.moon_y + idle_bob)
	var t := _moon_ease(_moon_shown)
	var x := lerpf(_moon_start_x(), _moon_end_x(), t)
	var y := config.moon_y - sin(t * PI) * _MOON_ARC_LIFT
	if _moon_resetting:
		y -= sin(clampf(_moon_shown, 0.0, 1.0) * PI) * _MOON_RESET_LIFT
	var min_y := _moon_half.y + 8.0
	var max_y := _MOON_SKY_FLOOR - _moon_half.y
	y = clampf(y, min_y, maxf(min_y, max_y))
	x = clampf(x, _moon_half.x + 8.0, 1920.0 - _moon_half.x - 8.0)
	return Vector2(x, y)

func _moon_wash(x: float) -> float:
	var moon_x := _moon_point().x
	return clampf(1.0 - absf(x - moon_x) / 980.0, 0.0, 1.0)

func _place_moon() -> void:
	if _moon != null:
		_moon.position = _moon_point()

# Spreading roots sit above the sprite foot, and the hill falls away from the
# trunk. Bend the outer roots down onto the local ridge, easing the bend in
# from the trunk so the flare stays attached and the bole is not sliced off.
const _ROOT_CLEAR := 2.0

func _add_trees() -> void:
	# Outer dead trees are the tall frames on the slope. Inner pines are a
	# little shorter and a little higher on the hill. x and height keep every
	# sprite inside 1920×1080, with sky at the sides and the top, and off the
	# mansion front. Pines are slightly taller than the old frames so the
	# narrower art still holds its weight beside the dead trees.
	var dead := load("res://assets/art/tree_dead.png") as Texture2D
	var pine := load("res://assets/art/tree_pine.png") as Texture2D
	if stage != null and stage.prop_layout == "cemetery":
		# Crooked dead trees frame the chapel. No pines, so the hill reads as a graveyard.
		_place_tree(dead, 168.0, 372.0, false, 0, 640, 690, 36)
		_place_tree(dead, 392.0, 268.0, true, 0, 640, 690, 28)
		_place_tree(dead, 1510.0, 286.0, false, 0, 640, 690, 28)
		_place_tree(dead, 1748.0, 392.0, true, 0, 640, 690, 36)
		return
	if stage != null and stage.prop_layout == "orchard":
		var weeping := load("res://assets/art/orchard/tree_weeping.png") as Texture2D
		var fruit := load("res://assets/art/orchard/tree_fruit.png") as Texture2D
		_place_tree(weeping, 156.0, 392.0, false, 0, 640, 760, 36)
		_place_tree(fruit, 404.0, 286.0, true, 0, 700, 760, 22)
		_place_tree(fruit, 1496.0, 292.0, false, 0, 700, 760, 22)
		_place_tree(weeping, 1762.0, 404.0, true, 0, 640, 760, 36)
		return
	if stage != null and stage.prop_layout == "clocktower":
		var gnarled := load("res://assets/art/clocktower/tree_gnarled.png") as Texture2D
		_place_tree(gnarled, 162.0, 388.0, false, 0, 250, 748, 36)
		_place_tree(gnarled, 388.0, 274.0, true, 0, 250, 748, 28)
		_place_tree(gnarled, 1518.0, 282.0, false, 0, 250, 748, 28)
		_place_tree(gnarled, 1754.0, 398.0, true, 0, 250, 748, 36)
		return
	_place_tree(dead, 178.0, 360.0, false, 0, 640, 690, 36)
	_place_tree(pine, 427.0, 314.0, false, 0, 716, 750, 18)
	_place_tree(pine, 1468.0, 358.0, false, 0, 716, 750, 18)
	_place_tree(dead, 1736.0, 380.0, true, 0, 640, 690, 36)


func _add_cemetery_props() -> void:
	if stage == null or stage.prop_layout != "cemetery":
		return
	var spots := [
		[248.0, 0, 78.0, false],
		[318.0, 1, 64.0, true],
		[470.0, 2, 70.0, false],
		[1420.0, 0, 72.0, true],
		[1568.0, 1, 66.0, false],
		[1688.0, 2, 80.0, true],
		[540.0, 1, 58.0, false],
		[1360.0, 0, 60.0, true],
	]
	for spot in spots:
		var kind := int(spot[1])
		var tex := load("res://assets/art/chapel/headstone_%d.png" % kind) as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = true
		var height := float(spot[2])
		var fitted := height / float(tex.get_height())
		sprite.scale = Vector2(-fitted if bool(spot[3]) else fitted, fitted)
		var x := float(spot[0])
		sprite.position = Vector2(x, ridge_y(x) + 78.0 + height * 0.15)
		sprite.z_index = 1
		add_child(sprite)

func _draw_orchard_litter(top_y: float, bottom: float) -> void:
	# Fallen leaves and cider fruit down the mill track. Seeded so a redraw stays put.
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var cx := config.mansion_center_x
	for _i in 42:
		var t := rng.randf()
		var y := lerpf(top_y + 12.0, bottom - 18.0, t)
		var half := lerpf(24.0, 150.0, t)
		var x := cx + rng.randf_range(-half, half)
		if rng.randf() < 0.28:
			DrawUtil.ellipse(self, Vector2(x, y), rng.randf_range(3.0, 5.5), rng.randf_range(2.4, 4.0), Color(0.78, 0.28, 0.22, 0.55), 8)
		else:
			var lean := rng.randf_range(-8.0, 8.0)
			draw_line(Vector2(x, y), Vector2(x + lean, y - rng.randf_range(4.0, 8.0)), Color(0.42, 0.50, 0.22, 0.42), 2.0, true)

func _draw_moss_path(top_y: float, bottom: float) -> void:
	# Mossy stones down the clocktower walk. Seeded so a redraw stays put.
	var rng := RandomNumberGenerator.new()
	rng.seed = 63
	var cx := config.mansion_center_x
	var rows := 16
	for row in rows:
		var t := float(row) / float(rows - 1)
		var y := lerpf(top_y + 10.0, bottom - 20.0, t)
		var half := lerpf(26.0, 140.0, t)
		var cols := 3 + int(t * 5.0)
		for col in cols:
			var u := (float(col) + 0.5) / float(cols)
			var x := cx + lerpf(-half, half, u) + rng.randf_range(-4.0, 4.0)
			var rx := lerpf(7.0, 15.0, t) * rng.randf_range(0.85, 1.1)
			var ry := rx * 0.42
			DrawUtil.ellipse(self, Vector2(x, y + rng.randf_range(-3.0, 3.0)), rx, ry, Color(0.28, 0.26, 0.22, 0.30), 10)
			DrawUtil.ellipse(self, Vector2(x - 1.0, y - 1.0), rx * 0.55, ry * 0.45, Color(0.42, 0.52, 0.34, 0.22), 8)
	for _i in 18:
		var t := rng.randf()
		var y := lerpf(top_y + 16.0, bottom - 16.0, t)
		var half := lerpf(22.0, 148.0, t)
		var x := cx + rng.randf_range(-half, half)
		DrawUtil.ellipse(self, Vector2(x, y), rng.randf_range(4.0, 8.0), rng.randf_range(2.0, 3.6), Color(0.32, 0.48, 0.26, 0.38), 8)


func _add_clocktower_props() -> void:
	if stage == null or stage.prop_layout != "clocktower":
		return
	var stones := [
		[248.0, 0, 78.0, false],
		[318.0, 1, 64.0, true],
		[470.0, 2, 70.0, false],
		[1420.0, 0, 72.0, true],
		[1568.0, 1, 66.0, false],
		[1688.0, 2, 80.0, true],
	]
	for spot in stones:
		var kind := int(spot[1])
		var tex := load("res://assets/art/clocktower/headstone_%d.png" % kind) as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = true
		var height := float(spot[2])
		var fitted := height / float(tex.get_height())
		sprite.scale = Vector2(-fitted if bool(spot[3]) else fitted, fitted)
		var x := float(spot[0])
		sprite.position = Vector2(x, ridge_y(x) + 78.0 + height * 0.15)
		sprite.z_index = 1
		add_child(sprite)
	var props := [
		[540.0, 0, 58.0, false],
		[1360.0, 1, 62.0, true],
		[292.0, 2, 54.0, false],
		[1624.0, 0, 56.0, true],
	]
	for spot in props:
		var kind := int(spot[1])
		var tex := load("res://assets/art/clocktower/prop_%d.png" % kind) as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = true
		var height := float(spot[2])
		var fitted := height / float(tex.get_height())
		sprite.scale = Vector2(-fitted if bool(spot[3]) else fitted, fitted)
		var x := float(spot[0])
		sprite.position = Vector2(x, ridge_y(x) + 78.0 + height * 0.15)
		sprite.z_index = 1
		add_child(sprite)
	var gate_tex := load("res://assets/art/clocktower/cemetery_gate.png") as Texture2D
	if gate_tex != null:
		for gate_spot in [[214.0, 168.0, false], [1706.0, 168.0, true]]:
			var gate := Sprite2D.new()
			gate.texture = gate_tex
			gate.centered = true
			var gate_h := float(gate_spot[1])
			var gate_fit := gate_h / float(gate_tex.get_height())
			gate.scale = Vector2(-gate_fit if bool(gate_spot[2]) else gate_fit, gate_fit)
			var gate_x := float(gate_spot[0])
			gate.position = Vector2(gate_x, ridge_y(gate_x) + 118.0)
			gate.z_index = 2
			add_child(gate)


func _add_orchard_props() -> void:
	if stage == null or stage.prop_layout != "orchard":
		return
	var spots := [
		[236.0, 0, 70.0, false],
		[322.0, 1, 58.0, true],
		[468.0, 2, 76.0, false],
		[1418.0, 2, 74.0, true],
		[1562.0, 1, 60.0, false],
		[1694.0, 0, 72.0, true],
		[530.0, 1, 52.0, false],
		[1368.0, 0, 56.0, true],
	]
	for spot in spots:
		var kind := int(spot[1])
		var tex := load("res://assets/art/orchard/prop_%d.png" % kind) as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = true
		var height := float(spot[2])
		var fitted := height / float(tex.get_height())
		sprite.scale = Vector2(-fitted if bool(spot[3]) else fitted, fitted)
		var x := float(spot[0])
		sprite.position = Vector2(x, ridge_y(x) + 78.0 + height * 0.15)
		sprite.z_index = 1
		add_child(sprite)

func _place_tree(tex: Texture2D, x: float, height: float, flip: bool, z: int, trunk_y0: int, trunk_y1: int, bend_px: int) -> void:
	if tex == null:
		return
	var planted := _plant_roots(tex, height, x, flip, trunk_y0, trunk_y1, bend_px)
	var sprite := Sprite2D.new()
	sprite.texture = planted["texture"]
	sprite.centered = true
	var fitted := height / float(tex.get_height())
	sprite.scale = Vector2(-fitted if flip else fitted, fitted)
	var drawn_h := float(sprite.texture.get_height())
	sprite.offset = Vector2(0.0, -drawn_h * 0.5)
	var pad := int(planted["pad"])
	# A short sink lets the bole meet the grass. Padded rows continue below the foot.
	sprite.position = Vector2(x, ridge_y(x) + 12.0 + float(pad) * fitted)
	sprite.z_index = z
	add_child(sprite)

func _plant_roots(tex: Texture2D, height: float, x: float, flip: bool, trunk_y0: int, trunk_y1: int, bend_px: int) -> Dictionary:
	var img := tex.get_image()
	if img == null:
		return {"texture": tex, "pad": 0}
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var tex_w := img.get_width()
	var tex_h := img.get_height()
	var fitted := height / float(tex_h)
	var scale_x := -fitted if flip else fitted
	var feet := ridge_y(x) + 12.0
	var trunk := _trunk_span(img, trunk_y0, trunk_y1)
	var trunk_l := int(trunk.x)
	var trunk_r := int(trunk.y)
	var root_y := trunk_y1
	var drop := PackedFloat32Array()
	drop.resize(tex_w)
	var max_drop := 0.0
	for px in tex_w:
		drop[px] = 0.0
		var top := -1
		for py in range(root_y, tex_h):
			if img.get_pixel(px, py).a >= 0.04:
				top = py
				break
		if top < 0:
			continue
		var screen_x := x + (float(px) - float(tex_w) * 0.5) * scale_x
		var top_screen := feet + (float(top) - float(tex_h)) * fitted
		var need := ridge_y(screen_x) + _ROOT_CLEAR - top_screen
		if need <= 0.0:
			continue
		var dist := 0
		if px < trunk_l:
			dist = trunk_l - px
		elif px > trunk_r:
			dist = px - trunk_r
		var along := clampf(float(dist) / float(maxi(bend_px, 1)), 0.0, 1.0)
		drop[px] = need * along
		max_drop = maxf(max_drop, drop[px])
	# Trunk columns are not bent, and the dead-tree flare ends above the ridge.
	# Pad enough that the bole can be carried down to the local grass line.
	var flare_pad := int(ceil(28.0 / fitted)) + 4
	var pad := maxi(int(ceil(max_drop / fitted)) + 4, flare_pad)
	var out := Image.create(tex_w, tex_h + pad, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for py in tex_h:
		var down := 0.0
		if py >= root_y:
			down = clampf(float(py - root_y) / 18.0, 0.0, 1.0)
		for px in tex_w:
			var color := img.get_pixel(px, py)
			if color.a < 0.04:
				continue
			var dest_y := py
			if down > 0.0 and drop[px] > 0.0:
				dest_y = int(round(float(py) + drop[px] * down / fitted))
				var screen_x := x + (float(px) - float(tex_w) * 0.5) * scale_x
				var screen_y := feet + (float(dest_y) - float(tex_h)) * fitted
				var deepest := ridge_y(screen_x) + 24.0
				if screen_y > deepest:
					dest_y = int(round(float(tex_h) + (deepest - feet) / fitted))
			dest_y = clampi(dest_y, 0, tex_h + pad - 1)
			var prev := out.get_pixel(px, dest_y)
			if color.a >= prev.a:
				out.set_pixel(px, dest_y, color)
	# Point sampling can open a one-pixel gap where a root bends.
	for px in tex_w:
		var last := -1
		for py in range(maxi(root_y - 8, 0), tex_h + pad):
			if out.get_pixel(px, py).a < 0.04:
				continue
			if last >= 0 and py - last > 1 and py - last <= 6:
				var fill := out.get_pixel(px, last)
				for gy in range(last + 1, py):
					out.set_pixel(px, gy, fill)
			last = py
	# The underside of the flare can still sit above the ridge, which leaves a
	# sky-colored arch under the trunk. Carry each trunk column down to the
	# local grass line, repeating its own bark so the edge follows the slope.
	for px in range(trunk_l, trunk_r + 1):
		var bot := -1
		for py in range(tex_h + pad - 1, maxi(root_y - 8, 0) - 1, -1):
			if out.get_pixel(px, py).a >= 0.04:
				bot = py
				break
		if bot < 0:
			continue
		var screen_x := x + (float(px) - float(tex_w) * 0.5) * scale_x
		var target := ridge_y(screen_x) + 1.5
		# The painted underside fades out, so a copied fringe pixel stays see-through
		# and the sky still shows. Carry opaque bark from just above that fringe.
		var strip: Array[Color] = []
		for sy in range(bot, maxi(bot - 28, 0) - 1, -1):
			var bark := out.get_pixel(px, sy)
			if bark.a >= 0.85:
				bark.a = 1.0
				strip.append(bark)
			if strip.size() >= 16:
				break
		if strip.is_empty():
			continue
		var dest := bot
		var step := 0
		while dest < tex_h + pad:
			var screen_y := feet + (float(dest) - float(tex_h)) * fitted
			if screen_y > target:
				break
			if out.get_pixel(px, dest).a < 0.85:
				out.set_pixel(px, dest, strip[step % strip.size()])
				step += 1
			dest += 1
	return {"texture": ImageTexture.create_from_image(out), "pad": pad}

func _trunk_span(img: Image, y0: int, y1: int) -> Vector2i:
	var left := img.get_width()
	var right := 0
	var y_end := mini(y1, img.get_height())
	for py in range(maxi(y0, 0), y_end):
		for px in img.get_width():
			if img.get_pixel(px, py).a < 0.04:
				continue
			left = mini(left, px)
			right = maxi(right, px)
	if left > right:
		return Vector2i(0, img.get_width() - 1)
	return Vector2i(left, right)

func _overlay_dir() -> String:
	if stage != null and stage.overlay_dir != "":
		return stage.overlay_dir
	return _HOUSE_DIR


func _structure_path() -> String:
	if stage != null and stage.structure_texture != "":
		return stage.structure_texture
	return "res://assets/art/mansion_v2.png"


func _add_mansion() -> void:
	var tex := load(_structure_path()) as Texture2D
	mansion = Sprite2D.new()
	if tex != null:
		mansion.texture = tex
		var fitted := config.mansion_display_height / float(tex.get_height())
		mansion.scale = Vector2(fitted, fitted)
		mansion.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	mansion.centered = true
	mansion.position = Vector2(config.mansion_center_x, config.mansion_bottom_y)
	mansion.z_index = 0
	add_child(mansion)
	_add_house_lights()
	_add_house_damage()
	_apply_damage_stage()

func _house_overlay(path: String, z: int, frames: int = 1) -> Sprite2D:
	var tex := load(path) as Texture2D
	if tex == null or mansion == null:
		return null
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.offset = mansion.offset
	sprite.hframes = maxi(frames, 1)
	sprite.z_index = z
	mansion.add_child(sprite)
	return sprite

func _add_house_lights() -> void:
	var folder := _overlay_dir()
	var glow := stage.window_glow if stage != null else "window_glow_sheet.png"
	var lantern := stage.lantern_sheet if stage != null else "porch_lantern_sheet.png"
	var attic := stage.attic_pulse if stage != null else "attic_pulse_sheet.png"
	var fan := stage.fanlight_glow if stage != null else "door_fanlight_glow.png"
	_window_glow = _house_overlay(folder + glow, 1, _LIGHT_FRAMES)
	_porch_lantern = _house_overlay(folder + lantern, 1, _LIGHT_FRAMES)
	_attic_pulse = _house_overlay(folder + attic, 1, _LIGHT_FRAMES)
	_fanlight = _house_overlay(folder + fan, 1)

func _add_house_damage() -> void:
	var folder := _overlay_dir()
	var w5 := stage.damage_w5_prefix if stage != null else "damage_w5_stage"
	var w6 := stage.damage_w6_prefix if stage != null else "damage_w6_stage"
	var door := stage.damage_door_prefix if stage != null else "damage_door_stage"
	_damage_w5 = _house_overlay(folder + w5 + "0.png", 2)
	_damage_w6 = _house_overlay(folder + w6 + "0.png", 2)
	_damage_door = _house_overlay(folder + door + "0.png", 2)

func _apply_damage_stage() -> void:
	var w5 := stage.damage_w5_prefix if stage != null else "damage_w5_stage"
	var w6 := stage.damage_w6_prefix if stage != null else "damage_w6_stage"
	var door := stage.damage_door_prefix if stage != null else "damage_door_stage"
	_set_damage_texture(_damage_w5, w5 + "%d.png" % _damage_stage)
	_set_damage_texture(_damage_w6, w6 + "%d.png" % _damage_stage)
	_set_damage_texture(_damage_door, door + "%d.png" % _damage_stage)

func _set_damage_texture(sprite: Sprite2D, file_name: String) -> void:
	if sprite == null:
		return
	var tex := load(_overlay_dir() + file_name) as Texture2D
	if tex != null:
		sprite.texture = tex

func _advance_lights() -> void:
	_set_sheet_frame(_window_glow, _WINDOW_GLOW_FPS)
	_set_sheet_frame(_porch_lantern, _PORCH_LANTERN_FPS)
	_set_sheet_frame(_attic_pulse, _ATTIC_PULSE_FPS)

func _advance_porch_dim(step: float) -> void:
	if porch_dim_left <= 0.0:
		_apply_porch_dim()
		return
	porch_dim_left = maxf(porch_dim_left - step, 0.0)
	_porch_dim_clock += step
	_apply_porch_dim()

func _advance_blood_moon(step: float) -> void:
	var target := 1.0 if blood_moon else 0.0
	if absf(_blood_moon_mix - target) <= 0.001:
		_blood_moon_mix = target
	else:
		var rate := step / maxf(_BLOOD_MOON_FADE, 0.05)
		_blood_moon_mix = move_toward(_blood_moon_mix, target, rate)
	_apply_moon_look()
	if blood_moon and _blood_moon_mix > 0.45 and _next_lightning < _sky_clock:
		_arm_lightning()


func _arm_lightning() -> void:
	if _next_lightning <= _sky_clock:
		_next_lightning = _sky_clock + _LIGHTNING_FIRST


func _apply_moon_look() -> void:
	if _moon == null:
		return
	var base := stage.moon_modulate if stage != null else Color.WHITE
	_moon.modulate = base.lerp(_BLOOD_MOON_TINT, _blood_moon_mix)


func _blood_sky(color: Color) -> Color:
	if _blood_moon_mix <= 0.001:
		return color
	var dusk := Color(
		clampf(color.r * 0.62 + 0.38, 0.0, 1.0),
		clampf(color.g * 0.42 + 0.07, 0.0, 1.0),
		clampf(color.b * 0.38 + 0.10, 0.0, 1.0),
		color.a
	)
	return color.lerp(dusk, _blood_moon_mix * 0.74)


func _lightning_sky(color: Color) -> Color:
	if _lightning_flash <= 0.01:
		return color
	# Brief comic silhouette lift. Kept well below a white-out so the hill
	# and the horde stay readable.
	var lift := clampf(_lightning_flash, 0.0, 1.0) * 0.22
	return color.lerp(Color(0.92, 0.78, 0.62, color.a), lift)


func _draw_blood_halo(moon_at: Vector2, breath: float) -> void:
	if _blood_moon_mix <= 0.01 or config == null:
		return
	var pulse := 0.5 + 0.5 * sin(_sky_clock * 1.35)
	var radius := config.moon_display_height * lerpf(0.92, 1.08, pulse)
	var alpha := lerpf(0.07, 0.13, pulse) * _blood_moon_mix
	draw_circle(moon_at, radius, Color(_BLOOD_HALO.r, _BLOOD_HALO.g, _BLOOD_HALO.b, alpha))
	draw_circle(moon_at, radius * lerpf(0.78, 0.86, breath), Color(1.0, 0.55, 0.28, alpha * 0.45))


func _draw_blood_moon_mist(width: float, height: float) -> void:
	var mix := _blood_moon_mix
	# Layered translucent bands roll across the yard. Alpha stays low so
	# enemy silhouettes keep their contrast against the hill.
	for i in 5:
		var speed := 18.0 + float(i) * 7.0
		var y := height * (0.58 + float(i) * 0.07)
		var x := fposmod(_sky_clock * speed + float(i) * 260.0, width + 420.0) - 210.0
		var rx := 240.0 + float(i) * 36.0
		var ry := 28.0 + float(i) * 6.0
		var mist := Color(0.58, 0.20, 0.22, (0.14 + float(i) * 0.018) * mix)
		DrawUtil.ellipse(self, Vector2(x, y), rx, ry, mist, 16)
		DrawUtil.ellipse(self, Vector2(x + 180.0, y + 10.0), rx * 0.72, ry * 0.8, Color(0.36, 0.14, 0.18, 0.09 * mix), 14)
	draw_rect(Rect2(0.0, height * 0.62, width, height * 0.38), Color(0.32, 0.12, 0.14, 0.10 * mix))


func _spawn_lightning(t: float, power: float) -> void:
	var leftward := _lightning_rng.randf() < 0.5
	_lightning.append({
		"t": t,
		"life": _LIGHTNING_LIFE,
		"power": clampf(power, 0.55, 1.0),
		"x": 1480.0 if leftward else 430.0,
		"y": 36.0,
		"dir": -1.0 if leftward else 1.0,
	})


func _bolt_peak(spec: Dictionary) -> float:
	var age := _sky_clock - float(spec["t"])
	var life := float(spec["life"])
	var fade_in := clampf(age / 0.025, 0.0, 1.0)
	var fade_out := clampf((life - age) / 0.07, 0.0, 1.0)
	return fade_in * fade_out


func _live_lightning() -> Array:
	var rows: Array = []
	for spec in _lightning:
		var age := _sky_clock - float(spec["t"])
		if age >= 0.0 and age <= float(spec["life"]):
			rows.append(spec)
	return rows


func _draw_lightning_bolts() -> void:
	if _blood_moon_mix <= 0.2:
		return
	for spec in _live_lightning():
		var fade := _bolt_peak(spec)
		var alpha := fade * 0.55 * _blood_moon_mix * float(spec["power"])
		if alpha <= 0.03:
			continue
		var origin := Vector2(float(spec["x"]), float(spec["y"]))
		var dir := float(spec["dir"])
		var bolt := PackedVector2Array([
			origin,
			origin + Vector2(22.0 * dir, 36.0),
			origin + Vector2(4.0 * dir, 68.0),
			origin + Vector2(30.0 * dir, 108.0),
			origin + Vector2(10.0 * dir, 148.0),
			origin + Vector2(24.0 * dir, 176.0),
		])
		draw_circle(origin + Vector2(16.0 * dir, 70.0), 46.0, Color(1.0, 0.82, 0.55, alpha * 0.10))
		for i in bolt.size() - 1:
			draw_line(bolt[i], bolt[i + 1], Color(1.0, 0.78, 0.42, alpha), 3.4, true)
			draw_line(bolt[i], bolt[i + 1], Color(1.0, 0.96, 0.88, alpha * 0.85), 1.4, true)


func _add_house_scars() -> void:
	_scar_layer = _HouseScar.new()
	_scar_layer.name = "HouseScars"
	_scar_layer.setup(config, stage, false)
	add_child(_scar_layer)
	_rail_scar_layer = _HouseScar.new()
	_rail_scar_layer.name = "RailScars"
	_rail_scar_layer.setup(config, stage, true)
	add_child(_rail_scar_layer)
	_push_scars()


func _advance_scars(step: float) -> void:
	var target := float(_damage_stage)
	if absf(_scar_shown - target) <= 0.01:
		_scar_shown = target
	else:
		_scar_shown = move_toward(_scar_shown, target, step * _SCAR_FADE)
	if _repair_left > 0.0:
		_repair_left = maxf(_repair_left - step, 0.0)
	_push_scars()


func _push_scars() -> void:
	if _scar_layer != null:
		_scar_layer.shown = _scar_shown
		_scar_layer.clock = _light_clock
		_scar_layer.repair_left = _repair_left
		_scar_layer.queue_redraw()
	if _rail_scar_layer != null:
		_rail_scar_layer.shown = _scar_shown
		_rail_scar_layer.clock = _light_clock
		_rail_scar_layer.repair_left = _repair_left
		_rail_scar_layer.queue_redraw()


func _draw_blood_fog(width: float, height: float) -> void:
	var mist := Color(0.42, 0.18, 0.22, 0.16)
	draw_rect(Rect2(0.0, height * 0.42, width, height * 0.58), mist)
	draw_circle(Vector2(width * 0.22, height * 0.78), 280.0, Color(0.55, 0.22, 0.24, 0.12))
	draw_circle(Vector2(width * 0.72, height * 0.82), 320.0, Color(0.38, 0.16, 0.22, 0.14))
	draw_circle(Vector2(width * 0.50, height * 0.90), 360.0, Color(0.28, 0.12, 0.18, 0.16))


func _apply_porch_dim() -> void:
	var lantern := Color.WHITE
	var windows := Color.WHITE
	if blood_fog:
		lantern = Color(0.62, 0.48, 0.38, 0.72)
		windows = Color(0.70, 0.58, 0.46, 0.82)
	if porch_dim_left > 0.0:
		# Fast flicker so the dip reads as the shriek, not a house-damage flash.
		var flicker := 0.28 + 0.22 * absf(sin(_porch_dim_clock * 28.0))
		lantern = Color(flicker, flicker * 0.82, flicker * 0.55, 0.42 + flicker * 0.3)
		windows = Color(0.62, 0.52, 0.4, 0.78)
	if _porch_lantern != null:
		_porch_lantern.modulate = lantern
	if _fanlight != null:
		_fanlight.modulate = lantern
	if _window_glow != null:
		_window_glow.modulate = windows

func _set_sheet_frame(sprite: Sprite2D, fps: float) -> void:
	if sprite == null or sprite.hframes <= 1:
		return
	sprite.frame = int(_light_clock * fps) % sprite.hframes

func _deck_bounds() -> Rect2:
	# Flat floor across the main roof and a short gallery past the right wall.
	# Fixed on the screen so raising the defender does not drag the fascia up.
	var left := config.walk_x_min - 28.0
	var right := config.walk_x_max + 28.0
	# Soles sit 30px below the plank top. The deck moves with the defender.
	return Rect2(left, config.player_feet_y - 30.0, right - left, 60.0)

func _add_roof_deck() -> void:
	# Painted balcony sits in front of the mansion and the attic dormer, and
	# behind the defenders. The dormer doorway stays visible above the deck.
	if stage == null or stage.use_mansion_roof:
		_add_attic_dormer()
		var deck := _screen_sprite("res://assets/art/balcony_deck_v2.png", Vector2(818.0, 106.0), 0.5, 5)
		if deck != null:
			add_child(deck)
		var spill := _screen_sprite("res://assets/art/attic_light_spill.png", Vector2(818.0, 106.0), 0.5, 6)
		if spill != null:
			add_child(spill)
		return
	if stage.roof_dormer != "":
		_add_attic_dormer()
	if stage.roof_deck != "":
		var gallery := _screen_sprite(stage.roof_deck, Vector2(818.0, 106.0), 0.5, 5)
		if gallery != null:
			add_child(gallery)
	if stage.roof_spill != "":
		var glow := _screen_sprite(stage.roof_spill, Vector2(818.0, 106.0), 0.5, 6)
		if glow != null:
			add_child(glow)

func _add_attic_dormer() -> void:
	var path := "res://assets/art/attic_dormer_v2.png"
	if stage != null and stage.roof_dormer != "":
		path = stage.roof_dormer
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	# Screen rect x 928.3..1041.7, y 3..137. Bottom steps hide behind the deck.
	var fitted := 113.4 / float(tex.get_width())
	sprite.scale = Vector2(fitted, fitted)
	sprite.position = Vector2(928.3, 3.0)
	sprite.z_index = 3
	add_child(sprite)

func _screen_sprite(path: String, at: Vector2, fitted: float, z: int) -> Sprite2D:
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.scale = Vector2(fitted, fitted)
	sprite.position = at
	sprite.z_index = z
	return sprite

func _add_roof_rail() -> void:
	# Front lip of the deck, facing the camera. Drawn above the defenders so
	# the balusters cross their shins, and below projectiles (z 3000).
	var path := "res://assets/art/roof_rail_v2.png"
	if stage != null and stage.roof_rail != "":
		path = stage.roof_rail
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	var bounds := _deck_bounds()
	# Tall enough that the solid bottom rail covers the boot soles.
	var rail_h := 42.0
	sprite.scale = Vector2(bounds.size.x / float(tex.get_width()), rail_h / float(tex.get_height()))
	sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	# Texture bottom is this y. It sits below the soles, so the boots stay
	# behind the base and never hang onto the fascia.
	sprite.position = Vector2(bounds.position.x + bounds.size.x * 0.5, config.player_feet_y + 6.0)
	# Absolute, so the balusters stay in front of the defenders even though
	# those nodes live under a different parent.
	sprite.z_as_relative = false
	sprite.z_index = 2500
	add_child(sprite)
