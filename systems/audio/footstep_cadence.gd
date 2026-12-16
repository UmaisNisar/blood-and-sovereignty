class_name FootstepCadence
extends RefCounted
## When Adrian's footsteps sound (M12 plan G1): pure distance-based cadence, so a step falls every `stride`
## pixels walked, whatever the frame rate, and never while he stands still (walking into a wall moves him no
## distance, so it makes no steps either). The AudioDirector feeds it his position each physics frame and
## whether he is walking on foot (Player MOVE: not dashing, dead, interacting, attacking or casting).

## Seconds per footfall in the walk cycle: 6 frames at 10 fps (adrian_frames.tres), two footfalls a cycle.
const STEP_SECONDS := 0.3
## A start from standing reaches its first footfall after this share of a stride: soon, but not at once.
const FIRST_STEP_SHARE := 0.5
## A jump further than this between two updates is a placement (a transition, a respawn), not walking.
const TELEPORT_PX := 16.0

## Pixels per footfall.
var stride: float = 16.8

var _travelled: float = 0.0
var _last: Vector2 = Vector2.ZERO
var _tracking: bool = false


## The stride for a walking speed in px/s: the distance covered in one footfall of the walk cycle.
static func stride_for(speed: float) -> float:
	return maxf(1.0, speed * STEP_SECONDS)


func _init(stride_px: float = 16.8) -> void:
	stride = maxf(1.0, stride_px)
	reset()


## One update: `position` (global) and whether he is walking now. True when a footfall sounds.
func update(position: Vector2, walking: bool) -> bool:
	if not walking:
		reset()
		return false
	if not _tracking:
		_tracking = true
		_last = position
		return false
	var moved: float = position.distance_to(_last)
	_last = position
	if moved > TELEPORT_PX:
		return false
	_travelled += moved
	if _travelled < stride:
		return false
	_travelled = fmod(_travelled, stride)
	return true


## Standing again: the next walk starts its cadence afresh.
func reset() -> void:
	_tracking = false
	_travelled = stride * (1.0 - FIRST_STEP_SHARE)
