class_name DialogueBox
extends Control
## The dialogue box (Art Bible §9; M5 plan D9–D12). Opens itself on `EventBus.npc_talk_requested`, runs a
## DialogueSession, and sends `dialogue_started` and `dialogue_ended`. Fixed size; never resizes.
##
## Layout (608×113 at the bottom of the 640×360 view, 16 px margin): a 96 px body with a 64×64 portrait
## slot on the left and six 15 px text rows on the right, plus the speaker's name tab and the key hint tab
## above it. A speaker with no portrait (the quay contact) has no empty frame: the slot hides and the rows start
## at the body's left margin instead, decided when the step opens (M14 addendum 2). Since addendum 2 (F3) the box
## is one borderless shape, its text by role: the name Primary, the line Body, the responses Secondary (the
## selected one Primary, with an Interactive cursor), the key hint Secondary. The line sits above its responses: a step with `n` responses gives the line `6 - n` rows
## (two at most four responses: about 170 characters), decided when the step opens, so nothing reflows
## while it types. Responses appear in the rows under the line once the line is complete.
##
## Selection does not wrap: pressing past the first or last response stays put, so a double press never
## lands on the opposite end of a list whose choices can't be undone. It moves one step per press: only
## when `move_up` or `move_down` goes from released to pressed. One push of the stick sends many motion
## events past the dead zone, and a held key sends echoes; neither moves it again until it is released.
## The selected response is marked by a cursor glyph (a shape, not colour alone); nothing shows a
## response's approach (GDD §8A.2).
##
## UI sounds (M12, UiSounds): a move when the selected response changes, a confirm when one is chosen.
## While a line types, a soft tick (M14 E9, TypingTicks: letters and digits only, one per few characters, rate
## limited; the "Text sounds" setting can turn it off); it stops when the line completes or is skipped. Nothing on
## skipping the typewriter or on advancing a line.

const ACTION := &"interact"
const UP := &"move_up"
const DOWN := &"move_down"
## GDD §8A.2 offers two to four approaches; more is a content error (the first four are shown).
const MAX_RESPONSES := 4
const ROWS := 6
## Row pitch: the 17 px font line with `line_spacing` -2. Response labels keep the full font height.
const ROW_HEIGHT := 15
const ROW_LABEL_HEIGHT := 17
const LINE_SPACING := -2
const CURSOR := ">"
const CURSOR_WIDTH := 10
## The empty portrait slot's fill (palette Night 1). Kept here, not in PixelUi, until another UI needs it.
const NIGHT_1 := Color("#0B0E1A")
## The rows' left edge in the body, the same with a portrait and without one (M14 review: the text never jumps
## between speakers; without a portrait only the frame is hidden).
const TEXT_LEFT := 91
const TEXT_RIGHT := 598

## Typewriter speed (M5 plan D11). `interact` finishes the line, then advances. 0 or less shows it at once.
@export var characters_per_second: float = 40.0

## Makes the session for each conversation; tests supply a fake. Must return a DialogueSession. Unset
## means `DialogueSession.new()`.
var session_factory: Callable = Callable()
var ui_sounds := UiSounds.new()
var typing_ticks := TypingTicks.new()

var _session: DialogueSession = null
var _character_id: StringName = &""
var _step: DialogueStep = null
var _open: bool = false
## True while a session call is pending; input waits for it.
var _busy: bool = false
## Bumped on every open, session call and close, so a session call that returns after the box closed or
## reopened is dropped.
var _generation: int = 0
## The frame the box opened in. The press that opened it arrives in the same frame and is ignored.
var _opened_frame: int = -1
var _typed: float = 0.0
## The current line's typing time, for TypingTicks' spacing.
var _typing_ms: float = 0.0
var _line_complete: bool = false
var _selected: int = 0
## Whether `move_up` and `move_down` are held, from their press and release events (any device).
var _held: Dictionary[StringName, bool] = {UP: false, DOWN: false}
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD
var _cursors: Array[Label] = []
var _responses: Array[Label] = []

