extends Node2D
class_name GothRig
## Goth girl: 4-direction body, a weapon that aims, and arms solved every frame
## (2-bone IK) from her real shoulders to her hands.
##   Body anims: front_/back_/side_ + idle/walk   (side = facing right, flipped for left)
##   Gun anims:  aim / shoot / reload              (drawn pointing right, pivot = sprite centre)
##
## ATTACHMENTS maps a catalog id (and the arsenal id, when it differs) onto a
## sheet. The Coffin Shotgun is the sawn-off, so "shotgun" uses the sawed-off
## sheet. The pump has no catalog gun; the rig can still present it. Rifle,
## blunderbuss, tesla, censer, pumpkin, and organ stay on their hold sheets.
## player_view drives present() with player_controlled off. WeaponData owns
## damage, magazines, cadence, and reload time. This rig does not read those.

signal shot_fired(muzzle_global_pos: Vector2, direction: Vector2)
signal reload_finished
signal ammo_changed(ammo: int, mag_size: int)

const D := preload("res://assets/art/characters/goth/goth_rig_data.gd")
const AGNES_D := preload("res://assets/art/characters/agnes/agnes_rig_data.gd")
const BARNABY_D := preload("res://assets/art/characters/barnaby/barnaby_rig_data.gd")

## Hair (y 50) to sole (y 251) on the front idle cell. Fitted to player_height.
const ART_HEIGHT := 201.0
## Sole below the body-sprite centre. Every facing plants on this row.
const SOLE_FROM_CENTER := 123.0
## Pixels of travel for one walk frame. 8 frames at the authored 10 fps is
## 30.4px at the 304 px/s deck, so 2x sim speed still keeps the stride.
const WALK_STRIDE := 30.4
## Shoot frame that carries the muzzle flash. The bullet is already in the air.
const FLASH_FRAME := 1

const _FRAMES_DIR := "res://assets/art/characters/goth/weapons/"

## weapon id -> gun SpriteFrames. Keys are catalog ids plus arsenal ids.
const ATTACHMENTS := {
	"starter_pistol": _FRAMES_DIR + "pistol_frames.tres",
	"pistol": _FRAMES_DIR + "pistol_frames.tres",
	"revolver": _FRAMES_DIR + "revolver_frames.tres",
	"shotgun": _FRAMES_DIR + "sawed_off_frames.tres",
	"sawed_off": _FRAMES_DIR + "sawed_off_frames.tres",
	"smg": _FRAMES_DIR + "smg_frames.tres",
	"pump": _FRAMES_DIR + "pump_frames.tres",
	"crossbow": _FRAMES_DIR + "crossbow_frames.tres",
}

## weapon id -> arsenal sheet key in goth_rig_data.gd (hands, held items, drops, muzzle).
const SHEET_OF := {
	"starter_pistol": "pistol",
	"pistol": "pistol",
	"revolver": "revolver",
	"shotgun": "sawed_off",
	"sawed_off": "sawed_off",
	"smg": "smg",
	"pump": "pump",
	"crossbow": "crossbow",
}

const ITEMS := {
	"pmag": preload("res://assets/art/characters/goth/weapons/item_pmag.png"),
	"smgmag": preload("res://assets/art/characters/goth/weapons/item_smgmag.png"),
	"shell": preload("res://assets/art/characters/goth/weapons/item_shell.png"),
	"shells2": preload("res://assets/art/characters/goth/weapons/item_shells2.png"),
	"speedloader": preload("res://assets/art/characters/goth/weapons/item_speedloader.png"),
	"stake": preload("res://assets/art/characters/goth/weapons/item_stake.png"),
	"brass": preload("res://assets/art/characters/goth/weapons/item_brass.png"),
	"redshell": preload("res://assets/art/characters/goth/weapons/item_redshell.png"),
	"battery": preload("res://assets/art/characters/agnes/weapons/item_battery.png"),
	"incense": preload("res://assets/art/characters/agnes/weapons/item_incense.png"),
	"gourd": preload("res://assets/art/characters/agnes/weapons/item_gourd.png"),
	"pipe": preload("res://assets/art/characters/agnes/weapons/item_pipe.png"),
	"candle": preload("res://assets/art/characters/agnes/weapons/item_candle.png"),
	"vinyl": preload("res://assets/art/characters/agnes/weapons/item_vinyl.png"),
	"toast": preload("res://assets/art/characters/agnes/weapons/item_toast.png"),
}

