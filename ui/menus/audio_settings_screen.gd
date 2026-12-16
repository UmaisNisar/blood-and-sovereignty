class_name AudioSettingsScreen
extends Control
## The settings (M12 plan G5; titled "Settings" since M14, still the AudioSettingsScreen with menu id `audio`), opened
## from the pause menu's "Settings" entry. A fixed 240×160 box, centred, in the M6 menu style. Seven rows: Master,
## Music, Ambience, Effects (the SFX bus), each a ten-step bar and its percentage, then three switches ("On" or
## "Off"): Text sounds (M14 E9: the dialogue's typing tick, on by default), Mute and Hints (M14 E4: the guidance's
## hint cards, on by default; `[guide] hints` in the same per-machine file, MachineSettings, read when it opens and
## written on close only when it changed; the GuidanceDirector reads the file each time it offers a hint, and no
## hint is offered while this screen pauses the game, so the change counts at once).
## - Up and down choose a row (no wrap). Left and right step the chosen volume by 10%, clamped to 0–100%,
##   or flip a switch; `interact` on a switch flips it too.
## - Every change applies at once (`Audio.set_volume`, `set_text_sounds`, `set_muted`). The settings are written
##   (`Audio.save_settings`) when the screen is closed (Back, or the pause menu closing) and only if a volume
##   or a switch differs from when it opened. Never when it is freed or leaves the tree, never unopened.
## - `cancel` or `pause` closes it (`closed`), and the pause menu takes over again.
## Input as the M6 menus (MenuInput): one step per press or stick push, left and right included; the press
## that opened it is ignored. Runs while the tree is paused. Nothing in it moves or resizes: the bars are
## fixed tracks whose fill changes length in whole pixels, the words fixed-width labels.
##
## Testing seam: `audio` is the `Audio` autoload unless a test sets a Node with the same methods.

## Sent after the screen closed.
signal closed

const MENU_ID := &"audio"
const MUTE := &"mute"
const TEXT_SOUNDS := &"text_sounds"
const HINTS := &"hints"
## The rows, top to bottom: the four buses (AudioIds.BUSES), then the three switches.
const ROWS: Array[StringName] = [AudioIds.MASTER, AudioIds.MUSIC, AudioIds.AMBIENCE, AudioIds.SFX, TEXT_SOUNDS, MUTE,
		HINTS]
## The switch rows: the Audio getter and setter of each (Hints is kept here, in `_hints_on`, not on Audio).
const SWITCHES: Dictionary[StringName, Array] = {TEXT_SOUNDS: [&"text_sounds_enabled", &"set_text_sounds"],
		MUTE: [&"is_muted", &"set_muted"], HINTS: []}
const ROW_WORDS: Dictionary[StringName, String] = {AudioIds.MASTER: "Master", AudioIds.MUSIC: "Music",
		AudioIds.AMBIENCE: "Ambience", AudioIds.SFX: "Effects", TEXT_SOUNDS: "Text sounds", MUTE: "Mute",
		HINTS: "Hints"}
## Where the Hints switch lives in the settings file (GuidanceDirector.SETTINGS_SECTION, HINTS_KEY).
const HINTS_SECTION := "guide"
const HINTS_KEY := "hints"
const LEFT := &"move_left"
const RIGHT := &"move_right"
## Ten steps of 10%.
const STEPS := 10
const ROWS_TOP := 26
const NAME_WIDTH := 72
## The bar: an 82×7 Night 1 track, a fill 8 px per step and 5 px tall (the HUD's bars).
const TRACK_RECT := Rect2(92, 5, 82, 7)
const STEP_WIDTH := 8
const VALUE_LEFT := 180
const NIGHT_1 := Color("#0B0E1A")

## Injected by tests. Unset: the `Audio` autoload.
var audio: Node = null
var ui_sounds := UiSounds.new(Callable(self, &"_ui_cursor"))

