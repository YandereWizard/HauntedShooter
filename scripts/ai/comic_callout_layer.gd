extends Node2D
class_name ComicCalloutLayer

## World-space host for teammate speech bubbles. Polls the sim so battlefield
## wiring stays to a single sync call.

const BUBBLE_SCENE := preload("res://scenes/ai/comic_callout_bubble.tscn")
const HEAD_LIFT := 18.0

var director := ComicCalloutDirector.new()

var _bubbles: Dictionary = {}


func sync(sim: GameSimulation, delta: float) -> void:
	if sim == null:
		return
	var lines := director.tick(sim, delta)
	for line in lines:
		_spawn(sim, int(line.get("player_id", 0)), str(line.get("text", "")))
	_follow(sim)
	_prune()


func live_bubbles() -> int:
	return _bubbles.size()


func _spawn(sim: GameSimulation, player_id: int, text: String) -> void:
	if text == "":
		return
	var player := sim.player_by_id(player_id)
	if player == null:
		director.notify_hidden()
		return
	if _bubbles.has(player_id):
		var old: ComicCalloutBubble = _bubbles[player_id]
		if is_instance_valid(old):
			old.queue_free()
		_bubbles.erase(player_id)
		director.notify_hidden()
	var bubble: ComicCalloutBubble = BUBBLE_SCENE.instantiate()
	add_child(bubble)
	var coat := Color("F08A24")
	if player.coat >= 0 and player.coat < PlayerView.COAT_COLORS.size():
		coat = PlayerView.COAT_COLORS[player.coat]
	bubble.show_line(text, coat)
	bubble.follow(_anchor(sim, player))
	bubble.finished.connect(_on_bubble_finished.bind(player_id))
	_bubbles[player_id] = bubble


func _follow(sim: GameSimulation) -> void:
	for player_id in _bubbles.keys():
		var bubble: ComicCalloutBubble = _bubbles[player_id]
		if not is_instance_valid(bubble):
			continue
		var player := sim.player_by_id(int(player_id))
		if player == null:
			continue
		bubble.follow(_anchor(sim, player))


func _anchor(sim: GameSimulation, player: PlayerState) -> Vector2:
	# Roof defenders sit against the top of the 1080p frame. The cream body
	# draws about 64px above this anchor, so keep the tail low enough that
	# the whole bubble stays inside the picture.
	var y := sim.config.player_feet_y - sim.config.player_height - HEAD_LIFT
	y = maxf(y, 108.0)
	return Vector2(player.x, y)


func _prune() -> void:
	var stale: Array = []
	for player_id in _bubbles.keys():
		var bubble: ComicCalloutBubble = _bubbles[player_id]
		if not is_instance_valid(bubble):
			stale.append(player_id)
	for player_id in stale:
		_bubbles.erase(player_id)


func _on_bubble_finished(player_id: int) -> void:
	if _bubbles.has(player_id):
		_bubbles.erase(player_id)
	director.notify_hidden()
