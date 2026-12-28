extends Node2D
class_name EnemyView

var enemy_id: int = -1
var type_id: String = ""
var flash: float = 0.0
var flash_span: float = 0.08
var punch_squash: float = 0.0
var hit_amber: float = 0.0
var show_priority: bool = false
var show_target: bool = false

var _sprite: Sprite2D
var _walk: Array = []
var _attack: Array = []
var _hurt: Array = []
var _death: Array = []
var _idle: Array = []
var _telegraph: Array = []
var _p2_walk: Array = []
var _p2_attack: Array = []
var _p2_telegraph: Array = []
var _bishop_phase := 1
var _choir_aura := false
var _bishop_windup := 0.0
var _bishop_summon := 0.0
var _wisp_windup := 0.0
var _swing := 0.0
var _attacking := false
var _front_plate := false
var _attack_scale: float = 1.0
var _shown_height: float = 80.0
var _shown_radius: float = 22.0
var _floats := false
var _travel: float = 0.0
var _last_pos := Vector2.ZERO
var _has_last := false
## Planted sole of the frame on screen, in this node's space. The shadow sits on it.
var _foot := Vector2.ZERO
var _stunned := false
var _frazzled := false
var _rind_phase := 0
var _rind_ratio := 1.0
var _lit_left := 0.0
var _lit_span := Rindwalker.LIT_TIME
var _lit_heat := 0.0
var _lit_urgent := false
var _flicker_rate := 0.0
var _blast_preview := 0.0
var _shelter_radius := 0.0
var _sheltered := false
var _shelter_from := Vector2.ZERO
var _tethers: Array[Vector2] = []
var _depth := 1.0

static var _sole_cache: Dictionary = {}
static var _light_material: ShaderMaterial

func setup(kind: String, art: Dictionary) -> void:
	type_id = kind
	_walk = art.get("walk", [])
	_attack = art.get("attack", [])
	_hurt = art.get("hurt", [])
	_death = art.get("death", [])
	_idle = art.get("idle", [])
	_telegraph = art.get("telegraph", [])
	_p2_walk = art.get("p2_walk", [])
	_p2_attack = art.get("p2_attack", [])
	_p2_telegraph = art.get("p2_telegraph", [])
	_attack_scale = float(art.get("attack_scale", 1.0))
	_sprite = Sprite2D.new()
	_sprite.centered = true
	if kind == "banshee" or kind == "coffin_bearer" or kind == "rindwalker" or kind == "lantern_wisp" or kind == "gargoyle_brute":
		# Cartoon redraws, same smooth filtering as the zombies.
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.material = _enemy_light().duplicate()
	add_child(_sprite)

func punch(crit: bool = false, heavy: bool = false) -> void:
	flash_span = 0.14 if crit or heavy else 0.09
	flash = flash_span
	hit_amber = 1.0 if crit or heavy else 0.35
	punch_squash = 1.0 if crit or heavy else 0.55

