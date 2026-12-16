extends Node2D
class_name PlayerView

var player_id: int = 0
var _sprite: Sprite2D
var _idle: Array = []
var _walk: Array = []
var _attack: Array = []
var _attack_scale: float = 1.0
var _sets: Dictionary = {}
var _weapon_id := ""
var _last_x: float = 0.0
var _height: float = 110.0
var _reloading: bool = false
var _reload_ratio: float = 0.0
var _aim_raise: float = 0.0
var _aim_target := Vector2.ZERO
var _show_aim := false
var _show_reticle := false
var _reticle_radius := 8.0
var _reticle_heat := 0.0
var _muzzle_forward := 0.0
var _muzzle_frac := 0.34
var _coat_mat: ShaderMaterial
var _grey_mat: ShaderMaterial
var _coat_applied := -1
var _active := true
var _show_tags := false
var _tag_name := ""
var _tag_color := Color.WHITE
var _tag_status := ""

const COAT_COLORS: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]
const NAME_SIZE := 12
const STATUS_SIZE := 11

func setup(id: int, art: Dictionary) -> void:
	player_id = id
	_sets["starter_pistol"] = art
	_apply_art(art)
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.z_as_relative = true
	_sprite.z_index = 1
	add_child(_sprite)
	z_as_relative = false
	z_index = 2000 + id


func bind_weapons(sets: Dictionary) -> void:
	for id in sets.keys():
		_sets[str(id)] = sets[id]
	var current := _weapon_id
	_weapon_id = ""
	if current != "":
		_use_weapon(current)


func _use_weapon(weapon_id: String) -> void:
	if weapon_id == _weapon_id and not _idle.is_empty():
		return
	_weapon_id = weapon_id
	var art: Dictionary = _sets.get(weapon_id, {})
	if (art.get("attack", []) as Array).is_empty() and (art.get("idle", []) as Array).is_empty():
		art = _sets.get("starter_pistol", art)
	_apply_art(art)


func _apply_art(art: Dictionary) -> void:
	_idle = art.get("idle", [])
	_walk = art.get("walk", [])
	_attack = art.get("attack", [])
	_attack_scale = float(art.get("attack_scale", 1.0))

func sync(player: PlayerState, sim: GameSimulation) -> void:
	_active = player.active
	_show_tags = sim.players.size() > 1 and player.display_name != ""
	_tag_name = player.display_name
	_tag_color = _readable_coat(COAT_COLORS[posmod(player.coat, COAT_COLORS.size())])
	_tag_status = "" if player.active else "Reconnecting..."
	modulate = Color.WHITE
	if player.active:
		_apply_coat(player.coat)
	else:
		_apply_inactive()
	_use_weapon(player.weapon_id)
	var step := absf(player.x - _last_x)
	var moving := player.active and step > 0.35 and step < 40.0
	_last_x = player.x
	position = Vector2(player.x, sim.config.player_feet_y)
	_height = sim.config.player_height
	var target := sim.current_target(player) if player.active and sim.phase == GameSimulation.Phase.COMBAT else null
	var destination := player.goal_x
	var traveling := player.active and absf(player.x - destination) > 8.0
	_reloading = player.active and player.reload_duration > 0.0 and player.reload_left > 0.0
	if _reloading:
		_reload_ratio = clampf(1.0 - player.reload_left / player.reload_duration, 0.0, 1.0)
	else:
		_reload_ratio = 0.0
	# A reload leans the whole pose around the soles, so the pistol stays in the hand
	# and the boots stay on the deck.
	_show_aim = false
	_show_reticle = false
	_aim_raise = 0.0
	_reticle_heat = 0.0
	if target != null:
		var weapon: WeaponData = sim.weapons.get(player.weapon_id)
		_muzzle_forward = weapon.muzzle_forward if weapon != null else 0.0
		_muzzle_frac = weapon.muzzle_height_frac if weapon != null and weapon.muzzle_height_frac > 0.0 else sim.config.muzzle_height_frac
		_aim_target = sim._body_center(target)
		var degrees := sim.cone_degrees(player, target)
		var reach := sim.muzzle_position(player).distance_to(_aim_target)
		# Wide enough for the SMG's far cone. A 12° cone at the bottom of the
		# hill is a few hundred pixels across, and clipping it hid the misses.
		_reticle_radius = clampf(tan(deg_to_rad(degrees)) * reach, 8.0, 360.0)
		var cap := 1.0
		if weapon != null:
			var totals := Gunfire.accuracy_totals(player, weapon.id, sim.weapon_upgrades)
			cap = maxf(Gunfire.bloom_cap(weapon, float(totals["cap_cut"])), 0.05)
		_reticle_heat = clampf(player.bloom / cap, 0.0, 1.0)
		_show_reticle = player.active and ShotStyle.testing() and OS.get_environment("HAUNTED_CAPTURE") != "tesla"
		if not _reloading:
			var aim_scale := sim.aim_scale_for(player, target, weapon)
			var full := 0.36
			if weapon != null:
				full = 1.0 / maxf(sim.aimed_shots_per_second(player, weapon, target), 0.01)
			var remain := clampf(player.cooldown / full, 0.0, 1.0)
			# The muzzle climbs as the next shot gets close, and the climb is longer
			# when the target is far. Close shots barely lift.
			_aim_raise = (1.0 - aim_scale) * (1.0 - remain)
			_show_aim = _aim_raise > 0.03
	# Far targets sit further down the hill. Tip the pistol toward them as the
	# next shot comes due. Close shots stay in the braced pose.
	_sprite.rotation = -0.18 if _reloading else 0.75 * _aim_raise
	var braced := player.active and target != null and not _reloading and not traveling and not _attack.is_empty()
	var tex: Texture2D = null
	if braced:
		tex = _attack[0]
	elif traveling and not _walk.is_empty():
		var index := int(absf(player.x) / 34.0) % _walk.size()
		tex = _walk[index]
	elif not _idle.is_empty():
		tex = _idle[0]
	elif not _walk.is_empty():
		tex = _walk[0]
	if tex == null:
		queue_redraw()
		return
	_sprite.texture = tex
	var reference_h := float(_walk[0].get_height()) if not _walk.is_empty() else float(tex.get_height())
	var fitted := _height / reference_h
	if braced:
		fitted *= _attack_scale
	_sprite.scale = Vector2(fitted, fitted)
	_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	# Only lift. A downward bob would drop the soles under the bottom rail.
	var bob := -absf(sin(player.x * 0.09)) * 0.8 if moving else 0.0
	_sprite.position = Vector2(0.0, bob)
	queue_redraw()

