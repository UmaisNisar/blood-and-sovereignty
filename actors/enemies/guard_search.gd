class_name GuardSearch
extends RefCounted
## How an investigating guard looks into something (M14 plan §4C G8): it walks to the point, stopping a little short,
## then searches there, turning to look ahead, to each side and behind, `look_seconds` each. Pure: its guard asks for a
## velocity and a facing each frame, like PatrolRoute. Table-tested in `tests/m14/aware_rules_test.gd`.
##
## There is no path-finding: it walks straight, and a guard that stops getting closer for `stuck_seconds` (a wall in
## the way), or walks for longer than `give_up_seconds`, searches where it stands.

enum Phase { IDLE, GOING, LOOKING, DONE }

## The search pattern: degrees from the way it arrived (ahead, one side, the other, behind).
const LOOK_ANGLES: Array[float] = [0.0, 75.0, -75.0, 180.0]

## Closer than this to the point counts as arrived (it stops short of a body rather than on it).
var arrive_distance: float = 12.0
var look_seconds: float = 0.9
var stuck_seconds: float = 1.0
var give_up_seconds: float = 10.0

var _phase: Phase = Phase.IDLE
var _point: Vector2 = Vector2.ZERO
var _heading: Vector2 = Vector2.DOWN
var _walked: float = 0.0
var _best: float = INF
var _stalled: float = 0.0
var _look_index: int = 0
var _look_left: float = 0.0


func get_phase() -> Phase:
	return _phase


func get_point() -> Vector2:
	return _point


func is_active() -> bool:
	return _phase == Phase.GOING or _phase == Phase.LOOKING


func is_done() -> bool:
	return _phase == Phase.DONE


## Sets off for `point` from `position`, first facing `facing` (used as the arrival direction if it is already there).
func begin(point: Vector2, position: Vector2, facing: Vector2) -> void:
	_point = point
	_heading = facing.normalized() if facing != Vector2.ZERO else Vector2.DOWN
	_walked = 0.0
	_best = position.distance_to(point)
	_stalled = 0.0
	_phase = Phase.GOING
	if _best <= arrive_distance:
		_start_looking()


## Moves the point (an equal stimulus elsewhere) without restarting a search already under way.
func retarget(point: Vector2, position: Vector2) -> void:
	if _phase == Phase.LOOKING or _phase == Phase.DONE:
		begin(point, position, _heading)
	else:
		_point = point
		_best = position.distance_to(point)
		_stalled = 0.0


func stop() -> void:
	_phase = Phase.IDLE


## The velocity for this frame from `position`, at most `speed` px/s and never past the arrival distance.
func step(position: Vector2, delta: float, speed: float) -> Vector2:
	if delta <= 0.0:
		return Vector2.ZERO
	if _phase == Phase.LOOKING:
		_look_left -= delta
		if _look_left <= 0.0:
			_look_index += 1
			if _look_index >= LOOK_ANGLES.size():
				_phase = Phase.DONE
			else:
				_look_left = look_seconds
		return Vector2.ZERO
	if _phase != Phase.GOING:
		return Vector2.ZERO
	var to := _point - position
	var distance := to.length()
	_walked += delta
	if distance < _best - 0.25:
		_best = distance
		_stalled = 0.0
	else:
		_stalled += delta
	if distance <= arrive_distance or _stalled >= stuck_seconds or _walked >= give_up_seconds:
		_start_looking()
		return Vector2.ZERO
	_heading = to / distance
	return _heading * minf(speed, (distance - arrive_distance) / delta + 0.01)


## Where it looks now: its walking direction while going, the pattern while searching; ZERO when idle or done.
func look_direction() -> Vector2:
	match _phase:
		Phase.GOING:
			return _heading
		Phase.LOOKING:
			return _heading.rotated(deg_to_rad(LOOK_ANGLES[_look_index]))
	return Vector2.ZERO


func _start_looking() -> void:
	_phase = Phase.LOOKING
	_look_index = 0
	_look_left = look_seconds