func sync(enemy: EnemyState, sim: GameSimulation, priority: bool, targeted: bool) -> void:
	enemy_id = enemy.id
	show_priority = priority
	show_target = targeted
	var next := Vector2(enemy.x, enemy.y)
	if _has_last:
		_travel += _last_pos.distance_to(next)
	_has_last = true
	_last_pos = next
	position = next
	# Larger y is closer to the camera, so it draws in front of the porch.
	z_index = int(enemy.y)
	var height := sim.body_height_of(enemy)
	_shown_height = height
	_shown_radius = sim.body_radius_of(enemy)
	_floats = sim.float_lift_of(enemy) > 0.0 or type_id == "banshee" or type_id == ChoirlessBishop.ID or type_id == LanternWisp.ID
	_bishop_phase = enemy.bishop_phase
	_choir_aura = enemy.choir_aura_left > 0.0
	_bishop_windup = enemy.bishop_windup
	_bishop_summon = enemy.bishop_summon
	_wisp_windup = enemy.wisp_windup
	_swing = enemy.swing
	_attacking = enemy.attacking
	_front_plate = type_id == "gargoyle_brute"
	_sync_light(enemy, sim)
	_rind_phase = enemy.rind_phase
	_rind_ratio = 1.0 if enemy.rind_max <= 0.0 else clampf(enemy.rind_hp / enemy.rind_max, 0.0, 1.0)
	_lit_left = enemy.lit_left
	_lit_span = Rindwalker.lit_span(enemy)
	_lit_heat = Rindwalker.lit_heat(enemy)
	_lit_urgent = Rindwalker.lit_urgent(enemy)
	_flicker_rate = Rindwalker.flicker_rate(enemy)
	_depth = sim.config.depth_scale(enemy.y)
	_blast_preview = Rindwalker.blast_preview_radius(enemy) * _depth
	_shelter_radius = Rindwalker.SHELTER_RADIUS * _depth if type_id == Rindwalker.ID else 0.0
	_sync_shelter(enemy, sim)
	var tex: Texture2D = null
	var walk_frames := _walk
	var attack_frames := _attack
	var telegraph_frames := _telegraph
	if type_id == ChoirlessBishop.ID and _bishop_phase >= 2:
		if not _p2_walk.is_empty():
			walk_frames = _p2_walk
		if not _p2_attack.is_empty():
			attack_frames = _p2_attack
		if not _p2_telegraph.is_empty():
			telegraph_frames = _p2_telegraph
	var striking := enemy.attacking and enemy.swing > 0.02 and not attack_frames.is_empty()
	if flash > 0.0 and not _hurt.is_empty():
		tex = _hurt[0]
		striking = false
	elif type_id == ChoirlessBishop.ID and _bishop_windup > 0.02 and not telegraph_frames.is_empty():
		var tframe := int((ChoirlessBishop.TELEGRAPH - _bishop_windup) * 6.0) % telegraph_frames.size()
		tex = telegraph_frames[tframe]
		striking = false
	elif striking:
		var frame := 0
		if attack_frames.size() > 1:
			frame = int(enemy.swing * 8.0) % attack_frames.size()
		tex = attack_frames[frame]
	elif not walk_frames.is_empty():
		if type_id == ChoirlessBishop.ID:
			var hover := int(Time.get_ticks_msec() / 220) % walk_frames.size()
			tex = walk_frames[hover]
		elif enemy.attacking:
			tex = walk_frames[0]
		else:
			# Distance, not a clock, so a slower walk plays the cycle slower
			# and the planted foot stays with the ground.
			var index := int(_travel / _step_pixels()) % walk_frames.size()
			tex = walk_frames[index]
	if tex == null:
		_sprite.texture = null
		queue_redraw()
		return
	_sprite.texture = tex
	var reference_h := float(_walk[0].get_height()) if not _walk.is_empty() else float(tex.get_height())
	var fitted := height / reference_h
	if striking:
		fitted *= _attack_scale
	var squash := 1.0
	if punch_squash > 0.0:
		squash = 1.0 + 0.22 * punch_squash
	_sprite.scale = Vector2(fitted * squash, fitted / maxf(squash, 0.001))
	# Canvas art has empty pixels under the shoe. Drop the frame so the planted
	# sole, not the canvas edge, sits on this node (the ground). A banshee's
	# hem is that sole, then lifted so she floats above a separate shadow.
	var sole := _sole_texel(tex)
	var tex_h := float(tex.get_height())
	var tex_w := float(tex.get_width())
	var lift := 0.0
	if type_id == "banshee" or type_id == ChoirlessBishop.ID or type_id == LanternWisp.ID:
		var bob_amp := 10.0 if type_id == "banshee" else (8.0 if type_id == LanternWisp.ID else 6.0)
		var float_bob := sin(float(enemy.id) * 1.7 + Time.get_ticks_msec() * 0.004) * bob_amp
		lift = sim.float_lift_of(enemy) + float_bob * sim.config.depth_scale(enemy.y)
		# Wispy hems taper to a thin tip. Keep that tip as the float sole, but
		# plant the shadow under the body instead of the trailing strand.
		sole.x = _body_center_x(tex)
	_sprite.offset = Vector2(0.0, tex_h * 0.5 - sole.y - lift / maxf(fitted, 0.001))
	var dance := 0.0
	if HordeGuns.dancing(sim, enemy):
		dance = sin(sim.match_time * 16.0 + float(enemy.id)) * 7.0
	_sprite.position = Vector2(0.0, dance)
	_foot = Vector2((sole.x - tex_w * 0.5) * fitted, 0.0)
	var tint := Color.WHITE
	var bolt := TeslaGun.sprite_tint(sim, enemy)
	_frazzled = TeslaGun.frazzle_left(sim, enemy) > 0.0
	_stunned = enemy.stun_left > 0.0 and not _frazzled
	if bolt.a > 0.0:
		tint = bolt
	elif HordeGuns.dancing(sim, enemy):
		tint = Color(1.15, 0.85, 1.35)
	elif HordeGuns.burn_left(sim, enemy) > 0.0:
		tint = Color(1.45, 0.62, 0.28)
	elif BatchGuns.gleam_left(sim, enemy) > 0.0:
		tint = Color(1.45, 1.5, 1.7)
	elif enemy.stun_left > 0.0:
		tint = Color(1.45, 1.2, 0.5)
	elif enemy.slow_left > 0.0:
		tint = Color(0.7, 0.86, 1.2)
	elif StatusRules.consecrated_left(sim, enemy) > 0.0:
		tint = Color(0.82, 0.94, 1.18)
	elif enemy.haste_left > 0.0:
		tint = Color(1.18, 1.28, 0.92)
	if flash > 0.0:
		var pulse := clampf(flash / maxf(flash_span, 0.001), 0.0, 1.0)
		if hit_amber > 0.6:
			tint = Color(1.0 + 1.3 * pulse, 0.92 + 0.7 * pulse, 0.42 + 0.2 * pulse)
		else:
			tint = Color(1.0 + 1.5 * pulse, 1.0 + 1.5 * pulse, 1.0 + 1.35 * pulse)
	if enemy.phase_left > 0.0:
		tint = Color(0.78, 0.86, 1.0, 0.38)
	elif type_id == Rindwalker.ID:
		tint = _rind_tint(tint)
	_sprite.modulate = tint
	if _sprite != null:
		var flash_amt := 0.0 if flash <= 0.0 else clampf(flash / maxf(flash_span, 0.001), 0.0, 1.0)
		_sprite.set_instance_shader_parameter("hit_flash", flash_amt)
		_sprite.set_instance_shader_parameter("hit_amber", hit_amber)
	queue_redraw()

