class_name MenuInput
extends RefCounted
## Input for the M6 menus (M6 plan D7): which menu action an event presses, and whether it is a new press.
## The dialogue box's approach (M5 plan D10): a direction moves the selection only when it goes from released
## to pressed, so one push of the stick (many motion events past the dead zone) or a held key (echoes)
## moves one step. Every press of a menu action is reported, repeats included, so the menu consumes it
## either way; `is_repeat` says whether to act on it.
##
## Inside a menu `pause` and `cancel` both mean "back": Esc is bound to both, and the gamepad's Start must
## not do something Esc doesn't.

const ACCEPT := &"interact"
const UP := &"move_up"
const DOWN := &"move_down"
const CANCEL := &"cancel"
const PAUSE := &"pause"
## What `pressed_action` returns for a press of `cancel` or `pause`.
const BACK := &"back"

## The device last used; the hint follows it.
var device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD

## Whether `move_up` and `move_down` are held, from their press and release events (any device).
var _held: Dictionary[StringName, bool] = {UP: false, DOWN: false}


## Call when the menu opens: a direction already held (the player was still walking) waits for its release.
func reset() -> void:
	for direction: StringName in [UP, DOWN]:
		_held[direction] = InputMap.has_action(direction) and Input.is_action_pressed(direction)


## Follows the device `event` shows the player using. True when it changed, so the hint needs redrawing.
func track_device(event: InputEvent) -> bool:
	var next: InputGlyphs.Device = InputGlyphs.device_for_event(event, device)
	var changed: bool = next != device
	device = next
	return changed


## ACCEPT, UP, DOWN or BACK when `event` presses one of them (echoes included), else `&""`. Also notes the
## release of a held direction, so call it for every event the menu sees.
func pressed_action(event: InputEvent) -> StringName:
	for direction: StringName in [UP, DOWN]:
		if InputMap.has_action(direction) and event.is_action_released(direction):
			_held[direction] = false
	for action: StringName in [ACCEPT, UP, DOWN]:
		if InputMap.has_action(action) and event.is_action_pressed(action, true):
			return action
	for action: StringName in [CANCEL, PAUSE]:
		if InputMap.has_action(action) and event.is_action_pressed(action, true):
			return BACK
	return &""


## True when `event`'s press of `action` (from `pressed_action`) is an echo, or a direction that was
## already held. Marks the direction held.
func is_repeat(event: InputEvent, action: StringName) -> bool:
	var repeated: bool = event.is_echo()
	if _held.has(action):
		repeated = repeated or _held[action]
		_held[action] = true
	return repeated


## "[E] Choose  [Esc] Back", or the gamepad's "(A) Choose  (B) Back".
func hint(accept_word: String, back_word: String) -> String:
	return "%s  %s" % [InputGlyphs.prompt_text(ACCEPT, device, accept_word),
			InputGlyphs.prompt_text(CANCEL, device, back_word)]
