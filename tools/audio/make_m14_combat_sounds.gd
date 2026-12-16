extends SceneTree
## Writes the M14 combat sounds (plan §4B F4 and F9; agent B): Adrian's claw rakes (the feeding bite moved to make_m14_feed_sounds.gd), synthesised
## because the CC0 packs already on disk have no claw or bite (only weapon swishes, punches and slimes the Bolt and
## the Grasp already use). Candidates: the owner judges them by ear; Claude wrote them without listening, from the
## shapes below and their measured envelopes.
##
## Run: godot --headless --path . -s res://tools/audio/make_m14_combat_sounds.gd, then --import, then
## tools/content/build_m12_audio.gd and the audio lint. Deterministic: a fixed-seed generator per file, so the same
## code always writes the same bytes (each file's SHA-256 is printed and recorded in assets/PROVENANCE.md). It
## OVERWRITES its outputs. 16-bit mono PCM at 44100 Hz. Written by Claude (AI tool), 2026-11-08.
##
## - claw_light_0..2 (SWING_LIGHT, about 0.17 s): a short air rush (noise through a band-pass sweeping down from
##   about 2.6 kHz) and, on it, three quick tearing transients a few ms apart, one per claw. Three takes (seed,
##   spacing and sweep vary) so repeats don't machine-gun.
## - claw_heavy_0..1 (SWING_HEAVY, about 0.25 s): the same, lower and longer, the three tears harder, with a low
##   body thump under the first.
## - (feed_bite was replaced in M14 §4D H5 by tools/audio/make_m14_feed_sounds.gd's takes; agent A2.)
## - **M14 §4G F1 (agent F1, 2026-11-11; owner brief §4 "combat sound design")**, written after the files above (each
##   file seeds its own generator, so their bytes are unchanged). Candidates, wired by F1 (2026-11-11) as AudioIds
##   HIT_HEAVY, ENEMY_FALL, FEED_BREAK, VEIL_EVADE and ENEMY_STRIKE (AudioActorCues; tools/content/build_m12_audio.gd).
##   - hit_heavy (about 0.22 s): a heavy blow landing: a low falling thump, a short bright crack, a body thud. For the
##     heavy, staggering and killing hits (DamageInfo.outcome), so they don't share the light punch.
##   - enemy_fall (about 0.45 s): a body going down after a death: a cloth rustle, a heavy low thud, a small second
##     bump (the bounce EnemyFallLook draws). Not for a drained body, which sinks silently.
##   - feed_break (about 0.3 s): a feed torn off (FeedingEmbrace.broken): a sharp snap and an airy hiss falling away,
##     over one low pulse. Restrained: no wet sounds (Q-37).
##   - veil_evade (about 0.28 s): a blow passing through the mist (BloodVeil.evaded): an airy whoosh rising, a faint
##     falling shimmer.
##   - enemy_strike (about 0.18 s): an enemy's strike leaving the wind-up (EnemyBrain ATTACK): a short low swish.

const OUT_DIR := "res://assets/audio/sfx/m14_combat/"
const RATE := 44100
## Every file's peak after normalising (about -1.4 dBFS).
const PEAK := 0.85

var _seed: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var failed := false
	var light_takes: Array[Array] = [[11, 0.018, 2600.0], [23, 0.015, 2900.0], [37, 0.021, 2400.0]]
	for i: int in light_takes.size():
		var take: Array = light_takes[i]
		failed = not _write(OUT_DIR + "claw_light_%d.wav" % i, _claw(take[0], 0.17, take[2], 900.0, take[1], 0.035,
				0.3, false)) or failed
	var heavy_takes: Array[Array] = [[51, 0.022, 1900.0], [67, 0.026, 1700.0]]
	for i: int in heavy_takes.size():
		var take: Array = heavy_takes[i]
		failed = not _write(OUT_DIR + "claw_heavy_%d.wav" % i, _claw(take[0], 0.25, take[2], 500.0, take[1], 0.06,
				0.45, true)) or failed
	# M14 §4G F1 (appended; the files above keep their bytes).
	failed = not _write(OUT_DIR + "hit_heavy.wav", _hit_heavy(83)) or failed
	failed = not _write(OUT_DIR + "enemy_fall.wav", _enemy_fall(97)) or failed
	failed = not _write(OUT_DIR + "feed_break.wav", _feed_break(109)) or failed
	failed = not _write(OUT_DIR + "veil_evade.wav", _veil_evade(127)) or failed
	failed = not _write(OUT_DIR + "enemy_strike.wav", _enemy_strike(139)) or failed
	quit(1 if failed else 0)


## §4G F1: a heavy blow landing: a thump falling 130 to 55 Hz, a 6 ms bright crack, low body noise.
func _hit_heavy(seed_value: int) -> PackedFloat32Array:
	_seed = seed_value
	var out := _silence(0.22)
	_add_thump(out, 0.0, 130.0, 55.0, 0.05, 0.9)
	_add_band(out, 0.0, 0.006, 4200.0, 3600.0, 0.001, 0.55)
	_add_band(out, 0.002, 0.12, 380.0, 220.0, 0.004, 0.45)
	return _finish(out, 0.01)


## §4G F1: a body going down: a cloth rustle, a heavy thud at 0.1 s, a small bump at 0.22 s.
func _enemy_fall(seed_value: int) -> PackedFloat32Array:
	_seed = seed_value
	var out := _silence(0.45)
	_add_band(out, 0.0, 0.12, 1400.0, 900.0, 0.03, 0.25)
	_add_thump(out, 0.1, 80.0, 40.0, 0.09, 1.0)
	_add_band(out, 0.1, 0.16, 300.0, 160.0, 0.003, 0.5)
	_add_thump(out, 0.22, 70.0, 45.0, 0.05, 0.35)
	return _finish(out, 0.03)


