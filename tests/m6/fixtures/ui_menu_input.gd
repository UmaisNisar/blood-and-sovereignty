extends RefCounted
## Known input bindings and input senders for the M6 menu tests (as tests/m5/ui_dialogue_box_test.gd).
## `install` sets the bindings as in project.godot: `interact` on E and A; `move_up`/`move_down` on W/S,
## the left stick's Y axis and the d-pad, dead zone 0.25; `pause` on Esc and Start; `cancel` on Esc,
## Backspace and B. `restore` puts the real map back.

const DEAD_ZONE := 0.25

var _saved_events: Dictionary[StringName, Array] = {}
var _saved_deadzones: Dictionary[StringName, float] = {}
var _added_actions: Array[StringName] = []


func install() -> void:
	_bind(&"interact", [key(KEY_E), button(JOY_BUTTON_A)], 0.5)
	_bind(&"move_up", [key(KEY_W), axis(-1.0), button(JOY_BUTTON_DPAD_UP)], DEAD_ZONE)
	_bind(&"move_down", [key(KEY_S), axis(1.0), button(JOY_BUTTON_DPAD_DOWN)], DEAD_ZONE)
	_bind(&"pause", [key(KEY_ESCAPE), button(JOY_BUTTON_START)], 0.5)
	_bind(&"cancel", [key(KEY_ESCAPE), key(KEY_BACKSPACE), button(JOY_BUTTON_B)], 0.5)


func restore() -> void:
	for action: StringName in _saved_events:
		InputMap.action_erase_events(action)
		InputMap.action_set_deadzone(action, _saved_deadzones[action])
		for event: InputEvent in _saved_events[action]:
			InputMap.action_add_event(action, event)
	for action: StringName in _added_actions:
		InputMap.erase_action(action)
	_saved_events.clear()
	_saved_deadzones.clear()
	_added_actions.clear()


static func key(code: Key, pressed: bool = false, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


static func button(index: JoyButton, pressed: bool = false) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	return event


static func axis(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	return event


func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Waits until the engine's process-frame counter moves on, so the next input is a later frame than the
## one that opened a menu. The counter moves while the tree is paused too.
func next_frame() -> void:
	var start: int = Engine.get_process_frames()
	while Engine.get_process_frames() == start:
		await tree().process_frame


## Sends `event` now (pressed and released, for an action: one tap).
func send(event: InputEvent) -> void:
	tree().root.push_input(event)


## One tap of `action`, in this frame.
func press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	send(event)
	var release := InputEventAction.new()
	release.action = action
	send(release)


func press_later(action: StringName) -> void:
	await next_frame()
	press(action)


## Sends `event` in a later frame than the last one.
func send_later(event: InputEvent) -> void:
	await next_frame()
	send(event)


## One tap of a key (pressed, then released) in a later frame.
func tap_key_later(code: Key) -> void:
	await next_frame()
	send(key(code, true))
	send(key(code, false))


## Waits for `done` to return true, for at most `limit` frames, so a broken menu fails instead of hanging.
func wait_until(done: Callable, limit: int = 120) -> void:
	var start: int = Engine.get_process_frames()
	while not done.call() and Engine.get_process_frames() - start < limit:
		await tree().process_frame


func _bind(action: StringName, events: Array[InputEvent], deadzone: float) -> void:
	if InputMap.has_action(action):
		_saved_events[action] = InputMap.action_get_events(action)
		_saved_deadzones[action] = InputMap.action_get_deadzone(action)
	else:
		InputMap.add_action(action)
		_added_actions.append(action)
	InputMap.action_erase_events(action)
	InputMap.action_set_deadzone(action, deadzone)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
