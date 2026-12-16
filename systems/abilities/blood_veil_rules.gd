class_name BloodVeilRules
extends RefCounted
## Pure rules for Blood Veil (M14 plan E1, owner R18; replaces the M8 dash and teleport): Adrian dissolves
## into crimson-black mist, travels along a fixed direction and reforms. No physics and no nodes, so every rule
## is tested headless (`tests/m14/combat_veil_rules_test.gd`); BloodVeil applies them to the player.
##
## - **Where it ends** (static, the M8 teleport's rule kept): as far as the free floor allows up to the maximum,
##   on a whole pixel (floor(v + 0.5)); a spot that overlaps something steps back one pixel at a time to the
##   nearest free one; with none at least `min_distance` away there is no destination and nothing happens.
## - **Timing:** the travel lasts `duration` for the full distance, scaled down for a shorter one but never
##   under `min_duration`; positions ease out (fast start, soft arrival). The cooldown starts at the reform.
## - **Buffer:** a press that can't start now (cooldown, another action) is kept for `buffer_seconds`, so a
##   press a moment early still veils. No press is ever kept longer, so it can't fire unexpectedly.

## No destination.
const NONE := Vector2(INF, INF)

## 0.3 s since M14 §4C G4 (BloodVeil.duration sets it in play).
var duration: float = 0.3
var min_duration: float = 0.1
var buffer_seconds: float = 0.15
## 2.5 s since M14 F2 (BloodVeil.cooldown_seconds sets it in play).
var cooldown := AbilityCooldown.new(2.5)

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _length: float = 0.0
var _elapsed: float = 0.0
var _travelling: bool = false
var _buffered: float = 0.0


## Where a veil from `start` along `aim` ends, or NONE. `reach` is the free distance along the aim (a cast of
## the feet against walls only, 0 to the maximum); `is_free` takes a Vector2 and says whether the feet may end
## there (no wall, enemy or other body).
static func destination(start: Vector2, aim: Vector2, reach: float, min_distance: float,
		is_free: Callable) -> Vector2:
	if aim == Vector2.ZERO or reach < min_distance:
		return NONE
	var unit: Vector2 = aim.normalized()
	var distance: float = floorf(reach)
	var last := NONE
	while distance >= min_distance:
		var spot: Vector2 = whole_pixels(start + unit * distance)
		if spot != last and spot.distance_to(start) >= min_distance and bool(is_free.call(spot)):
			return spot
		last = spot
		distance -= 1.0
	return NONE


static func has_destination(spot: Vector2) -> bool:
	return spot.is_finite()


## `v` on whole pixels: floor(v + 0.5), never round() (CLAUDE.md pixel rules).
static func whole_pixels(v: Vector2) -> Vector2:
	return (v + Vector2(0.5, 0.5)).floor()


## Remembers a press for `buffer_seconds`.
func press() -> void:
	_buffered = buffer_seconds


## Whether a press is waiting (pressed this frame or within the buffer).
func is_pressed() -> bool:
	return _buffered > 0.0


func clear_press() -> void:
	_buffered = 0.0


func can_start() -> bool:
	return not _travelling and cooldown.is_ready()


## Starts the travel from `from` to `to` (a destination found for `full_distance`). Uses up the press. False
## while travelling, during the cooldown or without a destination.
func start(from: Vector2, to: Vector2, full_distance: float) -> bool:
	if not can_start() or not has_destination(to) or to == from:
		return false
	_from = from
	_to = to
	var share: float = clampf(from.distance_to(to) / maxf(full_distance, 0.001), 0.0, 1.0)
	_length = maxf(min_duration, duration * share)
	_elapsed = 0.0
	_travelling = true
	_buffered = 0.0
	return true


## The cooldown and the buffered press count down (physics time), only while not travelling.
func tick(delta: float) -> void:
	if _travelling:
		return
	cooldown.tick(delta)
	_buffered = maxf(0.0, _buffered - delta)


## Advances the travel by `delta` (physics time) and returns where the body is now. The travel ends in the step
## that uses up its time, exactly on the destination; the cooldown starts then.
func step(delta: float) -> Vector2:
	if not _travelling:
		return _to
	_elapsed = minf(_length, _elapsed + delta)
	if _elapsed >= _length:
		_finish()
		return _to
	return _from.lerp(_to, ease_out(progress()))


## Stops a travel where it is (a block, a placement). The cooldown still starts.
func cancel() -> void:
	if _travelling:
		_finish()
	_buffered = 0.0


func is_travelling() -> bool:
	return _travelling


## 0 at the dissolve, 1 at the reform.
func progress() -> float:
	return clampf(_elapsed / _length, 0.0, 1.0) if _length > 0.0 else 1.0


func travel_seconds() -> float:
	return _length


func origin() -> Vector2:
	return _from


func target() -> Vector2:
	return _to


## 1 - (1 - t)²: most of the way early, a soft arrival.
static func ease_out(t: float) -> float:
	var left: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - left * left


func _finish() -> void:
	_travelling = false
	cooldown.start()
