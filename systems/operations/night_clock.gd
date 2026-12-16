class_name NightClock
extends RefCounted
## The night clock's rules (M9 plan D3), kept out of the NightCycle autoload so they are table-tested: the
## time left until dawn, whether it runs, and what a tick passed. Plain data; no signals, no tree. The
## autoload decides when it is held (a hold simply doesn't tick it) and what each event does.
##
## Time is kept as a float; "seconds left" is the whole seconds still to go, rounded up, so the clock shows
## its full length until a first moment has passed and reaches 0 exactly at dawn. That whole number is what
## a save holds.

## The whole seconds left changed.
const EVENT_SECOND := &"second"
## The seconds left reached `first_light_seconds`: sent once per night (a start or a restore above it arms
## it again).
const EVENT_FIRST_LIGHT := &"first_light"
## The time ran out: the clock has stopped at 0.
const EVENT_DAWN := &"dawn"

var total_seconds: int = 480
var first_light_seconds: int = 90

var _remaining: float = 480.0
var _running: bool = false
var _first_light: bool = false


func _init(total: int = 480, first_light: int = 90) -> void:
	total_seconds = maxi(1, total)
	first_light_seconds = clampi(first_light, 0, total_seconds)
	_remaining = float(total_seconds)


func seconds_left() -> int:
	return ceili(_remaining)


func is_running() -> bool:
	return _running


## True from first light until the clock is full again.
func is_first_light() -> bool:
	return _first_light


## Full, and running.
func start() -> void:
	restore(total_seconds, true)


## Full, and stopped (dusk, or a new game's opening night).
func stop_full() -> void:
	restore(total_seconds, false)


## Sets the state a save holds, without events: `seconds` (clamped to 0 … total_seconds) and `running`.
## First light counts as already passed when `seconds` is at or below it.
func restore(seconds: int, running: bool) -> void:
	_remaining = float(clampi(seconds, 0, total_seconds))
	_running = running
	_first_light = seconds_left() <= first_light_seconds


## Sets the seconds left (clamped), keeping the running state, and returns what that passed: EVENT_SECOND
## when the whole seconds changed, EVENT_FIRST_LIGHT when it crossed first light for the first time this
## night. Reaching 0 while running gives EVENT_DAWN on the next tick, so a dawn always comes from tick().
func set_seconds_left(seconds: int) -> Array[StringName]:
	var before := seconds_left()
	_remaining = float(clampi(seconds, 0, total_seconds))
	var events: Array[StringName] = []
	if seconds_left() != before:
		events.append(EVENT_SECOND)
	if seconds_left() > first_light_seconds:
		_first_light = false
	elif not _first_light:
		_first_light = true
		events.append(EVENT_FIRST_LIGHT)
	return events


## Advances a running clock by `delta` seconds and returns what happened, in this order: EVENT_SECOND,
## EVENT_FIRST_LIGHT, EVENT_DAWN. A stopped clock, or a negative (or NaN) delta, changes nothing. Dawn stops
## it; a running clock already at 0 (restored, or set there) gives its dawn on the next tick, even of 0.
func tick(delta: float) -> Array[StringName]:
	var events: Array[StringName] = []
	if not _running or not (delta >= 0.0):
		return events
	var before := seconds_left()
	_remaining = maxf(0.0, _remaining - delta)
	if seconds_left() != before:
		events.append(EVENT_SECOND)
	if not _first_light and seconds_left() <= first_light_seconds:
		_first_light = true
		events.append(EVENT_FIRST_LIGHT)
	if _remaining <= 0.0:
		_running = false
		events.append(EVENT_DAWN)
	return events
