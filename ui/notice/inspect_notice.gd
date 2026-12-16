class_name InspectNotice
extends Panel
## The inspect notice (M4 plan D12): shows an Inspectable's `lines`, one entry per page, in a fixed-size
## panel. `interact` turns the page; after the last page it closes and sends `EventBus.inspect_closed`.
## Self-contained: it opens on `EventBus.inspect_requested`. Not a dialogue box (dialogue is M5).
## M13 (plan H10, D9): a line's action tokens (`{feed}`: an input action's name in braces) show the key or button
## for the last-used device (InputGlyphs.fill_action_tokens), and change with it.

const ACTION := &"interact"

var _lines: PackedStringArray = []
var _page: int = -1
## The frame the notice opened in. The press that opened it arrives in the same frame and is ignored.
var _opened_frame: int = -1
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD

@onready var _text: Label = $Text
@onready var _hint: Label = $Hint


func _ready() -> void:
	PixelUi.style_role(_text, PixelUi.Role.BODY)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	visible = false
	EventBus.inspect_requested.connect(open)


func _input(event: InputEvent) -> void:
	var device: InputGlyphs.Device = InputGlyphs.device_for_event(event, _device)
	if device != _device:
		_device = device
		if is_open():
			_show_page()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or not InputMap.has_action(ACTION):
		return
	if event.is_echo() or not event.is_action_pressed(ACTION):
		return
	get_viewport().set_input_as_handled()
	if Engine.get_process_frames() == _opened_frame:
		return
	advance()


## Opens on the first page of `lines`. Empty `lines` close at once, so the player is never left blocked.
func open(lines: PackedStringArray) -> void:
	if lines.is_empty():
		_close.call_deferred()
		return
	_lines = lines.duplicate()
	_page = 0
	_opened_frame = Engine.get_process_frames()
	visible = true
	_show_page()


## Shows the next page, or closes after the last.
func advance() -> void:
	if not is_open():
		return
	_page += 1
	if _page >= _lines.size():
		_close()
	else:
		_show_page()


func is_open() -> bool:
	return _page >= 0


## The current page index, or -1 while closed.
func get_page() -> int:
	return _page


func get_text() -> String:
	return _text.text


func get_hint() -> String:
	return _hint.text


func _show_page() -> void:
	_text.text = InputGlyphs.fill_action_tokens(_lines[_page], _device)
	var word: String = tr("Next") if _page < _lines.size() - 1 else tr("Close")
	_hint.text = InputGlyphs.prompt_text(ACTION, _device, word)


func _close() -> void:
	_lines = []
	_page = -1
	visible = false
	_text.text = ""
	_hint.text = ""
	EventBus.inspect_closed.emit()