func _process(delta: float) -> void:
	var step := delta * Net.presentation_scale
	if punch_squash > 0.0:
		punch_squash = maxf(punch_squash - step * 7.5, 0.0)
	if flash <= 0.0:
		if _sprite != null:
			_sprite.set_instance_shader_parameter("hit_flash", 0.0)
		return
	flash = maxf(flash - step, 0.0)
	if _sprite != null:
		var flash_amt := 0.0 if flash <= 0.0 else clampf(flash / maxf(flash_span, 0.001), 0.0, 1.0)
		_sprite.set_instance_shader_parameter("hit_flash", flash_amt)
		_sprite.set_instance_shader_parameter("hit_amber", hit_amber)

## World pixels of travel for one walk frame. Matches the gap between the
## two feet in the art, at each type's on-screen height.
func _step_pixels() -> float:
	match type_id:
		"heavy_zombie":
			return 36.0
		"coffin_bearer":
			return 40.0
		"banshee":
			return 22.0
		"fast_skeleton":
			return 16.0
		"troll":
			return 44.0
		"crawler":
			return 26.0
		"ghoul":
			return 18.0
		"grave_brute":
			return 34.0
		"grave_colossus":
			return 48.0
		"rindwalker":
			return 28.0
		"choirless_bishop":
			return 22.0
		"lantern_wisp":
			return 20.0
		"gargoyle_brute":
			return 32.0
		_:
			return 16.0

