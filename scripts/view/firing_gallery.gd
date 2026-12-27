extends Node2D

## Fast weapon range. F4 from the title or a match opens this scene.
## Esc returns to the title. The hill simulation still owns shots and reloads.

const STEP := 1.0 / 60.0
const DUMMIES := [
	{"id": 1, "type": "regular_zombie", "label": "Scarecrow", "x": 820.0, "y": 640.0, "hp": 240.0},
	{"id": 2, "type": "rindwalker", "label": "Pumpkin", "x": 960.0, "y": 730.0, "hp": 280.0},
	{"id": 3, "type": "heavy_zombie", "label": "Armored", "x": 1100.0, "y": 820.0, "hp": 360.0},
]
const SHORT := {
	"starter_pistol": "Pistol",
	"rifle": "Rifle",
	"smg": "SMG",
	"shotgun": "Shotgun",
	"revolver": "Revolver",
	"blunderbuss": "Blunderbuss",
	"crossbow": "Crossbow",
	"censer": "Censer",
	"pumpkin": "Pumpkin",
	"tesla": "Tesla",
	"organ": "Organ",
	"chandelier": "Chandelier",
	"phonograph": "Phonograph",
	"toaster": "Toaster",
	"cuckoo": "Cuckoo",
	"vacuum": "Vacuum",
}

var field: Node2D
var sim: GameSimulation
var _ui: CanvasLayer
var _stats: Label
var _weapon_label: Label
var _index := 0
var _ids: Array[String] = []
var _accum := 0.0
var _window := 0.0
var _damage_mark := 0.0
var _shots_mark := 0
var _crit_mark := 0
var last_dps := 0.0
var last_crits := 0
var last_reload := 0.0
var fired := false
var _dummy_labels: Array[Label] = []


func _ready() -> void:
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	field = packed.instantiate()
	add_child(field)
	await get_tree().process_frame
	await get_tree().process_frame
	sim = field.sim
	if sim == null:
		push_error("firing gallery could not start the hill")
		return
	_ids = MetaProgression.WEAPON_ORDER.duplicate()
	if sim.players.size() > 0 and sim.phase == GameSimulation.Phase.PICK:
		sim.command_pick(sim.players[0].id, "flask")
		sim.command_pick_ready(sim.players[0].id)
	_boot_range()
	if field != null and field.get("_hud") != null:
		field._hud.visible = false
	_build_ui()
	_equip(_ids[0])


func _boot_range() -> void:
	sim.sandbox_unlock_all = true
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 999.0
	sim.pending_level_ups = 0
	sim.wave_index = 20
	sim.enemies.clear()
	if sim.players.is_empty():
		return
	var player: PlayerState = sim.players[0]
	player.owned_weapons = _ids.duplicate()
	player.coins = 999
	_spawn_dummies()


func _spawn_dummies() -> void:
	for row in DUMMIES:
		var existing := sim.enemy_by_id(int(row["id"]))
		if existing != null and existing.hp > 0.0:
			existing.stun_left = 8.0
			existing.attacking = false
			continue
		if existing != null:
			sim.enemies.erase(existing)
		var foe := EnemyState.new()
		foe.id = int(row["id"])
		foe.type_id = str(row["type"])
		foe.x = float(row["x"])
		foe.y = float(row["y"])
		foe.slot_x = foe.x
		foe.hp = float(row["hp"])
		foe.stun_left = 8.0
		sim.enemies.append(foe)
		sim.next_enemy_id = maxi(sim.next_enemy_id, foe.id + 1)


func _equip(weapon_id: String) -> void:
	if sim == null or sim.players.is_empty():
		return
	var player: PlayerState = sim.players[0]
	if not player.owned_weapons.has(weapon_id):
		player.owned_weapons.append(weapon_id)
	player.take_gun(weapon_id)
	var weapon: WeaponData = sim.weapons.get(weapon_id)
	if weapon != null:
		player.ammo = sim._magazine_size(player, weapon)
		player.ammo_by_gun[weapon_id] = player.ammo
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.swap_left = 0.0
	_index = maxi(_ids.find(weapon_id), 0)
	_damage_mark = player.stat_damage
	_shots_mark = player.stat_shots
	_crit_mark = player.stat_crits
	_window = 0.0
	if _weapon_label != null:
		_weapon_label.text = weapon.display_name if weapon != null else weapon_id


