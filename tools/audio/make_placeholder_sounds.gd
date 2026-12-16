extends SceneTree
## Writes the M12 procedural placeholder sounds (M12 plan G6): simple synthesised WAVs (filtered noise and
## envelopes) for the audio ids no licensed, cohesive recording fills yet. They are placeholders, never
## production audio: they live under assets/placeholder/audio/ (left out of release builds), each has a
## `placeholder` row in assets/ASSET_LICENSES.md and a `procedural` entry in assets/PROVENANCE.md.
##
## Run: godot --headless --path . -s res://tools/audio/make_placeholder_sounds.gd, then --import.
## Deterministic: a fixed-seed generator, no randomness from the engine, so the same code always writes the
## same bytes (the SHA-256 printed for each file is recorded in PROVENANCE.md). It OVERWRITES its outputs.
## Written by Claude (AI tool), M12, 2026-11-03.
##
## Placeholders:
## - amb_gaslamp_placeholder.wav (amb_gaslamp): a soft, steady gas-lamp hiss with a slow, faint flicker.
##   Band-limited noise (two one-pole filters), 8 s, mono, 22050 Hz, 16-bit, seamless: the flicker uses whole
##   cycles of the loop and the last half second is cross-faded into the start.

const OUT_DIR := "res://assets/placeholder/audio/"
const RATE := 22050

var _seed: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var failed := false
	failed = not _write(OUT_DIR + "amb_gaslamp_placeholder.wav", _gaslamp_hiss()) or failed
	quit(1 if failed else 0)


## A gas lamp: mostly mid/high hiss (no rumble), very quiet, with a slow 0.5 Hz and 0.125 Hz flicker of a
## few percent so it does not sound like a test tone.
func _gaslamp_hiss() -> PackedFloat32Array:
	_seed = 1890
	var seconds := 8.0
	var length := int(seconds * RATE)
	var fade := int(0.5 * RATE)
	var raw := PackedFloat32Array()
	raw.resize(length + fade)
	var low := 0.0  # low-pass state (removes harsh top)
	var high := 0.0  # low-pass state used to subtract the rumble (a high-pass)
	for i: int in raw.size():
		var white := _noise()
		low += 0.35 * (white - low)
		high += 0.02 * (low - high)
		raw[i] = low - high
	var out := PackedFloat32Array()
	out.resize(length)
	for i: int in length:
		var value := raw[i]
		if i < fade:
			var t := float(i) / fade
			value = raw[i] * t + raw[length + i] * (1.0 - t)
		# Whole cycles over the loop (4 and 1), so the flicker is seamless too.
		var phase := TAU * float(i) / length
		var flicker := 1.0 + 0.04 * sin(4.0 * phase) + 0.03 * sin(phase + 1.3)
		out[i] = value * flicker * 0.35
	return out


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
		printerr("MAKE_PLACEHOLDER_SOUNDS: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_buffer(header)
	file.store_buffer(data)
	file.close()
	print("wrote %s (%.1f s) sha256 %s" % [path, float(samples.size()) / RATE, FileAccess.get_sha256(path)])
	return true
