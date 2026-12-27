extends Node2D

## Short-lived juice. Not part of the simulation: a client can rebuild it from events.

## Muzzle flashes sit above the tracers and the window boards.
const LAYER_Z := 4000
## Capture holds the flash on its first frame so a still shows the muzzle.
var pin_muzzles := false
const BIT_CAP := 260

var sim: GameSimulation
var _flashes: Array = []
var _bits: Array = []
var _fades: Array = []
var _numbers: Array = []
var _pops: Array = []
var _rings: Array = []
var _shards: Array = []
var _impacts: Array = []
var _grounds: Array = []
var _impact_at: Dictionary = {}
var _fx_clock := 0.0
var _shells: Array = []
var _shell_pool: Array = []

func _init() -> void:
	z_index = LAYER_Z

func clear() -> void:
	_flashes.clear()
	_bits.clear()
	_fades.clear()
	_numbers.clear()
	_pops.clear()
	_rings.clear()
	_shards.clear()
	_impacts.clear()
	_grounds.clear()
	_impact_at.clear()
	_shells.clear()
	queue_redraw()


func shell_count() -> int:
	return _shells.size()


func flash_count() -> int:
	return _flashes.size()


func eject_shell(at: Vector2, direction: Vector2, weapon_id: String) -> void:
	if not WeaponJuice.ejects_shell(weapon_id):
		return
	var dir := direction
	if dir.length_squared() < 0.0001:
		dir = Vector2.DOWN
	dir = dir.normalized()
	var side := Vector2(-dir.y, dir.x)
	var shell: Dictionary
	if _shell_pool.is_empty():
		shell = {}
	else:
		shell = _shell_pool.pop_back()
	var shotgun := WeaponJuice.shell_kind(weapon_id) == "shot"
	shell["pos"] = at - dir * 10.0 + side * randf_range(4.0, 10.0)
	shell["vel"] = side * randf_range(70.0, 140.0) + Vector2(randf_range(-18.0, 18.0), randf_range(-160.0, -90.0))
	shell["spin"] = randf() * TAU
	shell["spin_vel"] = randf_range(-14.0, 14.0)
	shell["t"] = 0.0
	shell["life"] = 1.15 if shotgun else 0.95
	shell["kind"] = "shot" if shotgun else "brass"
	shell["bounces"] = 0
	shell["w"] = 13.0 if shotgun else 10.0
	shell["h"] = 6.0 if shotgun else 4.2
	if _shells.size() >= WeaponJuice.SHELL_CAP:
		var old: Dictionary = _shells.pop_front()
		_shell_pool.append(old)
	_shells.append(shell)

func number(at: Vector2, amount: float) -> void:
	if not Net.show_damage or amount <= 0.0:
		return
	_numbers.append({
		"pos": at + Vector2(0, -18),
		"text": str(int(round(amount))),
		"t": 0.0,
		"life": 0.7,
	})

func muzzle(at: Vector2, direction: Vector2 = Vector2.DOWN, style: String = "pistol", owner_id: int = -1, look: Dictionary = {}) -> void:
	var dir := direction
	if dir.length_squared() < 0.0001:
		dir = Vector2.DOWN
	var life := 0.07
	var scale := 1.0
	if style == "rifle":
		life = 0.1
		scale = 1.7
	elif style == "smg":
		life = 0.045
		scale = 0.72
	elif style == "shotgun":
		life = 0.09
		scale = 1.9
	elif style == "revolver":
		life = 0.06
		scale = 1.05
	elif style == "blunderbuss":
		life = 0.12
		scale = 2.3
	elif style == "crossbow":
		life = 0.08
		scale = 0.9
	if bool(look.get("active", false)):
		scale *= 1.0 + 0.18 * float(look.get("intensity", 0.6))
		life += 0.02
	_flashes.append({
		"pos": at,
		"dir": dir.normalized(),
		"t": 0.0,
		"life": life,
		"scale": scale,
		"style": style,
		"owner": owner_id,
		"look": look,
	})

func flask_shatter(at: Vector2) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.38,
		"radius": 78.0,
		"pin": false,
		"color": Color(0.72, 0.92, 1.0, 1.0),
	})
	var glass: Array[Color] = [Color("E8F7FF"), Color("9ED8FF"), Color("4FA8E0"), Color("F4FEFF")]
	for i in 16:
		var angle := randf() * TAU
		var speed := randf_range(80.0, 240.0)
		_bits.append({
			"pos": at + Vector2(randf_range(-8.0, 8.0), randf_range(-10.0, 6.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.22, 0.42),
			"color": glass[i % glass.size()],
			"r": randf_range(2.4, 5.2),
			"grav": 260.0,
			"chip": i % 2 == 0,
		})
	for i in 8:
		_bits.append({
			"pos": at + Vector2(randf_range(-18.0, 18.0), randf_range(-6.0, 8.0)),
			"vel": Vector2(randf_range(-16.0, 16.0), randf_range(-70.0, -28.0)),
			"t": 0.0,
			"life": randf_range(0.4, 0.7),
			"color": Color(0.78, 0.92, 1.0, 0.55),
			"r": randf_range(5.0, 9.0),
			"grav": -18.0,
			"chip": false,
		})


func prayer_pulse(at: Vector2, radius: float) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.48,
		"radius": radius,
		"pin": false,
		"color": Color(1.0, 0.88, 0.42, 1.0),
	})
	for i in 14:
		var angle := PI + float(i) / 13.0 * PI
		_bits.append({
			"pos": at + Vector2(cos(angle), sin(angle) * 0.35) * 40.0,
			"vel": Vector2(cos(angle), sin(angle) * 0.4) * randf_range(80.0, 160.0),
			"t": 0.0,
			"life": randf_range(0.28, 0.46),
			"color": Color(1.0, 0.92, 0.55, 0.9),
			"r": randf_range(3.0, 5.4),
			"grav": 20.0,
			"chip": false,
		})


