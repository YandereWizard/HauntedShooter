extends Node2D
class_name PlayerView

## Fired once when a defender's reload crosses the shared mag-in mark.
signal mag_seated(player_id: int)

var player_id: int = 0
var _sprite: Sprite2D
var _hands: Sprite2D
var _rig: Node2D
var _guns: Array[Sprite2D] = []
var _mags: Array[Sprite2D] = []
var _flash: Sprite2D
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
var _reload_seen := -1.0
var _aim_raise: float = 0.0
var _aim_target := Vector2.ZERO
var _show_aim := false
var _show_reticle := false
var _reticle_radius := 8.0
var _reticle_heat := 0.0
var _muzzle_forward := 0.0
var _muzzle_frac := 0.34
var _grey_mat: ShaderMaterial
var _coat_applied := -1
var _active := true
var _show_tags := false
var _tag_name := ""
var _tag_color := Color.WHITE
var _tag_status := ""
var _spectral := false
var _skin: DefenderSkin
var _skin_choice := -1
var _catalog: DefenderCatalog
var _anim: Dictionary = {}
var _gun_defs: Dictionary = {}
var _frame := -1
var _survivor: SurvivorRig
var _goth: GothRig
## True while the pistol rig is aiming at a body. The bullet draw reads this.
var _goth_aiming := false
## Local cosmetic. The battlefield sets this for the local defender only.
var play_survivor := false
## Capture poses. aim_override is degrees; NAN means aim from the target.
var aim_override := NAN
var pose_override := ""
var walk_frame := -1
var _face := 1.0

static var _shared_anim: Dictionary = {}
static var _shared_guns: Dictionary = {}

const COAT_COLORS: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]
const NAME_SIZE := 12
const STATUS_SIZE := 11
const GOTH_SCENE := preload("res://assets/art/characters/goth/goth_rig.tscn")
const AGNES_SCENE := preload("res://assets/art/characters/agnes/agnes_rig.tscn")
const BARNABY_SCENE := preload("res://assets/art/characters/barnaby/barnaby_rig.tscn")

func setup(id: int, art: Dictionary) -> void:
	player_id = id
	_sets["starter_pistol"] = art
	_apply_art(art)
	_load_shared()
	_rig = Node2D.new()
	_rig.z_as_relative = true
	add_child(_rig)
	_sprite = _make_layer(1)
	_hands = _make_layer(5)
	_flash = _make_layer(6)
	_flash.visible = false
	for slot in 2:
		_guns.append(_make_layer(2))
		_mags.append(_make_layer(3))
	z_as_relative = false
	z_index = 2000 + id