@onready var _name_tab: Panel = $NameTab
@onready var _name: Label = $NameTab/Name
@onready var _hint: Label = $HintTab/Hint
@onready var _portrait_frame: Panel = $Body/PortraitFrame
@onready var _portrait: TextureRect = $Body/PortraitFrame/Portrait
@onready var _line: Label = $Body/Line


func _ready() -> void:
	PixelUi.style_role(_name, PixelUi.Role.PRIMARY)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	PixelUi.style_role(_line, PixelUi.Role.BODY)
	_line.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	_line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	var body := $Body as Control
	for i: int in MAX_RESPONSES:
		_cursors.append(_row_label(body, "Cursor%d" % i, _line.position.x, CURSOR_WIDTH))
		_responses.append(_row_label(body, "Response%d" % i, _line.position.x + CURSOR_WIDTH,
				_line.size.x - CURSOR_WIDTH))
	visible = false
	set_process(false)
	EventBus.npc_talk_requested.connect(open)


func _process(delta: float) -> void:
	var shown_before: int = maxi(_line.visible_characters, 0)
	_typed += delta * characters_per_second
	_typing_ms += delta * 1000.0
	if _typed >= _line.get_total_character_count():
		_complete_line()
	else:
		_line.visible_characters = int(_typed)
		typing_ticks.reveal(_line.text, shown_before, _line.visible_characters, _typing_ms)


func _input(event: InputEvent) -> void:
	var device: InputGlyphs.Device = InputGlyphs.device_for_event(event, _device)
	if device != _device:
		_device = device
		if _step != null:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	for direction: StringName in [UP, DOWN]:
		if InputMap.has_action(direction) and event.is_action_released(direction):
			_held[direction] = false
	var action: StringName = _action_of(event)
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	var repeated: bool = event.is_echo()
	if action != ACTION:
		repeated = repeated or _held[action]
		_held[action] = true
	if repeated or _busy or _step == null or Engine.get_process_frames() == _opened_frame:
		return
	if action == ACTION:
		if _line_complete and not _step.responses.is_empty():
			ui_sounds.confirmed()
		_interact()
	elif _line_complete and not _step.responses.is_empty():
		var last: int = mini(_step.responses.size(), MAX_RESPONSES) - 1
		var before: int = _selected
		_selected = clampi(_selected + (-1 if action == UP else 1), 0, last)
		if _selected != before:
			ui_sounds.moved()
		_refresh()


## Opens a conversation with `character_id` (EventBus.npc_talk_requested). Ignored while already open.
func open(character_id: StringName, dialogue: Resource, start: String) -> void:
	if _open:
		return
	var session: DialogueSession = session_factory.call() if session_factory.is_valid() else DialogueSession.new()
	if session == null:
		push_error("DialogueBox: session_factory returned no DialogueSession")
		return
	_session = session
	_open = true
	# A direction already held when the box opens (still walking) waits for its release.
	for direction: StringName in [UP, DOWN]:
		_held[direction] = InputMap.has_action(direction) and Input.is_action_pressed(direction)
	_character_id = character_id
	_opened_frame = Engine.get_process_frames()
	EventBus.dialogue_started.emit(character_id)
	var generation: int = _begin_call()
	var step: DialogueStep = await session.start(dialogue, start, character_id)
	if generation == _generation:
		_show_step(step)


func is_open() -> bool:
	return _open


## True once the current line is fully shown (and its responses with it).
func is_line_complete() -> bool:
	return _line_complete


func get_speaker_name() -> String:
	return _name.text


func get_text() -> String:
	return _line.text


func get_hint() -> String:
	return _hint.text


## The responses' texts as listed, shown or not yet.
func get_response_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _responses:
		if not label.text.is_empty():
			texts.append(label.text)
	return texts


## The index of the selected response.
func get_selected() -> int:
	return _selected


## One response row's label in `body`. Sized after it enters the tree: before that its minimum height
## comes from the default font, and a size clamped to it would stick.
func _row_label(body: Control, node_name: String, x: float, width: float) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.visible = false
	PixelUi.style_role(label, PixelUi.Role.SECONDARY)
	body.add_child(label)
	label.position = Vector2(x, 0.0)
	label.size = Vector2(width, ROW_LABEL_HEIGHT)
	return label