func prayer_stagger(at: Vector2, radius: float) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.42,
		"radius": radius * 0.82,
		"pin": false,
		"color": Color(1.0, 0.94, 0.62, 1.0),
	})


func salt_pour(at: Vector2) -> void:
	for i in 18:
		_bits.append({
			"pos": at + Vector2(randf_range(-90.0, 90.0), randf_range(-70.0, -18.0)),
			"vel": Vector2(randf_range(-12.0, 12.0), randf_range(40.0, 110.0)),
			"t": 0.0,
			"life": randf_range(0.28, 0.5),
			"color": Color("FFFDF4") if i % 2 == 0 else Color("FFE08A"),
			"r": randf_range(2.2, 4.0),
			"grav": 180.0,
			"chip": false,
		})


func salt_snag(at: Vector2) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.28,
		"radius": 36.0,
		"pin": false,
		"color": Color(1.0, 0.96, 0.78, 1.0),
	})
	for i in 8:
		_bits.append({
			"pos": at + Vector2(randf_range(-10.0, 10.0), randf_range(-16.0, 4.0)),
			"vel": Vector2(randf_range(-40.0, 40.0), randf_range(-50.0, -8.0)),
			"t": 0.0,
			"life": randf_range(0.18, 0.32),
			"color": Color("FFF8DC"),
			"r": randf_range(2.0, 3.6),
			"grav": 40.0,
			"chip": false,
		})


func salt_flash(at: Vector2, radius: float) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.4,
		"radius": radius,
		"pin": false,
		"color": Color(1.0, 0.98, 0.86, 1.0),
	})
	for i in 20:
		var angle := randf() * TAU
		_bits.append({
			"pos": at,
			"vel": Vector2(cos(angle), sin(angle)) * randf_range(90.0, 240.0),
			"t": 0.0,
			"life": randf_range(0.22, 0.4),
			"color": Color("FFFDF4") if i % 3 != 0 else Color("FFE08A"),
			"r": randf_range(2.6, 5.0),
			"grav": 30.0,
			"chip": i % 2 == 0,
		})


func spirit_puff(at: Vector2, direction: Vector2) -> void:
	var dir := direction.normalized() if direction.length_squared() > 0.01 else Vector2.DOWN
	for i in 6:
		_bits.append({
			"pos": at + dir * 6.0 + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)),
			"vel": dir * randf_range(18.0, 46.0) + Vector2(randf_range(-22.0, 22.0), randf_range(-28.0, -6.0)),
			"t": 0.0,
			"life": randf_range(0.32, 0.55),
			"color": Color(0.55, 0.92, 0.96, 0.78) if i % 2 == 0 else Color(0.72, 0.55, 0.95, 0.7),
			"r": randf_range(5.5, 10.0),
			"grav": -12.0,
			"chip": false,
		})


func splinters(at: Vector2) -> void:
	# Chips leave the boards beside the body, not a cloud over the shoes.
	var woods: Array[Color] = [
		Color("FFF3D2"),
		Color("F6C45A"),
		Color("FFE7A0"),
		Color("E7C48A"),
	]
	_bits.append({
		"pos": at,
		"vel": Vector2.ZERO,
		"t": 0.0,
		"life": 0.09,
		"color": Color(1.0, 0.94, 0.75, 0.95),
		"r": 9.0,
		"chip": false,
	})
	for i in 14:
		var outward := -1.0 if i < 7 else 1.0
		var speed := randf_range(70.0, 190.0)
		var side := outward * randf_range(18.0, 46.0)
		_bits.append({
			"pos": at + Vector2(side, randf_range(-28.0, 6.0)),
			"vel": Vector2(outward * speed, randf_range(-90.0, -10.0)),
			"t": 0.0,
			"life": randf_range(0.28, 0.48),
			"color": woods[i % woods.size()],
			"r": randf_range(3.4, 5.6),
			"grav": 280.0,
			"chip": true,
		})
	for i in 6:
		_bits.append({
			"pos": at + Vector2(randf_range(-36.0, 36.0), randf_range(-22.0, 4.0)),
			"vel": Vector2(randf_range(-40.0, 40.0), randf_range(-36.0, -8.0)),
			"t": 0.0,
			"life": randf_range(0.22, 0.4),
			"color": Color(0.82, 0.76, 0.66, 0.55),
			"r": randf_range(3.0, 5.2),
			"grav": 16.0,
			"chip": false,
		})

