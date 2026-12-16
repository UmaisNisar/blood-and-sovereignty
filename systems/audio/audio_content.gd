class_name AudioContent
extends Resource
## Everything the audio layer plays (M12 plan G2): one resource, like PoliticsContent. Read-only at run time.

const PATH := "res://content/audio/audio_content.tres"

@export var sounds: Array[SoundData] = []
@export var music: Array[MusicTrackData] = []
@export var ambience: Array[AmbienceData] = []
@export var locations: Array[LocationAudioData] = []


func find_sound(id: StringName) -> SoundData:
	for entry: SoundData in sounds:
		if entry != null and entry.id == id:
			return entry
	return null


func find_music(id: StringName) -> MusicTrackData:
	for entry: MusicTrackData in music:
		if entry != null and entry.id == id:
			return entry
	return null


func find_ambience(id: StringName) -> AmbienceData:
	for entry: AmbienceData in ambience:
		if entry != null and entry.id == id:
			return entry
	return null


func find_location(location_id: StringName) -> LocationAudioData:
	for entry: LocationAudioData in locations:
		if entry != null and entry.location_id == location_id:
			return entry
	return null
