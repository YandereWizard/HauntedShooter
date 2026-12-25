extends RefCounted
class_name ContentDB

## Loads the tunable .tres files. Adding a wave_XX.tres or an enemy file
## picks it up without a code change; waves run in filename order.

var config: MatchConfig
var enemies: Dictionary = {}
var weapons: Dictionary = {}
var waves: Array = []
var upgrades: Dictionary = {}
var weapon_upgrades: Dictionary = {}
var defenses: Dictionary = {}
var abilities: Dictionary = {}
var ability_upgrades: Dictionary = {}
var progression: ProgressionData
var stages: Array = []

static func load_default() -> ContentDB:
	var db := ContentDB.new()
	db.config = load("res://assets/data/match_config.tres") as MatchConfig
	db.enemies = _load_by_id("res://assets/data/enemies")
	db.weapons = _load_by_id("res://assets/data/weapons")
	db.waves = _load_sorted("res://assets/data/waves")
	db.upgrades = _load_by_id("res://assets/data/upgrades")
	db.weapon_upgrades = _load_by_id("res://assets/data/weapon_upgrades")
	db.defenses = _load_by_id("res://assets/data/defenses")
	db.abilities = _load_by_id("res://assets/data/abilities")
	db.ability_upgrades = _load_by_id("res://assets/data/ability_upgrades")
	db.progression = load("res://assets/data/progression.tres") as ProgressionData
	db.stages = StageCatalog.all()
	return db

## Level 1 and Level 2 share `waves`. A stage with its own folder keeps those
## tables off the default night so existing tests stay on Northgate.
func waves_for_stage(stage: StageData) -> Array:
	if stage == null:
		return waves
	var folder := str(stage.wave_dir).strip_edges()
	if folder == "":
		return waves
	var loaded := ContentDB._load_sorted(folder)
	if loaded.size() != 30:
		push_error("Stage %s wave folder %s has %d waves" % [stage.id, folder, loaded.size()])
		return waves
	return loaded

static func _load_by_id(dir_path: String) -> Dictionary:
	var out := {}
	for res in _load_sorted(dir_path):
		out[res.id] = res
	return out

static func _load_sorted(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("ContentDB could not open %s" % dir_path)
		return out
	var names := dir.get_files()
	names.sort()
	for name in names:
		if not name.ends_with(".tres"):
			continue
		out.append(load(dir_path.path_join(name)))
	return out
