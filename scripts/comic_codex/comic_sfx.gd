extends RefCounted
class_name ComicCodexSfx

## Tiny procedural comic stingers. Built in memory so the module ships no wavs.

const MIX_RATE := 22050


static func page_turn() -> AudioStreamWAV:
	return _burst(0.16, 180.0, 0.22, true)


static func sfx_pop() -> AudioStreamWAV:
	return _burst(0.12, 420.0, 0.34, false)


static func _burst(seconds: float, freq: float, gain: float, noise: bool) -> AudioStreamWAV:
	var frames := int(MIX_RATE * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / float(MIX_RATE)
		var env := 1.0 - (float(i) / float(maxi(frames - 1, 1)))
		env *= env
		var sample := sin(TAU * freq * t) * env
		if noise:
			sample = sample * 0.35 + (randf() * 2.0 - 1.0) * env * 0.65
		var pcm := int(clampf(sample * gain, -1.0, 1.0) * 32767.0)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