const _AGNES_FRAMES := "res://assets/art/characters/agnes/weapons/"

## Sister Agnes reuses the goth arsenal sheets, then adds every remaining catalog gun.
const AGNES_ATTACHMENTS := {
	"starter_pistol": _FRAMES_DIR + "pistol_frames.tres",
	"pistol": _FRAMES_DIR + "pistol_frames.tres",
	"revolver": _FRAMES_DIR + "revolver_frames.tres",
	"shotgun": _FRAMES_DIR + "sawed_off_frames.tres",
	"sawed_off": _FRAMES_DIR + "sawed_off_frames.tres",
	"smg": _FRAMES_DIR + "smg_frames.tres",
	"pump": _FRAMES_DIR + "pump_frames.tres",
	"crossbow": _FRAMES_DIR + "crossbow_frames.tres",
	"rifle": _AGNES_FRAMES + "rifle_frames.tres",
	"blunderbuss": _AGNES_FRAMES + "blunderbuss_frames.tres",
	"tesla": _AGNES_FRAMES + "tesla_frames.tres",
	"censer": _AGNES_FRAMES + "censer_frames.tres",
	"pumpkin": _AGNES_FRAMES + "pumpkin_frames.tres",
	"organ": _AGNES_FRAMES + "organ_frames.tres",
	"pipe_organ": _AGNES_FRAMES + "organ_frames.tres",
	"chandelier": _AGNES_FRAMES + "chandelier_frames.tres",
	"phonograph": _AGNES_FRAMES + "phonograph_frames.tres",
	"toaster": _AGNES_FRAMES + "toaster_frames.tres",
	"cuckoo": _AGNES_FRAMES + "cuckoo_frames.tres",
	"vacuum": _AGNES_FRAMES + "vacuum_frames.tres",
}

const AGNES_SHEET_OF := {
	"starter_pistol": "pistol",
	"pistol": "pistol",
	"revolver": "revolver",
	"shotgun": "sawed_off",
	"sawed_off": "sawed_off",
	"smg": "smg",
	"pump": "pump",
	"crossbow": "crossbow",
	"rifle": "rifle",
	"blunderbuss": "blunderbuss",
	"tesla": "tesla",
	"censer": "censer",
	"pumpkin": "pumpkin",
	"organ": "organ",
	"pipe_organ": "organ",
	"chandelier": "chandelier",
	"phonograph": "phonograph",
	"toaster": "toaster",
	"cuckoo": "cuckoo",
	"vacuum": "vacuum",
}

@export var player_controlled := true      ## WASD/arrows move, mouse aims, LMB shoots, R reloads
@export var move_speed := 140.0
@export var mag_size := 8
@export var auto_fire := false             ## hold LMB to keep firing
@export var walk_bounds := Rect2()         ## keep her on the balcony (parent space). Size 0 = no limit.
@export var facing_hysteresis_deg := 8.0
@export var debris_enabled := true         ## dropped mags / shells / brass fall away during reloads
@export var debris_fall := 140.0           ## how far debris falls (parent-space pixels) before fading
@export var rig_skin := "goth"             ## "goth" keeps the original attachment set; "agnes" and "barnaby" cover every catalog gun

var ammo := 0
var facing := "front"
var aim_angle := PI / 2.0
var busy := ""                 # "", "shoot" or "reload"
var _moving := false
var _left := false
var _attachment := ""
var _sheet := ""
var _held_id := ""
## -1 lets the body cycle play. A walk step sets the distance frame.
var body_frame_hold := -1
## Unclamped forearm length / FORE_LEN. Above 1.3 the sprite no longer reaches the hand.
var fore_ratio := 1.0
## Art-pixel shortfall when the forearm clamp leaves a gap at the hand.
var hand_gap := 0.0
var _drop_anim := ""
var _drop_sheet := ""
var _drop_cursor := -1
var _debris: Array[Sprite2D] = []

@onready var body: AnimatedSprite2D = $Body
@onready var gun_pivot: Node2D = $GunPivot
@onready var gun: AnimatedSprite2D = $GunPivot/Gun
@onready var muzzle: Marker2D = $GunPivot/Muzzle
@onready var grip_upper: Sprite2D = $GripArm/Upper
@onready var grip_fore: Sprite2D = $GripArm/Fore
@onready var grip_hand: Sprite2D = $GripArm/Hand
@onready var sup_upper: Sprite2D = $SupportArm/Upper
@onready var sup_fore: Sprite2D = $SupportArm/Fore
@onready var sup_held: Sprite2D = $SupportArm/Held
@onready var sup_hand: Sprite2D = $SupportArm/Hand
@onready var grip_arm: Node2D = $GripArm
@onready var sup_arm: Node2D = $SupportArm


