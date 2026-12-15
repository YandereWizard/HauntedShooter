extends Node2D
class_name PlayerView

var player_id: int = 0
var _sprite: Sprite2D
var _idle: Array = []
var _walk: Array = []
var _attack: Array = []
var _attack_scale: float = 1.0
var _last_x: float = 0.0
var _height: float = 110.0
var _reloading: bool = false
var _reload_ratio: float = 0.0
var _coat_mat: ShaderMaterial
var _coat_applied := -1

const COAT_COLORS: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]

func setup(id: int, art: Dictionary) -> void:
	player_id = id
	_idle = art.get("idle", [])
	_walk = art.get("walk", [])
	_attack = art.get("attack", [])
	_attack_scale = float(art.get("attack_scale", 1.0))
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.z_as_relative = true
	_sprite.z_index = 1
	add_child(_sprite)
	z_as_relative = false
	z_index = 2000 + id

func sync(player: PlayerState, sim: GameSimulation) -> void:
	if player.active:
		modulate = Color.WHITE
		_apply_coat(player.coat)
	else:
		modulate = Color(0.38, 0.38, 0.4)
		if _coat_applied != -2:
			_sprite.material = null
			_coat_applied = -2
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
	_sprite.rotation = -0.18 if _reloading else 0.0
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
	DrawUtil.ellipse(self, Vector2(0.0, -14.0), _height * 0.12, 3.0, Color(0, 0, 0, 0.34))
	if _reloading:
		# Just above the hair: below the HUD and well clear of the railing.
		var bar := Rect2(-20.0, -_height - 14.0, 40.0, 6.0)
		draw_rect(bar, Color(0.12, 0.08, 0.06, 0.9), true)
		var fill := bar
		fill.size.x = bar.size.x * _reload_ratio
		draw_rect(fill, Color("F0D48A"), true)
		draw_rect(bar, Color("E7D3A1"), false, 1.0)
	if _sprite.texture == null:
		draw_rect(Rect2(-16, -_height, 32, _height), Color("F08A24"), true)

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
