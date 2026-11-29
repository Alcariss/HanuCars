class_name ChipSound
extends RefCounted
## 8-bit style sounds generated in code (11 kHz, signed 8-bit, mono): no audio files needed.
##   "engine"    looping buzzy pulse wave; the player's pitch_scale follows the car speed
##   "explosion" one-shot crunchy noise with a falling thump
##   "rocket"    looping hissing noise over a rough tone

const RATE := 11025

static var _cache := {}


static func stream(kind: String) -> AudioStreamWAV:
	if not _cache.has(kind):
		var samples: PackedFloat32Array
		var loops := true
		match kind:
			"engine":
				samples = _engine()
			"explosion":
				samples = _explosion()
				loops = false
			"rocket":
				samples = _rocket()
			_:
				return null
		_cache[kind] = _to_wav(samples, loops)
	return _cache[kind]


static func _to_wav(samples: PackedFloat32Array, loops: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size())
	for i in samples.size():
		data[i] = int(roundf(clampf(samples[i], -1.0, 1.0) * 120.0)) & 0xFF      # two's complement signed byte
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loops:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


static func _pulse(phase: float, duty: float) -> float:
	return 1.0 if fposmod(phase, 1.0) < duty else -1.0


static func _engine() -> PackedFloat32Array:
	var n := 2205                      # 0.2 s: 11 cycles of 55 Hz, so the loop is seamless
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in n:
		var t := float(i) / n
		var a := _pulse(t * 11.0, 0.3)
		var b := _pulse(t * 22.0 + 0.1, 0.5)
		out[i] = 0.55 * a + 0.3 * b + 0.04 * rng.randf_range(-1.0, 1.0)
	return out


static func _explosion() -> PackedFloat32Array:
	var n := int(RATE * 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var held := 0.0
	var hold_left := 0
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		if hold_left <= 0:
			held = rng.randf_range(-1.0, 1.0)
			hold_left = 1 + int(t * 14.0)           # the noise gets lower and cruder as it fades
		hold_left -= 1
		phase += lerpf(110.0, 28.0, t) / RATE
		var env := exp(-4.5 * t)
		out[i] = (0.75 * held + 0.55 * _pulse(phase, 0.5)) * env
	return out


static func _rocket() -> PackedFloat32Array:
	var n := 2750
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var held := 0.0
	for i in n:
		if i % 4 == 0:
			held = rng.randf_range(-1.0, 1.0)
		var tone := _pulse(float(i) / n * 45.0, 0.25)           # 45 whole cycles: seamless loop
		out[i] = 0.5 * held + 0.3 * tone
	return out
