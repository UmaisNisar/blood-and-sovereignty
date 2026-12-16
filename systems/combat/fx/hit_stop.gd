class_name HitStop
extends RefCounted
## Hit-stop (M8 plan D5): the game nearly freezes for a moment when a hit lands. It works through
## `Engine.time_scale` and is timed in **real** microseconds given by the caller, so its own length is not
## stretched by the slow-down it causes.
##
## - It never stacks: a hit during a hit-stop only moves the end later (to whichever end is later); the scale
##   is lowered once and the value to restore is saved once.
## - `end()` always puts back exactly the time_scale that was there when it began. The owner calls it when
##   the stop runs out, on leaving the tree and when a menu pauses the game.
## - The scale is a near-freeze rather than 0, so no `x / delta` anywhere divides by zero.

## The time_scale during a stop, as a share of the one it replaced.
const SCALE := 0.05

var _active: bool = false
var _saved_scale: float = 1.0
var _end_usec: int = 0


## Stops time for `seconds` from `now_usec`, or keeps a running stop going until then if that is later.
func begin(seconds: float, now_usec: int) -> void:
	if seconds <= 0.0:
		return
	var end_usec: int = now_usec + int(seconds * 1000000.0)
	if _active:
		_end_usec = maxi(_end_usec, end_usec)
		return
	_active = true
	_saved_scale = Engine.time_scale
	_end_usec = end_usec
	Engine.time_scale = _saved_scale * SCALE


## Ends the stop once `now_usec` reaches its end. True while it is still running.
func update(now_usec: int) -> bool:
	if _active and now_usec >= _end_usec:
		end()
	return _active


## Ends the stop now and restores the time_scale it replaced. Nothing when no stop is running.
func end() -> void:
	if not _active:
		return
	_active = false
	Engine.time_scale = _saved_scale


func is_active() -> bool:
	return _active


## When the running stop ends, in the caller's microseconds (0 when none runs).
func get_end_usec() -> int:
	return _end_usec if _active else 0