var _keys := MenuInput.new()
var _open: bool = false
var _opened_frame: int = -1
var _selected: int = 0
## The volumes and Mute as they were when it opened; `close` saves only when they differ now.
var _opened_with: Array = []
## The Hints switch as shown, and as it was when the screen opened.
var _hints_on: bool = true
var _hints_opened: bool = true
## Whether `move_left` and `move_right` are held, so one stick push steps once (MenuInput does up and down).
var _held_sides: Dictionary[StringName, bool] = {LEFT: false, RIGHT: false}
var _cursors: Array[Label] = []
var _names: Array[Label] = []
var _values: Array[Label] = []
var _tracks: Array[ColorRect] = []
var _fills: Array[ColorRect] = []

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	for i: int in ROWS.size():
		var y: float = ROWS_TOP + i * MenuStyle.ROW_PITCH
		_cursors.append(MenuStyle.label(_box, "Cursor%d" % i,
				Rect2(8, y, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		# A switch has no bar, so its words may use the bar's width ("Text sounds").
		var name_width: float = NAME_WIDTH if not SWITCHES.has(ROWS[i]) else VALUE_LEFT - 8 - 8 - MenuStyle.CURSOR_WIDTH
		_names.append(MenuStyle.label(_box, "Name%d" % i,
				Rect2(8 + MenuStyle.CURSOR_WIDTH, y, name_width, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1))
		_values.append(MenuStyle.label(_box, "Value%d" % i, Rect2(VALUE_LEFT, y, _box.size.x - 8 - VALUE_LEFT,
				MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_RIGHT))
		var track := _rect("Track%d" % i, Rect2(TRACK_RECT.position + Vector2(0, y), TRACK_RECT.size), NIGHT_1)
		track.visible = not SWITCHES.has(ROWS[i])
		_tracks.append(track)
		_fills.append(_rect("Fill%d" % i, Rect2(TRACK_RECT.position + Vector2(1, y + 1),
				Vector2(0, TRACK_RECT.size.y - 2)), PixelUi.BONE_2))
		_fills[i].visible = track.visible
	visible = false


## Freed while open: close properly, so `menu_closed` is sent once, but write nothing: settings are saved
## only by a real close.
func _exit_tree() -> void:
	if _open:
		_close(false)


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_refresh_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	for side: StringName in [LEFT, RIGHT]:
		if InputMap.has_action(side) and event.is_action_released(side):
			_held_sides[side] = false
	var action: StringName = _keys.pressed_action(event)
	var repeated: bool = false
	if action.is_empty():
		for side: StringName in [LEFT, RIGHT]:
			if InputMap.has_action(side) and event.is_action_pressed(side, true):
				action = side
				repeated = event.is_echo() or _held_sides[side]
				_held_sides[side] = true
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if repeated or _keys.is_repeat(event, action) or Engine.get_process_frames() == _opened_frame:
		return
	if action == MenuInput.ACCEPT and not SWITCHES.has(ROWS[_selected]):
		return  # Interact does nothing on a volume row, so no confirm sound either (M12 review).
	ui_sounds.run(action, _on_action)


## Opens on Master. Ignored while already open.
func open() -> void:
	if _open:
		return
	_open = true
	_opened_frame = Engine.get_process_frames()
	_keys.reset()
	for side: StringName in [LEFT, RIGHT]:
		_held_sides[side] = InputMap.has_action(side) and Input.is_action_pressed(side)
	_selected = 0
	_opened_with = _settings_now()
	_hints_on = bool(MachineSettings.read(_settings_path(), HINTS_SECTION, HINTS_KEY, true))
	_hints_opened = _hints_on
	_connect_audio(true)
	_refresh()
	visible = true
	ui_sounds.opened()
	EventBus.menu_opened.emit(MENU_ID)


## Closes, writing the settings if anything changed since it opened, and sends `menu_closed`, then `closed`.
## Ignored while closed.
func close() -> void:
	_close(true)


## True while a volume or a switch differs from when it opened (what `close` would save).
func has_changes() -> bool:
	return _open and (_settings_now() != _opened_with or _hints_on != _hints_opened)


## Whether the Hints switch shows on.
func hints_on() -> bool:
	return _hints_on


func _close(save: bool) -> void:
	if not _open:
		return
	var changed: bool = _open and _settings_now() != _opened_with
	var hints_changed: bool = _hints_on != _hints_opened
	_open = false
	visible = false
	_connect_audio(false)
	var target: Node = _audio()
	if save and changed and target != null:
		target.call(&"save_settings")
	if save and hints_changed:
		MachineSettings.write(_settings_path(), HINTS_SECTION, HINTS_KEY, _hints_on)
	EventBus.menu_closed.emit(MENU_ID)
	closed.emit()


## [each bus's volume, each switch], read from Audio; empty without one.
func _settings_now() -> Array:
	var target: Node = _audio()
	if target == null:
		return []
	var now: Array = []
	for bus: StringName in AudioIds.BUSES:
		now.append(float(target.call(&"get_volume", bus)))
	for row: StringName in SWITCHES:
		if row != HINTS:
			now.append(_switch_on(target, row))
	return now


func is_open() -> bool:
	return _open


func get_selected() -> int:
	return _selected


## The rows' words, top to bottom.
func get_row_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _names:
		texts.append(label.text)
	return texts


## The rows' values as shown: "70%" for a volume, "On" or "Off" for a switch.
func get_value_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _values:
		texts.append(label.text)
	return texts


## The fill's width of row `index`'s bar, in pixels (8 per step).
func get_fill_width(index: int) -> float:
	return _fills[index].size.x


func get_hint() -> String:
	return _hint.text


## Steps row `index`'s volume by `steps` tenths, clamped to 0–100%; on a switch, any step flips it.
## Applies at once; a step that changes nothing calls nothing.
func step(index: int, steps: int) -> void:
	var target: Node = _audio()
	if target == null or steps == 0:
		return
	var row: StringName = ROWS[index]
	if row == HINTS:
		_hints_on = not _hints_on
	elif SWITCHES.has(row):
		var setter: StringName = SWITCHES[row][1]
		if target.has_method(setter):
			target.call(setter, not _switch_on(target, row))
	else:
		var now: int = volume_steps(float(target.call(&"get_volume", row)))
		var next: int = clampi(now + steps, 0, STEPS)
		if next == now:
			return
		target.call(&"set_volume", row, next / float(STEPS))
	_refresh()


## A 0.0–1.0 volume as whole tenths, rounded (floor(v + 0.5), as everywhere in the project).
static func volume_steps(volume: float) -> int:
	return clampi(floori(clampf(volume, 0.0, 1.0) * STEPS + 0.5), 0, STEPS)


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_selected = clampi(_selected + (-1 if action == MenuInput.UP else 1), 0, ROWS.size() - 1)
			_refresh()
		LEFT, RIGHT:
			step(_selected, -1 if action == LEFT else 1)
		MenuInput.ACCEPT:
			if SWITCHES.has(ROWS[_selected]):
				step(_selected, 1)
		MenuInput.BACK:
			close()


## What a move compares: the row and every value, so a step that changed nothing stays silent.
func _ui_cursor() -> Variant:
	return [_selected, get_value_texts()]


func _refresh() -> void:
	_title.text = tr("Settings")
	var target: Node = _audio()
	for i: int in ROWS.size():
		var row: StringName = ROWS[i]
		_names[i].text = tr(ROW_WORDS[row])
		MenuStyle.mark(_cursors[i], _names[i], i == _selected)
		if SWITCHES.has(row):
			_values[i].text = tr("On") if target != null and _switch_on(target, row) else tr("Off")
		else:
			var steps: int = volume_steps(float(target.call(&"get_volume", row))) if target != null else STEPS
			_values[i].text = "%d%%" % (steps * 10)
			_fills[i].size.x = steps * STEP_WIDTH
	_refresh_hint()


func _refresh_hint() -> void:
	var sides := PackedStringArray()
	for side: StringName in [LEFT, RIGHT]:
		var binding: String = InputGlyphs.binding_text(side, _keys.device)
		if not binding.is_empty() and not binding in sides:  # a stick is one glyph for both sides: "(LS)"
			sides.append(binding)
	sides.append(tr("Change"))
	_hint.text = "%s  %s" % [" ".join(sides), InputGlyphs.prompt_text(MenuInput.CANCEL, _keys.device, tr("Back"))]


func _rect(node_name: String, rect: Rect2, color: Color) -> ColorRect:
	var made := ColorRect.new()
	made.name = node_name
	made.color = color
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(made)
	made.position = rect.position
	made.size = rect.size
	return made


func _connect_audio(on: bool) -> void:
	var target: Node = _audio()
	if target == null or not target.has_signal(&"settings_changed"):
		return
	var source := Signal(target, &"settings_changed")
	if on and not source.is_connected(_refresh):
		source.connect(_refresh)
	elif not on and source.is_connected(_refresh):
		source.disconnect(_refresh)


## A switch's state on `target`; a stand-in without the getter shows the default (Text sounds on, Mute off).
func _switch_on(target: Node, row: StringName) -> bool:
	if row == HINTS:
		return _hints_on
	var getter: StringName = SWITCHES[row][0]
	return bool(target.call(getter)) if target.has_method(getter) else row != MUTE


## The per-machine settings file: Audio's `settings_path` (empty, so nothing is read or written, for a stand-in
## without one).
func _settings_path() -> String:
	var target: Node = _audio()
	var path: Variant = target.get(&"settings_path") if target != null else null
	return String(path) if path is String else ""


func _audio() -> Node:
	return audio if audio != null else get_node_or_null(^"/root/Audio")
