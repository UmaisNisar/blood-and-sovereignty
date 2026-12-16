class_name PixelCamera
extends RefCounted
## Whole-pixel camera maths (TDD §2.2 camera rules; M4 plan D7). Pure: no nodes, no engine state.
##
## Positions are world pixels. The camera position is the centre of the view (Camera2D's default anchor),
## so with an even view size such as 640×360 a whole-pixel centre puts every view edge on a whole pixel.
##
## **How clamping and smoothing combine.**
## - `s`, the float smoothed position, follows the target with Camera2D's formula
##   `s = s.lerp(target, min(1, speed * delta))` and is then clamped to the allowed range of camera centres
##   (`get_limit_min()` to `get_limit_max()`). The limits are whole pixels.
## - The output is `px(target) − px(target − s)`. For any real `a` and `s` that equals `s` when `s` is whole
##   and `floor(s)` or `ceil(s)` otherwise, so a clamped `s` always gives an output inside the limits. The
##   output is clamped once more as a guard that never changes it.
## - So the player's offset from the screen centre is `px(target − s)` everywhere, including when the
##   camera is pinned at an edge: it changes only when the lag crosses a whole pixel (TDD §2.2 rule 2).
##   While pinned, `s` is constant and the player moves on screen exactly as it moves in the world. Leaving
##   an edge, the camera eases out from rest instead of starting at full speed.
## - On an axis where the bounds are smaller than the view, both limits are the bounds' centre, rounded
##   with `px`, so the room is centred and the camera still sits on a whole pixel.
## - Bounds with no area (`Rect2i()`) mean "unbounded".

## Camera2D's default `position_smoothing_speed`, the value TDD §2.2 measured.
const DEFAULT_SPEED: float = 5.0

var smoothing_speed: float = DEFAULT_SPEED
## The visible area in world pixels (the base resolution at zoom 1).
var view_size: Vector2 = Vector2(640.0, 360.0)
## The float smoothed position `s`. Read-only for callers; `snap` and `update` set it.
var smoothed: Vector2 = Vector2.ZERO

var _bounds: Rect2i = Rect2i()


## The renderer's rounding, `floor(v + 0.5)`. Never `round()`: it rounds halves away from zero and
## disagrees with the renderer at negative .5 positions.
static func px(v: Vector2) -> Vector2:
	return Vector2(pxf(v.x), pxf(v.y))


static func pxf(value: float) -> float:
	return floorf(value + 0.5)


## Sets the area the view must stay inside. `Rect2i()` (no area) removes the limit. Re-clamps `s` at once.
func set_bounds(bounds: Rect2i) -> void:
	_bounds = bounds
	smoothed = clamp_center(smoothed)


func get_bounds() -> Rect2i:
	return _bounds


func has_bounds() -> bool:
	return _bounds.has_area()


## Puts the camera on the target with no lag. Returns the camera position.
func snap(target: Vector2) -> Vector2:
	smoothed = clamp_center(target)
	return _output(target)


## Advances the smoothing by `delta` seconds towards `target`. Returns the camera position: always whole
## pixels, never showing outside the bounds.
func update(target: Vector2, delta: float) -> Vector2:
	var weight: float = minf(1.0, smoothing_speed * delta)
	smoothed = clamp_center(smoothed.lerp(target, weight))
	return _output(target)


## Clamps a camera centre so that the view stays inside the bounds.
func clamp_center(center: Vector2) -> Vector2:
	if not has_bounds():
		return center
	return center.clamp(get_limit_min(), get_limit_max())


## The lowest allowed camera centre (whole pixels). Only meaningful when `has_bounds()`.
func get_limit_min() -> Vector2:
	return Vector2(_axis_min(_bounds.position.x, _bounds.size.x, view_size.x),
			_axis_min(_bounds.position.y, _bounds.size.y, view_size.y))


## The highest allowed camera centre (whole pixels). Only meaningful when `has_bounds()`.
func get_limit_max() -> Vector2:
	return Vector2(_axis_max(_bounds.position.x, _bounds.size.x, view_size.x),
			_axis_max(_bounds.position.y, _bounds.size.y, view_size.y))


func _output(target: Vector2) -> Vector2:
	return clamp_center(px(target) - px(target - smoothed))


func _axis_min(start: int, length: int, view: float) -> float:
	if float(length) <= view:
		return pxf(float(start) + float(length) * 0.5)
	return pxf(float(start) + view * 0.5)


func _axis_max(start: int, length: int, view: float) -> float:
	if float(length) <= view:
		return pxf(float(start) + float(length) * 0.5)
	return pxf(float(start + length) - view * 0.5)
