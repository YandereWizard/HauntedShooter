extends Node2D
class_name SurvivorRig

## The groundskeeper. Torso and head swap with the pose; the arms are the
## standing or crouched layers, re-rooted on that frame's shoulders. The gun
## is a cell from the shared gun sheet, scaled to the size he was drawn with.

const POINTS_PATH := "res://assets/data/survivor_points.json"
const WALK_PATH := "res://assets/data/survivor_walk.json"
const ART := "res://assets/art/characters/survivor/"

## guns.png is the 2x sheet. He was drawn at 0.475 of guns.svg.
const GUN_SCALE := 0.475 / 2.0
## Standing head-top (46) to the bottom of the ground row (246). Crouch uses
## this same scale so he does not grow when he kneels.
const FIT_HEIGHT := 201.0
const FEET_Y := 247.0
const CROUCH_FEET := 249.0
const ANCHOR_X := 126.0
const CROUCH_ANCHOR := 132.0
const SHOULDER_STAND := Vector2(116, 101)
const SHOULDER_CROUCH := Vector2(122, 138)
## Screen +Y is down the hill. A body under the porch is nearly straight down,
## about 90°. The old 60° cap pinned every lined-up shot on the same angle.
const AIM_MIN := deg_to_rad(-45.0)
const AIM_MAX := deg_to_rad(95.0)
## Upper-arm angle, 0 = straight ahead and +90° = straight down. Past this the
## elbow crosses behind the shoulder and the gun folds into the coat.
const ELBOW_LIMIT := deg_to_rad(102.0)
const HEAD_FOLLOW := 0.18
const HEAD_LIMIT := deg_to_rad(8.0)
const FIRE_KICK := deg_to_rad(4.0)
## One-handed guns have no foregrip. The back hand rests partway up the barrel.
const ONE_HAND_ALONG := 0.35
const CELL := 256.0
const WALK_FRAMES := 6
## World pixels of travel for one walk frame. The preview looped at 10 fps,
## and 380/10 is 38, so at the 304 base speed the cycle plays at 8 fps and
## each frame still covers the same ground.
const STRIDE := 38.0

var hand_error := 0.0
## What the last pose() actually applied. The view reads these after a sync.
var shown_aim := 0.0
var shown_neutral := true
var shown_crouched := false
var shown_walk := -1

var _doc: Dictionary = {}
var _frames: Array = []
var _ready_rig := false
var _torso: Sprite2D
var _head: Sprite2D
var _front_upper: Sprite2D
var _front_lower: Sprite2D
var _back_upper: Sprite2D
var _back_lower: Sprite2D
var _back_upper_pivot: Node2D
var _back_lower_pivot: Node2D
var _gun: Sprite2D
var _flash: Sprite2D
var _tex: Dictionary = {}


func _ready() -> void:
	_ensure()


func _ensure() -> void:
	if _ready_rig:
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(POINTS_PATH))
	if parsed is Dictionary:
		_doc = parsed
	var walk = JSON.parse_string(FileAccess.get_file_as_string(WALK_PATH))
	if walk is Dictionary:
		_frames = walk.get("frames", [])
	for pose_name in ["standing", "crouched"]:
		for part in ["torso", "head", "arm_front_upper", "arm_front_lower", "arm_back_upper", "arm_back_lower"]:
			var key := "%s_%s" % [pose_name, part]
			_tex[key] = load("%s%s.png" % [ART, key])
	_tex["walk_torso"] = load(ART + "walk_torso.png")
	_tex["walk_head"] = load(ART + "walk_head.png")
	# Back arm, body, head, gun, then the front arm. z_index is sibling order.
	_back_upper_pivot = _pivot()
	_back_lower_pivot = _pivot()
	_back_upper = _sprite(0)
	_back_lower = _sprite(1)
	_back_upper.reparent(_back_upper_pivot)
	_back_lower.reparent(_back_lower_pivot)
	_torso = _sprite(2)
	_head = _sprite(3)
	_gun = _sprite(4)
	_front_upper = _sprite(5)
	_front_lower = _sprite(6)
	_flash = _sprite(7)
	_flash.visible = false
	_ready_rig = true


