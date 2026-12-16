class_name AmbienceData
extends Resource
## One ambience loop id (AudioIds.AMBIENCE_IDS) (M12 plan G2).

@export var id: StringName
@export var stream: AudioStream
@export_range(-40.0, 12.0) var volume_db: float = 0.0