func _draw() -> void:
	# Contact shadow on the planks behind the boots. The front railing draws later
	# and in front, so the shadow stays on the deck instead of the roof slope.
	var shadow := 0.34 if _active else 0.14
	DrawUtil.ellipse(self, Vector2(0.0, -14.0), _height * 0.12, 3.0, Color(0, 0, 0, shadow))
	if _show_reticle:
		_draw_reticle(_muzzle_local(), _aim_target - position)
	if _reloading and not _show_tags:
		# Solo has no name tag, so the bar keeps its spot just above the hair.
		# The coil's recharge is long enough that the word has to be readable.
		if _weapon_id == "tesla":
			var caption_top := -_height - 36.0
			var bar_top := -_height - 18.0
			# The porch sits against the top of the frame, so a caption drawn
			# above the hair can leave the screen. Drop both until the word fits.
			var screen_top := (get_global_transform_with_canvas() * Vector2(0.0, caption_top)).y
			if screen_top < 3.0:
				var shift := 3.0 - screen_top
				caption_top += shift
				bar_top += shift
			_draw_reload_caption("RECHARGE", caption_top)
			_draw_reload(Rect2(-36.0, bar_top, 72.0, 8.0))
		else:
			_draw_reload(Rect2(-20.0, -_height - 14.0, 40.0, 6.0))
	_draw_tags()
	if _sprite.texture == null:
		draw_rect(Rect2(-16, -_height, 32, _height), Color("F08A24"), true)

func _muzzle_local() -> Vector2:
	return Vector2(38.0 + _muzzle_forward, -_height * _muzzle_frac)


func _draw_reticle(muzzle: Vector2, aim: Vector2) -> void:
	var delta := aim - muzzle
	var dist := delta.length()
	if dist < 12.0:
		return
	var forward := delta / dist
	var side := Vector2(-forward.y, forward.x)
	var radius := _reticle_radius
	var ink := Color(0.98, 0.9, 0.58).lerp(Color(1.0, 0.38, 0.16), _reticle_heat)
	ink.a = 0.92
	var shade := Color(0.08, 0.04, 0.05, 0.78)
	var left := aim + side * radius
	var right := aim - side * radius
	draw_line(muzzle, left, shade, 5.0, true)
	draw_line(muzzle, right, shade, 5.0, true)
	draw_line(muzzle, left, Color(ink, 0.72), 2.2, true)
	draw_line(muzzle, right, Color(ink, 0.72), 2.2, true)
	draw_arc(aim, radius, 0.0, TAU, 40, shade, 6.0, true)
	draw_arc(aim, radius, 0.0, TAU, 40, ink, 2.6, true)
	draw_circle(aim, 2.4, ink)


