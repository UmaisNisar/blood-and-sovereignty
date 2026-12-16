class_name WorldCamera
extends Camera2D
## Follows a target on whole pixels within a location's bounds (TDD §2.2 camera rules; M4 plan D7). The
## maths is in `PixelCamera`. Never uses `position_smoothing_enabled` or Camera2D's built-in limits.
##
## **Update order.** The camera updates in `_physics_process` with a physics priority after everything
## else (`PHYSICS_PRIORITY`), so it reads the target's position after the target's own `_physics_process`
## has moved it in the same tick. That is the M2 trial's measured-clean order (move the figure, then place
## the camera, in one callback), carried over to a player that moves in physics. `_process` would also see
## the moved position, but whenever frames outnumber physics ticks (a 144 Hz display at the 60 Hz tick) it
## would advance the lag on frames where the player stands still. The lag would then shrink between ticks
## and grow on each tick, crossing a pixel boundary back and forth: the 1 px on-screen shake TDD §2.2
## measured. Updating only on ticks keeps the camera and the player in lockstep.
##
## On arrival in a location, call `set_bounds` before `snap_to_target`.
##
## **Screen shake (M8 plan D15).** `shake()` adds a whole-pixel `ScreenShake` offset after the pixel snap,
## clamped to the same limits, so the camera still only sits on whole pixels and never shows outside the
## bounds. It advances one physics tick of real time per tick (ticks keep their rate under hit-stop's
## `Engine.time_scale`; only their delta shrinks). With no shake running, or with `shake_enabled` off, the
## position is exactly `PixelCamera`'s output: the shake code isn't reached.

## Later than any gameplay node, so the camera reads positions after this tick's movement.
const PHYSICS_PRIORITY: int = 1000

## How fast the camera catches up, as Camera2D's `position_smoothing_speed` (TDD §2.2: 5.0).
@export_range(0.1, 60.0, 0.1) var smoothing_speed: float = PixelCamera.DEFAULT_SPEED:
	set(value):
		smoothing_speed = value
		_pixel.smoothing_speed = value

## Screen shake on or off (the debug menu until the options menu, M18). Off also ends a running shake.
var shake_enabled: bool = true:
	set(value):
		shake_enabled = value
		_shake.enabled = value

var _target: Node2D = null
var _pixel: PixelCamera = PixelCamera.new()
var _shake: ScreenShake = ScreenShake.new()


func _init() -> void:
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_physics_priority = PHYSICS_PRIORITY
	_pixel.smoothing_speed = smoothing_speed


func _physics_process(delta: float) -> void:
	if not _has_target():
		set_physics_process(false)
		return
	_pixel.view_size = _view_size()
	global_position = _pixel.update(_target.global_position, delta)
	if _shake.is_active():
		var real_tick: float = 1.0 / float(Engine.physics_ticks_per_second)
		global_position = _pixel.clamp_center(global_position + _shake.advance(real_tick))


## Follows `target` from now on, smoothly from wherever the camera is. Call `snap_to_target` to jump.
func follow(target: Node2D) -> void:
	_target = target
	set_physics_process(_has_target())


## The area the camera must stay inside. An area smaller than the viewport is centred. `Rect2i()` means
## no limit. Applies at once, without smoothing.
func set_bounds(bounds: Rect2i) -> void:
	_pixel.view_size = _view_size()
	_pixel.set_bounds(bounds)
	if is_inside_tree():
		global_position = _pixel.clamp_center(global_position)


## Jumps straight to the target with no smoothing (on arrival in a location).
func snap_to_target() -> void:
	if not _has_target():
		return
	_pixel.view_size = _view_size()
	global_position = _pixel.snap(_target.global_position)


## Shakes the view by up to `strength_px` whole pixels for `seconds` (see ScreenShake). Nothing when off.
func shake(strength_px: int, seconds: float) -> void:
	_shake.start(strength_px, seconds)


func is_shaking() -> bool:
	return _shake.is_active()


## The whole-pixel offset applied on the last tick: (0, 0) when idle.
func get_shake_offset() -> Vector2:
	return _shake.get_offset()


func get_bounds() -> Rect2i:
	return _pixel.get_bounds()


func get_target() -> Node2D:
	return _target if _has_target() else null


func _has_target() -> bool:
	return _target != null and is_instance_valid(_target) and _target.is_inside_tree()


func _view_size() -> Vector2:
	if not is_inside_tree():
		return _pixel.view_size
	return get_viewport_rect().size / zoom
