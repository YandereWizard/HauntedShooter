extends RefCounted
class_name BuildLook

## View-only combat look for a Rank-3 Keystone or a forged Masterwork.
## The simulation never reads this file. Gameplay, hit tests, and snapshots stay
## on the gun ranks; this only tints the muzzle, the tracer, the hit sparks,
## and the harmonic that layers on the shot.

const PATHS := {
	"gunslinger": {"muzzle": Color("F0C14A"), "trail": Color("FFE7A0"), "spark": Color("FFF3C4"), "pitch": 1.18, "kind": "gold"},
	"heavy_caliber": {"muzzle": Color("D6453D"), "trail": Color("F08A6A"), "spark": Color("FFB0A0"), "pitch": 0.86, "kind": "crimson"},
	"bullet_storm": {"muzzle": Color("B8D4FF"), "trail": Color("E8F2FF"), "spark": Color("F4F8FF"), "pitch": 1.32, "kind": "ice"},
	"tactical_suppression": {"muzzle": Color("4AA8A0"), "trail": Color("8ED4CC"), "spark": Color("C8F0EA"), "pitch": 1.08, "kind": "teal"},
	"deadly_precision": {"muzzle": Color("F6E2B8"), "trail": Color("FFF6D8"), "spark": Color("FFFBEA"), "pitch": 1.22, "kind": "gold"},
	"experimental_bolts": {"muzzle": Color("FF6A1A"), "trail": Color("FFB060"), "spark": Color("FFD0A0"), "pitch": 0.94, "kind": "ember"},
	"breacher": {"muzzle": Color("E0A03A"), "trail": Color("F6C45A"), "spark": Color("FFE7A0"), "pitch": 0.90, "kind": "brass"},
	"crowd_breaker": {"muzzle": Color("C4783A"), "trail": Color("E8A060"), "spark": Color("F6C890"), "pitch": 0.88, "kind": "copper"},
	"marksman": {"muzzle": Color("E8EEF8"), "trail": Color("F4F8FF"), "spark": Color("FFFFFF"), "pitch": 1.26, "kind": "silver"},
	"assault_specialist": {"muzzle": Color("FF8A3A"), "trail": Color("FFB060"), "spark": Color("FFD8A0"), "pitch": 1.04, "kind": "ember"},
	"duelist": {"muzzle": Color("D8E0EA"), "trail": Color("F0F4FA"), "spark": Color("FFFFFF"), "pitch": 1.14, "kind": "silver"},
	"moonlit": {"muzzle": Color("9BB8E8"), "trail": Color("D8E4FF"), "spark": Color("EEF4FF"), "pitch": 1.28, "kind": "moon"},
	"charge": {"muzzle": Color("D4A84A"), "trail": Color("F0D48A"), "spark": Color("FFE7A0"), "pitch": 0.92, "kind": "brass"},
	"seasoned": {"muzzle": Color("F4F2E8"), "trail": Color("FFFFFF"), "spark": Color("E8EEF8"), "pitch": 1.16, "kind": "salt"},
	"consecrated": {"muzzle": Color("F0D060"), "trail": Color("FFE7A0"), "spark": Color("FFF6D0"), "pitch": 1.20, "kind": "gold"},
	"spirits": {"muzzle": Color("C9A0FF"), "trail": Color("E0C8FF"), "spark": Color("F0E4FF"), "pitch": 1.34, "kind": "arcane"},
	"demolition": {"muzzle": Color("F08A24"), "trail": Color("FFB060"), "spark": Color("FFD090"), "pitch": 0.96, "kind": "ember"},
	"harvest": {"muzzle": Color("E8B84A"), "trail": Color("F6D070"), "spark": Color("FFE7A0"), "pitch": 1.02, "kind": "gold"},
	"overcharge": {"muzzle": Color("7EE0FF"), "trail": Color("B8F0FF"), "spark": Color("E8FBFF"), "pitch": 1.36, "kind": "tesla"},
	"mad": {"muzzle": Color("8A6BFF"), "trail": Color("C4B0FF"), "spark": Color("E4DCFF"), "pitch": 1.40, "kind": "arcane"},
	"fortissimo": {"muzzle": Color("E8C070"), "trail": Color("F6E0A8"), "spark": Color("FFF3C4"), "pitch": 1.10, "kind": "brass"},
	"hymnal": {"muzzle": Color("9B7AD4"), "trail": Color("C8B0E8"), "spark": Color("E8DCF8"), "pitch": 1.24, "kind": "arcane"},
	"tallow": {"muzzle": Color("F5B951"), "trail": Color("EFE6D2"), "spark": Color("FFDF6E"), "pitch": 1.06, "kind": "gold"},
	"vinyl": {"muzzle": Color("5CE1E6"), "trail": Color("D4A85A"), "spark": Color("F5B951"), "pitch": 1.18, "kind": "brass"},
	"hearth": {"muzzle": Color("F27D52"), "trail": Color("D99B4E"), "spark": Color("F5B951"), "pitch": 0.94, "kind": "ember"},
}