static func supports(weapon_id: String) -> bool:
	return ATTACHMENTS.has(weapon_id)


static func sheet_for(weapon_id: String) -> String:
	return str(SHEET_OF.get(weapon_id, ""))


static func agnes_supports(weapon_id: String) -> bool:
	return AGNES_ATTACHMENTS.has(weapon_id)


static func agnes_sheet_for(weapon_id: String) -> String:
	return str(AGNES_SHEET_OF.get(weapon_id, ""))


static func barnaby_supports(weapon_id: String) -> bool:
	return AGNES_ATTACHMENTS.has(weapon_id)


static func full_ik_supports(weapon_id: String) -> bool:
	return AGNES_ATTACHMENTS.has(weapon_id)


func _full_ik() -> bool:
	return rig_skin == "agnes" or rig_skin == "barnaby"


func _data():
	if rig_skin == "barnaby":
		return BARNABY_D
	return AGNES_D if rig_skin == "agnes" else D


func _gun_scale() -> float:
	# The shared pistol sheet is authored small. Full-IK defenders read it larger at deck scale.
	if _full_ik() and _sheet == "pistol":
		return 1.58
	return 1.0


func _attachments() -> Dictionary:
	return AGNES_ATTACHMENTS if _full_ik() else ATTACHMENTS


func _sheet_map() -> Dictionary:
	return AGNES_SHEET_OF if _full_ik() else SHEET_OF


func covers(weapon_id: String) -> bool:
	return _attachments().has(weapon_id)


func _ready() -> void:
	ammo = mag_size
	gun.animation_finished.connect(_on_gun_finished)
	gun.frame_changed.connect(_on_gun_frame_changed)
	# Hard-edged pixels. Linear mipmaps blur them and fringe the alpha at deck scale.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inherit_material(self)
	if not use_attachment("starter_pistol"):
		_sheet = "pistol"
		muzzle.position = _data().MUZZLES["pistol"]
	gun.play("aim")
	ammo_changed.emit(ammo, mag_size)


