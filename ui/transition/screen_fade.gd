class_name ScreenFade
extends ColorRect
## A full-screen Night 1 rect on the Transition layer (layer 20, TDD §4.1) that fades the view to black
## and back between locations. Both fades are awaitable and always finish on a later frame, never
## synchronously, so a caller that awaits one is out of any physics callback when it resumes. It never
## takes input: the mouse passes through and it cannot hold focus.

## Night 1 (#0B0E1A), the darkest palette colour (Art Bible §5). Pure black is not in the palette.
const NIGHT_1 := Color(11.0 / 255.0, 14.0 / 255.0, 26.0 / 255.0)

var _tween: Tween = null


func _ready() -> void:
	color = Color(NIGHT_1, color.a)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	# A fade must finish even if the game is paused mid-transition, or the screen stays black.
	process_mode = Node.PROCESS_MODE_ALWAYS


## Fades to fully opaque over `duration` seconds. A duration of 0 covers the screen on the next frame.
func fade_out(duration: float) -> void:
	await _fade_to(1.0, duration)


## Fades to fully transparent over `duration` seconds. A duration of 0 clears it on the next frame.
func fade_in(duration: float) -> void:
	await _fade_to(0.0, duration)


## True while the screen is fully covered.
func is_opaque() -> bool:
	return is_equal_approx(color.a, 1.0)


func _fade_to(alpha: float, duration: float) -> void:
	# A new fade replaces a running one. Finish the old tween instead of killing it, so whoever awaits it
	# resumes rather than waiting forever.
	if _tween != null and _tween.is_valid() and _tween.is_running():
		_tween.custom_step(INF)
	_tween = create_tween()
	_tween.tween_property(self, ^"color:a", alpha, maxf(duration, 0.0))
	await _tween.finished