static func blank() -> Dictionary:
	return {
		"active": false,
		"tier": "",
		"path_id": "",
		"path_name": "",
		"behavior": "",
		"upgrade_id": "",
		"muzzle": Color.WHITE,
		"trail": Color.WHITE,
		"spark": Color.WHITE,
		"pitch": 1.0,
		"kind": "",
		"intensity": 0.0,
	}


## Look for the gun this defender is holding, or for [param weapon_id] when set.
static func profile(sim: GameSimulation, player: PlayerState, weapon_id: String = "") -> Dictionary:
	if sim == null or player == null:
		return blank()
	var gun := weapon_id if weapon_id != "" else player.weapon_id
	if gun == "":
		return blank()
	var masterwork := owned_masterwork(player, gun, sim.weapon_upgrades)
	if masterwork != null:
		return _from_upgrade(masterwork, "masterwork")
	var keystone := owned_keystone(player, gun, sim.weapon_upgrades)
	if keystone != null:
		return _from_upgrade(keystone, "keystone")
	return blank()


static func profile_for_shot(sim: GameSimulation, shot) -> Dictionary:
	if sim == null or shot == null:
		return blank()
	var player := sim.player_by_id(int(shot.owner_id))
	if player == null:
		return blank()
	return profile(sim, player, str(shot.weapon_id))


static func owned_keystone(player: PlayerState, weapon_id: String, catalog: Dictionary) -> WeaponUpgradeData:
	return _owned_flag(player, weapon_id, catalog, true, false)


static func owned_masterwork(player: PlayerState, weapon_id: String, catalog: Dictionary) -> WeaponUpgradeData:
	return _owned_flag(player, weapon_id, catalog, false, true)


static func path_colors(path_id: String) -> Dictionary:
	if PATHS.has(path_id):
		return (PATHS[path_id] as Dictionary).duplicate()
	return _fallback_colors(path_id)


static func _owned_flag(player: PlayerState, weapon_id: String, catalog: Dictionary, keystone: bool, masterwork: bool) -> WeaponUpgradeData:
	if player == null or weapon_id == "" or catalog.is_empty():
		return null
	for id in player.gun_ranks.keys():
		if int(player.gun_ranks[id]) <= 0:
			continue
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data == null or data.weapon_id != weapon_id:
			continue
		if keystone and data.keystone:
			return data
		if masterwork and data.is_masterwork:
			return data
	return null


static func _from_upgrade(data: WeaponUpgradeData, tier: String) -> Dictionary:
	var colors := path_colors(data.path_id)
	var muzzle: Color = colors["muzzle"]
	var trail: Color = colors["trail"]
	var spark: Color = colors["spark"]
	var pitch := float(colors["pitch"])
	var intensity := 0.62
	if tier == "masterwork":
		muzzle = muzzle.lerp(Color(1.0, 0.98, 0.92), 0.18)
		trail = trail.lerp(Color(1.0, 1.0, 1.0), 0.22)
		spark = spark.lerp(Color(1.0, 1.0, 1.0), 0.28)
		pitch += 0.12
		intensity = 1.0
	return {
		"active": true,
		"tier": tier,
		"path_id": data.path_id,
		"path_name": data.path_name,
		"behavior": data.behavior,
		"upgrade_id": data.id,
		"muzzle": muzzle,
		"trail": trail,
		"spark": spark,
		"pitch": pitch,
		"kind": str(colors["kind"]),
		"intensity": intensity,
	}


## Unknown future paths still get a stable moonlit tint from the path id.
static func _fallback_colors(path_id: String) -> Dictionary:
	var hashed := 0
	for i in path_id.length():
		hashed = (hashed * 33 + path_id.unicode_at(i)) % 360
	var hue := float(hashed) / 360.0
	var muzzle := Color.from_hsv(hue, 0.55, 0.95)
	var trail := Color.from_hsv(hue, 0.32, 1.0)
	var spark := Color.from_hsv(hue, 0.18, 1.0)
	return {
		"muzzle": muzzle,
		"trail": trail,
		"spark": spark,
		"pitch": 1.0 + float(hashed % 40) / 100.0,
		"kind": "moon",
	}