func hit(at: Vector2, style: String = "", weapon_id: String = "", look: Dictionary = {}) -> void:
	var held := _hold_impact(at, weapon_id)
	var color := Color("FFE7A0")
	if style == "bat":
		color = Color("C8B0D8")
	elif style == "salt":
		color = Color("F4F2E8")
	elif style == "stake":
		color = Color("C4A574")
	elif style == "moon" or style == "silver":
		color = Color("E8EEF8")
	if bool(look.get("active", false)):
		color = look.get("spark", color)
		_status_sparks(at, look)
	if held:
		return
	if ShotStyle.testing():
		for i in 4:
			var angle := randf() * TAU
			var speed := randf_range(40.0, 140.0)
			_bits.append({
				"pos": at,
				"vel": Vector2(cos(angle), sin(angle)) * speed,
				"t": 0.0,
				"life": randf_range(0.12, 0.22),
				"color": color,
				"r": randf_range(2.0, 4.0),
			})
		return
	for i in 2:
		var angle := randf() * TAU
		var speed := randf_range(22.0, 64.0)
		var quiet := color
		quiet.a = 0.5
		_bits.append({
			"pos": at,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.08, 0.14),
			"color": quiet,
			"r": randf_range(0.7, 1.45),
		})


func _status_sparks(at: Vector2, look: Dictionary) -> void:
	var spark: Color = look.get("spark", Color("FFE7A0"))
	var trail: Color = look.get("trail", spark)
	var intensity := float(look.get("intensity", 0.6))
	var count := 3 if intensity < 0.8 else 5
	var kind := str(look.get("kind", ""))
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(28.0, 90.0 + 40.0 * intensity)
		var tint := spark if i % 2 == 0 else trail
		tint.a = 0.82
		var radius := randf_range(1.1, 2.2 + intensity)
		if kind == "salt" or kind == "silver" or kind == "moon":
			radius *= 0.85
		elif kind == "arcane" or kind == "tesla":
			radius *= 1.15
		_bits.append({
			"pos": at + Vector2(randf_range(-4.0, 4.0), randf_range(-6.0, 2.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.12, 0.22 + 0.08 * intensity),
			"color": tint,
			"r": radius,
		})
	if kind == "arcane" or kind == "tesla" or intensity >= 0.95:
		_rings.append({
			"pos": at,
			"t": 0.0,
			"life": 0.18,
			"radius": 22.0 + 10.0 * intensity,
			"pin": false,
			"color": spark,
		})

func scream(at: Vector2, radius: float = 220.0) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.95,
		"radius": radius,
		"pin": false,
	})


func shriek_telegraph(at: Vector2, radius: float = 280.0) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.72,
		"radius": radius * 0.72,
		"pin": false,
		"color": Color(0.78, 0.92, 1.0, 1.0),
	})


func shriek(at: Vector2, radius: float = 280.0) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 1.05,
		"radius": radius,
		"pin": false,
		"color": Color(0.62, 0.86, 1.0, 1.0),
	})
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.7,
		"radius": radius * 0.55,
		"pin": false,
		"color": Color(0.92, 0.98, 1.0, 1.0),
	})


func spec_burst(at: Vector2, radius: float, color: Color) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.55,
		"radius": radius,
		"pin": false,
		"color": color,
	})


## A still of the scream, held so a screenshot can catch the ring mid-expansion.
func hold_scream(at: Vector2, radius: float = 220.0) -> void:
	_rings.append({
		"pos": at,
		"t": 0.4,
		"life": 30.0,
		"radius": radius,
		"pin": true,
	})


func hold_death(tex: Texture2D, at: Vector2, fitted_scale: float) -> void:
	_fades.append({
		"tex": tex,
		"pos": at,
		"scale": fitted_scale,
		"t": 0.08,
		"life": 30.0,
		"pin": true,
	})


func rind_crack(at: Vector2, radius: float) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.42,
		"radius": radius,
		"pin": false,
		"color": Color(1.0, 0.72, 0.22, 1.0),
		"collapse": true,
	})
	_flashes.append({
		"pos": at + Vector2(0.0, -28.0),
		"dir": Vector2.UP,
		"t": 0.0,
		"life": 0.12,
		"scale": 2.4,
		"style": "rind_crack",
		"owner": -1,
	})
	for i in 16:
		var angle := randf() * TAU
		_bits.append({
			"pos": at + Vector2(0.0, -36.0),
			"vel": Vector2(cos(angle), sin(angle) * 0.6) * randf_range(50.0, 170.0),
			"t": 0.0,
			"life": randf_range(0.22, 0.42),
			"color": Color("F0A040") if i % 2 == 0 else Color("F6D27A"),
			"r": randf_range(2.4, 5.2),
			"grav": 180.0,
			"chip": true,
		})


func shield_drop(at: Vector2) -> void:
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.32,
		"radius": 46.0,
		"pin": false,
		"color": Color(1.0, 0.78, 0.28, 1.0),
		"collapse": true,
	})
	_shards.append({
		"pos": at + Vector2(0.0, -18.0),
		"t": 0.0,
		"life": 0.34,
	})
	_bits.append({
		"pos": at + Vector2(0.0, -20.0),
		"vel": Vector2.ZERO,
		"t": 0.0,
		"life": 0.12,
		"color": Color(1.0, 0.86, 0.38, 0.9),
		"r": 16.0,
		"chip": false,
	})
	for i in 8:
		var angle := randf() * TAU
		_bits.append({
			"pos": at + Vector2(0.0, -22.0),
			"vel": Vector2(cos(angle), sin(angle) * 0.55) * randf_range(36.0, 110.0),
			"t": 0.0,
			"life": randf_range(0.16, 0.3),
			"color": Color("FFE08A") if i % 2 == 0 else Color("F0A040"),
			"r": randf_range(1.8, 3.6),
			"grav": 160.0,
			"chip": true,
		})