func _sole_texel(tex: Texture2D) -> Vector2:
	var key := tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_rid())
	if _sole_cache.has(key):
		return _sole_cache[key]
	var image := tex.get_image()
	var w := image.get_width()
	var h := image.get_height()
	var sole := Vector2(w * 0.5, h - 1.0)
	for y in range(h - 1, -1, -1):
		var run_start := -1
		var best_run := 0
		var best_mid := w * 0.5
		for x in range(w):
			var opaque := image.get_pixel(x, y).a > 0.35
			if opaque:
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				var length := x - run_start
				if length > best_run:
					best_run = length
					best_mid = (run_start + x - 1) * 0.5
				run_start = -1
		if run_start >= 0:
			var length := w - run_start
			if length > best_run:
				best_run = length
				best_mid = (run_start + w - 1) * 0.5
		# A real sole, not a stray antialiased pixel on the canvas edge.
		if best_run >= 8:
			sole = Vector2(best_mid, float(y))
			break
	_sole_cache[key] = sole
	return sole

## Horizontal center of the opaque body. Used when a banshee hem tapers to a
## thin strand that would otherwise yank the ground shadow off the figure.
func _body_center_x(tex: Texture2D) -> float:
	var key := "body:" + (tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_rid()))
	if _sole_cache.has(key):
		return float(_sole_cache[key])
	var image := tex.get_image()
	var w := image.get_width()
	var h := image.get_height()
	var sum := 0.0
	var count := 0
	for y in range(h):
		for x in range(w):
			if image.get_pixel(x, y).a > 0.35:
				sum += float(x)
				count += 1
	var center := (sum / float(count)) if count > 0 else w * 0.5
	_sole_cache[key] = center
	return center

func death_texture() -> Texture2D:
	if not _death.is_empty():
		return _death[0]
	if _sprite != null:
		return _sprite.texture
	return null


func _enemy_light() -> ShaderMaterial:
	if _light_material == null:
		var shader := load("res://shaders/enemy_light.gdshader") as Shader
		_light_material = ShaderMaterial.new()
		_light_material.shader = shader
	return _light_material

func _sync_light(enemy: EnemyState, sim: GameSimulation) -> void:
	if _sprite == null:
		return
	var span := maxf(sim.config.spawn_y - sim.config.attack_line_y, 1.0)
	var climb := 1.0 - clampf((enemy.y - sim.config.attack_line_y) / span, 0.0, 1.0)
	# Bounce stays quiet on the lower hill and warms as the body nears the porch.
	var near_house := climb * climb
	var lateral := 1.0 - clampf(absf(enemy.x - sim.config.mansion_center_x) / 720.0, 0.0, 1.0)
	var bounce := near_house * lerpf(0.28, 1.0, lateral)
	var side := sim.config.mansion_center_x - enemy.x
	var mansion_side := 0.0
	if absf(side) >= 36.0:
		mansion_side = 1.0 if side > 0.0 else -1.0
	_sprite.set_instance_shader_parameter("bounce_amount", bounce)
	_sprite.set_instance_shader_parameter("mansion_side", mansion_side)

