extends Node
class_name WeaponFoundrySfx

## Tiny procedural comic stingers for foundry purchases. No external wavs.

const MIX_RATE := 22050

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)


func play_fit(kind: String = "fit") -> void:
	if _player == null:
		return
	if DisplayServer.get_name() == "headless":
		return
	_player.stop()
	_player.stream = _make_stream(kind)
	_player.play()


func _exit_tree() -> void:
	if _player != null:
		_player.stop()
		_player.stream = null


func play_deny() -> void:
	play_fit("deny")


func play_ready() -> void:
	play_fit("ready")


func _make_stream(kind: String) -> AudioStreamWAV:
	var duration := 0.18
	var freq := 420.0
	match kind:
		"salt":
			duration = 0.28
			freq = 880.0
		"scope":
			duration = 0.16
			freq = 660.0
		"drum":
			duration = 0.20
			freq = 180.0
		"bayonet":
			duration = 0.14
			freq = 980.0
		"deny":
			duration = 0.16
			freq = 140.0
		"ready":
			duration = 0.24
			freq = 520.0
		_:
			pass
	var frames := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / float(MIX_RATE)
		var env := 1.0 - t / duration
		var sample := sin(TAU * freq * t) * env
		if kind == "salt":
			sample += (randf() * 2.0 - 1.0) * 0.35 * env
		elif kind == "drum":
			sample += sin(TAU * 90.0 * t) * 0.5 * env
		elif kind == "bayonet":
			sample += sin(TAU * freq * 1.5 * t) * 0.4 * env
		var pcm := int(clampf(sample, -1.0, 1.0) * 24000.0)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
