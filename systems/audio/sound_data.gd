class_name SoundData
extends Resource
## One sound effect id (AudioIds.SFX_IDS) and its variations (M12 plan G2).

@export var id: StringName
## Played in turn (round robin), so repeats vary without randomness.
@export var streams: Array[AudioStream] = []
## AudioIds.SFX (all effects, UI included).
@export var bus: StringName = AudioIds.SFX
@export_range(-40.0, 12.0) var volume_db: float = 0.0
## Pitch scales cycled with the streams (e.g. [1.0, 0.96, 1.04]); empty = 1.0.
@export var pitch_steps: PackedFloat32Array = PackedFloat32Array()
## Played at a world position (AudioStreamPlayer2D) when the caller gives one; UI sounds are never positional.
@export var positional: bool = true
## At most this many at once; a new one past it is skipped.
@export var max_voices: int = 4
## The same id again sooner than this is skipped (footsteps, hit spam).
@export var min_interval_ms: int = 0