func _inherit_material(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			(child as CanvasItem).use_parent_material = true
		_inherit_material(child)


func _exit_tree() -> void:
	for spr in _debris:
		if is_instance_valid(spr):
			spr.queue_free()
	_debris.clear()


## Sole on the parent origin, hair-to-sole equal to body_height.
func fit(body_height: float) -> void:
	var fitted := body_height / ART_HEIGHT
	scale = Vector2(fitted, fitted)
	position = Vector2(0.0, -SOLE_FROM_CENTER * fitted)


func is_facing_left() -> bool:
	return _left


func sheet_id() -> String:
	return _sheet


func held_item() -> String:
	return _held_id


func debris_count() -> int:
	var n := 0
	for spr in _debris:
		if is_instance_valid(spr):
			n += 1
	return n


## Drop every falling shell and magazine now. Used when the rig leaves, and by tests.
func clear_debris() -> void:
	for spr in _debris:
		if not is_instance_valid(spr):
			continue
		var parent := spr.get_parent()
		if parent != null:
			parent.remove_child(spr)
		spr.free()
	_debris.clear()


func gun_frame_count(anim_name: String) -> int:
	if gun == null or gun.sprite_frames == null or not gun.sprite_frames.has_animation(anim_name):
		return 0
	return gun.sprite_frames.get_frame_count(anim_name)


func gun_fps(anim_name: String) -> float:
	if gun == null or gun.sprite_frames == null or not gun.sprite_frames.has_animation(anim_name):
		return 1.0
	return maxf(gun.sprite_frames.get_animation_speed(anim_name), 0.01)


## Swap the gun sheet. The body and the IK arms stay. False for a weapon that
## does not have an attachment yet (the hold sheet keeps drawing her).
func use_attachment(weapon_id: String) -> bool:
	if not covers(weapon_id):
		return false
	var sheet := str(_sheet_map().get(weapon_id, ""))
	if sheet == "" or not _data().MUZZLES.has(sheet):
		return false
	if _attachment == weapon_id and _sheet == sheet and gun.sprite_frames != null:
		return true
	var frames := load(str(_attachments()[weapon_id])) as SpriteFrames
	if frames == null:
		return false
	var current := String(gun.animation)
	var held_frame := gun.frame
	gun.sprite_frames = frames
	if frames.has_animation(current):
		gun.animation = current
		gun.pause()
		gun.frame = mini(held_frame, frames.get_frame_count(current) - 1)
	else:
		gun.play("aim")
	_attachment = weapon_id
	_sheet = sheet
	var gun_scale := _gun_scale()
	gun.scale = Vector2(gun_scale, gun_scale)
	muzzle.position = _data().MUZZLES[sheet] * gun_scale
	_drop_anim = ""
	_drop_sheet = ""
	_drop_cursor = -1
	_held_id = ""
	if sup_held != null:
		sup_held.visible = false
	return true


## One simulation frame. gun_frame < 0 lets that gun animation play (aim bob).
## body_frame < 0 lets idle breathing play; a walk passes the stride frame.
func present(moving: bool, aim_global: Vector2, has_aim: bool, face_sign: float, gun_anim: String, gun_frame: int, body_frame: int) -> void:
	_moving = moving
	body_frame_hold = body_frame
	_set_gun(gun_anim, gun_frame)
	if not has_aim:
		_left = face_sign < 0.0
		if moving:
			facing = "side"
			aim_angle = PI if _left else 0.0
		else:
			facing = "front"
			aim_angle = PI * 0.5
		_update_rig()
		_consider_drops()
		return
	# The pivot sits on this facing's shoulder. Aim from there, then once more
	# after the facing change moves the pivot, so the barrel settles on the target.
	_update_rig()
	force_update_transform()
	aim_at(aim_global)
	_update_rig()
	force_update_transform()
	aim_at(aim_global)
	_update_rig()
	_consider_drops()


func _set_gun(anim_name: String, frame: int) -> void:
	if gun == null or gun.sprite_frames == null or not gun.sprite_frames.has_animation(anim_name):
		return
	if frame < 0:
		if String(gun.animation) != anim_name or not gun.is_playing():
			gun.play(anim_name)
		return
	if String(gun.animation) != anim_name:
		gun.animation = anim_name
	gun.pause()
	var count := gun.sprite_frames.get_frame_count(anim_name)
	gun.frame = clampi(frame, 0, maxi(count - 1, 0))


func _process(delta: float) -> void:
	if player_controlled:
		var dir := Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
			float(Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")) - float(Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")))
		move(dir, delta)
		aim_at(get_global_mouse_position())
		if auto_fire and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			fire()
	_update_rig()
	_consider_drops()


func _unhandled_input(event: InputEvent) -> void:
	if not player_controlled:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		reload()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not auto_fire:
		fire()


## Move by a direction (length <= 1). Call this yourself if player_controlled is off.
func move(dir: Vector2, delta: float) -> void:
	_moving = dir.length() > 0.01
	if _moving:
		position += dir.limit_length(1.0) * move_speed * delta
		if walk_bounds.size != Vector2.ZERO:
			position = position.clamp(walk_bounds.position, walk_bounds.end)


## Point the gun at a global position; picks front/back/side and flips as needed.
func aim_at(target_global: Vector2) -> void:
	var from := to_global(gun_pivot.position)
	aim_angle = (target_global - from).angle()
	var deg := rad_to_deg(aim_angle)       # 0 = right, 90 = down, -90 = up
	var a := absf(deg)
	if _left and a < 90.0 - facing_hysteresis_deg:
		_left = false
	elif not _left and a > 90.0 + facing_hysteresis_deg:
		_left = true
	var want := _facing_for(deg)
	var h := facing_hysteresis_deg * 0.5
	if want != facing and _facing_for(deg + h) == want and _facing_for(deg - h) == want:
		facing = want


func fire() -> void:
	if busy != "":
		return
	if ammo <= 0:
		reload()
		return
	ammo -= 1
	ammo_changed.emit(ammo, mag_size)
	busy = "shoot"
	gun.play("shoot")
	gun.frame = 0


func reload() -> void:
	if busy == "reload" or ammo == mag_size:
		return
	busy = "reload"
	gun.play("reload")
	gun.frame = 0


# ------------------------------------------------------------------ rig
func _facing_for(deg: float) -> String:
	if deg > 45.0 and deg < 135.0:
		return "front"
	if deg < -45.0 and deg > -135.0:
		return "back"
	return "side"


