extends "res://tools/audio/make_m14_ability_sounds.gd"
## Writes feeding's cues (M14 §4D H5, agent A2; the owner: "a distinctive activation sound", "feeding and biting
## sounds", "a subtle supernatural effect", "clear Health-restoration feedback", "a satisfying end"; restrained,
## visceral and atmospheric, never graphic). Synthesis layered with CC0 recordings already in the project (no
## download): bart's heartbeats (`bart_heartbeat_fast.wav`, `bart_heartbeat_slow_reverb.wav`), Ogrebane's teleport
## spell (`ogrebane_teleport.wav`) and artisticdude's swish 4. Each cue starts on the frame its moment shows
## (AudioActorCues), so the takes are cut to the animation (FeedingEmbrace, FeedingAbility):
## - feed_seize (FEED, Feedable.feeding_started, the press): the lunge (swish 4 slowed to 0.8), a cloth snatch, and
##   the supernatural layer, Ogrebane's spell slowed to 0.55 and low-passed under a 38 Hz swell, rising into the
##   bite 0.08 s later and gone by 0.5 s. About 0.55 s.
## - feed_bite (FEED_BITE, FeedingEmbrace.bitten, 0.08 s in): two tiny high clicks 3 ms apart (the fangs, quiet), a
##   low thump falling 150 to 55 Hz and a damp, low-passed squelch. About 0.3 s.
## - feed_gulp_0 and _1 (FEED_GULP, FeedingEmbrace.gulped, 0.30, 0.52 and 0.74 s in; round robin): a muffled
##   swallow (a falling 95 to 58 Hz body, a low-passed "glk" and a smaller second one) over one real heartbeat
##   (bart's fast lub-dub); take 1 is a little lower. About 0.4 s, so consecutive gulps (0.22 s apart) overlap
##   their tails as a pulse.
## - feed_restore (FEED_RESTORE, FeedingAbility.finished, 0.85 s in, as the release and the restore pulse begin):
##   a long low exhale, a warm swell (110, 165 and 220 Hz, a fifth and an octave) with a faint 1320/1980 Hz
##   shimmer trembling over it (the supernatural Health), and one slow, settling heartbeat (bart's slow beat with
##   its reverb). About 0.8 s: past the 0.25 s release into the moment after, the satisfying end.
## Run as the ability sounds (then --import, the audio builder, the audio lint). Deterministic; prints SHA-256.

const SFX := "res://assets/audio/sfx/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var failed := false
	failed = not _write(OUT_DIR + "feed_seize.wav", _feed_seize()) or failed
	failed = not _write(OUT_DIR + "feed_bite.wav", _feed_bite()) or failed
	failed = not _write(OUT_DIR + "feed_gulp_0.wav", _feed_gulp(51, 1.0)) or failed
	failed = not _write(OUT_DIR + "feed_gulp_1.wav", _feed_gulp(73, 0.9)) or failed
	failed = not _write(OUT_DIR + "feed_restore.wav", _feed_restore()) or failed
	quit(1 if failed else 0)


func _feed_seize() -> PackedFloat32Array:
	_seed = 3131
	var out := _silence(0.55)
	_mix(out, _load(SFX + "artisticdude_swishes/swish-4.wav"), 0.0, 0.45, 0.8, 0.0)
	var spell := _cut(_load(SFX + "ogrebane_teleport.wav"), 0.05, 0.42)
	_fade(spell, 0.08, 0.12)
	_mix(out, spell, 0.0, 0.5, 0.55, 0.08)
	var cloth := _Svf.new()
	cloth.tune(1400.0, 1.0)
	for i: int in out.size():
		var t := float(i) / RATE
		var n := _noise()
		var grab: float = cloth.step(n)
		if t < 0.07:
			out[i] += grab * 0.35 * minf(1.0, t / 0.005) * (1.0 - t / 0.07)
		out[i] += sin(TAU * 38.0 * t) * 0.3 * _env(t, 0.0, 0.08, 0.45)
	return _finish(out, 0.06)


func _feed_bite() -> PackedFloat32Array:
	_seed = 6161
	var out := _silence(0.3)
	var damp := 0.0
	var last := 0.0
	for i: int in out.size():
		var t := float(i) / RATE
		var n := _noise()
		var high: float = n - last  # a crude high-pass: the fangs' clicks
		last = n
		for click: float in [0.0, 0.003]:
			if t >= click and t < click + 0.002:
				out[i] += high * 0.18
		if t >= 0.004:
			var tb: float = t - 0.004
			out[i] += sin(TAU * lerpf(150.0, 55.0, minf(1.0, tb / 0.06)) * tb) * 0.9 * exp(-tb / 0.04)
			damp += (n - damp) * 0.08
			out[i] += damp * 1.4 * exp(-tb / 0.05) * (0.6 + 0.4 * sin(TAU * 38.0 * tb))
	return _finish(out, 0.03)