func pose(crouched: bool, walk_index: int, barrel_aim: float, neutral: bool, weapon_id: String, firing: bool, facing: float, body_height: float) -> void:
	_ensure()
	var pose_name := "crouched" if crouched else "standing"
	var pose: Dictionary = _doc.get("poses", {}).get(pose_name, {})
	if pose.is_empty():
		return
	var walking := walk_index >= 0 and not crouched and not _frames.is_empty()
	var frame: Dictionary = {}
	if walking:
		frame = _frames[posmod(walk_index, _frames.size())]
	var feet := CROUCH_FEET if crouched else FEET_Y
	var anchor := CROUCH_ANCHOR if crouched else ANCHOR_X
	var front: Dictionary = pose.get("arm_front", {})
	var back: Dictionary = pose.get("arm_back", {})
	var drawn := deg_to_rad(float(pose.get("gun", {}).get("angle", 0.0)))
	var shoulder_f := _v(front.get("shoulder_pivot", [0, 0]))
	var shoulder_b := _v(back.get("shoulder_pivot", [0, 0]))
	var head_pivot := _v(pose.get("head_pivot", [0, 0]))
	if walking:
		shoulder_f = _v(frame.get("shoulder_front", shoulder_f))
		shoulder_b = _v(frame.get("shoulder_back", shoulder_b))
		head_pivot = _v(frame.get("head_pivot", head_pivot))
	var art_key := "standing" if walking else pose_name
	_show_part(_torso, "walk_torso" if walking else "%s_torso" % pose_name, walking, walk_index, Vector2(anchor, feet), Vector2.ZERO, 0.0)
	var aim := 0.0 if neutral else clampf(barrel_aim, AIM_MIN, AIM_MAX)
	shown_aim = aim
	shown_neutral = neutral
	shown_crouched = crouched
	shown_walk = walk_index if walking else -1
	var head_tilt := 0.0 if neutral else clampf(aim * HEAD_FOLLOW, -HEAD_LIMIT, HEAD_LIMIT)
	var head_key := "walk_head" if walking else "%s_head" % pose_name
	_show_part(_head, head_key, walking, walk_index, head_pivot, head_pivot - Vector2(anchor, feet), head_tilt)
	var spec := HoldBank.gun_spec(weapon_id)
	var sprite_rot := drawn
	var kick := FIRE_KICK if firing and weapon_id != "censer" else 0.0
	if not spec.is_empty() and not neutral:
		var grip := _v(spec.get("grip", [0, 0]))
		var muzzle := _v(spec.get("muzzle", [0, 0]))
		var barrel_rest := (muzzle - grip).angle()
		sprite_rot = aim - barrel_rest - kick
	elif kick > 0.0:
		sprite_rot = drawn - kick
	var elbow_f := _v(front.get("elbow_pivot", [0, 0]))
	var hand_f := _v(front.get("hand_grip", [0, 0]))
	var shoulder_at := shoulder_f - Vector2(anchor, feet)
	var upper := elbow_f - _v(front.get("shoulder_pivot", [0, 0]))
	var lower := hand_f - elbow_f
	# The drawn pose hangs the upper arm and points the forearm forward. Rotating
	# that whole arm by the gun angle swings the elbow through the coat, so a
	# downhill shot used to leave the pistol on the hip. Keep the wrist on the
	# barrel and drop the elbow only as far as straight down.
	var upper_rot := 0.0
	var lower_rot := 0.0
	var elbow_at := shoulder_at + upper
	var hand_at := elbow_at + lower
	if not neutral and not spec.is_empty():
		var forearm := aim - kick
		var upper_angle := clampf(forearm + upper.angle() - lower.angle(), deg_to_rad(-15.0), ELBOW_LIMIT)
		upper_rot = upper_angle - upper.angle()
		lower_rot = forearm - lower.angle()
		elbow_at = shoulder_at + Vector2.from_angle(upper_angle) * upper.length()
		hand_at = elbow_at + Vector2.from_angle(forearm) * lower.length()
	_show_part(_front_upper, "%s_arm_front_upper" % art_key, false, 0, _v(front.get("shoulder_pivot", [0, 0])), shoulder_at, upper_rot)
	_show_part(_front_lower, "%s_arm_front_lower" % art_key, false, 0, elbow_f, elbow_at, lower_rot)
	_place_gun(spec, hand_at, sprite_rot, firing)
	var target := hand_at
	if not spec.is_empty():
		var grip := _v(spec.get("grip", [0, 0]))
		var along := _v(spec.get("muzzle", [0, 0])) - grip
		if spec.has("grip2"):
			along = _v(spec["grip2"]) - grip
		else:
			along *= ONE_HAND_ALONG
		target = hand_at + (along * GUN_SCALE).rotated(sprite_rot)
	_place_back(back, art_key, shoulder_b - Vector2(anchor, feet), target, spec.is_empty())
	var fitted := body_height / FIT_HEIGHT
	scale = Vector2(facing * fitted, fitted)
	position = Vector2.ZERO
	rotation = 0.0


