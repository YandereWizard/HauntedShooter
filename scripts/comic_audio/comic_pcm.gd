extends RefCounted
class_name ComicPcm

## Shared 16-bit PCM helpers for the comic soundtrack and SFX bank.
## Loops wrap note tails so a vamp can restart without a click.

const MIX_RATE := 22050


static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


static func wrap_index(idx: int, n: int) -> int:
	if n <= 0:
		return 0
	var i := idx % n
	if i < 0:
		i += n
	return i


static func mix_at(buf: PackedFloat32Array, idx: int, sample: float) -> void:
	var n := buf.size()
	if n <= 0:
		return
	var i := wrap_index(idx, n)
	buf[i] = buf[i] + sample


static func peak_of(buf: PackedFloat32Array) -> float:
	var peak := 0.0001
	for i in buf.size():
		peak = maxf(peak, absf(buf[i]))
	return peak


static func rms_of(buf: PackedFloat32Array) -> float:
	if buf.is_empty():
		return 0.0
	var acc := 0.0
	var step := maxi(1, int(buf.size() / 4000))
	var count := 0
	for i in range(0, buf.size(), step):
		acc += buf[i] * buf[i]
		count += 1
	if count <= 0:
		return 0.0
	return sqrt(acc / float(count))


static func limit_peak(buf: PackedFloat32Array, target_peak: float = 0.86) -> void:
	var n := buf.size()
	if n <= 1:
		return
	var peak := peak_of(buf)
	var gain := target_peak / peak
	for i in n:
		var x := buf[i] * gain
		buf[i] = x / (1.0 + absf(x) * 0.32)


static func limit_and_seal(buf: PackedFloat32Array, target_peak: float = 0.86) -> void:
	var n := buf.size()
	if n <= 8:
		return
	limit_peak(buf, target_peak)
	## Equal-power wrap so the loop seam stays click-free.
	var fade := mini(160, int(n / 10))
	for i in fade:
		var w := float(i) / float(fade)
		var a := buf[i]
		var b := buf[n - fade + i]
		buf[i] = a * w + b * (1.0 - w)
		buf[n - fade + i] = b * w + a * (1.0 - w)


static func wav_from(samples: PackedFloat32Array, loop: bool, mix_rate: int = MIX_RATE) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var s := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


static func pcm_peak_i16(data: PackedByteArray) -> int:
	var peak := 0
	var frames := int(data.size() / 2)
	var step := maxi(1, int(frames / 4000))
	for i in range(0, frames, step):
		var lo := int(data[i * 2])
		var hi := int(data[i * 2 + 1])
		var sample := lo | (hi << 8)
		if sample >= 32768:
			sample -= 65536
		peak = maxi(peak, absi(sample))
	return peak


static func pcm_rms_i16(data: PackedByteArray) -> float:
	var frames := int(data.size() / 2)
	if frames <= 0:
		return 0.0
	var acc := 0.0
	var step := maxi(1, int(frames / 4000))
	var count := 0
	for i in range(0, frames, step):
		var lo := int(data[i * 2])
		var hi := int(data[i * 2 + 1])
		var sample := lo | (hi << 8)
		if sample >= 32768:
			sample -= 65536
		var x := float(sample) / 32767.0
		acc += x * x
		count += 1
	if count <= 0:
		return 0.0
	return sqrt(acc / float(count))


static func seam_delta(data: PackedByteArray) -> int:
	var frames := int(data.size() / 2)
	if frames < 2:
		return 0
	var first := _i16(data, 0)
	var last := _i16(data, frames - 1)
	return absi(first - last)


static func _i16(data: PackedByteArray, frame: int) -> int:
	var lo := int(data[frame * 2])
	var hi := int(data[frame * 2 + 1])
	var sample := lo | (hi << 8)
	if sample >= 32768:
		sample -= 65536
	return sample
