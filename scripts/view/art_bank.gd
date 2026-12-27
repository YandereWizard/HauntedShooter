extends RefCounted
class_name ArtBank

## Frames keyed by enemy id (and "player"). Missing files are skipped so a
## half-imported project still runs with whatever art is present.

const ATTACK_SCALE := {
	"player": 1.0,
	"rifle": 1.0,
	"smg": 1.0,
	"tesla": 1.0,
	"censer": 1.0,
	"pumpkin": 1.0,
	"organ": 1.0,
	"shotgun": 1.0,
	"revolver": 1.0,
	"blunderbuss": 1.0,
	"crossbow": 1.0,
	"regular_zombie": 1.05,
	"heavy_zombie": 1.08,
	"fast_skeleton": 1.22,
	"banshee": 1.0,
	"coffin_bearer": 1.0,
	"troll": 1.0,
	"crawler": 1.0,
	"ghoul": 1.0,
	"grave_brute": 1.0,
	"grave_colossus": 1.0,
	"rindwalker": 1.06,
	"choirless_bishop": 1.0,
	"lantern_wisp": 1.04,
	"gargoyle_brute": 1.02,
}

const _FILES := {
	"player": {
		"idle": ["res://assets/art/characters/player_idle.png"],
		"walk": [
			"res://assets/art/characters/player_walk_a.png",
			"res://assets/art/characters/player_walk_b.png",
		],
		"attack": ["res://assets/art/characters/player_shoot.png"],
	},
	"rifle": {
		"idle": ["res://assets/art/characters/rifle_idle.png"],
		"walk": [
			"res://assets/art/characters/rifle_walk_a.png",
			"res://assets/art/characters/rifle_walk_b.png",
		],
		"attack": ["res://assets/art/characters/rifle_shoot.png"],
	},
	"smg": {
		"idle": ["res://assets/art/characters/smg_idle.png"],
		"walk": [
			"res://assets/art/characters/smg_walk_a.png",
			"res://assets/art/characters/smg_walk_b.png",
		],
		"attack": ["res://assets/art/characters/smg_shoot.png"],
	},
	"tesla": {
		"idle": ["res://assets/art/characters/tesla_idle.png"],
		"walk": [
			"res://assets/art/characters/tesla_walk_a.png",
			"res://assets/art/characters/tesla_walk_b.png",
		],
		"attack": ["res://assets/art/characters/tesla_shoot.png"],
	},
	"censer": {
		"idle": ["res://assets/art/characters/censer_idle.png"],
		"walk": [
			"res://assets/art/characters/censer_walk_a.png",
			"res://assets/art/characters/censer_walk_b.png",
		],
		"attack": ["res://assets/art/characters/censer_shoot.png"],
	},
	"pumpkin": {
		"idle": ["res://assets/art/characters/pumpkin_idle.png"],
		"walk": [
			"res://assets/art/characters/pumpkin_walk_a.png",
			"res://assets/art/characters/pumpkin_walk_b.png",
		],
		"attack": ["res://assets/art/characters/pumpkin_shoot.png"],
	},
	"organ": {
		"idle": ["res://assets/art/characters/organ_idle.png"],
		"walk": [
			"res://assets/art/characters/organ_walk_a.png",
			"res://assets/art/characters/organ_walk_b.png",
		],
		"attack": ["res://assets/art/characters/organ_shoot.png"],
	},
	"shotgun": {
		"idle": ["res://assets/art/characters/shotgun_idle.png"],
		"walk": [
			"res://assets/art/characters/shotgun_walk_a.png",
			"res://assets/art/characters/shotgun_walk_b.png",
		],
		"attack": ["res://assets/art/characters/shotgun_shoot.png"],
	},
	"revolver": {
		"idle": ["res://assets/art/characters/revolver_idle.png"],
		"walk": [
			"res://assets/art/characters/revolver_walk_a.png",
			"res://assets/art/characters/revolver_walk_b.png",
		],
		"attack": ["res://assets/art/characters/revolver_shoot.png"],
	},
	"blunderbuss": {
		"idle": ["res://assets/art/characters/blunderbuss_idle.png"],
		"walk": [
			"res://assets/art/characters/blunderbuss_walk_a.png",
			"res://assets/art/characters/blunderbuss_walk_b.png",
		],
		"attack": ["res://assets/art/characters/blunderbuss_shoot.png"],
	},
	"crossbow": {
		"idle": ["res://assets/art/characters/crossbow_idle.png"],
		"walk": [
			"res://assets/art/characters/crossbow_walk_a.png",
			"res://assets/art/characters/crossbow_walk_b.png",
		],
		"attack": ["res://assets/art/characters/crossbow_shoot.png"],
	},
	"regular_zombie": {
		"walk": [
			"res://assets/art/characters/zombie_walk_a.png",
			"res://assets/art/characters/zombie_walk_b.png",
		],
		"attack": ["res://assets/art/characters/zombie_attack.png"],
	},
	"heavy_zombie": {
		"walk": [
			"res://assets/art/characters/heavy_walk_a.png",
			"res://assets/art/characters/heavy_walk_b.png",
		],
		"attack": ["res://assets/art/characters/heavy_attack.png"],
	},
	"fast_skeleton": {
		"walk": [
			"res://assets/art/characters/skeleton_walk_a.png",
			"res://assets/art/characters/skeleton_walk_b.png",
		],
		"attack": ["res://assets/art/characters/skeleton_attack.png"],
	},
	"banshee": {
		"walk": [
			"res://assets/art/characters/banshee_walk_a.png",
			"res://assets/art/characters/banshee_walk_b.png",
		],
		"attack": ["res://assets/art/characters/banshee_attack.png"],
		"hurt": ["res://assets/art/characters/banshee_hurt.png"],
		"death": ["res://assets/art/characters/banshee_death.png"],
	},
	"coffin_bearer": {
		"walk": [
			"res://assets/art/characters/coffin_walk_a.png",
			"res://assets/art/characters/coffin_walk_b.png",
		],
		"attack": ["res://assets/art/characters/coffin_attack.png"],
		"hurt": ["res://assets/art/characters/coffin_hurt.png"],
		"death": ["res://assets/art/characters/coffin_death.png"],
	},
	"troll": {
		"walk": [
			"res://assets/art/characters/troll_walk_a.png",
			"res://assets/art/characters/troll_walk_b.png",
		],
		"attack": ["res://assets/art/characters/troll_attack.png"],
	},
	"crawler": {
		"walk": [
			"res://assets/art/characters/crawler_walk_a.png",
			"res://assets/art/characters/crawler_walk_b.png",
		],
		"attack": ["res://assets/art/characters/crawler_attack.png"],
	},
	"ghoul": {
		"walk": [
			"res://assets/art/characters/ghoul_walk_a.png",
			"res://assets/art/characters/ghoul_walk_b.png",
		],
		"attack": ["res://assets/art/characters/ghoul_attack.png"],
	},
	"grave_brute": {
		"walk": [
			"res://assets/art/characters/grave_brute_walk_a.png",
			"res://assets/art/characters/grave_brute_walk_b.png",
		],
		"attack": ["res://assets/art/characters/grave_brute_attack.png"],
	},
	"grave_colossus": {
		"walk": [
			"res://assets/art/characters/grave_colossus_walk_a.png",
			"res://assets/art/characters/grave_colossus_walk_b.png",
		],
		"attack": ["res://assets/art/characters/grave_colossus_attack.png"],
		"death": ["res://assets/art/characters/grave_colossus_death.png"],
	},
	"rindwalker": {
		"walk": [
			"res://assets/art/characters/rindwalker_walk_a.png",
			"res://assets/art/characters/rindwalker_walk_b.png",
		],
		"attack": ["res://assets/art/characters/rindwalker_attack.png"],
	},
	"choirless_bishop": {
		"idle": [
			"res://assets/art/characters/choirless_bishop_idle.png",
			"res://assets/art/characters/choirless_bishop_walk_a.png",
			"res://assets/art/characters/choirless_bishop_walk_b.png",
			"res://assets/art/characters/choirless_bishop_walk_c.png",
		],
		"walk": [
			"res://assets/art/characters/choirless_bishop_walk_a.png",
			"res://assets/art/characters/choirless_bishop_walk_b.png",
			"res://assets/art/characters/choirless_bishop_walk_c.png",
		],
		"attack": [
			"res://assets/art/characters/choirless_bishop_attack_a.png",
			"res://assets/art/characters/choirless_bishop_attack_b.png",
		],
		"hurt": ["res://assets/art/characters/choirless_bishop_hurt.png"],
		"death": [
			"res://assets/art/characters/choirless_bishop_death_a.png",
			"res://assets/art/characters/choirless_bishop_death_b.png",
			"res://assets/art/characters/choirless_bishop_death_c.png",
		],
		"telegraph": [
			"res://assets/art/characters/choirless_bishop_telegraph_a.png",
			"res://assets/art/characters/choirless_bishop_telegraph_b.png",
		],
		"p2_walk": [
			"res://assets/art/characters/choirless_bishop_p2_walk_a.png",
			"res://assets/art/characters/choirless_bishop_p2_walk_b.png",
			"res://assets/art/characters/choirless_bishop_p2_walk_c.png",
		],
		"p2_attack": [
			"res://assets/art/characters/choirless_bishop_p2_attack_a.png",
			"res://assets/art/characters/choirless_bishop_p2_attack_b.png",
		],
		"p2_telegraph": [
			"res://assets/art/characters/choirless_bishop_p2_telegraph_a.png",
			"res://assets/art/characters/choirless_bishop_p2_telegraph_b.png",
		],
	},
	"lantern_wisp": {
		"walk": [
			"res://assets/art/characters/lantern_wisp_walk_a.png",
			"res://assets/art/characters/lantern_wisp_walk_b.png",
		],
		"attack": ["res://assets/art/characters/lantern_wisp_attack.png"],
		"hurt": ["res://assets/art/characters/lantern_wisp_hurt.png"],
	},
	"gargoyle_brute": {
		"walk": [
			"res://assets/art/characters/gargoyle_brute_walk_a.png",
			"res://assets/art/characters/gargoyle_brute_walk_b.png",
		],
		"attack": ["res://assets/art/characters/gargoyle_brute_attack.png"],
		"hurt": ["res://assets/art/characters/gargoyle_brute_hurt.png"],
	},
}

