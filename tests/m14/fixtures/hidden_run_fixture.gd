extends Node2D
## Fixture for `python tools/qa/hidden_run.py --self-test` (M14, agent H). A tiny scene that touches no user data
## (with `-- --write-marker` it writes one marker file to user://, which the runner makes a sandbox). It prints its
## user folder, draws a patterned frame, prints its audio driver and a ready line, prints each key it receives, flips the
## marker colour on `interact` (so a second capture differs from the first) and says when that frame is drawn, and
## quits on `cancel`. It quits by itself after `quit_after_seconds` in case its runner never sends `cancel`.

@export var quit_after_seconds: float = 30.0

var _elapsed: float = 0.0
var _frames: int = 0
var _toggled: bool = false
## Frames left until the toggled marker has been drawn and presented (then the fixture says so).
var _redraw_frames: int = -1


func _ready() -> void:
	print("HIDDEN_RUN_USER_DIR %s" % OS.get_user_data_dir())
	# Only on request (the runner always gives the child a sandbox APPDATA): proves the runner finds user:// files.
	if OS.get_cmdline_user_args().has("--write-marker"):
		var file := FileAccess.open("user://hidden_run_marker.txt", FileAccess.WRITE)
		if file != null:
			file.store_string("hidden_run fixture\n")
			file.close()
	print("HIDDEN_RUN_AUDIO %s" % AudioServer.get_driver_name())


func _process(delta: float) -> void:
	_frames += 1
	if _frames == 10:
		print("HIDDEN_RUN_READY")
	if _redraw_frames > 0:
		_redraw_frames -= 1
		if _redraw_frames == 0:
			print("HIDDEN_RUN_REDRAWN")
	_elapsed += delta
	if _elapsed > quit_after_seconds:
		print("HIDDEN_RUN_GAVE_UP")
		get_tree().quit(3)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		print("HIDDEN_RUN_KEY %d" % key.physical_keycode)
	if event.is_action_pressed(&"interact"):
		_toggled = not _toggled
		queue_redraw()
		_redraw_frames = 3
		print("HIDDEN_RUN_ACTION interact")
	elif event.is_action_pressed(&"cancel"):
		print("HIDDEN_RUN_ACTION cancel")
		get_tree().quit(0)


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.07))
	for i: int in 8:
		var width := size.x / 8.0
		draw_rect(Rect2(Vector2(width * i, 0.0), Vector2(width, size.y * 0.25)), Color.from_hsv(i / 8.0, 0.7, 0.8))
	var marker := Color(0.85, 0.1, 0.15) if not _toggled else Color(0.2, 0.75, 0.3)
	draw_rect(Rect2(size * 0.4, size * 0.2), marker)