func _draw() -> void:
	# Footprint follows body radius so a crawler, a heavy, and the colossus
	# each plant a shadow that matches the body instead of a shared blob.
	var radius := clampf(_shown_radius * 0.96, 12.0, 78.0)
	var ry := radius * 0.34
	# Center the ellipse on the planted sole so that shoe sits in the top half
	# of the blob instead of above it. The banshee's shadow stays on the
	# ground under the float, fainter and wider than a walker's.
	var center := Vector2(_foot.x, _foot.y + ry * 0.08)
	if _floats or type_id == "banshee" or type_id == ChoirlessBishop.ID or type_id == LanternWisp.ID:
		var shadow_a := 0.34 if type_id == ChoirlessBishop.ID else 0.20
		DrawUtil.soft_ellipse(self, Vector2(_foot.x, 3.0), radius * 1.05, ry * 0.78, Color(0.01, 0.02, 0.02, shadow_a))
	else:
		DrawUtil.soft_ellipse(self, center, radius, ry, Color(0.01, 0.015, 0.02, 0.46))
	if _sprite.texture == null:
		var body := Rect2(-radius, -_shown_height, radius * 2.0, _shown_height)
		draw_rect(body, Color("6B8F4E"), true)
	var ring_color := Color(0, 0, 0, 0)
	if show_priority:
		ring_color = Color("FFD35A")
	elif show_target:
		ring_color = Color(1, 0.95, 0.8, 0.7)
	if ring_color.a > 0.0:
		draw_arc(Vector2(0.0, -_shown_height * 0.48), radius * 1.35, 0.0, TAU, 24, ring_color, 3.0, true)
	if _stunned:
		var head := Vector2(_foot.x, -_shown_height * 0.92)
		draw_circle(head, 6.0, Color("FFE08A"))
		draw_arc(head, 6.0, 0.0, TAU, 12, Color("8A4E16"), 2.0, true)
	if _frazzled:
		var scalp := Vector2(_foot.x, -_shown_height * 0.98)
		for i in 5:
			var spread := float(i - 2) * 6.0
			var tip := scalp + Vector2(spread, -14.0 - float(absi(i - 2)) * 3.0)
			draw_line(scalp + Vector2(spread * 0.25, -2.0), tip, Color("D6FF6A"), 2.2, true)
	if _sheltered:
		_draw_shelter_ward()
	if type_id == Rindwalker.ID:
		_draw_rindwalker()
	if _choir_aura:
		var ground := Vector2(_foot.x, 2.0)
		draw_arc(Vector2(0.0, -_shown_height * 0.48), radius * 1.28, 0.0, TAU, 24, Color("5CE1E6"), 3.0, true)
		DrawUtil.soft_ellipse(self, ground, radius * 1.2, ry * 1.1, Color(0.36, 0.88, 0.90, 0.16))
	if type_id == ChoirlessBishop.ID and _bishop_phase < 2:
		draw_arc(Vector2(0.0, -_shown_height * 0.42), ChoirlessBishop.AURA_RADIUS * 0.22, 0.0, TAU, 28, Color(0.36, 0.88, 0.90, 0.28), 2.0, true)
	if type_id == ChoirlessBishop.ID:
		_draw_bishop_telegraph()
	if type_id == Rindwalker.ID:
		_draw_rind_attack_telegraph()
	if type_id == LanternWisp.ID:
		_draw_wisp_telegraph()
	if _front_plate:
		_draw_front_plate()


func _sync_shelter(enemy: EnemyState, sim: GameSimulation) -> void:
	_tethers.clear()
	_sheltered = false
	_shelter_from = Vector2.ZERO
	if Rindwalker.is_shut(enemy):
		for other in sim.enemies:
			if other.id == enemy.id or other.hp <= 0.0:
				continue
			if RunRules.is_elite(other.type_id):
				continue
			if Vector2(other.x, other.y).distance_to(Vector2(enemy.x, enemy.y)) <= Rindwalker.SHELTER_RADIUS:
				_tethers.append(Vector2(other.x, other.y) - position)
		return
	var source := Rindwalker.shelter_source(sim, enemy)
	if source == null:
		return
	_sheltered = true
	_shelter_from = Vector2(source.x, source.y) - position