## Art-space front shoulder for this pose. Walk frames drop the shoulder a
## couple of pixels; the aim line has to start there or the barrel leads the arm.
func front_shoulder(walk_index: int, crouched: bool) -> Vector2:
	_ensure()
	if walk_index >= 0 and not crouched and not _frames.is_empty():
		var frame: Dictionary = _frames[posmod(walk_index, _frames.size())]
		var at := _v(frame.get("shoulder_front", SHOULDER_STAND))
		if at != Vector2.ZERO:
			return at
	return SHOULDER_CROUCH if crouched else SHOULDER_STAND


func _place_back(back: Dictionary, art_key: String, shoulder_at: Vector2, target: Vector2, rest: bool) -> void:
	var shoulder := _v(back.get("shoulder_pivot", [0, 0]))
	var elbow := _v(back.get("elbow_pivot", [0, 0]))
	var hand := _v(back.get("hand_grip", [0, 0]))
	var upper := elbow - shoulder
	var lower := hand - elbow
	var upper_rest := upper.angle()
	var lower_rest := lower.angle()
	var upper_angle := upper_rest
	var lower_angle := lower_rest
	var stretch := 1.0
	if not rest:
		var solved := _ik(shoulder_at, target, upper.length(), lower.length())
		upper_angle = solved.x
		lower_angle = solved.y
		var reach := upper.length() + lower.length()
		var dist := shoulder_at.distance_to(target)
		if dist > reach:
			stretch = dist / reach
	var elbow_at := shoulder_at + Vector2.from_angle(upper_angle) * upper.length() * stretch
	var hand_at := elbow_at + Vector2.from_angle(lower_angle) * lower.length() * stretch
	_place_bone(_back_upper_pivot, _back_upper, "%s_arm_back_upper" % art_key, shoulder, shoulder_at, upper_angle, upper_rest, stretch)
	_place_bone(_back_lower_pivot, _back_lower, "%s_arm_back_lower" % art_key, elbow, elbow_at, lower_angle, lower_rest, stretch)
	hand_error = 0.0 if rest else hand_at.distance_to(target)