var frames: Dictionary = {}

func load_all() -> void:
	frames.clear()
	for id in _FILES.keys():
		var entry: Dictionary = _FILES[id]
		frames[id] = {
			"idle": _load_list(entry.get("idle", [])),
			"walk": _load_list(entry["walk"]),
			"attack": _load_list(entry["attack"]),
			"hurt": _load_list(entry.get("hurt", [])),
			"death": _load_list(entry.get("death", [])),
			"telegraph": _load_list(entry.get("telegraph", [])),
			"p2_walk": _load_list(entry.get("p2_walk", [])),
			"p2_attack": _load_list(entry.get("p2_attack", [])),
			"p2_telegraph": _load_list(entry.get("p2_telegraph", [])),
			"attack_scale": float(ATTACK_SCALE.get(id, 1.0)),
		}

func get_frames(id: String) -> Dictionary:
	if frames.has(id):
		return frames[id]
	var guessed := _guess_frames(id)
	if not guessed.is_empty():
		frames[id] = guessed
		return guessed
	return {"idle": [], "walk": [], "attack": [], "hurt": [], "death": [], "attack_scale": 1.0}


## First walk frame, or null when this id has no sprite yet.
func portrait(id: String) -> Texture2D:
	var row := get_frames(id)
	var walk: Array = row.get("walk", [])
	if not walk.is_empty() and walk[0] is Texture2D:
		return walk[0]
	var idle: Array = row.get("idle", [])
	if not idle.is_empty() and idle[0] is Texture2D:
		return idle[0]
	return null


func _guess_frames(id: String) -> Dictionary:
	if id == "":
		return {}
	var walk_a := "res://assets/art/characters/%s_walk_a.png" % id
	var walk_b := "res://assets/art/characters/%s_walk_b.png" % id
	var attack := "res://assets/art/characters/%s_attack.png" % id
	var walk := _load_list([walk_a, walk_b])
	if walk.is_empty():
		return {}
	return {
		"idle": [],
		"walk": walk,
		"attack": _load_list([attack]),
		"hurt": [],
		"death": [],
		"attack_scale": 1.0,
	}

func _load_list(paths: Array) -> Array:
	var out: Array = []
	for path in paths:
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		if tex != null:
			out.append(tex)
	return out