func _rind_tint(base: Color) -> Color:
	if _rind_phase == Rindwalker.BURNED_OUT:
		return Color(base.r * 0.52, base.g * 0.50, base.b * 0.46, base.a)
	if _rind_phase == Rindwalker.CRACKED:
		var pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.001 * _flicker_rate * TAU)
		var heat := 1.18 + _lit_heat * 0.28
		return Color(base.r * heat, base.g * 0.88 * pulse, base.b * 0.38, base.a)
	if _rind_ratio <= 0.33:
		return Color(base.r * 1.16, base.g * 0.98, base.b * 0.72, base.a)
	if _rind_ratio <= 0.66:
		return Color(base.r * 1.08, base.g * 1.00, base.b * 0.84, base.a)
	return Color(base.r * 1.04, base.g * 0.98, base.b * 0.88, base.a)


func _draw_shelter_ward() -> void:
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
	var ground := Vector2(_foot.x, 2.0)
	DrawUtil.soft_ellipse(self, ground, _shown_radius * 1.35, _shown_radius * 0.42, Color(1.0, 0.58, 0.14, 0.16 + 0.10 * pulse))
	draw_arc(ground, _shown_radius * 1.22, 0.0, TAU, 28, Color(1.0, 0.68, 0.22, 0.42 + 0.18 * pulse), 2.0, true)
	for i in 6:
		var angle := TAU * float(i) / 6.0 + Time.get_ticks_msec() * 0.0012
		var inner := ground + Vector2(cos(angle), sin(angle) * 0.38) * (_shown_radius * 0.72)
		var outer := ground + Vector2(cos(angle), sin(angle) * 0.38) * (_shown_radius * 1.18)
		draw_line(inner, outer, Color(1.0, 0.74, 0.28, 0.38 + 0.16 * pulse), 1.6, true)
	var mid := _shelter_from * 0.5 + Vector2(0.0, -_shown_height * 0.28)
	draw_line(Vector2(_foot.x, -_shown_height * 0.22), mid, Color(1.0, 0.62, 0.18, 0.28 + 0.12 * pulse), 1.8, true)


func _draw_rindwalker() -> void:
	var ground := Vector2(_foot.x, 2.0)
	if _rind_phase == Rindwalker.SHUT:
		var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.005)
		var glow := 0.24 + (1.0 - _rind_ratio) * 0.16 + 0.06 * pulse
		DrawUtil.soft_ellipse(self, ground, _shown_radius * 1.55, _shown_radius * 0.48, Color(1.0, 0.52, 0.12, glow))
		draw_arc(ground, _shelter_radius, 0.0, TAU, 48, Color(1.0, 0.62, 0.18, 0.55 + 0.22 * pulse), 3.0, true)
		draw_arc(ground, _shelter_radius * (0.92 + 0.04 * pulse), 0.0, TAU, 40, Color(1.0, 0.78, 0.32, 0.22), 1.6, true)
		_draw_shelter_runes(ground, pulse)
		_draw_shelter_tethers(ground, pulse)
		_draw_rind_splits()
	elif _rind_phase == Rindwalker.CRACKED:
		var flicker := 0.38 + 0.42 * absf(sin(Time.get_ticks_msec() * 0.001 * maxf(_flicker_rate, 7.0) * TAU))
		DrawUtil.soft_ellipse(self, ground, _shown_radius * (1.7 + _lit_heat * 0.35), _shown_radius * 0.58, Color(1.0, 0.70, 0.18, 0.28 + 0.22 * flicker))
		_draw_broken_ring(ground, _shelter_radius, Color(1.0, 0.78, 0.28, flicker * 0.7))
		_draw_blast_preview(ground, flicker)
		var remain := clampf(_lit_left / maxf(_lit_span, 0.001), 0.0, 1.0)
		var ring := Color(1.0, 0.86, 0.32, 0.95) if not _lit_urgent else Color(1.0, 0.94, 0.62, 0.98)
		draw_arc(Vector2(0.0, -_shown_height * 0.52), _shown_radius * 1.45, -PI * 0.5, -PI * 0.5 + TAU * remain, 28, ring, 4.0 if not _lit_urgent else 5.2, true)
	else:
		DrawUtil.soft_ellipse(self, ground, _shown_radius * 1.15, _shown_radius * 0.34, Color(0.08, 0.07, 0.06, 0.18))