func _place_gun(spec: Dictionary, hand_at: Vector2, sprite_rot: float, firing: bool) -> void:
	var sheet := HoldBank.gun_texture()
	if spec.is_empty() or sheet == null:
		_gun.visible = false
		_flash.visible = false
		return
	var cell := HoldBank.gun_cell()
	var origin: Array = spec.get("origin", [0, 0])
	var grip := _v(spec.get("grip", [0, 0]))
	var muzzle := _v(spec.get("muzzle", [0, 0]))
	_gun.texture = sheet
	_gun.region_enabled = true
	_gun.region_rect = Rect2(float(origin[0]), float(origin[1]), cell.x, cell.y)
	_gun.centered = false
	_gun.offset = -grip
	_gun.position = hand_at
	_gun.rotation = sprite_rot
	_gun.scale = Vector2(GUN_SCALE, GUN_SCALE)
	_gun.visible = true
	var flash_tex := HoldBank.flash_texture()
	var flash := HoldBank.flash_spec()
	if not firing or flash_tex == null or flash.is_empty():
		_flash.visible = false
		return
	var attach: Array = flash.get("origin", [0, 0])
	var flash_cell := float(flash.get("cell", 256))
	var frames := maxi(int(flash.get("frames", 1)), 1)
	var frame := int(Time.get_ticks_msec() / 45) % frames
	_flash.texture = flash_tex
	_flash.region_enabled = true
	_flash.region_rect = Rect2(frame * flash_cell, 0.0, flash_cell, flash_cell)
	_flash.centered = false
	_flash.offset = -Vector2(float(attach[0]), float(attach[1]))
	_flash.position = hand_at + ((muzzle - grip) * GUN_SCALE).rotated(sprite_rot)
	_flash.rotation = sprite_rot
	_flash.scale = Vector2(GUN_SCALE, GUN_SCALE)
	_flash.visible = true


func _place_bone(pivot: Node2D, sprite: Sprite2D, key: String, art_pivot: Vector2, at: Vector2, bone_angle: float, rest_angle: float, stretch: float) -> void:
	var tex: Texture2D = _tex.get(key)
	sprite.texture = tex
	sprite.centered = false
	sprite.offset = -art_pivot
	sprite.position = Vector2.ZERO
	sprite.rotation = -rest_angle
	sprite.scale = Vector2.ONE
	sprite.region_enabled = false
	sprite.visible = tex != null
	pivot.position = at
	pivot.rotation = bone_angle
	pivot.scale = Vector2(stretch, 1.0)


func _show_part(sprite: Sprite2D, key: String, strip: bool, frame: int, pivot: Vector2, at: Vector2, rot: float) -> void:
	var tex: Texture2D = _tex.get(key)
	sprite.texture = tex
	sprite.centered = false
	sprite.offset = -pivot
	sprite.position = at
	sprite.rotation = rot
	sprite.scale = Vector2.ONE
	sprite.visible = tex != null
	if strip:
		sprite.region_enabled = true
		sprite.region_rect = Rect2(float(posmod(frame, WALK_FRAMES)) * CELL, 0.0, CELL, CELL)
	else:
		sprite.region_enabled = false


func _ik(shoulder: Vector2, target: Vector2, length_a: float, length_b: float) -> Vector2:
	var delta := target - shoulder
	var dist := delta.length()
	var max_reach := length_a + length_b - 0.05
	var min_reach := absf(length_a - length_b) + 0.05
	if dist < 0.001:
		delta = Vector2(max_reach, 0.0)
		dist = max_reach
	elif dist > max_reach:
		delta *= max_reach / dist
		dist = max_reach
	elif dist < min_reach:
		delta *= min_reach / dist
		dist = min_reach
	var base := delta.angle()
	var cos_a := (length_a * length_a + dist * dist - length_b * length_b) / (2.0 * length_a * dist)
	var bend := acos(clampf(cos_a, -1.0, 1.0))
	# Clockwise of the shoulder-to-hand line, which is below the gun on a y-down canvas.
	var upper := base + bend
	var elbow := shoulder + Vector2.from_angle(upper) * length_a
	var lower := (shoulder + delta - elbow).angle()
	return Vector2(upper, lower)


func _pivot() -> Node2D:
	var pivot := Node2D.new()
	pivot.z_as_relative = true
	add_child(pivot)
	return pivot


func _sprite(order: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.z_as_relative = true
	sprite.z_index = order
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite


func _v(value) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO
