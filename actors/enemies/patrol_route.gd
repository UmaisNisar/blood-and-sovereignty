class_name PatrolRoute
extends RefCounted
## A guard's patrol (M8 plan D12): walks fixed points in order and loops, pausing briefly at each. Pure: the
## guard asks for a velocity each frame and moves. No points: it stands still.

## Global positions, in order; after the last comes the first.
var points: PackedVector2Array = PackedVector2Array()
## Seconds it waits at each point (only with two or more points).
var pause_seconds: float = 0.6
## Closer than this counts as arrived.
var arrive_distance: float = 0.5

var _index: int = 0
var _wait: float = 0.0


## The index of the point it is walking to.
func current_index() -> int:
	return _index


func target() -> Vector2:
	return points[_index] if not points.is_empty() else Vector2.ZERO


func is_waiting() -> bool:
	return _wait > 0.0


## The velocity for this frame from `position`, at most `speed` px/s and never past the point. Arriving moves
## on to the next point and starts the pause.
func step(position: Vector2, delta: float, speed: float) -> Vector2:
	if points.is_empty() or delta <= 0.0:
		return Vector2.ZERO
	if _wait > 0.0:
		_wait = maxf(0.0, _wait - delta)
		return Vector2.ZERO
	var to := points[_index] - position
	if to.length() <= arrive_distance:
		if points.size() > 1:
			_index = (_index + 1) % points.size()
			_wait = pause_seconds
		return Vector2.ZERO
	return to.normalized() * minf(speed, to.length() / delta)
