class_name InteractionPrompt
extends Panel
## The interaction prompt (M4 plan D10): "[E] Inspect" or "(A) Inspect" for the player's current target.
## Self-contained: it listens to `EventBus.interaction_prompt_changed` (an empty verb hides it) and follows
## the last-used input device. The panel never changes size; long text is cut with an ellipsis. Since M14 addendum 2
## (F3) it is the Interactive role on a borderless card: the one candle-coloured thing on screen says "you can act".

const ACTION := &"interact"

var _verb: String = ""
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD

@onready var _label: Label = $Label


func _ready() -> void:
	add_theme_stylebox_override(&"panel", PixelUi.card_style())
	PixelUi.style_role(_label, PixelUi.Role.INTERACTIVE)
	EventBus.interaction_prompt_changed.connect(show_verb)
	_refresh()


func _input(event: InputEvent) -> void:
	var device: InputGlyphs.Device = InputGlyphs.device_for_event(event, _device)
	if device != _device:
		_device = device
		_refresh()


## Shows the prompt for `verb`, or hides it when `verb` is empty.
func show_verb(verb: String) -> void:
	_verb = verb
	_refresh()


## The text on the panel, for tests and tools.
func get_text() -> String:
	return _label.text


func get_device() -> InputGlyphs.Device:
	return _device


func _refresh() -> void:
	visible = not _verb.is_empty()
	_label.text = InputGlyphs.prompt_text(ACTION, _device, tr(_verb)) if visible else ""
