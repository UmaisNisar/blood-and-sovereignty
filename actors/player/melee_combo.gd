class_name MeleeCombo
extends RefCounted
## Pure timing rules for Adrian's 3-hit combo (M8 plan D5). No nodes, so it is tested headless; the
## player's PlayerMelee steps it every physics frame and turns its answers into hitbox activations.
##
## - A press with no swing running starts the next step of the chain (1, 2, 3), or step 1 when the chain
##   has reset. Each swing has a startup, an active window (the hitbox is on) and a recovery.
## - A press during a swing is buffered for `buffer_seconds`: if the swing ends while the buffer is still
##   live, the next step starts at once.
## - The chain resets `reset_seconds` after a swing ends without a new one. After the third step the next
##   press starts a new chain.

## Damage per step (the third is heavy).
const DAMAGE: Array[int] = [10, 10, 20]
## Seconds per step: startup, active, recovery. The heavy third swings longer.
const STARTUP: Array[float] = [0.05, 0.05, 0.09]
const ACTIVE: Array[float] = [0.10, 0.10, 0.12]
const RECOVERY: Array[float] = [0.13, 0.13, 0.22]
const STEPS := 3
## A swing's phases (phase()).
const PHASE_NONE := -1
const PHASE_ANTICIPATION := 0
const PHASE_STRIKE := 1
const PHASE_FOLLOW := 2

var buffer_seconds: float = 0.25
var reset_seconds: float = 0.4

## The step swinging now, or the last one swung (1 to 3); 0 when the chain is reset.
var step: int = 0
## Swings started so far: a new number means a new swing (one hit per swing).
var swings: int = 0

var _swinging: bool = false
var _elapsed: float = 0.0
var _buffer_left: float = 0.0
var _since_end: float = INF


## Attack pressed. True when a swing started now; false when it was buffered.
func press() -> bool:
	if _swinging:
		_buffer_left = buffer_seconds
		return false
	_start_next()
	return true


## Advances by `delta` seconds. True when a buffered press started a new swing during this step.
func tick(delta: float) -> bool:
	if not _swinging:
		_since_end += delta
		if _since_end > reset_seconds:
			step = 0
		return false
	_elapsed += delta
	_buffer_left = maxf(0.0, _buffer_left - delta)
	if _elapsed < swing_seconds(step):
		return false
	var overshoot: float = _elapsed - swing_seconds(step)
	_swinging = false
	_since_end = overshoot
	if _buffer_left > 0.0:
		_start_next()
		_elapsed = overshoot
		return true
	return false


## Stops the swing at once (a hit, a block, a dash). The chain resets.
func cancel() -> void:
	_swinging = false
	_buffer_left = 0.0
	_since_end = INF
	step = 0


func is_swinging() -> bool:
	return _swinging


## True during the current swing's active window: the hitbox is on.
func is_hit_active() -> bool:
	if not _swinging:
		return false
	var i: int = step - 1
	return _elapsed >= STARTUP[i] and _elapsed < STARTUP[i] + ACTIVE[i]


## The current swing's phase (M14 F9, presentation only; the timing above is unchanged): PHASE_ANTICIPATION in
## its startup, PHASE_STRIKE in its active window, PHASE_FOLLOW in its recovery; PHASE_NONE between swings.
func phase() -> int:
	if not _swinging:
		return PHASE_NONE
	var i: int = step - 1
	if _elapsed < STARTUP[i]:
		return PHASE_ANTICIPATION
	return PHASE_STRIKE if _elapsed < STARTUP[i] + ACTIVE[i] else PHASE_FOLLOW


## Seconds into the current swing (0 between swings).
func elapsed() -> float:
	return _elapsed if _swinging else 0.0


func is_heavy() -> bool:
	return step == STEPS


func damage() -> int:
	return DAMAGE[clampi(step, 1, STEPS) - 1]


## The full length of `for_step` (1 to 3) in seconds.
static func swing_seconds(for_step: int) -> float:
	var i: int = clampi(for_step, 1, STEPS) - 1
	return STARTUP[i] + ACTIVE[i] + RECOVERY[i]


func _start_next() -> void:
	step = 1 if step >= STEPS or step == 0 else step + 1
	swings += 1
	_swinging = true
	_elapsed = 0.0
	_buffer_left = 0.0
