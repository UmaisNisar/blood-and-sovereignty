extends "res://tests/m6/fixtures/ui_menu_input.gd"
## The M12 UI tests' input and audio stand-ins (agent S). As the M6 bindings (`install`, `restore`), plus
## `move_left`/`move_right` on A/D, the left stick's X axis and the d-pad, dead zone 0.25 (project.godot),
## and `FakeAudio`, a Node with the Audio autoload's settings and sound methods that records every call. No
## test that uses these touches the real Audio autoload's settings or `user://settings.cfg`.


## Records what the screens ask of the Audio autoload. Volumes 0.0–1.0 per bus; `sfx` lists the sound ids
## played, in order.
class FakeAudio:
	extends Node
	signal settings_changed

	var volumes: Dictionary[StringName, float] = {&"Master": 1.0, &"Music": 1.0, &"Ambience": 1.0, &"SFX": 1.0}
	var muted: bool = false
	var text_sounds: bool = true
	## M14: the per-machine settings file the screen's Hints switch reads and writes ("" : none).
	var settings_path: String = ""
	var calls: PackedStringArray = []
	var sfx: Array[StringName] = []
	var saves: int = 0

	func set_volume(bus: StringName, value: float) -> void:
		calls.append("set_volume %s %.1f" % [bus, value])
		volumes[bus] = value
		settings_changed.emit()

	func get_volume(bus: StringName) -> float:
		return volumes.get(bus, 1.0)

	func set_muted(value: bool) -> void:
		calls.append("set_muted %s" % value)
		muted = value
		settings_changed.emit()

	func is_muted() -> bool:
		return muted

	## M14: the "Text sounds" switch.
	func set_text_sounds(value: bool) -> void:
		calls.append("set_text_sounds %s" % value)
		text_sounds = value
		settings_changed.emit()

	func text_sounds_enabled() -> bool:
		return text_sounds

	func save_settings() -> Error:
		calls.append("save_settings")
		saves += 1
		return OK

	func play_sfx(id: StringName, _position: Variant = null) -> void:
		sfx.append(id)


func install() -> void:
	super()
	_bind(&"move_left", [key(KEY_A), axis_x(-1.0), button(JOY_BUTTON_DPAD_LEFT)], DEAD_ZONE)
	_bind(&"move_right", [key(KEY_D), axis_x(1.0), button(JOY_BUTTON_DPAD_RIGHT)], DEAD_ZONE)


static func axis_x(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	return event
