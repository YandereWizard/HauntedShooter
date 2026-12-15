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
	z_index = 2000

func sync(player: PlayerState, sim: GameSimulation) -> void:
	var step := absf(player.x - _last_x)
	var moving := step > 0.35 and step < 40.0
	_last_x = player.x
	position = Vector2(player.x, sim.config.player_feet_y)
	_height = sim.config.player_height
	var target := sim.current_target(player) if sim.phase == GameSimulation.Phase.COMBAT else null
	var destination := sim.config.walk_center()
	if target != null:
		destination = clampf(target.x, sim.config.walk_x_min, sim.config.walk_x_max)
	var traveling := absf(player.x - destination) > 6.0
	var braced := target != null and absf(player.x - target.x) <= 36.0 and not _attack.is_empty()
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
	if _sprite.texture == null:
		draw_rect(Rect2(-16, -_height, 32, _height), Color("F08A24"), true)