func _update_rig() -> void:
	fore_ratio = 0.0
	hand_gap = 0.0
	if _sheet == "" or gun == null or gun.sprite_frames == null:
		return
	if body == null or body.sprite_frames == null:
		return
	var flip := facing == "side" and _left
	body.flip_h = flip
	var anim := "%s_%s" % [facing, "walk" if _moving else "idle"]
	if body.animation != anim:
		var f := body.frame
		body.play(anim)
		body.frame = f % body.sprite_frames.get_frame_count(anim)
	if body_frame_hold >= 0:
		body.pause()
		var held := body.sprite_frames.get_frame_count(body.animation)
		body.frame = posmod(body_frame_hold, maxi(held, 1))
	elif not body.is_playing():
		body.play(String(body.animation))
	var sh: Array = _data().SHOULDERS[anim][body.frame]
	var mx := -1.0 if flip else 1.0
	var grip_sh := Vector2(sh[0] * mx, sh[1])
	var sup_sh := Vector2(sh[2] * mx, sh[3])
	var anchor := Vector2(sh[4] * mx, sh[5])
	# Side sockets sit on the back stump. Pull the upper-arm cap forward so it
	# covers that socket without crossing the back outline.
	var upper_off := Vector2(-11, -10)
	if _full_ik():
		# Slimmer tapered upper arms are 16px tall; keep the joint on the pivot.
		# Tapered upper arm starts on the shoulder pivot and ends at the elbow.
		upper_off = Vector2(-2, -8)
	grip_upper.offset = upper_off
	sup_upper.offset = upper_off
	if _full_ik() and facing == "front":
		# Balcony targets sit below her. Lift the pivot with the downward aim
		# so the pistol stays in a chest-high ready hold, clear of the rail.
		var down := clampf(sin(aim_angle), 0.0, 1.0)
		anchor.y -= 22.0 + 16.0 * down
		anchor.x = lerpf(anchor.x, 14.0, 0.35 + 0.2 * down)
	var gun_tilt := 0.0
	if rig_skin == "barnaby":
		if facing == "back":
			# A straight overhead hold leaves the grip past the forearm. Drop the
			# pivot so both hands stay on the gun with the elbows at the shoulders.
			var up := clampf(-sin(aim_angle), 0.0, 1.0)
			anchor.y += 36.0 * up
		var gait := _barnaby_gait()
		anchor += gait[0]
		gun_tilt = gait[1]

	var fs := -1.0 if _left else 1.0
	gun_pivot.position = anchor
	gun_pivot.rotation = aim_angle + gun_tilt
	gun_pivot.scale = Vector2(1, fs)   # keeps the weapon upright when aiming left

	var ganim := _gun_anim()
	var hands: Array = _pose_row(_data().HANDS, ganim)
	var xf := gun_pivot.transform
	var gun_scale := _gun_scale()
	var grip_target := xf * (Vector2(hands[0], hands[1]) * gun_scale)
	var on_gun := xf * (Vector2(hands[2], hands[3]) * gun_scale)
	var belt: Vector2 = _data().BELT[facing]
	var belt_target := Vector2((belt.x + float(hands[5])) * mx, belt.y + float(hands[6]))
	var sup_target := on_gun.lerp(belt_target, float(hands[4]))
	# Side reloads can lift the support hand through the collar. Drop the gun
	# with the hands so the grip stays aligned and the forearm stays below it.
	if _full_ik() and facing == "side":
		var collar_ceiling := -18.0
		for _i in 4:
			var highest := minf(grip_target.y, sup_target.y)
			if highest >= collar_ceiling:
				break
			anchor.y += collar_ceiling - highest
			gun_pivot.position = anchor
			gun_pivot.rotation = aim_angle + gun_tilt
			xf = gun_pivot.transform
			grip_target = xf * (Vector2(hands[0], hands[1]) * gun_scale)
			on_gun = xf * (Vector2(hands[2], hands[3]) * gun_scale)
			sup_target = on_gun.lerp(belt_target, float(hands[4]))
	var outward := facing != "side"
	_solve_arm(grip_sh, grip_target, anchor, outward, grip_upper, grip_fore, grip_hand, true)
	_solve_arm(sup_sh, sup_target, anchor, outward, sup_upper, sup_fore, sup_hand, float(hands[4]) < 0.45)

	var carried = _held_at(ganim)
	if carried is Array:
		_held_id = str(carried[0])
		sup_held.visible = true
		sup_held.texture = ITEMS[_held_id]
		sup_held.centered = false
		sup_held.offset = -_data().ITEM_ROOT[_held_id]
		sup_held.position = sup_target + xf.basis_xform(Vector2(0, -5.2) * _gun_scale())
		sup_held.rotation = aim_angle + fs * deg_to_rad(float(carried[1]))
		sup_held.scale = Vector2(1, fs)
	else:
		_held_id = ""
		sup_held.visible = false

	# draw order (body = 0): arms behind the gun, gun on top, hands over the gun.
	var z: Array
	if facing == "back":       # facing away: everything behind her
		z = [-6, -5, -4, -3, -2]
	elif facing == "side":     # far arm behind her torso
		z = [-1, 1, 3, 4, 5]
	else:                      # facing the camera
		z = [1, 2, 3, 4, 5]
	# z = [support arm, grip arm, gun, support hand + held item, grip hand]
	sup_upper.z_index = z[0]; sup_fore.z_index = z[0]
	grip_upper.z_index = z[1]; grip_fore.z_index = z[1]
	gun_pivot.z_index = z[2]
	sup_held.z_index = z[3]; sup_hand.z_index = z[3]
	grip_hand.z_index = z[4]


