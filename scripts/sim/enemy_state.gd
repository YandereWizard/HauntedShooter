extends RefCounted
class_name EnemyState

var id: int = 0
var type_id: String = ""
var x: float = 0.0
var y: float = 0.0
var hp: float = 1.0
var attack_timer: float = 0.0
var attacking: bool = false
## Chosen spot along the house front. 0 means "not assigned".
var slot_x: float = 0.0
## Seconds of strike pose left. The view reads this; it does not affect damage.
var swing: float = 0.0
## Seconds of holy-water slow left, and the fraction of speed removed.
var slow_left: float = 0.0
var slow_amount: float = 0.0
## Seconds a stun keeps this enemy from moving or biting.
var stun_left: float = 0.0
## Banshee phase. While [member phase_left] is above zero she cannot be shot.
var phase_left: float = 0.0
## Seconds until the next phase. Stays 0 for enemies that never phase.
var phase_gap: float = 0.0
## Seconds since this body last took damage. Trolls regenerate after a quiet stretch.
var quiet_time: float = 0.0
## Ghoul frenzy. While above zero the ghoul climbs faster.
var frenzy_left: float = 0.0
## Rindwalker shell. Body [member hp] stays untouched while this is above zero.
var rind_hp: float = 0.0
var rind_max: float = 0.0
## 0 shut, 1 cracked/Lit, 2 burned out.
var rind_phase: int = 0
## Seconds left on the cracked detonation window.
var lit_left: float = 0.0
var crack_owner: int = 0
var crack_weapon: String = ""
## Censer can relight a burned-out candle once.
var relit: bool = false
var bursted: bool = false
## Banshee shriek haste. While above zero this body climbs faster.
var haste_left: float = 0.0
## Fraction of extra speed while [member haste_left] is above zero. Refreshes, never stacks.
var haste_amount: float = 0.0
## Seconds until the next banshee shriek telegraph. Stays 0 for enemies that never shriek.
var shriek_gap: float = 0.0
## Seconds of shriek wind-up left. The pulse is already showing; haste lands when this hits 0.
var shriek_windup: float = 0.0
## Belfry Toll. While Deafened the next porch bite misses.
var deafened_left: float = 0.0
var deafened_miss: bool = false
## Choirless Bishop runtime. Escorts use the aura and strip timers.
var bishop_phase: int = 1
var bishop_windup: float = 0.0
var bishop_barrage: float = 0.0
var bishop_summon: float = 0.0
var bishop_channel: float = 0.0
var bishop_toll_hp: float = 1.0
var choir_aura_left: float = 0.0
var choir_strip_left: float = 0.0
var brittle_left: float = 0.0
## Knockback velocity in pixels per second. Guns shove a body down the hill.
var knock_x: float = 0.0
var knock_y: float = 0.0
## Lantern Wisp dart clock, buff gap, and lantern wind-up.
var wisp_phase: float = 0.0
var wisp_gap: float = 0.0
var wisp_windup: float = 0.0

func to_dict() -> Dictionary:
	return {
		"id": id,
		"type_id": type_id,
		"x": x,
		"y": y,
		"hp": hp,
		"attack_timer": attack_timer,
		"attacking": attacking,
		"slot_x": slot_x,
		"swing": swing,
		"slow_left": slow_left,
		"slow_amount": slow_amount,
		"stun_left": stun_left,
		"phase_left": phase_left,
		"phase_gap": phase_gap,
		"quiet_time": quiet_time,
		"frenzy_left": frenzy_left,
		"rind_hp": rind_hp,
		"rind_max": rind_max,
		"rind_phase": rind_phase,
		"lit_left": lit_left,
		"crack_owner": crack_owner,
		"crack_weapon": crack_weapon,
		"relit": relit,
		"bursted": bursted,
		"haste_left": haste_left,
		"haste_amount": haste_amount,
		"shriek_gap": shriek_gap,
		"shriek_windup": shriek_windup,
		"deafened_left": deafened_left,
		"deafened_miss": deafened_miss,
		"bishop_phase": bishop_phase,
		"bishop_windup": bishop_windup,
		"bishop_barrage": bishop_barrage,
		"bishop_summon": bishop_summon,
		"bishop_channel": bishop_channel,
		"bishop_toll_hp": bishop_toll_hp,
		"choir_aura_left": choir_aura_left,
		"choir_strip_left": choir_strip_left,
		"brittle_left": brittle_left,
		"knock_x": knock_x,
		"knock_y": knock_y,
		"wisp_phase": wisp_phase,
		"wisp_gap": wisp_gap,
		"wisp_windup": wisp_windup,
	}

static func from_dict(data: Dictionary) -> EnemyState:
	var state := EnemyState.new()
	state.id = int(data["id"])
	state.type_id = str(data["type_id"])
	state.x = float(data["x"])
	state.y = float(data["y"])
	state.hp = float(data["hp"])
	state.attack_timer = float(data["attack_timer"])
	state.attacking = bool(data["attacking"])
	state.slot_x = float(data.get("slot_x", 0.0))
	state.swing = float(data.get("swing", 0.0))
	state.slow_left = float(data.get("slow_left", 0.0))
	state.slow_amount = float(data.get("slow_amount", 0.0))
	state.stun_left = float(data.get("stun_left", 0.0))
	state.phase_left = float(data.get("phase_left", 0.0))
	state.phase_gap = float(data.get("phase_gap", 0.0))
	state.quiet_time = float(data.get("quiet_time", 0.0))
	state.frenzy_left = float(data.get("frenzy_left", 0.0))
	state.rind_hp = float(data.get("rind_hp", 0.0))
	state.rind_max = float(data.get("rind_max", 0.0))
	state.rind_phase = int(data.get("rind_phase", 0))
	state.lit_left = float(data.get("lit_left", 0.0))
	state.crack_owner = int(data.get("crack_owner", 0))
	state.crack_weapon = str(data.get("crack_weapon", ""))
	state.relit = bool(data.get("relit", false))
	state.bursted = bool(data.get("bursted", false))
	state.haste_left = float(data.get("haste_left", 0.0))
	state.haste_amount = float(data.get("haste_amount", 0.0))
	state.shriek_gap = float(data.get("shriek_gap", 0.0))
	state.shriek_windup = float(data.get("shriek_windup", 0.0))
	state.deafened_left = float(data.get("deafened_left", 0.0))
	state.deafened_miss = bool(data.get("deafened_miss", false))
	state.bishop_phase = int(data.get("bishop_phase", 1))
	state.bishop_windup = float(data.get("bishop_windup", 0.0))
	state.bishop_barrage = float(data.get("bishop_barrage", 0.0))
	state.bishop_summon = float(data.get("bishop_summon", 0.0))
	state.bishop_channel = float(data.get("bishop_channel", 0.0))
	state.bishop_toll_hp = float(data.get("bishop_toll_hp", 1.0))
	state.choir_aura_left = float(data.get("choir_aura_left", 0.0))
	state.choir_strip_left = float(data.get("choir_strip_left", 0.0))
	state.brittle_left = float(data.get("brittle_left", 0.0))
	state.knock_x = float(data.get("knock_x", 0.0))
	state.knock_y = float(data.get("knock_y", 0.0))
	state.wisp_phase = float(data.get("wisp_phase", 0.0))
	state.wisp_gap = float(data.get("wisp_gap", 0.0))
	state.wisp_windup = float(data.get("wisp_windup", 0.0))
	return state