func _action_of(event: InputEvent) -> StringName:
	for action: StringName in [ACTION, UP, DOWN]:
		if InputMap.has_action(action) and event.is_action_pressed(action, true):
			return action
	return &""


func _interact() -> void:
	if not _line_complete:
		_complete_line()
		return
	var session: DialogueSession = _session
	var generation: int = _begin_call()
	var step: DialogueStep
	if _step.responses.is_empty():
		step = await session.advance()
	else:
		step = await session.choose(_selected)
	if generation == _generation:
		_show_step(step)


func _begin_call() -> int:
	_busy = true
	_generation += 1
	return _generation


## Shows `step`, or closes on an end step. A null step also closes, so the player is never left blocked.
func _show_step(step: DialogueStep) -> void:
	_busy = false
	if step == null or step.is_end:
		_close()
		return
	_step = step
	_selected = 0
	_name.text = step.speaker_name
	_name_tab.visible = not step.speaker_name.is_empty()
	_portrait.texture = step.portrait
	_place_rows(step.portrait != null)
	var count: int = mini(step.responses.size(), MAX_RESPONSES)
	if step.responses.size() > MAX_RESPONSES:
		push_error("DialogueBox: %d responses; only the first %d are shown" % [step.responses.size(), MAX_RESPONSES])
	_line.max_lines_visible = ROWS - count
	_line.text = step.text
	_line.visible_characters = 0
	var first_row: int = 0 if step.text.is_empty() else mini(_line.get_line_count(), ROWS - count)
	for i: int in MAX_RESPONSES:
		var y: float = (first_row + i) * ROW_HEIGHT
		_cursors[i].position.y = y
		_responses[i].position.y = y
		_responses[i].text = step.responses[i].text if i < count else ""
	_typed = 0.0
	_typing_ms = 0.0
	_line_complete = false
	visible = true
	if characters_per_second <= 0.0 or _line.get_total_character_count() == 0:
		_complete_line()
	else:
		typing_ticks.start()
		set_process(true)
		_refresh()


## Shows the portrait slot or not. The line and the responses always start right of it (TEXT_LEFT).
func _place_rows(has_portrait: bool) -> void:
	_portrait_frame.visible = has_portrait
	var left: float = TEXT_LEFT
	_line.position.x = left
	_line.size.x = TEXT_RIGHT - left
	for i: int in MAX_RESPONSES:
		_cursors[i].position.x = left
		_responses[i].position.x = left + CURSOR_WIDTH
		_responses[i].size.x = TEXT_RIGHT - left - CURSOR_WIDTH


## Whether the portrait slot shows (false for a speaker with no portrait).
func is_portrait_shown() -> bool:
	return _portrait_frame.visible


func _complete_line() -> void:
	typing_ticks.stop()
	set_process(false)
	_line.visible_characters = -1
	_line_complete = true
	_refresh()


func _refresh() -> void:
	var count: int = mini(_step.responses.size(), MAX_RESPONSES)
	for i: int in MAX_RESPONSES:
		var shown: bool = _line_complete and i < count
		var selected: bool = i == _selected
		_cursors[i].visible = shown
		_cursors[i].text = CURSOR if selected else ""
		_cursors[i].add_theme_color_override(&"font_color", PixelUi.role_color(PixelUi.Role.INTERACTIVE))
		_responses[i].visible = shown
		_responses[i].add_theme_color_override(&"font_color",
				PixelUi.role_color(PixelUi.Role.PRIMARY if selected else PixelUi.Role.SECONDARY))
	var word: String = tr("Choose") if _line_complete and count > 0 else tr("Next")
	_hint.text = InputGlyphs.prompt_text(ACTION, _device, word)


func _close() -> void:
	var character_id: StringName = _character_id
	_open = false
	_busy = false
	_generation += 1
	_session = null
	_step = null
	_character_id = &""
	_line_complete = false
	typing_ticks.stop()
	set_process(false)
	visible = false
	_name.text = ""
	_line.text = ""
	_hint.text = ""
	_portrait.texture = null
	for label: Label in _responses:
		label.text = ""
	EventBus.dialogue_ended.emit(character_id)
