class_name LocationAudioData
extends Resource
## How one location sounds (M12 plan G3): its mood, music, ambience layers and footstep surface.

## A location id from the location registry.
@export var location_id: StringName
## AudioIds.MOODS.
@export var mood: StringName = AudioIds.MOOD_TOWN
## AudioIds.MUSIC_IDS (not combat or dawn: those are states, not places).
@export var music: StringName
## AudioIds.AMBIENCE_IDS, played together.
@export var ambience: Array[StringName] = []
## AudioIds.SURFACES.
@export var surface: StringName = AudioIds.SURFACE_STONE
