extends RefCounted
class_name WeaponFoundryWave

## Between-wave foundry flow. After a wave clears, the hill can open this
## workbench so the defender spends ectoplasm souls on the gun in hand.
## Wave 30 is the win, so the foundry stays shut. Shop waves still open the
## foundry first: mods are fitted, then the night continues.

const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")
const StoreScript := preload("res://scripts/weapon_foundry/weapon_foundry_store.gd")

const FINAL_WAVE := 30
const SHOP_WAVES: Array[int] = [5, 10, 15, 20, 25]


static func should_open(cleared_wave: int) -> bool:
	return cleared_wave >= 1 and cleared_wave < FINAL_WAVE


static func is_shop_wave(cleared_wave: int) -> bool:
	return SHOP_WAVES.has(cleared_wave)


static func open_after_wave(store: WeaponFoundryStore, cleared_wave: int) -> Dictionary:
	if store == null:
		return {"ok": false, "reason": "missing store"}
	if not should_open(cleared_wave):
		store.between_wave = false
		return {
			"ok": false,
			"reason": "foundry stays shut",
			"cleared_wave": cleared_wave,
			"shop": is_shop_wave(cleared_wave),
		}
	var grant := Catalog.souls_for_wave(cleared_wave)
	store.grant_souls(grant)
	store.wave = cleared_wave
	store.between_wave = true
	return {
		"ok": true,
		"cleared_wave": cleared_wave,
		"next_wave": cleared_wave + 1,
		"souls_granted": grant,
		"souls": store.souls,
		"shop_after": is_shop_wave(cleared_wave),
		"equipped": store.equipped,
	}


static func ready_for_next_wave(store: WeaponFoundryStore) -> Dictionary:
	if store == null:
		return {"ok": false, "reason": "missing store"}
	if not store.between_wave:
		return {"ok": false, "reason": "foundry is not open"}
	store.between_wave = false
	store.wave = mini(store.wave + 1, FINAL_WAVE)
	return {
		"ok": true,
		"wave": store.wave,
		"equipped": store.equipped,
		"stats": store.stats_of(store.equipped),
		"souls": store.souls,
	}


static func banner_text(cleared_wave: int) -> String:
	if not should_open(cleared_wave):
		return "THE NIGHT IS OVER"
	return "WAVE %d CLEARED  ·  FIT THE GUN BEFORE WAVE %d" % [cleared_wave, cleared_wave + 1]
