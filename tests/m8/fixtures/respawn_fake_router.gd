extends Node
## A stand-in for SceneRouter in tests/m8/respawn_test.gd: `go_to(location_id, spawn_id, on_faded)` and
## `is_transitioning()`, like the real one. An accepted trip takes a frame to "fade out", calls `on_faded`,
## takes a frame to "fade in" and ends. It refuses (returns at once, as the real one does) while a trip runs,
## while `busy`, and for a location in `refused`; `abandon` trips end before the fade-out, without on_faded.

## Every accepted trip, as [location_id, spawn_id].
var trips: Array[Array] = []
## Every refused go_to, as [location_id, spawn_id].
var refusals: Array[Array] = []
var refused: Array[StringName] = []
## Something else is travelling (a load, a door): go_to refuses and is_transitioning() is true.
var busy: bool = false
## How many of the next accepted trips are abandoned before the fade-out (a new Main took over).
var abandon: int = 0
## The time (ms) of each accepted trip.
var trip_times: Array[int] = []

var _transitioning: bool = false


func go_to(location_id: StringName, spawn_id: StringName, on_faded: Callable = Callable()) -> void:
	if _transitioning or busy or refused.has(location_id):
		refusals.append([location_id, spawn_id])
		return
	trips.append([location_id, spawn_id])
	trip_times.append(Time.get_ticks_msec())
	_transitioning = true
	await get_tree().process_frame
	if abandon > 0:
		abandon -= 1
		_transitioning = false
		return
	if on_faded.is_valid():
		on_faded.call()
	await get_tree().process_frame
	_transitioning = false


func is_transitioning() -> bool:
	return _transitioning or busy