func _make_layer(order: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = order == 1 or order == 4
	sprite.z_as_relative = true
	sprite.z_index = order
	_rig.add_child(sprite)
	return sprite


func _load_shared() -> void:
	if _shared_anim.is_empty():
		var anim_text := FileAccess.get_file_as_string("res://assets/data/defender_anims.json")
		var parsed = JSON.parse_string(anim_text)
		if parsed is Dictionary:
			_shared_anim = parsed
		var gun_text := FileAccess.get_file_as_string("res://assets/data/defender_weapons.json")
		var guns = JSON.parse_string(gun_text)
		if guns is Dictionary:
			_shared_guns = guns
	_anim = _shared_anim
	_gun_defs = _shared_guns
	if _catalog == null:
		_catalog = load("res://assets/data/defender_catalog.tres") as DefenderCatalog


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

## Title-screen idle. Reuses the match posing path without a live simulation.
func pose_idle_at(skin_index: int, coat: int, feet: Vector2, body_height: float) -> void:
	_active = true
	_spectral = false
	_show_tags = false
	_tag_name = ""
	_tag_status = ""
	modulate = Color.WHITE
	if skin_index != _skin_choice:
		_skin_choice = skin_index
		_coat_applied = -1
	_apply_coat(coat)
	_use_weapon("starter_pistol")
	_last_x = feet.x
	position = feet
	_height = body_height
	_reloading = false
	_reload_ratio = 0.0
	_reload_seen = -1.0
	_show_aim = false
	_show_reticle = false
	_aim_raise = 0.0
	_reticle_heat = 0.0
	var player := PlayerState.new()
	player.id = player_id
	player.x = feet.x
	player.goal_x = feet.x
	player.skin = skin_index
	player.coat = coat
	player.weapon_id = "starter_pistol"
	player.active = true
	if _sheet_body():
		_hide_goth()
		if _survivor != null:
			_survivor.visible = false
		_rig.visible = true
		if not _pose_sheet(player, false, false, 0.0, false):
			_pose_legacy(false, false, false)
	elif _uses_goth_rig():
		if _survivor != null:
			_survivor.visible = false
		_rig.visible = false
		_pose_goth(player, null, false, 0.0, 0.0, feet.x, false)
	else:
		_hide_goth()
		if _survivor != null:
			_survivor.visible = false
		_rig.visible = true
		if not _pose_sheet(player, false, false, 0.0, false):
			_pose_legacy(false, false, false)
	queue_redraw()


func sync(player: PlayerState, sim: GameSimulation) -> void:
	_active = player.active
	_spectral = AbilityRules.spectral_on(player)
	_show_tags = sim.players.size() > 1 and player.display_name != ""
	_tag_name = player.display_name
	_tag_color = _readable_coat(COAT_COLORS[posmod(player.coat, COAT_COLORS.size())])
	_tag_status = "" if player.active else "Reconnecting..."
	modulate = Color.WHITE
	if player.active:
		if player.skin != _skin_choice:
			_skin_choice = player.skin
			_coat_applied = -1
		_apply_coat(player.coat)
	else:
		_apply_inactive()
	_use_weapon(player.weapon_id)
	var prev_x := _last_x
	var step := absf(player.x - prev_x)
	var moving := player.active and step > 0.35 and step < 40.0
	_last_x = player.x
	position = Vector2(player.x, sim.config.player_feet_y)
	_height = sim.config.player_height
	var target := sim.current_target(player) if player.active and sim.phase == GameSimulation.Phase.COMBAT else null
	var shot_remain := 0.0
	var shot_interval := 0.0
	var destination := player.goal_x
	var traveling := player.active and absf(player.x - destination) > 8.0
	_reloading = player.active and player.reload_duration > 0.0 and player.reload_left > 0.0
	if _reloading:
		_reload_ratio = clampf(1.0 - player.reload_left / player.reload_duration, 0.0, 1.0)
		_cue_mag()
	else:
		_reload_ratio = 0.0
		_reload_seen = -1.0
	# Feet stay on the deck. The sheet's aim pose carries the gun angle.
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
		# Wide enough for the shotgun's far fan. A 16° cone at the bottom of the
		# hill is several hundred pixels across, and clipping it hid the misses.
		_reticle_radius = clampf(tan(deg_to_rad(degrees)) * reach, 8.0, 640.0)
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
			shot_remain = clampf(player.cooldown / full, 0.0, 1.0)
			shot_interval = full
			# Kept so the reticle heat still tracks a shot that is about to fire.
			_aim_raise = (1.0 - aim_scale) * (1.0 - shot_remain)
			_show_aim = _aim_raise > 0.03
	if _sheet_body():
		_hide_goth()
		if _survivor != null:
			_survivor.visible = false
		_rig.visible = true
		if not _pose_sheet(player, traveling, target != null, shot_remain, moving):
			_pose_legacy(traveling, target != null, moving)
	elif _survivor_on() and not _modular_rig():
		_hide_goth()
		_pose_survivor(player, target, traveling, shot_remain, prev_x, moving)
	elif _uses_goth_rig():
		if _survivor != null:
			_survivor.visible = false
		_rig.visible = false
		_pose_goth(player, target, traveling, shot_remain, shot_interval, prev_x, moving)
	else:
		_hide_goth()
		if _survivor != null:
			_survivor.visible = false
		_rig.visible = true
		if not _pose_sheet(player, traveling, target != null, shot_remain, moving):
			_pose_legacy(traveling, target != null, moving)
	queue_redraw()


func _cue_mag() -> void:
	var mark := 0.62
	var clip: Dictionary = _anim.get("clips", {}).get("reload", {})
	if clip.has("mag_in_mark"):
		mark = float(clip["mag_in_mark"])
	var prev := _reload_seen
	_reload_seen = _reload_ratio
	# A catch-up that jumps across the mark is not a live reload beat.
	if prev >= 0.0 and prev < mark and _reload_ratio >= mark and _reload_ratio - prev < 0.4:
		mag_seated.emit(player_id)


func _pose_sheet(player: PlayerState, traveling: bool, has_target: bool, remain: float, moving: bool) -> bool:
	if _skin == null or _skin.sheet == null or _anim.is_empty():
		return false
	# Crouch sheets cover idle, aim, fire, and reload. A step with no target
	# still plays the skin's walk cycle.
	var kind := _hold_kind(player, traveling, has_target, remain)
	# Sheet-body defenders keep their own idle, aim, fire, and reload frames.
	if not _sheet_body() and kind != "walk" and _pose_hold(kind, moving, player):
		return true
	var cell: Array = _anim.get("cell", [])
	var frames: Array = _anim.get("frames", [])
	if cell.size() < 2 or frames.is_empty():
		return false
	var cell_w := float(cell[0])
	var cell_h := float(cell[1])
	var index := _clip_frame(player, traveling, has_target, remain)
	index = clampi(index, 0, frames.size() - 1)
	var rect := Rect2(index * cell_w, 0.0, cell_w, cell_h)
	_sprite.texture = _skin.sheet
	_sprite.region_enabled = true
	_sprite.region_rect = rect
	_sprite.centered = true
	_sprite.offset = Vector2(0.0, -cell_h * 0.5)
	_hide_hold_flash()
	_hands.texture = _skin.sheet
	_hands.region_enabled = true
	_hands.region_rect = Rect2(index * cell_w, cell_h, cell_w, cell_h)
	_hands.centered = true
	_hands.offset = _sprite.offset
	_hands.visible = true
	var fitted := _height / cell_h
	var bob := -absf(sin(player.x * 0.09)) * 0.8 if moving else 0.0
	_rig.scale = Vector2(fitted, fitted)
	_rig.position = Vector2(0.0, bob)
	_rig.rotation = 0.0
	_place_guns(frames[index], cell_w, cell_h)
	_frame = index
	return true


func _hold_kind(player: PlayerState, traveling: bool, has_target: bool, remain: float) -> String:
	if _reloading:
		return "reload"
	# Hold-sheet skins (the goth girl) have no walk-and-aim. A target plants
	# the crouch sheet even while the feet are still closing. The groundskeeper
	# does not use this branch while he is moving; his rig walks upright and
	# aims the arms from _pose_survivor.
	if has_target and player.active:
		var above := float(_anim.get("clips", {}).get("shoot", {}).get("above", 0.72))
		if remain > above:
			return "fire"
		return "aim"
	if traveling:
		return "walk"
	return "idle"


func _pose_hold(kind: String, moving: bool, player: PlayerState) -> bool:
	var hold := HoldBank.hold_id(_weapon_id)
	var tex := HoldBank.pose_texture(hold)
	var gun := HoldBank.gun_spec(_weapon_id)
	if tex == null or gun.is_empty():
		return false
	var cell := HoldBank.cell()
	var index := HoldBank.clip_index(kind)
	var rect := Rect2(index * cell.x, 0.0, cell.x, cell.y)
	var feet_y := float(HoldBank.doc().get("feet_y", cell.y))
	var stand_top := float(HoldBank.doc().get("stand_top", 0.0))
	var body := maxf(feet_y - stand_top, 1.0)
	var anchor := HoldBank.anchor_x(hold, index)
	var shift := Vector2(cell.x * 0.5 - anchor, cell.y * 0.5 - feet_y)
	_sprite.texture = tex
	_sprite.region_enabled = true
	_sprite.region_rect = rect
	_sprite.centered = true
	_sprite.offset = shift
	var overlay := HoldBank.overlay_texture(hold)
	_hands.texture = overlay if overlay != null else tex
	_hands.region_enabled = true
	_hands.region_rect = rect
	_hands.centered = true
	_hands.offset = shift
	_hands.visible = overlay != null
	_hands.rotation = 0.0
	_hands.position = Vector2.ZERO
	for slot in 2:
		_guns[slot].visible = false
		_mags[slot].visible = false
	_place_hold_gun(hold, index, anchor, feet_y, kind)
	var fitted := _height / body
	var bob := 0.0
	if kind == "idle" and moving:
		bob = -absf(sin(player.x * 0.09)) * 0.8
	_rig.scale = Vector2(fitted, fitted)
	_rig.position = Vector2(0.0, bob)
	_rig.rotation = 0.0
	_frame = index
	return true


func _place_hold_gun(hold: String, index: int, anchor: float, feet_y: float, kind: String) -> void:
	var spec := HoldBank.gun_spec(_weapon_id)
	var pose := HoldBank.frame_pose(hold, index)
	var sheet := HoldBank.gun_texture_for(_weapon_id)
	if spec.is_empty() or pose.is_empty() or sheet == null:
		_hide_hold_flash()
		return
	var cell := HoldBank.gun_cell()
	var origin: Array = spec.get("origin", [0, 0])
	var posed := _wacky_pose_sheet(kind)
	if not posed.is_empty():
		sheet = posed["sheet"]
		origin = posed["origin"]
	var grip := Vector2(float(spec["grip"][0]), float(spec["grip"][1]))
	var muzzle := Vector2(float(spec["muzzle"][0]), float(spec["muzzle"][1]))
	var aim: Array = pose.get("grip", [0, 0])
	var angle := deg_to_rad(float(pose.get("angle", 0.0)))
	var at := Vector2(float(aim[0]) - anchor, float(aim[1]) - feet_y)
	if _weapon_id == "crossbow" and index > 0:
		# The bolt sits above the grip, so the SMG angle leaves it cocked up
		# across her body. Match the rifle's aim and keep the butt on the shoulder.
		var fitted := _crossbow_on_rifle_aim(angle, grip, muzzle, at, spec)
		angle = fitted.x
		at = Vector2(fitted.y, fitted.z)
	elif _weapon_id == "censer":
		# The chain has to stay in the fist. A kick pulls it off the hand, and the
		# crouch thrust at the authored angle drops the bowl behind the rail.
		if kind == "fire":
			angle = deg_to_rad(4.0)
	elif _weapon_id == "chandelier" and kind == "fire" and posed.is_empty():
		# Brass head pitches up 14 degrees on the shot, then the hold snaps back.
		angle -= deg_to_rad(14.0)
	var gun_scale := float(spec.get("scale", 1.0))
	var barrel := (muzzle - grip).rotated(angle) * gun_scale
	var kick := HoldBank.recoil_px(kind) * WeaponJuice.recoil_scale(_weapon_id)
	if kick > 0.0 and barrel.length_squared() > 1.0:
		at -= barrel.normalized() * kick
	var gun := _guns[0]
	gun.texture = sheet
	gun.region_enabled = true
	gun.region_rect = Rect2(float(origin[0]), float(origin[1]), cell.x, cell.y)
	gun.centered = false
	gun.offset = -grip
	gun.position = at
	gun.rotation = angle
	gun.visible = true
	if _weapon_id == "phonograph" and kind == "fire" and posed.is_empty():
		gun.scale = Vector2(gun_scale * 1.12, gun_scale * 0.92)
	elif _weapon_id == "toaster" and kind == "fire":
		gun.scale = Vector2(gun_scale, gun_scale)
		gun.modulate = Color(1.15, 0.82, 0.62)
	else:
		gun.scale = Vector2(gun_scale, gun_scale)
		gun.modulate = Color.WHITE
	var flash_tex := HoldBank.flash_texture()
	var custom_flash := false
	if kind == "fire" and (_weapon_id == "chandelier" or _weapon_id == "phonograph" or _weapon_id == "toaster" or _weapon_id == "cuckoo" or _weapon_id == "vacuum"):
		var custom := load("res://assets/art/fx/flash_%s.png" % _weapon_id) as Texture2D
		if custom != null:
			flash_tex = custom
			custom_flash = true
	var flash := HoldBank.flash_spec()
	if kind != "fire" or flash_tex == null or flash.is_empty() or _flash == null:
		_hide_hold_flash()
		return
	var attach: Array = flash.get("origin", [0, 0])
	if custom_flash:
		attach = [36.0, 128.0]
	var flash_cell := float(flash.get("cell", 256))
	var frames := maxi(int(flash.get("frames", 1)), 1)
	if flash_tex != null and flash_tex.get_width() <= 256:
		flash_cell = float(flash_tex.get_width())
		frames = 1
	var frame := int(Time.get_ticks_msec() / 45) % frames
	var muzzle_at := at + barrel
	_flash.texture = flash_tex
	_flash.region_enabled = true
	_flash.region_rect = Rect2(frame * flash_cell, 0.0, flash_cell, flash_cell)
	_flash.centered = false
	_flash.offset = -Vector2(float(attach[0]), float(attach[1]))
	_flash.position = muzzle_at
	_flash.rotation = angle
	if _weapon_id == "chandelier" or _weapon_id == "phonograph" or _weapon_id == "toaster" or _weapon_id == "cuckoo" or _weapon_id == "vacuum":
		_flash.scale = Vector2(gun_scale, gun_scale)
	else:
		_flash.scale = Vector2.ONE
	_flash.visible = true


func _wacky_pose_sheet(kind: String) -> Dictionary:
	if kind != "fire" and kind != "reload":
		return {}
	var col := -1
	if _weapon_id == "chandelier":
		col = 0
	elif _weapon_id == "phonograph":
		col = 1
	elif _weapon_id == "toaster":
		col = 2
	elif _weapon_id == "cuckoo":
		col = 3
	elif _weapon_id == "vacuum":
		col = 4
	if col < 0:
		return {}
	var sheet := load("res://assets/art/characters/holds/wacky_poses.png") as Texture2D
	if sheet == null:
		return {}
	var row := 0 if kind == "fire" else 1
	return {"sheet": sheet, "origin": [col * 512, row * 256]}


func _crossbow_on_rifle_aim(pose_angle: float, grip: Vector2, muzzle: Vector2, hand: Vector2, spec: Dictionary) -> Vector3:
	var rifle := HoldBank.gun_spec("rifle")
	if rifle.is_empty() or not spec.has("butt") or not rifle.has("butt"):
		return Vector3(pose_angle, hand.x, hand.y)
	var rifle_grip := Vector2(float(rifle["grip"][0]), float(rifle["grip"][1]))
	var rifle_muzzle := Vector2(float(rifle["muzzle"][0]), float(rifle["muzzle"][1]))
	var rifle_butt := Vector2(float(rifle["butt"][0]), float(rifle["butt"][1]))
	var butt := Vector2(float(spec["butt"][0]), float(spec["butt"][1]))
	var aim := (rifle_muzzle - rifle_grip).angle() + pose_angle
	var rotation := aim - (muzzle - grip).angle()
	var shoulder := (rifle_butt - rifle_grip).rotated(pose_angle)
	var placed := hand + shoulder - (butt - grip).rotated(rotation)
	return Vector3(rotation, placed.x, placed.y)


func _hide_hold_flash() -> void:
	if _flash != null:
		_flash.visible = false
		_flash.scale = Vector2.ONE


func _clip_frame(player: PlayerState, traveling: bool, has_target: bool, remain: float) -> int:
	var clips: Dictionary = _anim.get("clips", {})
	if _reloading:
		return _marked_frame(clips.get("reload", {}), _reload_ratio)
	if traveling:
		var walk: Dictionary = clips.get("walk", {})
		var walk_frames: Array = walk.get("frames", [1, 2])
		# Pixels per frame, not a clock. At 304 px/s this is 8.9 frames/s,
		# down from 11.2 at 380, and the planted foot still covers one stride.
		var stride := float(walk.get("stride", 34.0))
		if walk_frames.is_empty():
			return 0
		return int(walk_frames[int(absf(player.x) / maxf(stride, 1.0)) % walk_frames.size()])
	var braced := has_target and player.active and not traveling
	if braced and remain > float(clips.get("shoot", {}).get("above", 0.72)):
		var shoot_frames: Array = clips.get("shoot", {}).get("frames", [4])
		return int(shoot_frames[0]) if not shoot_frames.is_empty() else 4
	if braced:
		var aim_frames: Array = clips.get("aim", {}).get("frames", [3])
		return int(aim_frames[0]) if not aim_frames.is_empty() else 3
	var idle_frames: Array = clips.get("idle", {}).get("frames", [0])
	return int(idle_frames[0]) if not idle_frames.is_empty() else 0


func _marked_frame(clip: Dictionary, ratio: float) -> int:
	var frames: Array = clip.get("frames", [])
	var marks: Array = clip.get("marks", [])
	if frames.is_empty():
		return 5
	var chosen := 0
	for i in mini(frames.size(), marks.size()):
		if ratio + 0.0001 >= float(marks[i]):
			chosen = i
	return int(frames[chosen])


func _place_guns(frame: Dictionary, cell_w: float, cell_h: float) -> void:
	var gun: Dictionary = _gun_defs.get(_weapon_id, {})
	if gun.is_empty() or not frame.has("origin"):
		for slot in 2:
			_guns[slot].visible = false
			_mags[slot].visible = false
		return
	var origin: Array = frame["origin"]
	var angle := deg_to_rad(float(frame.get("angle", 0.0)))
	var sep := float(frame.get("mag_sep", 0.0))
	var grip := Vector2(float(origin[0]) - cell_w * 0.5, float(origin[1]) - cell_h)
	var tex := load(str(gun.get("texture", ""))) as Texture2D
	var mag_tex := load(str(gun.get("mag_texture", ""))) as Texture2D
	var pivot := Vector2(float(gun["grip"][0]), float(gun["grip"][1]))
	var mag_local := Vector2(float(gun["mag"][0]), float(gun["mag"][1]))
	var mag_origin := Vector2(float(gun["mag_origin"][0]), float(gun["mag_origin"][1]))
	var drop_scale: Array = _anim.get("mag_drop", [-0.22, 1.0])
	var dual: Array = _anim.get("dual", [16, -50])
	var second := _skin.dual_pistols and _weapon_id == "starter_pistol"
	var anchors: Array[Vector2] = [grip]
	if second:
		anchors.append(grip + Vector2(float(dual[0]), float(dual[1])).rotated(angle))
	for slot in 2:
		var show := slot < anchors.size() and tex != null
		_guns[slot].visible = show
		_mags[slot].visible = show and mag_tex != null
		if not show:
			continue
		_guns[slot].texture = tex
		_guns[slot].region_enabled = false
		_guns[slot].centered = false
		_guns[slot].offset = -pivot
		_guns[slot].position = anchors[slot]
		_guns[slot].rotation = angle
		var well := anchors[slot] + mag_local.rotated(angle)
		var drop := Vector2(float(drop_scale[0]) * sep, float(drop_scale[1]) * sep)
		_mags[slot].texture = mag_tex
		_mags[slot].centered = false
		_mags[slot].offset = -mag_origin
		_mags[slot].position = well + drop
		_mags[slot].rotation = angle


func _pose_legacy(traveling: bool, has_target: bool, moving: bool) -> void:
	_hide_hold_flash()
	for slot in 2:
		_guns[slot].visible = false
		_mags[slot].visible = false
	_hands.visible = false
	var braced := has_target and not _reloading and not traveling and not _attack.is_empty()
	var tex: Texture2D = null
	if braced:
		tex = _attack[0]
	elif traveling and not _walk.is_empty():
		var stride := float(_anim.get("clips", {}).get("walk", {}).get("stride", 34.0))
		tex = _walk[int(absf(_last_x) / maxf(stride, 1.0)) % _walk.size()]
	elif not _idle.is_empty():
		tex = _idle[0]
	elif not _walk.is_empty():
		tex = _walk[0]
	if tex == null:
		return
	_sprite.region_enabled = false
	_sprite.texture = tex
	_sprite.centered = true
	var reference_h := float(_walk[0].get_height()) if not _walk.is_empty() else float(tex.get_height())
	var fitted := _height / reference_h
	if braced:
		fitted *= _attack_scale
	_rig.scale = Vector2(fitted, fitted)
	_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	var bob := -absf(sin(_last_x * 0.09)) * 0.8 if moving else 0.0
	_rig.position = Vector2(0.0, bob)
	_rig.rotation = 0.0


func _draw() -> void:
	# Contact shadow on the planks behind the boots. The front railing draws later
	# and in front, so the shadow stays on the deck instead of the roof slope.
	var shadow := 0.34 if _active else 0.14
	DrawUtil.ellipse(self, Vector2(0.0, -14.0), _height * 0.12, 3.0, Color(0, 0, 0, shadow))
	if _spectral:
		var barrel := Vector2(16.0, -_height * 0.52)
		draw_circle(barrel, 12.0, Color(0.32, 0.94, 0.98, 0.28))
		draw_arc(barrel, 14.0, 0.0, TAU, 18, Color(0.55, 0.98, 1.0, 0.88), 2.2, true)
		draw_circle(barrel, 4.2, Color(0.84, 0.76, 1.0, 0.8))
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
	if _sprite.texture == null and (_survivor == null or not _survivor.visible) and not uses_goth_muzzle():
		draw_rect(Rect2(-16, -_height, 32, _height), Color("F08A24"), true)


func _sheet_body() -> bool:
	if _skin == null or _skin.sheet == null:
		return false
	return bool(_skin.get("sheet_body"))


func _survivor_on() -> bool:
	if OS.get_environment("HAUNTED_CHARACTER") == "survivor":
		return true
	return play_survivor


func _modular_rig() -> bool:
	return _skin != null and bool(_skin.get("modular_rig"))


func _agnes_rig() -> bool:
	return _modular_rig() and _skin != null and _skin.id == "p5_agnes"


func _barnaby_rig() -> bool:
	return _modular_rig() and _skin != null and _skin.id == "p6_barnaby"


func _wanted_rig_skin() -> String:
	if _barnaby_rig():
		return "barnaby"
	if _agnes_rig():
		return "agnes"
	return "goth"


## Goth girl: guns in GothRig.ATTACHMENTS. Sister Agnes and Barnaby Wick: every catalog gun.
func _uses_goth_rig() -> bool:
	if _modular_rig():
		return GothRig.full_ik_supports(_weapon_id)
	return GothRig.supports(_weapon_id)


func _hide_goth() -> void:
	_goth_aiming = false
	if _goth != null:
		_goth.visible = false


func _ensure_goth() -> void:
	var want := _wanted_rig_skin()
	if _goth != null:
		if String(_goth.rig_skin) == want:
			return
		_goth.clear_debris()
		_goth.queue_free()
		_goth = null
	var packed := GOTH_SCENE
	if want == "agnes":
		packed = AGNES_SCENE
	elif want == "barnaby":
		packed = BARNABY_SCENE
	_goth = packed.instantiate() as GothRig
	_goth.player_controlled = false
	_goth.z_as_relative = true
	add_child(_goth)


## Upright 4-direction rig. Feet stay on the deck; the gun tracks the target
## and the shoot/reload sheets scrub against the simulation clocks.
func _pose_goth(player: PlayerState, target: EnemyState, traveling: bool, remain: float, interval: float, prev_x: float, feet_moving: bool) -> void:
	_ensure_goth()
	_goth.visible = true
	_goth.fit(_height)
	if not _goth.use_attachment(_weapon_id):
		_hide_goth()
		_rig.visible = true
		return
	var moving_feet := traveling or feet_moving
	var face_left := _face < 0.0
	if target != null:
		face_left = _aim_target.x < player.x - 4.0
	elif absf(player.x - prev_x) > 0.35:
		face_left = player.x < prev_x
	_face = -1.0 if face_left else 1.0
	var gun_anim := "aim"
	var gun_frame := -1
	if _reloading:
		gun_anim = "reload"
		var count := _goth.gun_frame_count("reload")
		gun_frame = mini(int(_reload_ratio * float(maxi(count, 1))), maxi(count - 1, 0))
	elif target != null and interval > 0.0 and remain > 0.0:
		var count := _goth.gun_frame_count("shoot")
		var length := float(count) / _goth.gun_fps("shoot")
		var elapsed := (1.0 - remain) * interval
		if count > 0 and elapsed <= length:
			gun_anim = "shoot"
			gun_frame = clampi(int(elapsed * _goth.gun_fps("shoot")), 0, count - 1)
			# Frame 0 is the weapon before the flash. The round is already spawned.
			if gun_frame == 0 and count > GothRig.FLASH_FRAME:
				gun_frame = GothRig.FLASH_FRAME
	var body_frame := -1
	if moving_feet:
		body_frame = int(absf(player.x) / GothRig.WALK_STRIDE) % 8
	_goth_aiming = target != null
	force_update_transform()
	var aim_global := to_global(_aim_target - position) if target != null else global_position
	_goth.present(moving_feet, aim_global, target != null, _face, gun_anim, gun_frame, body_frame)
	_hide_hold_flash()


func uses_goth_muzzle() -> bool:
	return _goth != null and _goth.visible and _goth.muzzle != null


func uses_full_ik_arsenal() -> bool:
	return uses_goth_muzzle() and _modular_rig()


## Muzzle and aim in simulation space (the same space as PlayerView.position).
## Bullets draw from this muzzle toward the aim so the round leaves the barrel.
func goth_bullet_anchor() -> Dictionary:
	var muzzle := position + to_local(_goth.muzzle.global_position)
	var aim := _aim_target
	if not _goth_aiming:
		aim = muzzle + Vector2.from_angle(_goth.aim_angle) * 480.0
	var barrel := Vector2.from_angle(_goth.aim_angle)
	return {"muzzle": muzzle, "aim": aim, "dir": barrel}


## Drawn hold-gun muzzle in the same space as PlayerView.position.
func hold_bullet_anchor() -> Dictionary:
	if _guns.is_empty() or _rig == null or not _rig.visible or not _guns[0].visible:
		return {}
	var spec := HoldBank.gun_spec(_weapon_id)
	if spec.is_empty() or not spec.has("grip") or not spec.has("muzzle"):
		return {}
	var gun := _guns[0]
	var grip := Vector2(float(spec["grip"][0]), float(spec["grip"][1]))
	var muzzle := Vector2(float(spec["muzzle"][0]), float(spec["muzzle"][1]))
	gun.force_update_transform()
	var muzzle_view := to_local(gun.to_global(muzzle - grip))
	var grip_view := to_local(gun.to_global(Vector2.ZERO))
	var barrel := muzzle_view - grip_view
	if barrel.length_squared() < 0.01:
		barrel = Vector2.DOWN
	var aim := _aim_target
	if aim.distance_to(position + muzzle_view) < 1.0:
		aim = position + muzzle_view + Vector2.DOWN * 480.0
	return {"muzzle": position + muzzle_view, "aim": aim, "dir": barrel.normalized()}


func _pose_survivor(player: PlayerState, target: EnemyState, traveling: bool, remain: float, prev_x: float, feet_moving: bool) -> void:
	_rig.visible = false
	if _survivor == null:
		_survivor = SurvivorRig.new()
		_survivor.z_as_relative = true
		add_child(_survivor)
	_survivor.visible = true
	var kind := pose_override
	if kind == "":
		# Upright 6-frame walk whenever the feet are actually covering the deck.
		# A target used to return aim/fire from _hold_kind and slide the crouch.
		if traveling or feet_moving:
			kind = "walk"
		else:
			kind = _hold_kind(player, false, target != null, remain)
	var crouched := kind == "crouch" or kind == "aim" or kind == "fire" or kind == "reload"
	var walking := kind == "walk"
	var firing := kind == "fire"
	var facing := _face
	if is_nan(aim_override):
		if target != null:
			facing = -1.0 if _aim_target.x < player.x - 4.0 else 1.0
		elif absf(player.x - prev_x) > 0.35:
			facing = -1.0 if player.x < prev_x else 1.0
	_face = facing
	var frame := -1
	if walking:
		frame = walk_frame if walk_frame >= 0 else int(absf(player.x) / SurvivorRig.STRIDE) % SurvivorRig.WALK_FRAMES
	var neutral := true
	var aim := 0.0
	if not is_nan(aim_override):
		neutral = false
		aim = clampf(deg_to_rad(aim_override), SurvivorRig.AIM_MIN, SurvivorRig.AIM_MAX)
	elif target != null:
		neutral = false
		var shoulder := _survivor.front_shoulder(frame if walking else -1, crouched)
		aim = _survivor_aim(facing, crouched, shoulder)
	_apply_survivor_pose(crouched, frame, aim, neutral, player.weapon_id, firing, facing)
	# The barrel leaves the hand, not the shoulder. One or two corrections
	# put that line on the body. aim_override stays the exact capture angle.
	if not neutral and is_nan(aim_override) and not firing:
		for _step in 2:
			var delta := _barrel_correction(facing)
			if absf(delta) < deg_to_rad(0.35):
				break
			aim = clampf(aim + delta, SurvivorRig.AIM_MIN, SurvivorRig.AIM_MAX)
			_apply_survivor_pose(crouched, frame, aim, neutral, player.weapon_id, firing, facing)
	_hide_hold_flash()


func _apply_survivor_pose(crouched: bool, frame: int, aim: float, neutral: bool, weapon_id: String, firing: bool, facing: float) -> void:
	_survivor.pose(crouched, frame, aim, neutral, weapon_id, firing, facing, _height)


func _survivor_aim(facing: float, crouched: bool, shoulder: Vector2) -> float:
	var fitted := _height / SurvivorRig.FIT_HEIGHT
	var anchor := SurvivorRig.CROUCH_ANCHOR if crouched else SurvivorRig.ANCHOR_X
	var feet := SurvivorRig.CROUCH_FEET if crouched else SurvivorRig.FEET_Y
	var at := position + Vector2((shoulder.x - anchor) * facing * fitted, (shoulder.y - feet) * fitted)
	var world_angle := (_aim_target - at).angle()
	var local_aim := world_angle if facing > 0.0 else -wrapf(world_angle - PI, -PI, PI)
	return clampf(local_aim, SurvivorRig.AIM_MIN, SurvivorRig.AIM_MAX)


## Local-aim delta that turns the barrel onto _aim_target. Facing left mirrors
## the rig, so a positive local aim moves the world angle the other way.
func _barrel_correction(facing: float) -> float:
	var gun := _survivor._gun
	if gun == null or not gun.visible:
		return 0.0
	var spec := HoldBank.gun_spec(_weapon_id)
	if spec.is_empty() or not spec.has("grip") or not spec.has("muzzle"):
		return 0.0
	var along := Vector2(float(spec["muzzle"][0]) - float(spec["grip"][0]), float(spec["muzzle"][1]) - float(spec["grip"][1]))
	if along.length_squared() < 1.0:
		return 0.0
	force_update_transform()
	_survivor.force_update_transform()
	gun.force_update_transform()
	var barrel: Vector2 = gun.global_transform.basis_xform(along)
	if barrel.length_squared() < 0.0001:
		return 0.0
	var want := _aim_target - gun.global_position
	if want.length_squared() < 16.0:
		return 0.0
	var delta := wrapf(want.angle() - barrel.angle(), -PI, PI)
	if facing < 0.0:
		delta = -delta
	return delta

func _muzzle_local() -> Vector2:
	if uses_goth_muzzle():
		return to_local(_goth.muzzle.global_position)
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
	_set_layer_material(_grey_mat)

func _apply_coat(index: int) -> void:
	# The four sheets are already the four players. The coat shader would
	# repaint the rust coat, so it stays off. Name tags still use the coat hue.
	var slot := posmod(index, 4)
	if _catalog != null:
		slot = _catalog.slot_for(_skin_choice, index)
	if slot == _coat_applied and _skin != null:
		return
	_coat_applied = slot
	_set_layer_material(null)
	if _catalog != null and slot < _catalog.slots.size():
		_skin = _catalog.slots[slot]
	if _skin == null or _skin.sheet == null:
		push_warning("defender skin %d did not load" % slot)


func _set_layer_material(material: Material) -> void:
	if _sprite != null:
		_sprite.material = material
	if _hands != null:
		_hands.material = material
	for gun in _guns:
		gun.material = material
	if _flash != null:
		_flash.material = material
	for mag in _mags:
		mag.material = material
	if _goth != null:
		_goth.material = material
