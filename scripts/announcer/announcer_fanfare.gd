extends Node
class_name AnnouncerFanfare

## Procedural comic fanfare. Builds PCM through AudioStreamGenerator so the
## overlay never needs authored wav files.

const MIX_RATE := 22050.0
const BUFFER_S := 0.45

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[Dictionary] = []
var _time := 0.0
var muted := false


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = BUFFER_S
	_player.stream = stream
	add_child(_player)
	set_process(true)


func _exit_tree() -> void:
	_shutdown()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_shutdown()


func _shutdown() -> void:
	_voices.clear()
	_playback = null
	if _player != null and is_instance_valid(_player):
		_player.stop()
		_player.stream = null


func play_medal(medal_id: String) -> void:
	if muted or _headless():
		return
	_ensure_playing()
	var root := _root_for(medal_id)
	_voices.append(_tone(root, 0.00, 0.16, 0.22, "square"))
	_voices.append(_tone(root * 1.25, 0.07, 0.16, 0.20, "square"))
	_voices.append(_tone(root * 1.5, 0.14, 0.22, 0.24, "tri"))
	_voices.append(_tone(root * 2.0, 0.22, 0.28, 0.18, "sine"))
	_voices.append(_noise(0.00, 0.08, 0.10))


func play_combo_tick(count: int) -> void:
	if muted or count <= 1 or _headless():
		return
	_ensure_playing()
	var pitch := 420.0 + float(mini(count, 12)) * 28.0
	_voices.append(_tone(pitch, 0.00, 0.07, 0.10, "sine"))


func play_break() -> void:
	if muted or _headless():
		return
	_ensure_playing()
	_voices.append(_tone(220.0, 0.00, 0.18, 0.16, "square"))
	_voices.append(_tone(146.0, 0.08, 0.22, 0.14, "tri"))


func preview_pcm(medal_id: String, frames: int = 2048) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var root := _root_for(medal_id)
	for i in frames:
		var t := float(i) / MIX_RATE
		var sample := 0.0
		sample += _sample_voice(_tone(root, 0.00, 0.16, 0.22, "square"), t)
		sample += _sample_voice(_tone(root * 1.5, 0.08, 0.20, 0.18, "tri"), t)
		samples[i] = clampf(sample, -1.0, 1.0)
	return samples


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	for _i in frames:
		var sample := 0.0
		var alive: Array[Dictionary] = []
		for voice in _voices:
			var local_t := _time - float(voice["start"])
			if local_t < 0.0:
				alive.append(voice)
				continue
			if local_t > float(voice["dur"]):
				continue
			sample += _sample_voice(voice, _time)
			alive.append(voice)
		_voices = alive
		sample = clampf(sample, -1.0, 1.0)
		_playback.push_frame(Vector2(sample, sample))
		_time += 1.0 / MIX_RATE


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _ensure_playing() -> void:
	if _player == null or _headless():
		return
	if not _player.playing:
		_player.play()
		_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
		_time = 0.0


func _root_for(medal_id: String) -> float:
	match medal_id:
		"double_tap":
			return 392.0
		"triple_spook":
			return 440.0
		"crypt_sweep":
			return 494.0
		"bone_collector":
			return 523.25
		"graveyard_shift":
			return 587.33
		"undead_legend":
			return 659.25
		"boss_buster":
			return 349.23
		"close_shave":
			return 698.46
		_:
			return 440.0


func _tone(freq: float, start: float, dur: float, amp: float, wave: String) -> Dictionary:
	return {"freq": freq, "start": start, "dur": dur, "amp": amp, "wave": wave}


func _noise(start: float, dur: float, amp: float) -> Dictionary:
	return {"freq": 0.0, "start": start, "dur": dur, "amp": amp, "wave": "noise"}


func _sample_voice(voice: Dictionary, abs_t: float) -> float:
	var local_t := abs_t - float(voice["start"])
	var dur := float(voice["dur"])
	if local_t < 0.0 or local_t > dur:
		return 0.0
	var env := 1.0 - (local_t / dur)
	env *= env
	var amp := float(voice["amp"]) * env
	var wave := str(voice["wave"])
	if wave == "noise":
		return amp * (randf() * 2.0 - 1.0)
	var phase := TAU * float(voice["freq"]) * local_t
	match wave:
		"square":
			return amp * (1.0 if sin(phase) >= 0.0 else -1.0) * 0.55
		"tri":
			return amp * (2.0 * absf(fmod(local_t * float(voice["freq"]), 1.0) - 0.5) * 2.0 - 1.0)
		_:
			return amp * sin(phase)