func rind_burst(at: Vector2, radius: float, duet: bool = false, chain: int = 0) -> void:
	var combo := duet or chain > 0
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.78 if combo else 0.7,
		"radius": radius * (1.18 if combo else 1.0),
		"pin": false,
		"color": Color(1.0, 0.94, 0.62, 1.0) if combo else Color(1.0, 0.62, 0.18, 1.0),
	})
	_flashes.append({
		"pos": at + Vector2(0.0, -24.0),
		"dir": Vector2.UP,
		"t": 0.0,
		"life": 0.18 if combo else 0.1,
		"scale": 4.2 if combo else 2.2,
		"style": "rind_combo" if combo else "rind_burst",
		"owner": -1,
	})
	if combo:
		_rings.append({
			"pos": at + Vector2(0.0, -20.0),
			"t": 0.0,
			"life": 0.22,
			"radius": radius * 0.72,
			"pin": false,
			"color": Color(1.0, 0.98, 0.82, 1.0),
		})
		_bits.append({
			"pos": at + Vector2(0.0, -28.0),
			"vel": Vector2.ZERO,
			"t": 0.0,
			"life": 0.14,
			"color": Color(1.0, 0.98, 0.88, 0.95),
			"r": 28.0,
			"chip": false,
		})
	var pulp: Array[Color] = [Color("F08A28"), Color("F6C15A"), Color("C45A18"), Color("FFE7A8")]
	if combo:
		pulp = [Color("FFF6D0"), Color("FFE08A"), Color("F6C15A"), Color("FFFFFF"), Color("F0A040")]
	var count := 34 if combo else 22
	if chain > 0:
		count += 8 * chain
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(80.0, 280.0 if combo else 240.0)
		_bits.append({
			"pos": at + Vector2(randf_range(-16.0, 16.0), randf_range(-40.0, 4.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.28, 0.62 if combo else 0.55),
			"color": pulp[i % pulp.size()],
			"r": randf_range(3.0, 7.6 if combo else 6.8),
			"grav": 240.0,
			"chip": i % 2 == 0,
		})
	var callout := Rindwalker.burst_callout(duet, chain)
	if callout != "":
		pop(at + Vector2(0.0, -78.0), callout, combo)


func pop(at: Vector2, text: String, gold: bool = true) -> void:
	var lift := float(_pops.size()) * 34.0
	_pops.append({
		"pos": at + Vector2(0.0, -lift),
		"text": text,
		"t": 0.0,
		"life": 1.05,
		"gold": gold,
	})


func coffin_burst(at: Vector2) -> void:
	var woods: Array[Color] = [Color("E7C48A"), Color("C48A48"), Color("8A5A30"), Color("F3E6C8")]
	for i in 18:
		var angle := randf() * TAU
		var speed := randf_range(50.0, 210.0)
		_bits.append({
			"pos": at + Vector2(randf_range(-18.0, 18.0), randf_range(-36.0, 8.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.28, 0.5),
			"color": woods[i % woods.size()],
			"r": randf_range(3.2, 6.4),
			"grav": 260.0,
			"chip": i % 2 == 0,
		})


func coffin_shatter(at: Vector2) -> void:
	# Early kill: the box cracks and stays empty. No spill reads as the payoff.
	var woods: Array[Color] = [Color("F3E6C8"), Color("E7C48A"), Color("C48A48"), Color("8A5A30")]
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.42,
		"radius": 54.0,
		"pin": false,
		"color": Color(0.96, 0.86, 0.58, 1.0),
	})
	for i in 14:
		var angle := randf() * TAU
		var speed := randf_range(70.0, 240.0)
		_bits.append({
			"pos": at + Vector2(randf_range(-14.0, 14.0), randf_range(-28.0, 6.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.22, 0.4),
			"color": woods[i % woods.size()],
			"r": randf_range(2.6, 5.4),
			"grav": 280.0,
			"chip": true,
		})


func death(tex: Texture2D, at: Vector2, fitted_scale: float, height: float) -> void:
	_fades.append({
		"tex": tex,
		"pos": at,
		"scale": fitted_scale,
		"t": 0.0,
		"life": 0.38,
	})



func gib(type_id: String, at: Vector2, height: float) -> void:
	var origin := at + Vector2(0.0, -height * 0.42)
	match type_id:
		"banshee", "choirless_bishop", "lantern_wisp":
			_gib_puffs(origin, [
				Color(0.72, 0.96, 0.92, 0.92),
				Color(0.42, 0.86, 0.84, 0.80),
				Color(0.92, 0.98, 0.86, 0.88),
				Color(1.0, 0.86, 0.42, 0.78),
			], 18 if type_id != "choirless_bishop" else 26)
		"fast_skeleton":
			_gib_shards(origin, [
				Color("F4EBD4"), Color("D8CBB0"), Color("FFF8EA"), Color("B7A88A"),
			], 20, true)
		"rindwalker":
			_gib_chunks(origin, [
				Color("E07A22"), Color("F0A03A"), Color("8A3E12"), Color("F6D27A"), Color("3E6A28"),
			], 20)
		"gargoyle_brute", "grave_brute", "troll", "grave_colossus":
			_gib_shards(origin, [
				Color("B8BEC8"), Color("6E7380"), Color("E4E0D4"), Color("8A7048"),
			], 18, true)
		_:
			_gib_splatter(origin, [
				Color("6B8F4E"), Color("C4453A"), Color("3E4A32"), Color("E7D3A1"), Color("8A2A28"),
			], 18)
	_rings.append({
		"pos": at,
		"t": 0.0,
		"life": 0.28,
		"radius": 42.0 if type_id != "choirless_bishop" else 88.0,
		"pin": false,
		"color": Color(1.0, 0.90, 0.55, 1.0),
	})


func _push_bit(row: Dictionary) -> void:
	if _bits.size() >= BIT_CAP:
		_bits.pop_front()
	_bits.append(row)


func _gib_puffs(origin: Vector2, colors: Array, count: int) -> void:
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(40.0, 150.0)
		_push_bit({
			"pos": origin + Vector2(randf_range(-10.0, 10.0), randf_range(-12.0, 8.0)),
			"vel": Vector2(cos(angle), sin(angle) * 0.7) * speed,
			"t": 0.0,
			"life": randf_range(0.38, 0.72),
			"color": colors[i % colors.size()],
			"r": randf_range(7.0, 14.0),
			"grav": -22.0,
			"chip": false,
			"settle": true,
		})


func _gib_shards(origin: Vector2, colors: Array, count: int, chips: bool) -> void:
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(90.0, 240.0)
		_push_bit({
			"pos": origin + Vector2(randf_range(-8.0, 8.0), randf_range(-10.0, 6.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.42, 0.78),
			"color": colors[i % colors.size()],
			"r": randf_range(3.4, 7.2),
			"grav": 280.0,
			"chip": chips,
			"settle": true,
		})


func _gib_chunks(origin: Vector2, colors: Array, count: int) -> void:
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(70.0, 210.0)
		_push_bit({
			"pos": origin + Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0)),
			"vel": Vector2(cos(angle), sin(angle) * 0.85) * speed,
			"t": 0.0,
			"life": randf_range(0.46, 0.82),
			"color": colors[i % colors.size()],
			"r": randf_range(5.4, 11.0),
			"grav": 240.0,
			"chip": i % 2 == 0,
			"settle": true,
		})


