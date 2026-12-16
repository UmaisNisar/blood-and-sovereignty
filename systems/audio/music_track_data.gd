class_name MusicTrackData
extends Resource
## One music id (AudioIds.MUSIC_IDS) (M12 plan G2). Loops unless `loop` is false (the dawn sting).

@export var id: StringName
@export var stream: AudioStream
@export_range(-40.0, 12.0) var volume_db: float = 0.0
@export var loop: bool = true
