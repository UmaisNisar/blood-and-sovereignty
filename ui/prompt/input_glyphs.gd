class_name InputGlyphs
extends RefCounted
## Text for an action's binding on the last-used device (M4 plan D10: text until a pixel font and glyph
## icons exist). Bindings are read from the InputMap, so remapping changes the prompt.
##
## Gamepad buttons use Xbox-style names (A, B, X, Y): the common layout and SDL's own naming. Other
## controller families see the same names until glyph icons arrive.

enum Device { KEYBOARD, JOYPAD }

## A stick or trigger must pass this before it counts as using the gamepad, so a resting stick's noise
## never flips the prompt.
const STICK_DEAD_ZONE := 0.5
## Mouse movement shorter than this (pixels) is sensor noise, not use.
const MOUSE_MOTION_MIN := 2.0

const JOY_BUTTON_NAMES: PackedStringArray = [
	"A", "B", "X", "Y", "Back", "Guide", "Start", "LS", "RS", "LB", "RB",
	"Up", "Down", "Left", "Right",
]
## Short labels for keys whose engine names are long, so hints fit their fixed boxes (M6 menus).
const SHORT_KEY_NAMES: Dictionary[Key, String] = {KEY_ESCAPE: "Esc", KEY_BACKSPACE: "Bksp"}
const JOY_AXIS_NAMES: PackedStringArray = ["LS", "LS", "RS", "RS", "LT", "RT"]
## An action token in authored text (M13 plan H10, D9): an input action's name in braces, `{feed}`.
const ACTION_TOKEN := "\\{([a-z0-9_]+)\\}"

## Tokens already reported as unknown (one warning each per session).
static var _reported_tokens: Dictionary[String, bool] = {}


## The device `event` shows the player is using, or `current` when the event says nothing (releases,
## small stick or mouse movement, other event types).
static func device_for_event(event: InputEvent, current: Device) -> Device:
	if event is InputEventKey or event is InputEventMouseButton:
		return Device.KEYBOARD if event.is_pressed() else current
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		return Device.KEYBOARD if motion.relative.length() >= MOUSE_MOTION_MIN else current
	if event is InputEventJoypadButton:
		return Device.JOYPAD if event.is_pressed() else current
	if event is InputEventJoypadMotion:
		var axis := event as InputEventJoypadMotion
		return Device.JOYPAD if absf(axis.axis_value) >= STICK_DEAD_ZONE else current
	return current


## "[E]" or "(A)" for `action` on `device`; "" when the action or a binding for that device doesn't exist.
static func binding_text(action: StringName, device: Device) -> String:
	if not InputMap.has_action(action):
		return ""
	for event: InputEvent in InputMap.action_get_events(action):
		var name: String = _event_name(event, device)
		if not name.is_empty():
			return ("(%s)" if device == Device.JOYPAD else "[%s]") % name
	return ""


## `text` with every action token (`{interact}`, `{attack}`, `{feed}`: any input action's name in braces, as in the
## InputMap) replaced by that action's binding on `device`, "[F]" or "(A)" as `binding_text` writes it (M13 plan
## H10, D9). A token naming no action, or an action with no binding for `device`, stays as written, with one
## warning per token.
static func fill_action_tokens(text: String, device: Device) -> String:
	if not text.contains("{"):
		return text
	var filled := ""
	var from := 0
	for found: RegExMatch in RegEx.create_from_string(ACTION_TOKEN).search_all(text):
		filled += text.substr(from, found.get_start() - from)
		var binding := binding_text(StringName(found.get_string(1)), device)
		if binding.is_empty():
			binding = found.get_string()
			if not _reported_tokens.has(binding):
				_reported_tokens[binding] = true
				push_warning("InputGlyphs: %s in \"%s\" names no input action with a binding; left as written."
						% [binding, text])
		filled += binding
		from = found.get_end()
	return filled + text.substr(from)


## "[E] Inspect", or the verb alone while the action has no binding for `device`.
static func prompt_text(action: StringName, device: Device, verb: String) -> String:
	var binding: String = binding_text(action, device)
	return verb if binding.is_empty() else "%s %s" % [binding, verb]


static func _event_name(event: InputEvent, device: Device) -> String:
	if device == Device.KEYBOARD:
		if event is InputEventKey:
			return _key_name(event as InputEventKey)
		if event is InputEventMouseButton:
			return "Mouse %d" % (event as InputEventMouseButton).button_index
		return ""
	if event is InputEventJoypadButton:
		var button: int = (event as InputEventJoypadButton).button_index
		return JOY_BUTTON_NAMES[button] if button >= 0 and button < JOY_BUTTON_NAMES.size() else str(button)
	if event is InputEventJoypadMotion:
		var axis: int = (event as InputEventJoypadMotion).axis
		return JOY_AXIS_NAMES[axis] if axis >= 0 and axis < JOY_AXIS_NAMES.size() else str(axis)
	return ""


## The key's name on the player's keyboard layout. Physical bindings are translated through the layout,
## so an AZERTY player sees the letter printed on the key. The headless server has no layout (it reports an
## error, and no DisplayServer feature flag says so), so there the US name of the physical key is used.
static func _key_name(key: InputEventKey) -> String:
	var code: Key = key.keycode
	if key.physical_keycode != KEY_NONE:
		code = key.physical_keycode
		if DisplayServer.get_name() != "headless":
			var mapped: Key = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			code = mapped if mapped != KEY_NONE else key.physical_keycode
	if code == KEY_NONE:
		code = key.key_label
	return SHORT_KEY_NAMES.get(code, OS.get_keycode_string(code))
