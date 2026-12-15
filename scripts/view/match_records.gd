extends RefCounted
class_name MatchRecords

## Personal bests for this machine. The simulation never reads the file.
## Co-op saves the wave the match reached and the local defender's kills.

const PATH := "user://records.cfg"


static func load_best() -> Dictionary:
	var wave := 0
	var kills := 0
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		wave = maxi(int(file.get_value("best", "wave", 0)), 0)
		kills = maxi(int(file.get_value("best", "kills", 0)), 0)
	return {"wave": wave, "kills": kills}


## Keeps the higher wave and the higher kill total. Either one is a new best.
static func consider(wave: int, kills: int) -> Dictionary:
	var prior := load_best()
	var best_wave := maxi(wave, int(prior["wave"]))
	var best_kills := maxi(kills, int(prior["kills"]))
	var new_wave := wave > int(prior["wave"])
	var new_kills := kills > int(prior["kills"])
	if new_wave or new_kills:
		_write(best_wave, best_kills)
	return {
		"wave": best_wave,
		"kills": best_kills,
		"new_wave": new_wave,
		"new_kills": new_kills,
		"improved": new_wave or new_kills,
	}


static func force(wave: int, kills: int) -> void:
	_write(maxi(wave, 0), maxi(kills, 0))


static func _write(wave: int, kills: int) -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("best", "wave", wave)
	file.set_value("best", "kills", kills)
	file.save(PATH)
