extends RefCounted
class_name WeaponJuice

## Shared weapon-feel numbers. The simulation never reads this file.

const SHELL_CAP := 48
const FLOOR_Y := 148.0

const LIGHT := ["starter_pistol", "smg", "revolver"]
const HEAVY := ["shotgun", "blunderbuss", "rifle", "pumpkin", "organ", "cuckoo", "vacuum"]
const SHELL_GUNS := ["starter_pistol", "smg", "revolver", "rifle", "shotgun", "blunderbuss"]
const SHOTGUN_SHELLS := ["shotgun", "blunderbuss"]


static func recoil_scale(weapon_id: String) -> float:
	if weapon_id == "censer":
		return 0.0
	if weapon_id == "phonograph":
		return 0.35
	if LIGHT.has(weapon_id):
		return 0.62
	if HEAVY.has(weapon_id):
		return 1.38
	if weapon_id == "smg":
		return 0.55
	return 1.0


static func camera_kick(weapon_id: String) -> float:
	if LIGHT.has(weapon_id) or weapon_id == "smg":
		return 0.07
	if HEAVY.has(weapon_id):
		return 0.16
	if weapon_id == "tesla" or weapon_id == "crossbow":
		return 0.10
	return 0.09


static func ejects_shell(weapon_id: String) -> bool:
	return SHELL_GUNS.has(weapon_id)


static func shell_kind(weapon_id: String) -> String:
	return "shot" if SHOTGUN_SHELLS.has(weapon_id) else "brass"


static func flash_family(style: String) -> String:
	if style in ["shotgun", "blunderbuss"]:
		return "blast"
	if style == "tesla":
		return "tesla"
	if style in ["chandelier", "toaster", "censer", "pumpkin", "cuckoo"]:
		return "ember"
	if style in ["vacuum", "phonograph", "organ"]:
		return "wacky"
	if style in ["rifle", "crossbow"]:
		return "rifle"
	return "pistol"