## A gulp: the swallow at `pitch` over one heartbeat; `seed_value` varies the noise.
func _feed_gulp(seed_value: int, pitch: float) -> PackedFloat32Array:
	_seed = seed_value
	var out := _silence(0.42)
	_mix(out, _cut(_load(SFX + "bart_heartbeat_fast.wav"), 0.0, 0.4), 0.02, 0.7, pitch, 0.0)
	var glk := 0.0
	for i: int in out.size():
		var t := float(i) / RATE
		var n := _noise()
		glk += (n - glk) * 0.05
		out[i] += sin(TAU * lerpf(95.0, 58.0, minf(1.0, t / 0.07)) * pitch * t) * 0.5 * exp(-t / 0.05)
		out[i] += glk * 0.8 * exp(-t / 0.03)
		if t >= 0.07:
			out[i] += glk * 0.4 * exp(-(t - 0.07) / 0.025)
	return _finish(out, 0.05)


func _feed_restore() -> PackedFloat32Array:
	_seed = 8282
	var out := _silence(0.8)
	_mix(out, _cut(_load(SFX + "bart_heartbeat_slow_reverb.wav"), 0.28, 0.9), 0.08, 0.6, 1.0, 0.0)
	var breath := 0.0
	for i: int in out.size():
		var t := float(i) / RATE
		var n := _noise()
		breath += (n - breath) * 0.03
		out[i] += breath * 1.2 * _env(t, 0.0, 0.04, 0.35)
		var swell: float = sin(TAU * 110.0 * t) + sin(TAU * 165.0 * t) * 0.6 + sin(TAU * 220.0 * t) * 0.4
		out[i] += swell * 0.12 * _env(t, 0.0, 0.1, 0.7) * (0.85 + 0.15 * sin(TAU * 6.0 * t))
		var shimmer: float = sin(TAU * 1320.0 * t) + sin(TAU * 1980.0 * t) * 0.6
		out[i] += shimmer * 0.025 * _env(t, 0.03, 0.05, 0.5) * (0.6 + 0.4 * sin(TAU * 9.0 * t))
	return _finish(out, 0.08)


## Adds `source` into `out` from `at` seconds, `gain` loud, played at `speed` (linear interpolation; below 1 is
## slower and lower), low-passed by a one-pole filter of coefficient `lowpass` (0: none).
func _mix(out: PackedFloat32Array, source: PackedFloat32Array, at: float, gain: float, speed: float,
		lowpass: float) -> void:
	var start := int(at * RATE)
	var filtered := 0.0
	var i := 0
	while start + i < out.size():
		var position: float = float(i) * speed
		var index := int(position)
		if index + 1 >= source.size():
			break
		var value: float = lerpf(source[index], source[index + 1], position - index)
		if lowpass > 0.0:
			filtered += (value - filtered) * lowpass
			value = filtered
		out[start + i] += value * gain
		i += 1


## `source` from `from` to `to` seconds.
func _cut(source: PackedFloat32Array, from: float, to: float) -> PackedFloat32Array:
	return source.slice(int(from * RATE), mini(int(to * RATE), source.size()))


## Fades `samples` in over `fade_in` and out over `fade_out` seconds (no clicks at a cut).
func _fade(samples: PackedFloat32Array, fade_in: float, fade_out: float) -> void:
	var size: int = samples.size()
	for i: int in size:
		var t: float = float(i) / RATE
		var left: float = float(size - 1 - i) / RATE
		samples[i] *= minf(1.0, minf(t / fade_in, left / fade_out))


## A WAV file (PCM 16 or 24 bit, or 32-bit float; any channel count) as mono floats at RATE. Empty on failure.
func _load(path: String) -> PackedFloat32Array:
	var bytes := FileAccess.get_file_as_bytes(path)
	var out := PackedFloat32Array()
	var at := 12
	var format := 0
	var channels := 1
	var bits := 16
	while at + 8 <= bytes.size():
		var id := bytes.slice(at, at + 4).get_string_from_ascii()
		var size: int = bytes.decode_u32(at + 4)
		if id == "fmt ":
			format = bytes.decode_u16(at + 8)
			channels = bytes.decode_u16(at + 10)
			bits = bytes.decode_u16(at + 22)
			if bytes.decode_u32(at + 12) != RATE:
				push_error("%s: not %d Hz" % [path, RATE])
				return out
		elif id == "data":
			var width: int = bits / 8
			var frames: int = size / (width * channels)
			out.resize(frames)
			for f: int in frames:
				var sum := 0.0
				for c: int in channels:
					sum += _sample(bytes, at + 8 + (f * channels + c) * width, format, bits)
				out[f] = sum / channels
			return out
		at += 8 + size + (size & 1)
	push_error("%s: no data chunk" % path)
	return out


static func _sample(bytes: PackedByteArray, offset: int, format: int, bits: int) -> float:
	if format == 3:
		return bytes.decode_float(offset)
	if bits == 24:
		var value: int = bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16)
		return float(value - (1 << 24) if value >= (1 << 23) else value) / 8388608.0
	return bytes.decode_s16(offset) / 32768.0
