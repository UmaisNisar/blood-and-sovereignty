extends RefCounted
## Shared by the M12 audio-core tests (tests/m12/core_*): generated streams, an in-memory AudioContent, a
## fresh `Audio` instance (not the autoload) whose time only moves when a test steps it, and a snapshot of the
## real AudioServer buses so a suite leaves them as it found them. Nothing here reads or writes a file.

const AudioManagerScript := preload("res://systems/audio/audio_manager.gd")

## Long enough that the dummy driver (which mixes in real time) never finishes one during a test.
const LONG := 30.0
## The dawn sting: a track that does not loop.
const STING := 5.0
const STEP := 0.05


## A silent 8-bit mono stream of `seconds` (1000 samples a second).
static func wav(seconds: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 1000
	var data := PackedByteArray()
	data.resize(int(seconds * 1000.0))
	stream.data = data
	return stream


static func track(id: StringName, seconds: float, loop: bool, volume_db: float = 0.0) -> MusicTrackData:
	var data := MusicTrackData.new()
	data.id = id
	data.stream = wav(seconds)
	data.loop = loop
	data.volume_db = volume_db
	return data


static func layer(id: StringName, volume_db: float = 0.0) -> AmbienceData:
	var data := AmbienceData.new()
	data.id = id
	data.stream = wav(LONG)
	data.volume_db = volume_db
	return data


static func sound(id: StringName, variations: int, pitches: Array[float], positional: bool, max_voices: int,
		min_interval_ms: int, seconds: float = LONG) -> SoundData:
	var data := SoundData.new()
	data.id = id
	for index: int in variations:
		data.streams.append(wav(seconds))
	data.pitch_steps = PackedFloat32Array(pitches)
	data.positional = positional
	data.max_voices = max_voices
	data.min_interval_ms = min_interval_ms
	data.volume_db = -2.0
	return data


## Music: town (loops, -3 dB), combat (loops), dawn (5 s, no loop). Ambience: rain, harbour, fire. Sounds:
## stone steps (3 streams, 2 pitches, positional), hits (at most 2 voices), the UI confirm (never positional),
## doors (250 ms apart at least), and a 1-second inspect.
static func content() -> AudioContent:
	var result := AudioContent.new()
	result.music.append(track(AudioIds.MUS_TOWN, LONG, true, -3.0))
	result.music.append(track(AudioIds.MUS_COMBAT, LONG, true))
	result.music.append(track(AudioIds.MUS_DAWN, STING, false))
	for id: StringName in [AudioIds.AMB_RAIN, AudioIds.AMB_HARBOUR, AudioIds.AMB_FIRE]:
		result.ambience.append(layer(id, -6.0))
	result.sounds.append(sound(AudioIds.STEP_STONE, 3, [1.0, 0.9], true, 4, 0))
	result.sounds.append(sound(AudioIds.HIT, 1, [], true, 2, 0))
	result.sounds.append(sound(AudioIds.UI_CONFIRM, 1, [], false, 4, 0))
	result.sounds.append(sound(AudioIds.DOOR, 1, [], true, 4, 250))
	result.sounds.append(sound(AudioIds.INSPECT, 1, [], false, 4, 0, 1.0))
	return result


## A fresh Audio node under `parent`, with `audio_content`, processing off: time moves only by advance().
static func manager(parent: Node, audio_content: AudioContent) -> AudioManagerScript:
	var audio := AudioManagerScript.new()
	audio.content = audio_content
	parent.add_child(audio)
	audio.set_process(false)
	return audio


## Steps `audio` for `seconds` in STEP increments.
static func run(audio: AudioManagerScript, seconds: float) -> void:
	for index: int in roundi(seconds / STEP):
		audio.advance(STEP)


## Every bus's volume and mute, to restore after a test that changes them.
static func snapshot_buses() -> Array[Vector2]:
	var state: Array[Vector2] = []
	for index: int in AudioServer.bus_count:
		state.append(Vector2(AudioServer.get_bus_volume_db(index), 1.0 if AudioServer.is_bus_mute(index) else 0.0))
	return state


static func restore_buses(state: Array[Vector2]) -> void:
	for index: int in mini(state.size(), AudioServer.bus_count):
		AudioServer.set_bus_volume_db(index, state[index].x)
		AudioServer.set_bus_mute(index, state[index].y > 0.5)
