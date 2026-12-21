extends Node

const BASE_DB := -8.0

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []

func setup() -> void:
	for name in ["shot", "shot_rifle", "shot_smg", "shot_shotgun", "shot_revolver", "shot_blunder", "shot_crossbow", "zap", "thunder", "censer", "pumpkin", "organ", "organ_chord", "coin", "reload_click", "reload_clack", "chime", "hit", "death", "house", "wave", "win", "lose", "ability_flask", "ability_salt", "ability_spectral", "ability_lantern", "ability_prayer"]:
		var path := "res://assets/audio/%s.wav" % name
		if ResourceLoader.exists(path):
			_streams[name] = load(path)
	# Holy Prayer uses the existing chime. Keep the lantern sting loaded so old
	# captures and any leftover event still play.
	if not _streams.has("ability_prayer"):
		if _streams.has("chime"):
			_streams["ability_prayer"] = _streams["chime"]
		elif _streams.has("ability_lantern"):
			_streams["ability_prayer"] = _streams["ability_lantern"]
	for _i in 8:
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		voice.volume_db = BASE_DB
		add_child(voice)
		_voices.append(voice)

func play(name: String, pitch: float = 1.0, volume_db: float = BASE_DB) -> void:
	if not _streams.has(name):
		return
	var voice: AudioStreamPlayer = null
	for candidate in _voices:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		voice = _voices[0]
	voice.stream = _streams[name]
	voice.pitch_scale = pitch
	voice.volume_db = volume_db
	voice.play()

## ±8% pitch and a small loudness wobble, so a sound that fires over and over does not grate.
## `pitch` is the center. A defense hit stays higher than a house hit.
func play_varied(name: String, pitch: float = 1.0) -> void:
	play(name, pitch * randf_range(0.92, 1.08), BASE_DB + randf_range(-1.6, 1.2))