func _gib_splatter(origin: Vector2, colors: Array, count: int) -> void:
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(50.0, 190.0)
		_push_bit({
			"pos": origin + Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, 10.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.34, 0.64),
			"color": colors[i % colors.size()],
			"r": randf_range(4.4, 9.0),
			"grav": 200.0,
			"chip": i % 3 == 0,
			"settle": true,
		})

func _process(delta: float) -> void:
	delta *= Net.presentation_scale
	_fx_clock += delta
	if pin_muzzles:
		for flash in _flashes:
			flash["t"] = 0.0
		for pop in _pops:
			pop["t"] = 0.0
		for ring in _rings:
			ring["t"] = minf(float(ring["t"]), 0.12)
		for shard in _shards:
			shard["t"] = minf(float(shard["t"]), 0.08)
		for bit in _bits:
			bit["t"] = minf(float(bit["t"]), 0.06)
	else:
		_advance(_flashes, delta)
		_advance(_pops, delta)
		_advance(_rings, delta)
		_advance(_shards, delta)
		_advance(_bits, delta)
	_advance(_fades, delta)
	_advance(_numbers, delta)
	_advance(_impacts, delta)
	_advance(_grounds, delta)
	_tick_shells(delta)
	if not pin_muzzles:
		for bit in _bits:
			var vel: Vector2 = bit["vel"]
			bit["pos"] = (bit["pos"] as Vector2) + vel * delta
			if bit.has("grav"):
				vel.y += float(bit["grav"]) * delta
			if bool(bit.get("settle", false)) and float(bit["t"]) > float(bit["life"]) * 0.62:
				vel *= 0.82
				vel.y = minf(vel.y, 40.0)
			bit["vel"] = vel * 0.92
	queue_redraw()

func _advance(items: Array, delta: float) -> void:
	var keep: Array = []
	for item in items:
		if bool(item.get("pin", false)):
			keep.append(item)
			continue
		item["t"] = float(item["t"]) + delta
		if float(item["t"]) < float(item["life"]):
			keep.append(item)
	items.clear()
	for item in keep:
		items.append(item)

