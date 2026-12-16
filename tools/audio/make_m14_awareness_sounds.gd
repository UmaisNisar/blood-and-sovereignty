extends SceneTree
## Writes the M14 guard-awareness sounds (plan §4C G8; agent E) and the enemy stagger (§4D H6), synthesised because the CC0/CC-BY files already on
## disk are all in use for other cues (the guards' "?" whistle and "!" bell among them) and no others are on disk.
## Candidates: the owner judges them by ear; Claude wrote them without listening, from the shapes below.
##
## Run: godot --headless --path . -s res://tools/audio/make_m14_awareness_sounds.gd, then --import, then
## tools/content/build_m12_audio.gd and the audio lint. Deterministic (a fixed-seed generator), so the same code always
## writes the same bytes (each file's SHA-256 is printed and recorded in assets/PROVENANCE.md). It OVERWRITES its
## outputs. 16-bit mono PCM at 44100 Hz. Written by Claude (AI tool), 2026-11-08.
##
## - guard_investigate (GUARD_INVESTIGATE, about 0.36 s): a low, closed-mouth "hm?" as a guard sets off to look: a
##   soft buzz (a band-limited pulse train) rising from 118 to 156 Hz, muffled by a low-pass, with a slow swell and a
##   quick close. Quiet and questioning, unlike the suspicious whistle.
## - guard_call (GUARD_CALL, about 0.72 s): a period police whistle, two short blasts: a 2.7 kHz tone trilled by the
##   pea (28 Hz, about ±5 %), a touch of breath noise, each blast with a fast attack and a short tail.
## - enemy_stagger (ENEMY_STAGGER, about 0.42 s; plan §4D H6): a body knocked off balance: a heavy low thump (a sine
##   falling from 95 to 45 Hz with a short noise crack on its front), then two boot scuffs as he stumbles (low-passed
##   noise bursts at 0.15 s and 0.27 s, the second softer). No voice: the hurt grunt already plays on the hit.

const OUT_DIR := "res://assets/audio/sfx/m14_awareness/"
const RATE := 44100
## Every file's peak after normalising (about -1.4 dBFS).
const PEAK := 0.85

var _seed: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var failed := not _write(OUT_DIR + "guard_investigate.wav", _hum())
	failed = not _write(OUT_DIR + "guard_call.wav", _whistle()) or failed
	failed = not _write(OUT_DIR + "enemy_stagger.wav", _stagger()) or failed
	quit(1 if failed else 0)


## The "hm?": a pulse train of the first eight harmonics, gliding up, through a one-pole low-pass at about 700 Hz.
func _hum() -> PackedFloat32Array:
	var seconds := 0.36
	var length := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(length)
	var phase := 0.0
	var low := 0.0
	var a: float = 1.0 - exp(-TAU * 700.0 / RATE)
	for i: int in length:
		var t := float(i) / RATE
		var p := t / seconds
		var pitch: float = lerpf(118.0, 156.0, p * p)
		phase = fmod(phase + pitch / RATE, 1.0)
		var buzz := 0.0
		for k: int in range(1, 9):
			buzz += sin(TAU * phase * k) / k
		low += (buzz - low) * a
		var envelope: float = minf(1.0, t / 0.06) * minf(1.0, (seconds - t) / 0.08)
		out[i] = low * envelope
	return _normalise(out)


## Two whistle blasts.
func _whistle() -> PackedFloat32Array:
	_seed = 41
	var seconds := 0.72
	var length := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(length)
	var blasts: Array[Vector2] = [Vector2(0.0, 0.26), Vector2(0.36, 0.30)]
	var phase := 0.0
	var breath := 0.0
	for i: int in length:
		var t := float(i) / RATE
		var level := 0.0
		for blast: Vector2 in blasts:
			if t >= blast.x and t < blast.x + blast.y + 0.04:
				var local: float = t - blast.x
				level = minf(1.0, local / 0.012) * (1.0 if local < blast.y else 1.0 - (local - blast.y) / 0.04)
		var trill: float = sin(TAU * 28.0 * t)
		var pitch: float = 2700.0 * (1.0 + 0.05 * trill)
		phase = fmod(phase + pitch / RATE, 1.0)
		breath += (_noise() - breath) * 0.3
		var tone: float = sin(TAU * phase) + 0.18 * sin(TAU * phase * 2.0)
		out[i] = (tone * (0.8 + 0.2 * trill) + breath * 0.12) * level
	return _normalise(out)


## The stagger: the thump, then two scuffs.
func _stagger() -> PackedFloat32Array:
	_seed = 77
	var seconds := 0.42
	var length := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(length)
	var phase := 0.0
	var low := 0.0
	var scuffs: Array[Vector3] = [Vector3(0.15, 0.07, 0.55), Vector3(0.27, 0.06, 0.35)]  # start, length, gain
	for i: int in length:
		var t := float(i) / RATE
		var n := _noise()
		var pitch: float = lerpf(95.0, 45.0, minf(1.0, t / 0.14))
		phase = fmod(phase + pitch / RATE, 1.0)
		var sample: float = sin(TAU * phase) * exp(-t / 0.07) * minf(1.0, t / 0.003)
		if t < 0.012:
			sample += n * 0.6 * (1.0 - t / 0.012)
		low += (n - low) * 0.08
		for scuff: Vector3 in scuffs:
			if t >= scuff.x and t < scuff.x + scuff.y:
				var local: float = (t - scuff.x) / scuff.y
				sample += low * 3.0 * scuff.z * minf(1.0, local * 8.0) * (1.0 - local)
		out[i] = sample
	return _normalise(out)


func _normalise(samples: PackedFloat32Array) -> PackedFloat32Array:
	var peak := 0.0
	for sample: float in samples:
		peak = maxf(peak, absf(sample))
	var gain: float = PEAK / peak if peak > 0.0 else 1.0
	for i: int in samples.size():
		samples[i] = samples[i] * gain
	return samples


## A fixed linear congruential generator (Numerical Recipes constants): -1.0 to 1.0.
func _noise() -> float:
	_seed = (_seed * 1664525 + 1013904223) & 0xFFFFFFFF
	return float(_seed) / 2147483647.5 - 1.0


## Writes `samples` (-1.0 to 1.0) as a 16-bit mono PCM WAV at RATE. Returns false on failure.
func _write(path: String, samples: PackedFloat32Array) -> bool:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, clampi(roundi(samples[i] * 32767.0), -32768, 32767))
	var header := PackedByteArray()
	header.resize(44)
	header.encode_u32(0, 0x46464952)  # "RIFF"
	header.encode_u32(4, 36 + data.size())
	header.encode_u32(8, 0x45564157)  # "WAVE"
	header.encode_u32(12, 0x20746d66)  # "fmt "
	header.encode_u32(16, 16)
	header.encode_u16(20, 1)  # PCM
	header.encode_u16(22, 1)  # mono
	header.encode_u32(24, RATE)
	header.encode_u32(28, RATE * 2)
	header.encode_u16(32, 2)
	header.encode_u16(34, 16)
	header.encode_u32(36, 0x61746164)  # "data"
	header.encode_u32(40, data.size())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("MAKE_M14_AWARENESS_SOUNDS: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_buffer(header)
	file.store_buffer(data)
	file.close()
	print("wrote %s (%.2f s) sha256 %s" % [path, float(samples.size()) / RATE, FileAccess.get_sha256(path)])
	return true
