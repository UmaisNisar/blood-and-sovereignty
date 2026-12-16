extends Node
## A stand-in for SceneRouter in tests/m9/night_*: `go_to(location_id, spawn_id, on_faded)`,
## `is_transitioning()` and `location_changed`, like the real one. An accepted trip takes a frame to "fade
## out", calls `on_faded`, sends location_changed, takes two frames to "fade in" (so a listener that polls
## each frame sees the arrival while the trip still runs) and ends. It refuses (returning
## at once, as the real one does) while a trip runs, while `busy`, and for a location in `refused`; the next
## `abandon` trips end before the fade-out, without on_faded or location_changed.

signal location_changed(location_id: StringName)

## Every accepted trip, as [location_id, spawn_id].
var trips: Array[Array] = []
## Every refused go_to, as [location_id, spawn_id].
var refusals: Array[Array] = []
var refused: Array[StringName] = []
var busy: bool = false
var abandon: int = 0

var _transitioning: bool = false


func go_to(location_id: StringName, spawn_id: StringName, on_faded: Callable = Callable()) -> void:
	if _transitioning or busy or refused.has(location_id):
		refusals.append([location_id, spawn_id])
		return
	trips.append([location_id, spawn_id])
	_transitioning = true
	await get_tree().process_frame
	if abandon > 0:
		abandon -= 1
		_transitioning = false
		return
	if on_faded.is_valid():
		on_faded.call()
	location_changed.emit(location_id)
	await get_tree().process_frame
	await get_tree().process_frame
	_transitioning = false


func is_transitioning() -> bool:
	return _transitioning or busy


## Adrian arrives at `location_id` at once (a door the test doesn't need to play).
func arrive(location_id: StringName) -> void:
	location_changed.emit(location_id)
