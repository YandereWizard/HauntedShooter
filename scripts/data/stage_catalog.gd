extends RefCounted
class_name StageCatalog

## Loads stage_XX.tres files in filename order. The first stage is the default
## so solo quick-start and existing tests stay on Northgate Mansion.

const DIR := "res://assets/data/stages"
const DEFAULT_ID := "northgate"

static var _stages: Array = []
static var _by_id: Dictionary = {}


static func all() -> Array:
	_ensure()
	return _stages


static func ids() -> PackedStringArray:
	_ensure()
	var out := PackedStringArray()
	for stage in _stages:
		out.append(str(stage.id))
	return out


static func default_stage() -> StageData:
	return by_id(DEFAULT_ID)


static func by_id(stage_id: String) -> StageData:
	_ensure()
	var key := stage_id.strip_edges()
	if key != "" and _by_id.has(key):
		return _by_id[key]
	if _by_id.has(DEFAULT_ID):
		return _by_id[DEFAULT_ID]
	if not _stages.is_empty():
		return _stages[0]
	return StageData.new()


static func has_id(stage_id: String) -> bool:
	_ensure()
	return _by_id.has(stage_id.strip_edges())


static func resolve_id(stage_id: String) -> String:
	if has_id(stage_id):
		return stage_id.strip_edges()
	return DEFAULT_ID


static func _ensure() -> void:
	if not _stages.is_empty():
		return
	var dir := DirAccess.open(DIR)
	if dir == null:
		push_error("StageCatalog could not open %s" % DIR)
		return
	var names := dir.get_files()
	names.sort()
	for name in names:
		if not str(name).ends_with(".tres"):
			continue
		var res := load(DIR.path_join(name)) as StageData
		if res == null or str(res.id) == "":
			continue
		_stages.append(res)
		_by_id[str(res.id)] = res