func _draw_shelter_runes(ground: Vector2, pulse: float) -> void:
	for i in 8:
		var angle := TAU * float(i) / 8.0 + Time.get_ticks_msec() * 0.0007
		var tip := ground + Vector2(cos(angle) * _shelter_radius, sin(angle) * _shelter_radius * 0.36)
		draw_circle(tip, 2.4 + pulse * 0.8, Color(1.0, 0.70, 0.24, 0.38 + 0.18 * pulse))


func _draw_shelter_tethers(ground: Vector2, pulse: float) -> void:
	for tether in _tethers:
		var dest := Vector2(tether.x, tether.y)
		draw_line(ground, dest, Color(1.0, 0.60, 0.16, 0.22 + 0.14 * pulse), 2.0, true)
		draw_circle(dest, 3.2, Color(1.0, 0.72, 0.26, 0.34 + 0.12 * pulse))


func _draw_blast_preview(ground: Vector2, flicker: float) -> void:
	if _blast_preview <= 1.0:
		return
	var radius := _blast_preview
	var alpha := 0.42 + 0.18 * flicker
	var width := 3.0
	var ink := Color(1.0, 0.52, 0.14, alpha)
	DrawUtil.soft_ellipse(self, ground, radius, radius * 0.34, Color(1.0, 0.46, 0.10, 0.10 + 0.06 * flicker))
	if _lit_urgent:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)
		radius *= 1.0 + 0.10 * pulse
		alpha = 0.72 + 0.24 * pulse
		width = 5.0 + 2.0 * pulse
		ink = Color(1.0, 0.88, 0.32, alpha)
		DrawUtil.soft_ellipse(self, ground, radius, radius * 0.36, Color(1.0, 0.62, 0.16, 0.16 + 0.10 * pulse))
	draw_arc(ground, radius, 0.0, TAU, 48, ink, width, true)
	draw_arc(ground, radius * 0.92, 0.0, TAU, 40, Color(1.0, 0.94, 0.55, alpha * 0.7), 2.0, true)


func _draw_rind_splits() -> void:
	if _rind_ratio > 0.66:
		return
	var head := Vector2(_foot.x, -_shown_height * 0.78)
	draw_line(head + Vector2(-10.0, -8.0), head + Vector2(8.0, 10.0), Color(1.0, 0.72, 0.22, 0.85), 2.2, true)
	if _rind_ratio <= 0.33:
		draw_line(head + Vector2(12.0, -6.0), head + Vector2(-6.0, 12.0), Color(1.0, 0.80, 0.30, 0.9), 2.2, true)


