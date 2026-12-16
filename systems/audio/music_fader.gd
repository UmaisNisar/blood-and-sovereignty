class_name MusicFader
extends RefCounted
## The music rule for the `Audio` autoload (M12 plan G1, owner: no abrupt changes, never two tracks at once),
## as pure state with no nodes, so it is tested by stepping time. One track is `loaded` on the one music
## player at a time, at gain `level` (0.0–1.0). A change of track fades the loaded track all the way to
## silence, and only then loads the requested one and fades it in: `loaded` changes only while `level` is
## 0.0. The Audio autoload copies `loaded` and `level` onto its player after every call.

enum Phase { SILENT, FADING_IN, PLAYING, FADING_OUT }

var phase: Phase = Phase.SILENT
## The track on the player (audible when `level` > 0); &"" for none.
var loaded: StringName = &""
## The gain of `loaded`, 0.0–1.0 (linear amplitude).
var level: float = 0.0
## The track requested last (the one playing, fading in, or waiting for the fade-out); &"" for silence.
var target: StringName = &""

var _out_seconds: float = 1.0
var _in_seconds: float = 1.0


func _init(out_seconds: float = 1.0, in_seconds: float = 1.0) -> void:
	_out_seconds = out_seconds
	_in_seconds = in_seconds


func is_fading() -> bool:
	return phase == Phase.FADING_IN or phase == Phase.FADING_OUT


## Asks for track `id` (&"" for silence), fading over the given seconds. Returns false, changing nothing,
## when `id` is already the target. Asking again for the loaded track while it fades out turns it back up
## from where it is (it never went silent, so no second track is involved).
func request(id: StringName, out_seconds: float, in_seconds: float) -> bool:
	if id == target:
		return false
	target = id
	_out_seconds = maxf(out_seconds, 0.001)
	_in_seconds = maxf(in_seconds, 0.001)
	match phase:
		Phase.SILENT:
			_arrive_silent()
		Phase.FADING_IN, Phase.PLAYING:
			phase = Phase.FADING_OUT
		Phase.FADING_OUT:
			if id == loaded and id != &"":
				phase = Phase.FADING_IN
	return true


## Moves the fade on by `delta` seconds. A fade that reaches silence loads the target at gain 0.0.
func step(delta: float) -> void:
	match phase:
		Phase.FADING_OUT:
			level = maxf(level - delta / _out_seconds, 0.0)
			if level <= 0.0:
				_arrive_silent()
		Phase.FADING_IN:
			level = minf(level + delta / _in_seconds, 1.0)
			if level >= 1.0:
				phase = Phase.PLAYING


## The loaded track ended by itself (a track that does not loop). If it was also the target, the target is
## cleared and silence stays (whoever asked decides what follows); otherwise the waiting target fades in.
## Returns the track that ended (&"" if none was loaded).
func track_ended() -> StringName:
	var ended := loaded
	if ended == &"":
		return ended
	if target == ended:
		target = &""
	level = 0.0
	_arrive_silent()
	return ended


func _arrive_silent() -> void:
	level = 0.0
	loaded = target
	phase = Phase.SILENT if target == &"" else Phase.FADING_IN
