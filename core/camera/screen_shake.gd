class_name ScreenShake
extends RefCounted
## Whole-pixel screen shake (Art Bible §8.3; M8 plan D15). Pure: no nodes, no engine state.
##
## The offset is always whole pixels, so a camera that adds it to a whole-pixel position still sits on whole
## pixels (TDD §2.2). Its size is `ceil(strength × remaining / duration)`: it starts at `strength` and steps
## down one pixel at a time to exactly (0, 0), after which the shake is over. The direction walks a fixed
## pattern, one step per `advance`, so the same calls always give the same offsets (tests, captures).
##
## Shakes never stack: a new one replaces a running one only when it is at least as strong as what is left
## of it. Turning `enabled` off ends a running shake at once and ignores new ones (the debug menu until the
## options menu, M18).

## The directions the offset steps through, one per `advance`.
const PATTERN: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, -1), Vector2i(-1, 1)]

var enabled: bool = true:
	set(value):
		enabled = value
		if not value:
			stop()

var _strength: int = 0
var _duration: float = 0.0
var _remaining: float = 0.0
var _step: int = 0
var _offset: Vector2 = Vector2.ZERO


## Shakes by up to `strength_px` whole pixels for `seconds`. Ignored when off, when either value is not above
## 0, or when a stronger shake is still running.
func start(strength_px: int, seconds: float) -> void:
	if not enabled or strength_px <= 0 or seconds <= 0.0:
		return
	if is_active() and get_amplitude() > strength_px:
		return
	_strength = strength_px
	_duration = seconds
	_remaining = seconds
	_step = 0


## Moves the shake on by `seconds` and returns the offset for this step: whole pixels, and exactly (0, 0) once
## the shake is over (or when there is none).
func advance(seconds: float) -> Vector2:
	if not is_active():
		_offset = Vector2.ZERO
		return _offset
	_remaining = maxf(0.0, _remaining - maxf(0.0, seconds))
	var amplitude := get_amplitude()
	if amplitude == 0:
		stop()
		return _offset
	var direction: Vector2i = PATTERN[_step % PATTERN.size()]
	_step += 1
	_offset = Vector2(direction * amplitude)
	return _offset


## Ends the shake now; the offset is (0, 0) from here on.
func stop() -> void:
	_strength = 0
	_duration = 0.0
	_remaining = 0.0
	_step = 0
	_offset = Vector2.ZERO


func is_active() -> bool:
	return _remaining > 0.0 and _strength > 0


## The offset the last `advance` returned.
func get_offset() -> Vector2:
	return _offset


## How many pixels the shake would move now: from `strength` down to 0.
func get_amplitude() -> int:
	if _duration <= 0.0:
		return 0
	return ceili(float(_strength) * _remaining / _duration)