func cycle(step: int) -> void:
	if _ids.is_empty():
		return
	_index = (_index + step + _ids.size()) % _ids.size()
	_equip(_ids[_index])


func fire_once() -> void:
	if sim == null:
		return
	_spawn_dummies()
	sim.tick(STEP)
	fired = true
	if field != null and field.has_method("_apply_events"):
		field._apply_events(sim.consume_events(), false)


func _process(delta: float) -> void:
	if sim == null:
		return
	_spawn_dummies()
	if sim.phase != GameSimulation.Phase.COMBAT:
		sim.phase = GameSimulation.Phase.COMBAT
		sim.spawn_queue.clear()
		sim.spawn_timer = 999.0
	if sim.players.size() > 0 and sim.players[0].stat_shots > 0:
		fired = true
	_refresh_stats(delta)
	_place_dummy_labels()


func _refresh_stats(delta: float) -> void:
	if sim == null or sim.players.is_empty() or _stats == null:
		return
	var player: PlayerState = sim.players[0]
	_window += delta
	var dealt := player.stat_damage - _damage_mark
	last_dps = dealt / maxf(_window, 0.001)
	last_crits = player.stat_crits - _crit_mark
	last_reload = player.reload_left
	var weapon: WeaponData = sim.weapons.get(player.weapon_id)
	var mag := sim._magazine_size(player, weapon) if weapon != null else 0
	_stats.text = "DPS %.1f    Crits %d    Reload %.2fs    Ammo %d/%d    Shots %d" % [
		last_dps, last_crits, last_reload, player.ammo, mag, player.stat_shots - _shots_mark,
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_Q or key.keycode == KEY_LEFT:
			cycle(-1)
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_E or key.keycode == KEY_RIGHT:
			cycle(1)
			get_viewport().set_input_as_handled()
			return
		if key.keycode >= KEY_1 and key.keycode <= KEY_9:
			var slot := int(key.keycode - KEY_1)
			if slot < _ids.size():
				_equip(_ids[slot])
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	var panel := ColorRect.new()
	panel.color = Color(0.06, 0.05, 0.08, 0.82)
	panel.position = Vector2(24, 16)
	panel.size = Vector2(620, 118)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var title := Label.new()
	title.text = "Firing Gallery  ·  Q/E swap  ·  Esc title"
	title.position = Vector2(40, 24)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("F5B951"))
	root.add_child(title)
	_weapon_label = Label.new()
	_weapon_label.position = Vector2(40, 58)
	_weapon_label.add_theme_font_size_override("font_size", 22)
	_weapon_label.add_theme_color_override("font_color", Color("F4E6C4"))
	root.add_child(_weapon_label)
	_stats = Label.new()
	_stats.position = Vector2(40, 90)
	_stats.add_theme_font_size_override("font_size", 20)
	_stats.add_theme_color_override("font_color", Color("D6F4FF"))
	root.add_child(_stats)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(24, 980)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)
	for id in _ids:
		var button := Button.new()
		button.text = str(SHORT.get(id, id))
		button.custom_minimum_size = Vector2(220, 36)
		var picked := id
		button.pressed.connect(func() -> void:
			_equip(picked)
		)
		grid.add_child(button)
	_dummy_labels.clear()
	for row in DUMMIES:
		var tag := Label.new()
		tag.text = str(row["label"])
		tag.add_theme_font_size_override("font_size", 16)
		tag.add_theme_color_override("font_color", Color("F4E6C4"))
		root.add_child(tag)
		_dummy_labels.append(tag)
	_place_dummy_labels()


func _place_dummy_labels() -> void:
	for i in _dummy_labels.size():
		if i >= DUMMIES.size():
			return
		var row: Dictionary = DUMMIES[i]
		var at := Vector2(float(row["x"]) - 36.0, float(row["y"]) - 78.0)
		if sim != null:
			var foe := sim.enemy_by_id(int(row["id"]))
			if foe != null:
				at = Vector2(foe.x - 36.0, foe.y - sim.body_height_of(foe) - 18.0)
		_dummy_labels[i].position = at