func _draw_bishop_telegraph() -> void:
	var ground := Vector2(_foot.x, 2.0)
	if _bishop_windup > 0.02:
		var remain := clampf(_bishop_windup / ChoirlessBishop.TELEGRAPH, 0.0, 1.0)
		var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.014)
		var air := Color(0.95, 0.78, 0.32, 0.55 + 0.35 * pulse)
		if _bishop_phase >= 2:
			air = Color(1.0, 0.52, 0.28, 0.62 + 0.30 * pulse)
		draw_arc(Vector2(0.0, -_shown_height * 0.46), _shown_radius * (1.35 + 0.25 * (1.0 - remain)), 0.0, TAU, 36, air, 4.0 + 2.0 * pulse, true)
		draw_arc(Vector2(0.0, -_shown_height * 0.46), _shown_radius * 1.12, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - remain), 28, Color(1.0, 0.94, 0.62, 0.95), 5.0, true)
		DrawUtil.soft_ellipse(self, ground, _shown_radius * 1.8, _shown_radius * 0.55, Color(0.95, 0.72, 0.22, 0.16 + 0.12 * pulse))
		draw_arc(ground, 78.0 + 18.0 * (1.0 - remain), 0.0, TAU, 40, Color(0.98, 0.82, 0.34, 0.70 + 0.22 * pulse), 4.2, true)
		draw_arc(ground, 62.0, 0.0, TAU, 32, Color(1.0, 0.94, 0.70, 0.35), 2.0, true)
	elif _bishop_summon > 0.0 and _bishop_summon <= 1.15:
		var warn := 1.0 - clampf(_bishop_summon / 1.15, 0.0, 1.0)
		var ink := Color(0.42, 0.92, 0.88, 0.35 + 0.45 * warn)
		draw_arc(ground, 96.0 + 40.0 * warn, 0.0, TAU, 36, ink, 3.4, true)
		DrawUtil.soft_ellipse(self, ground, 110.0, 36.0, Color(0.36, 0.88, 0.90, 0.10 + 0.12 * warn))


func _draw_rind_attack_telegraph() -> void:
	if not _attacking or _swing <= 0.02:
		return
	if _rind_phase == Rindwalker.CRACKED:
		return
	var ground := Vector2(_foot.x, 2.0)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.016)
	var reach := 54.0 + 22.0 * pulse
	DrawUtil.soft_ellipse(self, ground, reach, reach * 0.34, Color(1.0, 0.48, 0.12, 0.16 + 0.10 * pulse))
	draw_arc(ground, reach, 0.0, TAU, 32, Color(1.0, 0.62, 0.18, 0.72 + 0.20 * pulse), 4.0, true)
	draw_arc(Vector2(0.0, -_shown_height * 0.55), _shown_radius * 1.35, 0.0, TAU, 24, Color(1.0, 0.84, 0.32, 0.55 + 0.25 * pulse), 3.2, true)


func _draw_wisp_telegraph() -> void:
	var ground := Vector2(_foot.x, 2.0)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	DrawUtil.soft_ellipse(self, ground, _shown_radius * 1.4, _shown_radius * 0.42, Color(1.0, 0.78, 0.28, 0.12 + 0.08 * pulse))
	if _wisp_windup <= 0.02:
		return
	var remain := clampf(_wisp_windup / LanternWisp.TELEGRAPH, 0.0, 1.0)
	draw_arc(ground, LanternWisp.BUFF_RADIUS * (0.55 + 0.45 * (1.0 - remain)), 0.0, TAU, 36, Color(1.0, 0.86, 0.34, 0.70), 3.6, true)
	draw_arc(Vector2(0.0, -_shown_height * 0.42), _shown_radius * 1.5, 0.0, TAU, 24, Color(1.0, 0.94, 0.62, 0.80), 3.0, true)


func _draw_front_plate() -> void:
	var plate := Vector2(_foot.x, -_shown_height * 0.42)
	draw_arc(plate, _shown_radius * 0.98, PI * 0.08, PI * 0.92, 18, Color(0.86, 0.90, 0.98, 0.88), 4.2, true)
	draw_arc(plate, _shown_radius * 0.80, PI * 0.14, PI * 0.86, 16, Color(0.95, 0.82, 0.42, 0.62), 2.6, true)
	draw_rect(Rect2(plate.x - _shown_radius * 0.42, plate.y - 10.0, _shown_radius * 0.84, 18.0), Color(0.72, 0.76, 0.86, 0.28), true)


func _draw_broken_ring(center: Vector2, radius: float, color: Color) -> void:
	var slices := 10
	for i in slices:
		if i % 2 == 1:
			continue
		var a0 := TAU * float(i) / float(slices)
		var a1 := TAU * float(i + 1) / float(slices)
		draw_arc(center, radius, a0, a1, 8, color, 3.0, true)