func _gun_anim() -> String:
	var name := String(gun.animation)
	var book: Dictionary = _data().HANDS.get(_sheet, {})
	if book.has(name):
		return name
	return "aim"


func _pose_row(table: Dictionary, ganim: String) -> Array:
	var book: Dictionary = table.get(_sheet, {})
	var rows: Array = book.get(ganim, book.get("aim", []))
	if rows.is_empty():
		return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	return rows[mini(gun.frame, rows.size() - 1)]


func _held_at(ganim: String):
	var book: Dictionary = _data().HELD.get(_sheet, {})
	var rows: Array = book.get(ganim, book.get("aim", []))
	if rows.is_empty():
		return ""
	return rows[mini(gun.frame, rows.size() - 1)]


## Agnes elbows always break downward, toward the ribs. A close chest grip can
## put both exact IK bends above the shoulder; in that case the elbow drops
## below the shoulder and the forearm stretches to the hand still on the gun.
func _agnes_elbow(shoulder: Vector2, hand: Vector2, e1: Vector2, e2: Vector2,
		l1: float, l2: float, outward: bool) -> Vector2:
	var down := e1 if e1.y >= e2.y else e2
	var elbow := down
	if elbow.y < shoulder.y + 1.0:
		elbow = _agnes_dropped_elbow(shoulder, hand, l1, l2, outward)
	var reach := shoulder.distance_to(hand)
	if reach > (l1 + l2) * 0.78:
		var dir := (hand - shoulder).normalized()
		var bent_a := shoulder + dir.rotated(0.32) * l1
		var bent_b := shoulder + dir.rotated(-0.32) * l1
		var bent := bent_a if bent_a.y >= bent_b.y else bent_b
		if bent.y >= shoulder.y + 1.0:
			elbow = bent
	if elbow.y < shoulder.y + 1.0:
		elbow = _agnes_dropped_elbow(shoulder, hand, l1, l2, outward)
	return elbow


func _agnes_dropped_elbow(shoulder: Vector2, hand: Vector2, l1: float, l2: float, outward: bool) -> Vector2:
	var best := shoulder + Vector2(0.0, l1)
	var best_score := INF
	var found := false
	for i in range(-10, 11):
		var ang := PI * 0.5 + float(i) * 0.10
		var cand := shoulder + Vector2.from_angle(ang) * l1
		if cand.y < shoulder.y + 2.0:
			continue
		var ratio := cand.distance_to(hand) / l2
		if ratio < 0.45 or ratio > 1.30:
			continue
		var side_penalty := 0.0
		if not outward:
			var hand_dir := signf(hand.x - shoulder.x)
			if hand_dir == 0.0:
				hand_dir = 1.0
			var behind := (cand.x - shoulder.x) * hand_dir
			if behind < -16.0:
				continue
			side_penalty = absf(behind) * 0.04
		var score := absf(ratio - 0.85) + side_penalty + absf(cand.x - shoulder.x) * 0.01
		if score < best_score:
			best_score = score
			best = cand
			found = true
	if not found:
		best = shoulder + Vector2(0.0, l1)
	return best