## §4G F1: a feed torn off: a 4 ms snap, an airy hiss falling 3 kHz to 800 Hz, one low pulse under it.
func _feed_break(seed_value: int) -> PackedFloat32Array:
	_seed = seed_value
	var out := _silence(0.3)
	_add_band(out, 0.0, 0.004, 5000.0, 5000.0, 0.0005, 0.8)
	_add_band(out, 0.004, 0.26, 3000.0, 800.0, 0.01, 0.4)
	_add_thump(out, 0.01, 65.0, 50.0, 0.06, 0.55)
	return _finish(out, 0.03)


## §4G F1: a blow through the mist: an airy whoosh rising 600 Hz to 2.4 kHz, a faint shimmer falling 880 to 660 Hz.
func _veil_evade(seed_value: int) -> PackedFloat32Array:
	_seed = seed_value
	var out := _silence(0.28)
	_add_band(out, 0.0, 0.26, 600.0, 2400.0, 0.06, 0.6)
	for i: int in out.size():
		var t: float = float(i) / RATE
		if t > 0.04:
			var tt: float = t - 0.04
			out[i] += sin(TAU * (880.0 - 400.0 * tt) * tt) * 0.12 * exp(-tt / 0.08)
	return _finish(out, 0.03)


## §4G F1: an enemy's strike: a short low swish, 1.4 kHz falling to 500 Hz.
func _enemy_strike(seed_value: int) -> PackedFloat32Array:
	_seed = seed_value
	var out := _silence(0.18)
	_add_band(out, 0.0, 0.17, 1400.0, 500.0, 0.02, 0.7)
	return _finish(out, 0.02)


func _silence(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## Adds a sine thump gliding from `from` to `to` Hz over its life, starting at `at` s, decaying with `decay` s.
func _add_thump(out: PackedFloat32Array, at: float, from: float, to: float, decay: float, gain: float) -> void:
	var phase: float = 0.0
	for i: int in range(int(at * RATE), out.size()):
		var tt: float = float(i) / RATE - at
		var envelope: float = exp(-tt / decay)
		if envelope < 0.001:
			break
		phase += TAU * lerpf(from, to, minf(1.0, tt / (decay * 3.0))) / RATE
		out[i] += sin(phase) * gain * envelope


## Adds noise through a band-pass sweeping `from` to `to` Hz over `length` s from `at`, rising over `attack` s then
## falling away.
func _add_band(out: PackedFloat32Array, at: float, length: float, from: float, to: float, attack: float,
		gain: float) -> void:
	var low := 0.0
	var band := 0.0
	var start: int = int(at * RATE)
	var count: int = mini(int(length * RATE), out.size() - start)
	for k: int in count:
		var tt: float = float(k) / RATE
		var p: float = tt / length
		var f: float = 2.0 * sin(PI * lerpf(from, to, p) / RATE)
		var high: float = _noise() - low - 0.7 * band
		band += f * high
		low += f * band
		var swell: float = minf(1.0, tt / maxf(attack, 0.0001)) * pow(1.0 - p, 1.4)
		out[start + k] += band * gain * swell


## A claw rake: an air rush through a band-pass sweeping from `sweep_from` to `sweep_to` Hz over `seconds`, plus
## three tears `spacing` s apart from `first_tear`, each `tear_gain` loud; `thump` adds a low body hit.
func _claw(seed_value: int, seconds: float, sweep_from: float, sweep_to: float, spacing: float, first_tear: float,
		tear_gain: float, thump: bool) -> PackedFloat32Array:
	_seed = seed_value
	var length := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(length)
	var low := 0.0
	var band := 0.0
	var prev := 0.0
	var tear := 0.0
	for i: int in length:
		var t := float(i) / RATE
		var p := t / seconds
		# The rush: a fast swell (12 ms) and a long tail; the band-pass sweeps down (a claw passing the ear).
		var swell: float = minf(1.0, t / 0.012) * pow(1.0 - p, 1.6)
		var cutoff: float = lerpf(sweep_from, sweep_to, p)
		var f: float = 2.0 * sin(PI * cutoff / RATE)
		var n := _noise()
		var high: float = n - low - 0.7 * band
		band += f * high
		low += f * band
		var sample: float = band * 1.1 * swell
		# The tears: bright noise (a first difference, softened by a one-pole low-pass so it scrapes rather than
		# clicks), 7 ms each, decaying fast.
		tear += ((n - prev) - tear) * 0.45
		for k: int in 3:
			var start: float = first_tear + spacing * k
			if t >= start and t < start + 0.007:
				var local: float = (t - start) / 0.007
				sample += tear * tear_gain * (1.0 - local) * (1.0 - 0.15 * k)
		if thump and t >= first_tear and t < first_tear + 0.08:
			var tt: float = t - first_tear
			sample += sin(TAU * (90.0 - 300.0 * tt) * tt) * 0.5 * exp(-tt / 0.025)
		prev = n
		out[i] = sample
	return _finish(out, 0.004)


## The feed: a cloth snatch, the bite, two soft lub-dubs.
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
		printerr("MAKE_M14_COMBAT_SOUNDS: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_buffer(header)
	file.store_buffer(data)
	file.close()
	print("wrote %s (%.2f s) sha256 %s" % [path, float(samples.size()) / RATE, FileAccess.get_sha256(path)])
	return true