func _draw_reload_caption(text: String, top: float) -> void:
	var font := ThemeDB.fallback_font
	var size := 16
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var baseline := top + font.get_ascent(size)
	_draw_outlined(font, Vector2(-width * 0.5, baseline), text, size, Color("D6F4FF"))


func _draw_reload(bar: Rect2) -> void:
	draw_rect(bar, Color(0.12, 0.08, 0.06, 0.9), true)
	var fill := bar
	fill.size.x = bar.size.x * _reload_ratio
	var ink := Color("7EE0FF") if _weapon_id == "tesla" else Color("F0D48A")
	draw_rect(fill, ink, true)
	draw_rect(bar, Color("E7D3A1"), false, 1.0)

func _draw_tags() -> void:
	if not _show_tags or _tag_name == "":
		return
	var font := ThemeDB.fallback_font
	var name_w := font.get_string_size(_tag_name, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var status := _tag_status
	var status_w := 0.0
	if status != "":
		status_w = font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, STATUS_SIZE).x
		if name_w + 8.0 + status_w > 124.0:
			status = "DC"
			status_w = font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, STATUS_SIZE).x
	var bar_w := 40.0 if _reloading else 0.0
	var gaps := (8.0 if status != "" else 0.0) + (8.0 if bar_w > 0.0 else 0.0)
	var left := -(name_w + gaps + status_w + bar_w) * 0.5
	# Glyphs sit in the sky between the HUD and the first opaque hair pixels.
	var text_h := font.get_height(NAME_SIZE)
	var top := -_height - text_h + 1.0
	var baseline := top + font.get_ascent(NAME_SIZE)
	_draw_outlined(font, Vector2(left, baseline), _tag_name, NAME_SIZE, _tag_color)
	var cursor := left + name_w
	if status != "":
		cursor += 8.0
		var s_ascent := font.get_ascent(STATUS_SIZE)
		var s_h := s_ascent + font.get_descent(STATUS_SIZE)
		var s_baseline := top + (text_h - s_h) * 0.5 + s_ascent
		var pill := Rect2(cursor - 4.0, top + (text_h - s_h) * 0.5, status_w + 8.0, s_h)
		draw_rect(pill, Color(0.06, 0.05, 0.09, 0.82), true)
		draw_string(font, Vector2(cursor, s_baseline), status, HORIZONTAL_ALIGNMENT_LEFT, -1, STATUS_SIZE, Color(0.93, 0.94, 0.96))
		cursor += status_w
	if bar_w > 0.0:
		cursor += 8.0
		_draw_reload(Rect2(cursor, top + (text_h - 6.0) * 0.5, bar_w, 6.0))

func _readable_coat(color: Color) -> Color:
	# Deep blue and purple sit too close to the night sky. Keep the hue and lift it.
	if color.get_luminance() >= 0.34:
		return color
	return color.lerp(Color(0.93, 0.95, 0.99), 0.45)

func _draw_outlined(font: Font, pos: Vector2, text: String, size: int, color: Color) -> void:
	var ink := Color(0.05, 0.03, 0.07, 0.92)
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, pos + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _apply_inactive() -> void:
	if _coat_applied == -2:
		return
	_coat_applied = -2
	if _grey_mat == null:
		_grey_mat = ShaderMaterial.new()
		_grey_mat.shader = preload("res://shaders/inactive.gdshader")
		_grey_mat.set_shader_parameter("fade", 0.55)
	_sprite.material = _grey_mat

func _apply_coat(index: int) -> void:
	var coat := posmod(index, 4)
	if coat == _coat_applied:
		return
	_coat_applied = coat
	if coat == 0:
		_sprite.material = null
		return
	if _coat_mat == null:
		_coat_mat = ShaderMaterial.new()
		_coat_mat.shader = preload("res://shaders/coat.gdshader")
	_coat_mat.set_shader_parameter("target", COAT_COLORS[coat])
	_coat_mat.set_shader_parameter("amount", 1.0)
	_sprite.material = _coat_mat
