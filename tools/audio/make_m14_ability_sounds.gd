extends SceneTree
## Writes the sounds of Adrian's three abilities as redesigned in M14 plan §4C G4 (agent A2): synthesised, because
## the CC0 packs already on disk have no mist, no drinking and no supernatural pulse. Candidates: the owner judges
## them by ear; Claude wrote them without listening, from the shapes below and their measured envelopes.
##
## Run: godot --headless --path . -s res://tools/audio/make_m14_ability_sounds.gd, then --import, then
## tools/content/build_m12_audio.gd and the audio lint (tests/m12/content_audio_real_test.gd). Deterministic: a
## fixed-seed generator per file, so the same code always writes the same bytes (each file's SHA-256 is printed and
## recorded in assets/PROVENANCE.md). It OVERWRITES its outputs. 16-bit mono PCM at 44100 Hz. Written by Claude
## (AI tool), 2026-11-08.
##
## - veil_flow (BLOOD_VEIL, about 0.42 s, one per veil): the dissolve (a hiss through a band-pass sweeping down from
##   3 kHz, over a low swell), the flow (breathy low-passed noise fluttering at 18 Hz while he glides), and at
##   0.28 s the reform (a short rising "fwip" into a soft thump falling from 110 to 55 Hz). Its length matches
##   the 0.3 s travel and the reform.
## - (feeding's cues are tools/audio/make_m14_feed_sounds.gd's since §4D H5: it extends this tool for its helpers.)
## - senses_pulse (SENSES_ON, about 0.7 s): an inhale-like swell rising from 400 to 1800 Hz, then at 0.12 s the
##   pulse (a deep 45 and 90 Hz thrum with one heartbeat) under a faint, fluttering high shimmer that fades with
##   the SensesPulse ripple.

const OUT_DIR := "res://assets/audio/sfx/m14_abilities/"
const RATE := 44100
## Every file's peak after normalising (about -1.4 dBFS).
const PEAK := 0.85

var _seed: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var failed := false
	failed = not _write(OUT_DIR + "veil_flow.wav", _veil_flow()) or failed
	failed = not _write(OUT_DIR + "senses_pulse.wav", _senses_pulse()) or failed
	quit(1 if failed else 0)


func _veil_flow() -> PackedFloat32Array:
	_seed = 4242
	var out := _silence(0.42)
	var band := _Svf.new()
	var low := 0.0
	for i: int in out.size():
		var t := float(i) / RATE
		var n := _noise()
		var sample := 0.0
		# The dissolve: a hiss sweeping down from 3 kHz to 1.2 kHz over 0.1 s, attacking in 4 ms.
		if t < 0.12:
			band.tune(lerpf(3000.0, 1200.0, t / 0.12), 1.2)
			sample += band.step(n) * 0.8 * minf(1.0, t / 0.004) * (1.0 - t / 0.12)
		sample += sin(TAU * 70.0 * t) * 0.25 * _env(t, 0.0, 0.03, 0.18)
		# The flow: breathy noise, low-passed, fluttering at 18 Hz.
		low += (n - low) * 0.06
		sample += low * 1.4 * _env(t, 0.04, 0.08, 0.3) * (0.7 + 0.3 * sin(TAU * 18.0 * t))
		# The reform: a fwip rising into a thump at 0.28 s.
		if t >= 0.22 and t < 0.28:
			var tr: float = (t - 0.22) / 0.06
			band.tune(lerpf(600.0, 2000.0, tr), 1.5)
			sample += band.step(n) * 0.5 * tr
		if t >= 0.28:
			var tt: float = t - 0.28
			sample += sin(TAU * lerpf(110.0, 55.0, minf(1.0, tt / 0.05)) * tt) * 0.9 * exp(-tt / 0.04)
		out[i] = sample
	return _finish(out, 0.02)


func _senses_pulse() -> PackedFloat32Array:
	_seed = 1313
	var out := _silence(0.7)
	var band := _Svf.new()
	for i: int in out.size():
		var t := float(i) / RATE
		var n := _noise()
		var sample := 0.0
		if t < 0.16:  # the inhale
			band.tune(lerpf(400.0, 1800.0, t / 0.16), 1.4)
			sample += band.step(n) * 0.35 * (t / 0.16)
		if t >= 0.12:  # the pulse
			var tp: float = t - 0.12
			sample += (sin(TAU * 45.0 * tp) * 0.8 + sin(TAU * 90.0 * tp) * 0.3) * exp(-tp / 0.12) * minf(1.0, tp / 0.01)
			sample += _beat(tp, 0.5) + _beat(tp - 0.14, 0.3)
			var shimmer: float = sin(TAU * 1760.0 * tp) * 0.6 + sin(TAU * 2637.0 * tp) * 0.4
			sample += shimmer * 0.06 * exp(-tp / 0.25) * (0.6 + 0.4 * sin(TAU * 7.0 * tp))
		out[i] = sample
	return _finish(out, 0.05)


## A heartbeat thump `t` s after it starts (0 outside it), `gain` loud: 52 Hz with a quick decay.
func _beat(t: float, gain: float) -> float:
	if t < 0.0 or t >= 0.09:
		return 0.0
	return sin(TAU * 52.0 * t) * gain * exp(-t / 0.03) * minf(1.0, t / 0.004)


## A rise from 0 at `start` to 1 over `attack`, then a linear fall to 0 at `end` (0 outside).
func _env(t: float, start: float, attack: float, end: float) -> float:
	if t < start or t >= end:
		return 0.0
	if t < start + attack:
		return (t - start) / attack
	return 1.0 - (t - start - attack) / maxf(end - start - attack, 0.001)


func _silence(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## Normalises `samples` to PEAK and fades the last `fade` seconds to silence (no click at the end).
func _finish(samples: PackedFloat32Array, fade: float) -> PackedFloat32Array:
	var peak := 0.0
	for v: float in samples:
		peak = maxf(peak, absf(v))
	var gain: float = PEAK / peak if peak > 0.0 else 1.0
	var fade_len := int(fade * RATE)
	for i: int in samples.size():
		var tail: int = samples.size() - 1 - i
		var edge: float = minf(1.0, float(tail) / fade_len) if fade_len > 0 else 1.0
		samples[i] = samples[i] * gain * edge
	return samples


## A fixed linear congruential generator (Numerical Recipes constants): -1.0 to 1.0.
func _noise() -> float:
	_seed = (_seed * 1664525 + 1013904223) & 0xFFFFFFFF
	return float(_seed) / 2147483647.5 - 1.0


## Writes `samples` (-1.0 to 1.0) as a 16-bit mono PCM WAV at RATE and prints its SHA-256. False on failure.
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
		push_error("cannot write %s" % path)
		return false
	file.store_buffer(header + data)
	file.close()
	print("WROTE %s %.3f s sha256=%s" % [path, samples.size() / float(RATE), FileAccess.get_sha256(path)])
	return true


## A state-variable band-pass filter (Chamberlin), retuned per sample.
class _Svf:
	var _low: float = 0.0
	var _band: float = 0.0
	var _f: float = 0.2
	var _q: float = 1.0

	func tune(hz: float, damping: float) -> void:
		_f = 2.0 * sin(PI * hz / RATE)
		_q = damping

	func step(input: float) -> float:
		var high: float = input - _low - _q * _band
		_band += _f * high
		_low += _f * _band
		return _band
