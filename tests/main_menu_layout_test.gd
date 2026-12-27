extends SceneTree

## Title-screen layout smoke: every menu action stays on screen, the Play Solo
## CTA is present, and decorative chrome does not eat clicks.
##   godot --headless --path . -s res://tests/main_menu_layout_test.gd

const REQUIRED: Array[String] = [
	"Play Solo",
	"Host Co-op",
	"Join Co-op",
	"Stage Select",
	"Estate Ledger",
	"Weapons",
	"Settings",
	"Quit",
]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	root.size = Vector2i(1920, 1080)
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	if packed == null:
		_fail("main menu scene did not load")
		return
	var menu = packed.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	if menu.has_method("_place_panel"):
		menu.call("_place_panel")
	await process_frame
	var why := _check(menu)
	menu.queue_free()
	if why != "":
		_fail(why)
		return
	print("MAIN MENU LAYOUT PASS")
	quit(0)


func _check(menu: Node) -> String:
	if menu.has_method("controls_block_clicks") and menu.controls_block_clicks():
		return "a full-screen control is eating button clicks"
	var title := _find_label(menu, "HAUNTED SHOOTER")
	if title == null:
		return "hero title HAUNTED SHOOTER is missing"
	if title.get_global_rect().position.y < -2.0:
		return "hero title is clipped above the screen"
	var play: Button = menu.find_button("Play Solo")
	if play == null:
		return "Play Solo button is missing"
	var defender := _find_button_prefix(menu, "Defender")
	if defender == null:
		return "Defender cycle button is missing"
	var rects: Array[Rect2] = []
	for caption in REQUIRED:
		var button: Button = menu.find_button(caption)
		if button == null:
			return "%s button is missing" % caption
		var rect := button.get_global_rect()
		if rect.size.x < 20.0 or rect.size.y < 20.0:
			return "%s has no clickable size" % caption
		if rect.position.x < 0.0 or rect.position.y < 0.0:
			return "%s is off the top or left edge" % caption
		if rect.end.x > 1920.0 + 1.0 or rect.end.y > 1080.0 + 1.0:
			return "%s is off the right or bottom edge" % caption
		for other in rects:
			if rect.intersects(other) and rect != other:
				var overlap := rect.intersection(other)
				if overlap.size.x > 2.0 and overlap.size.y > 2.0:
					return "%s overlaps another title button" % caption
		rects.append(rect)
	var defender_rect := defender.get_global_rect()
	if defender_rect.end.y > 1080.0 + 1.0 or defender_rect.position.y < 0.0:
		return "Defender cycle button is off screen"
	if play.get_global_rect().size.y + 1.0 < defender_rect.size.y:
		return "Play Solo should stay the tallest title action"
	return ""


func _find_label(node: Node, text: String) -> Label:
	if node is Label and (node as Label).text == text:
		return node
	for child in node.get_children():
		var found := _find_label(child, text)
		if found != null:
			return found
	return null


func _find_button_prefix(node: Node, prefix: String) -> Button:
	if node is Button and str((node as Button).text).begins_with(prefix):
		return node
	for child in node.get_children():
		var found := _find_button_prefix(child, prefix)
		if found != null:
			return found
	return null


func _fail(why: String) -> void:
	push_error(why)
	print("MAIN MENU LAYOUT FAIL: ", why)
	quit(1)