func _solve_arm(shoulder: Vector2, hand: Vector2, anchor: Vector2, outward: bool,
		upper: Sprite2D, fore: Sprite2D, hand_spr: Sprite2D, on_gun: bool = true) -> void:
	var l1: float = _data().UPPER_LEN
	var l2: float = _data().FORE_LEN
	var to_hand := hand - shoulder
	var dist := clampf(to_hand.length(), absf(l1 - l2) + 0.5, (l1 + l2) * 0.995)
	var base := to_hand.angle()
	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var a := acos(cos_a)
	var e1 := shoulder + Vector2.from_angle(base + a) * l1
	var e2 := shoulder + Vector2.from_angle(base - a) * l1
	var elbow: Vector2
	if rig_skin == "barnaby":
		elbow = _barnaby_elbow(shoulder, hand, e1, e2, l1, l2, outward)
	elif _full_ik():
		elbow = _agnes_elbow(shoulder, hand, e1, e2, l1, l2, outward)
	elif outward:   # facing camera / away: elbows flare away from her centre line
		elbow = e1 if absf(e1.x - anchor.x) > absf(e2.x - anchor.x) else e2
	else:         # side view: elbows hang down
		elbow = e1 if e1.y > e2.y else e2
	upper.position = shoulder
	upper.rotation = (elbow - shoulder).angle()
	var fore_vec := hand - elbow
	fore.position = elbow
	fore.rotation = fore_vec.angle()
	var ratio := fore_vec.length() / l2
	fore_ratio = maxf(fore_ratio, ratio)
	# Agnes reloads can fold the support hand back onto the shoulder socket.
	var min_fore := 0.45 if _full_ik() else 0.8
	var capped := clampf(ratio, min_fore, 1.3)
	fore.scale.x = capped   # hand sprite always lands on the gun
	hand_gap = maxf(hand_gap, absf(fore_vec.length() - capped * l2))
	hand_spr.position = hand
	if rig_skin == "barnaby" and on_gun:
		hand_spr.rotation = _barnaby_wrist(fore.rotation)
	else:
		hand_spr.rotation = fore.rotation


## Barnaby elbows stay at or below the shoulder. A raised aim keeps the elbow
## beside the ribs so the forearm can still reach the high grip.
func _barnaby_elbow(shoulder: Vector2, hand: Vector2, e1: Vector2, e2: Vector2,
		l1: float, l2: float, outward: bool) -> Vector2:
	if hand.y < shoulder.y - 6.0:
		return _barnaby_raised_elbow(shoulder, hand, l1, l2, outward, 1.55)
	var elbow := _agnes_elbow(shoulder, hand, e1, e2, l1, l2, outward)
	# Side holds were locking nearly straight. Drop the elbow if the forearm can still reach.
	if not outward and elbow.y < shoulder.y + 8.0:
		var bent := _barnaby_raised_elbow(shoulder, hand, l1, l2, outward, 1.28)
		if bent.y >= shoulder.y + 6.0 and bent.distance_to(hand) <= l2 * 1.28:
			elbow = bent
	return elbow


func _barnaby_raised_elbow(shoulder: Vector2, hand: Vector2, l1: float, l2: float, outward: bool, max_ratio: float) -> Vector2:
	var best := shoulder + Vector2(0.0, l1 * 0.35)
	var best_score := INF
	var found := false
	for i in range(-18, 19):
		var ang := (hand - shoulder).angle() + float(i) * 0.08
		var cand := shoulder + Vector2.from_angle(ang) * l1
		if cand.y < shoulder.y + 1.0:
			continue
		var ratio := cand.distance_to(hand) / l2
		if ratio < 0.55 or ratio > max_ratio:
			continue
		var side_penalty := 0.0
		if not outward:
			var hand_dir := signf(hand.x - shoulder.x)
			if hand_dir == 0.0:
				hand_dir = 1.0
			var behind := (cand.x - shoulder.x) * hand_dir
			if behind < -10.0:
				continue
			side_penalty = absf(behind) * 0.03
		# Prefer a bent forearm and an elbow that hangs toward the ribs.
		var score := absf(ratio - 0.88) + side_penalty - (cand.y - shoulder.y) * 0.01
		if outward:
			score += absf(cand.x - shoulder.x) * 0.004
		if score < best_score:
			best_score = score
			best = cand
			found = true
	if not found:
		best = shoulder + Vector2(0.0, minf(l1, 10.0))
	return best


