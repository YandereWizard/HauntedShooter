extends Node2D
class_name EnemyView

var enemy_id: int = -1
var type_id: String = ""
var flash: float = 0.0
var show_priority: bool = false
var show_target: bool = false

var _sprite: Sprite2D
var _walk: Array = []
var _attack: Array = []
var _attack_scale: float = 1.0
var _shown_height: float = 80.0
var _travel: float = 0.0
var _last_pos := Vector2.ZERO
var _has_last := false

func setup(kind: String, art: Dictionary) -> void:
	type_id = kind
	_walk = art.get("walk", [])
	_attack = art.get("attack", [])
	_attack_scale = float(art.get("attack_scale", 1.0))
	_sprite = Sprite2D.new()
	_sprite.centered = true
	add_child(_sprite)

func punch() -> void:
	flash = 0.08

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
	var tex: Texture2D = null
	var striking := enemy.attacking and enemy.swing > 0.02 and not _attack.is_empty()
	if striking:
		var frame := 0
		if _attack.size() > 1:
			frame = int(enemy.swing * 8.0) % _attack.size()
		tex = _attack[frame]
	elif not _walk.is_empty():
		if enemy.attacking:
			tex = _walk[0]
		else:
			var index := int(_travel / 22.0) % _walk.size()
			tex = _walk[index]
	if tex == null:
		_sprite.texture = null
		queue_redraw()
		return
	_sprite.texture = tex
	var reference_h := float(_walk[0].get_height()) if not _walk.is_empty() else float(tex.get_height())
	var fitted := height / reference_h
	if striking:
		fitted *= _attack_scale
	_sprite.scale = Vector2(fitted, fitted)
	_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	_sprite.modulate = Color(2.4, 2.4, 2.4) if flash > 0.0 else Color.WHITE
	queue_redraw()

func _process(delta: float) -> void:
	if flash <= 0.0:
		return
	flash = maxf(flash - delta, 0.0)
	if _sprite != null:
		_sprite.modulate = Color(2.4, 2.4, 2.4) if flash > 0.0 else Color.WHITE

func _draw() -> void:
	var radius := clampf(_shown_height * 0.22, 10.0, 36.0)
	DrawUtil.ellipse(self, Vector2(0.0, 5.0), radius, radius * 0.38, Color(0, 0, 0, 0.35))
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