func _draw() -> void:
	for ground in _grounds:
		_draw_ground(ground)
	for ring in _rings:
		_draw_ring(ring)
	for shard in _shards:
		_draw_shard(shard)
	for fade in _fades:
		var tex: Texture2D = fade["tex"]
		if tex == null:
			continue
		var life := float(fade["life"])
		var alpha := 1.0 - float(fade["t"]) / life
		var sc := float(fade["scale"]) * (1.0 + float(fade["t"]) * 0.6)
		var w := float(tex.get_width()) * sc
		var h := float(tex.get_height()) * sc
		var pos: Vector2 = fade["pos"]
		draw_texture_rect(tex, Rect2(pos.x - w * 0.5, pos.y - h, w, h), false, Color(1, 1, 1, alpha))
	for bit in _bits:
		var alpha := 1.0 - float(bit["t"]) / float(bit["life"])
		var color: Color = bit["color"]
		color.a *= alpha
		var pos: Vector2 = bit["pos"]
		if bool(bit.get("chip", false)):
			var vel: Vector2 = bit["vel"]
			var dir := vel.normalized() if vel.length_squared() > 4.0 else Vector2(0.3, -1.0).normalized()
			var side := Vector2(-dir.y, dir.x)
			var length := float(bit["r"]) * 2.4
			var quad := PackedVector2Array([
				pos + dir * length + side * 2.2,
				pos + dir * length - side * 2.2,
				pos - dir * length - side * 2.2,
				pos - dir * length + side * 2.2,
			])
			var edge := Color(0.28, 0.14, 0.06, color.a)
			draw_colored_polygon(quad, edge)
			var inner := PackedVector2Array([
				pos + dir * length * 0.62 + side * 1.1,
				pos + dir * length * 0.62 - side * 1.1,
				pos - dir * length * 0.62 - side * 1.1,
				pos - dir * length * 0.62 + side * 1.1,
			])
			draw_colored_polygon(inner, color)
		else:
			draw_circle(pos, float(bit["r"]), color)
	for impact in _impacts:
		_draw_impact(impact)
	for shell in _shells:
		_draw_shell(shell)
	for flash in _flashes:
		_draw_muzzle(flash)
	var font := ThemeDB.fallback_font
	for pop in _numbers:
		var life := float(pop["life"])
		var t := clampf(float(pop["t"]) / life, 0.0, 1.0)
		var pos: Vector2 = pop["pos"] + Vector2(0, -28.0 * t)
		var color := Color("FFF6D0")
		color.a = 1.0 - t
		draw_string(font, pos + Vector2(-18, 0), str(pop["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)
	for pop in _pops:
		var life := float(pop["life"])
		var t := clampf(float(pop["t"]) / life, 0.0, 1.0)
		var scale := 1.18 - 0.18 * t
		var pos: Vector2 = pop["pos"] + Vector2(0, -42.0 * t)
		var color := Color("FFF4B0") if bool(pop.get("gold", true)) else Color("FFE7A0")
		color.a = 1.0 - t
		var label := str(pop["text"])
		var size := int(round(40.0 * scale))
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, pos + Vector2(-width * 0.5 + 2.0, 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.18, 0.08, 0.02, color.a * 0.7))
		draw_string(font, pos + Vector2(-width * 0.5, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_ring(ring: Dictionary) -> void:
	var life := maxf(float(ring["life"]), 0.001)
	var t := clampf(float(ring["t"]) / life, 0.0, 1.0)
	if bool(ring.get("pin", false)):
		t = 0.42
	var radius := lerpf(28.0, float(ring["radius"]), t)
	if bool(ring.get("collapse", false)):
		radius = lerpf(float(ring["radius"]), 10.0, t)
	var alpha := (1.0 - t) * 0.92
	var pos: Vector2 = ring["pos"]
	var ink: Color = ring.get("color", Color(0.82, 0.9, 1.0, 1.0))
	ink.a = alpha
	var core := Color(1.0, 1.0, 1.0, alpha * 0.7)
	var edge := ink
	edge.a = alpha * 0.45
	draw_arc(pos, radius, 0.0, TAU, 56, ink, 8.0, true)
	draw_arc(pos, maxf(radius - 14.0, 8.0), 0.0, TAU, 48, core, 3.0, true)
	draw_arc(pos, radius + 10.0, 0.0, TAU, 48, edge, 2.0, true)


func _draw_shard(shard: Dictionary) -> void:
	var life := maxf(float(shard["life"]), 0.001)
	var t := clampf(float(shard["t"]) / life, 0.0, 1.0)
	var pos: Vector2 = shard["pos"]
	var alpha := 1.0 - t
	for i in 6:
		var angle := TAU * float(i) / 6.0 + t * 1.4
		var dist := 8.0 + t * 28.0
		var tip := pos + Vector2(cos(angle), sin(angle) * 0.7) * dist
		draw_line(pos, tip, Color(1.0, 0.86, 0.42, alpha), 2.2, true)
		draw_circle(tip, 2.4, Color(1.0, 0.94, 0.7, alpha))


func _hold_impact(at: Vector2, weapon_id: String) -> bool:
	var mode := HoldBank.impact_mode(weapon_id)
	if mode == "" or mode == "burst" or mode == "flash":
		return mode != ""
	var row := HoldBank.weapon(weapon_id)
	var fx := HoldBank.fx_id(weapon_id)
	if HoldBank.fx_texture(fx) == null:
		return false
	var gap := 0.0
	if mode == "one":
		gap = 0.08
	elif mode == "ground":
		gap = 0.45
	if gap > 0.0:
		var stamp := float(_impact_at.get(weapon_id, -10.0))
		if _fx_clock - stamp < gap:
			return true
		_impact_at[weapon_id] = _fx_clock
	if mode == "ground":
		for ground in _grounds:
			if (ground["pos"] as Vector2).distance_to(at) < 72.0:
				ground["t"] = 0.0
				return true
		if _grounds.size() >= HoldBank.GROUND_CAP:
			_grounds.pop_front()
		_grounds.append({
			"pos": at + Vector2(0.0, 22.0),
			"t": 0.0,
			"life": float(HoldBank.fx_spec(fx).get("impact_life", 0.9)),
			"fx": fx,
			"tint": Color.WHITE,
			"scale": float(HoldBank.fx_spec(fx).get("impact_scale", 0.36)),
		})
		return true
	if _impacts.size() >= HoldBank.IMPACT_CAP:
		_impacts.pop_front()
	var spec := HoldBank.fx_spec(fx)
	_impacts.append({
		"pos": at,
		"t": 0.0,
		"life": float(spec.get("impact_life", 0.22)),
		"fx": fx,
		"tint": Color.WHITE,
		"scale": float(row.get("impact_scale", spec.get("impact_scale", 0.34))),
		"frames": spec.get("impact_frames", []),
	})
	return true


func _draw_impact(impact: Dictionary) -> void:
	var frames: Array = impact.get("frames", [])
	if frames.is_empty():
		return
	var life := maxf(float(impact["life"]), 0.001)
	var t := clampf(float(impact["t"]) / life, 0.0, 0.999)
	var frame := int(frames[int(t * frames.size())])
	var alpha := 1.0 if t < 0.72 else clampf((1.0 - t) / 0.28, 0.0, 1.0)
	var tint: Color = impact["tint"]
	tint.a = alpha
	HoldBank.draw_fx(self, str(impact["fx"]), frame, impact["pos"], 0.0, float(impact["scale"]), tint, false)


func _draw_ground(ground: Dictionary) -> void:
	var spec := HoldBank.fx_spec(str(ground["fx"]))
	var life := maxf(float(ground["life"]), 0.001)
	var t := float(ground["t"])
	var splash := int(spec.get("splash_frame", 2))
	var loop: Array = spec.get("ground_frames", [3, 4])
	var frame := splash
	if t >= 0.16 and not loop.is_empty():
		frame = int(loop[int((t - 0.16) / 0.14) % loop.size()])
	var fade_for := 0.34
	var alpha := 1.0 if t < life - fade_for else clampf((life - t) / fade_for, 0.0, 1.0)
	var tint: Color = ground["tint"]
	tint.a = alpha
	HoldBank.draw_fx(self, str(ground["fx"]), frame, ground["pos"], 0.0, float(ground["scale"]), tint, false)


func _tick_shells(delta: float) -> void:
	var keep: Array = []
	for shell in _shells:
		shell["t"] = float(shell["t"]) + delta
		if float(shell["t"]) >= float(shell["life"]):
			_shell_pool.append(shell)
			continue
		var vel: Vector2 = shell["vel"]
		vel.y += 520.0 * delta
		var pos: Vector2 = shell["pos"] + vel * delta
		var floor_y := WeaponJuice.FLOOR_Y
		if sim != null and sim.config != null:
			floor_y = sim.config.player_feet_y + 10.0
		if pos.y >= floor_y and vel.y > 0.0:
			pos.y = floor_y
			vel.y *= -0.38
			vel.x *= 0.72
			shell["bounces"] = int(shell["bounces"]) + 1
			if int(shell["bounces"]) >= 3:
				vel = Vector2.ZERO
		shell["pos"] = pos
		shell["vel"] = vel
		shell["spin"] = float(shell["spin"]) + float(shell["spin_vel"]) * delta
		keep.append(shell)
	_shells = keep


func _draw_shell(shell: Dictionary) -> void:
	var life := maxf(float(shell["life"]), 0.001)
	var t := clampf(float(shell["t"]) / life, 0.0, 1.0)
	var alpha := 1.0 if t < 0.7 else clampf((1.0 - t) / 0.3, 0.0, 1.0)
	var pos: Vector2 = shell["pos"]
	var spin := float(shell["spin"])
	var w := float(shell["w"])
	var h := float(shell["h"])
	var axis := Vector2(cos(spin), sin(spin))
	var side := Vector2(-axis.y, axis.x)
	var brass := str(shell.get("kind", "brass")) == "brass"
	var fill := Color(0.86, 0.68, 0.28, alpha) if brass else Color(0.72, 0.18, 0.16, alpha)
	var tip := Color(0.96, 0.86, 0.48, alpha) if brass else Color(0.92, 0.78, 0.42, alpha)
	var quad := PackedVector2Array([
		pos + axis * w + side * h,
		pos + axis * w - side * h,
		pos - axis * w - side * h,
		pos - axis * w + side * h,
	])
	draw_colored_polygon(quad, fill)
	draw_circle(pos + axis * w * 0.72, h * 0.7, tip)


func _draw_muzzle(flash: Dictionary) -> void:
	# Comic multi-shape flash aligned to the muzzle. Families stay readable
	# at rooftop scale: pistol star, shotgun fan, tesla arc, ember puffs.
	var life := float(flash["life"])
	var t := clampf(float(flash["t"]) / life, 0.0, 1.0)
	var alpha := 1.0 - t
	var pos: Vector2 = flash["pos"]
	var dir: Vector2 = flash["dir"]
	var side := Vector2(-dir.y, dir.x)
	var scale := float(flash.get("scale", 1.0))
	var flash_style := str(flash.get("style", ""))
	var family := WeaponJuice.flash_family(flash_style)
	var length := lerpf(22.0, 8.0, t) * scale
	var width := 3.6 * scale
	var bloom := lerpf(6.2, 2.6, t)
	var hot := lerpf(2.8, 1.2, t)
	if family == "blast":
		length *= 1.35
		width *= 2.1
		bloom *= 1.45
	elif family == "tesla":
		length *= 1.15
		width *= 0.7
	elif family == "ember":
		length *= 0.9
		bloom *= 1.25
	if not ShotStyle.testing():
		alpha *= 0.78
		length *= 0.72
		width *= 0.7
		bloom *= 0.62
		hot *= 0.7
	var color := Color(1.0, 0.82, 0.28, alpha)
	if flash_style == "rifle":
		color = Color(1.0, 0.55, 0.16, alpha)
	elif flash_style == "smg":
		color = Color(1.0, 0.96, 0.82, alpha)
	elif flash_style == "shotgun":
		color = Color(1.0, 0.62, 0.22, alpha)
	elif flash_style == "revolver":
		color = Color(0.9, 0.94, 1.0, alpha)
	elif flash_style == "blunderbuss":
		color = Color(0.96, 0.95, 0.88, alpha)
	elif flash_style == "crossbow":
		color = Color(0.82, 0.64, 0.36, alpha)
	elif flash_style == "tesla":
		color = Color(0.62, 0.86, 1.0, alpha)
	elif flash_style == "cuckoo":
		color = Color(1.0, 0.78, 0.28, alpha)
	elif flash_style == "vacuum":
		color = Color(0.62, 0.90, 0.82, alpha)
	elif flash_style == "rind_crack":
		color = Color(1.0, 0.78, 0.28, alpha)
	elif flash_style == "rind_burst":
		color = Color(1.0, 0.62, 0.18, alpha)
	elif flash_style == "rind_combo":
		color = Color(1.0, 0.96, 0.72, alpha)
	var crypt := flash_style == "shotgun" or flash_style == "revolver" or flash_style == "blunderbuss" or flash_style == "crossbow"
	var bloom_color := Color(1.0, 0.96, 0.75, alpha)
	var hot_color := Color(1.0, 1.0, 1.0, alpha)
	if flash_style == "rind_combo":
		bloom_color = Color(1.0, 0.98, 0.86, alpha)
		hot_color = Color(1.0, 1.0, 1.0, alpha)
		bloom *= 1.8
		hot *= 1.6
	if crypt and not ShotStyle.testing():
		var coat := ShotStyle.coat_for(sim, int(flash.get("owner", -1)))
		color = color.lerp(coat, 0.42)
		color.a = alpha * 0.8
		bloom_color = bloom_color.lerp(coat, 0.35)
		bloom_color.a = alpha * 0.55
		hot_color = hot_color.lerp(coat, 0.25)
		hot_color.a = alpha * 0.7
	var look: Dictionary = flash.get("look", {})
	if bool(look.get("active", false)):
		var tint: Color = look.get("muzzle", color)
		var mix := 0.55 + 0.2 * float(look.get("intensity", 0.6))
		color = color.lerp(tint, mix)
		color.a = alpha
		bloom_color = bloom_color.lerp(tint, mix * 0.8)
		bloom_color.a = alpha * 0.85
		hot_color = hot_color.lerp(look.get("spark", tint), 0.35)
		hot_color.a = alpha
		var spark: Color = look.get("spark", tint)
		spark.a = alpha * 0.7
		draw_circle(pos + dir * (length * 0.35), bloom * 0.55, spark)
	if family == "blast":
		for i in 5:
			var fan := dir.rotated((float(i) - 2.0) * 0.22)
			var fan_side := Vector2(-fan.y, fan.x)
			var tip := pos + fan * (length * (0.72 + 0.08 * float(i % 2)))
			draw_colored_polygon(PackedVector2Array([
				pos + fan_side * width * 0.35,
				tip + fan_side * width * 0.12,
				tip - fan_side * width * 0.12,
				pos - fan_side * width * 0.35,
			]), color)
	elif family == "tesla":
		var jag := pos + dir * length * 0.45 + side * (6.0 * scale)
		var tip := pos + dir * length
		draw_polyline(PackedVector2Array([pos, jag, tip]), color, 2.4 * scale, true)
		draw_polyline(PackedVector2Array([pos, pos + dir * length * 0.4 - side * 5.0 * scale, tip]), bloom_color, 1.6 * scale, true)
	elif family == "ember":
		for i in 4:
			var puff := pos + dir * (6.0 + float(i) * 5.0 * scale) + side * ((-1.0 if i % 2 == 0 else 1.0) * 4.0)
			draw_circle(puff, bloom * (0.55 - 0.08 * float(i)), color)
	else:
		var base := pos - dir * 1.5
		var tip := pos + dir * length
		draw_colored_polygon(PackedVector2Array([
			base + side * width,
			tip + side * width * 0.32,
			tip - side * width * 0.32,
			base - side * width,
		]), color)
		# Four-point comic star so a pistol flash reads as a stamp, not a dash.
		var star := 7.0 * scale * (1.0 - t * 0.4)
		draw_colored_polygon(PackedVector2Array([
			pos + dir * star,
			pos + side * star * 0.45,
			pos - dir * star * 0.35,
			pos - side * star * 0.45,
		]), bloom_color)
	draw_circle(pos, bloom, bloom_color)
	draw_circle(pos, hot, hot_color)