## Walk bob and firing kick for Barnaby. Returns [anchor offset, gun tilt radians].
func _barnaby_gait() -> Array:
	var offset := Vector2.ZERO
	var tilt := 0.0
	if _moving and body != null:
		var phase := float(body.frame) / 8.0 * TAU
		var sway := sin(phase)
		offset.y += sin(phase * 2.0) * 2.6
		offset.x += sway * 2.0 * (-1.0 if facing == "side" and _left else 1.0)
		tilt += sway * 0.04 * (-1.0 if _left else 1.0)
	if gun != null and String(gun.animation) == "shoot":
		var kick := _barnaby_recoil_kick()
		offset -= Vector2.from_angle(aim_angle) * kick
		tilt += deg_to_rad(-4.2 * kick / 6.2) * (-1.0 if _left else 1.0)
	return [offset, tilt]


## Peak kick on the flash frame, then ease back to the ready hold by the last frame.
func _barnaby_recoil_kick() -> float:
	var count := gun_frame_count("shoot")
	if count <= 1 or gun.frame <= 0:
		return 0.0
	if gun.frame == 1 or count == 2:
		return 6.2
	var span := float(maxi(count - 2, 1))
	var u := clampf(float(gun.frame - 1) / span, 0.0, 1.0)
	return 6.2 * (1.0 - u) * (1.0 - u)


## Keep the wrist on the gun without a snapped twist off the forearm.
func _barnaby_wrist(fore_rotation: float) -> float:
	var delta := wrapf(aim_angle - fore_rotation, -PI, PI)
	delta = clampf(delta, -0.62, 0.62)
	return fore_rotation + delta * 0.82


func _on_gun_frame_changed() -> void:
	if busy == "shoot" and gun.frame == FLASH_FRAME:
		shot_fired.emit(muzzle.global_position, Vector2.from_angle(aim_angle))


func _consider_drops() -> void:
	if _sheet == "" or gun == null or gun.sprite_frames == null:
		return
	var ganim := String(gun.animation)
	var frame := int(gun.frame)
	if ganim != _drop_anim or _sheet != _drop_sheet:
		_drop_anim = ganim
		_drop_sheet = _sheet
		_drop_cursor = -1
	if frame < _drop_cursor:
		_drop_cursor = -1
	var start := _drop_cursor + 1
	_drop_cursor = frame
	if not debris_enabled or start > frame:
		return
	var book: Dictionary = _data().DROPS.get(_sheet, {})
	var rows: Array = book.get(ganim, [])
	if rows.is_empty():
		return
	for f in range(start, frame + 1):
		for dr in rows:
			if int(dr[0]) == f:
				_spawn_debris(dr)


func _spawn_debris(dr: Array) -> void:
	var host := get_parent()
	if host == null or not ITEMS.has(dr[1]):
		return
	var fs := -1.0 if _left else 1.0
	var spr := Sprite2D.new()
	spr.name = "GothDebris"
	spr.texture = ITEMS[dr[1]]
	spr.centered = false
	spr.offset = -_data().ITEM_ROOT[dr[1]]
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.add_child(spr)
	spr.global_position = to_global(gun_pivot.transform * Vector2(dr[2], dr[3]))
	spr.global_rotation = global_rotation + aim_angle + fs * deg_to_rad(float(dr[4]))
	spr.global_scale = global_scale * Vector2(1, fs)
	spr.z_index = z_index + 6
	_debris.append(spr)
	var land := spr.position + Vector2(randf_range(-25.0, 25.0), debris_fall)
	var bounce := land + Vector2(randf_range(-8.0, 8.0), -18.0)
	var settle := land + Vector2(randf_range(-4.0, 4.0), 3.0)
	var tw := spr.create_tween()
	tw.tween_property(spr, "position", land, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(spr, "rotation", spr.rotation + randf_range(-6.0, 6.0), 0.38)
	tw.tween_property(spr, "position", bounce, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "position", settle, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.28).set_delay(0.08)
	tw.chain().tween_callback(_release_debris.bind(spr))


func _release_debris(spr: Sprite2D) -> void:
	_debris.erase(spr)
	if is_instance_valid(spr):
		spr.queue_free()


func _on_gun_finished() -> void:
	if busy == "reload":
		ammo = mag_size
		ammo_changed.emit(ammo, mag_size)
		reload_finished.emit()
	busy = ""
	gun.play("aim")
