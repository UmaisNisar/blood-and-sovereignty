class_name SlotMenu
extends Control
## What the load and save menus share (M6 plan D7): a fixed-size panel of save-slot rows (SlotRow), a title,
## a message line and the key hint, in the style of the M5 dialogue box. Subclasses name the menu and its
## slots, and decide what choosing a row does.
##
## It sends `EventBus.menu_opened(id)` on open and `menu_closed(id)` on close, once each. While open it
## consumes every press of a menu action, ignores the press that opened it (same frame), and moves one
## row per press (MenuInput). Selection does not wrap. Runs while the tree is paused.
##
## Testing seam: `save_manager` is the SaveManager it reads and calls, the autoload unless a test sets
## another Node with the same methods (`get_summary`, `load_slot`, `save_checkpoint`, `is_busy`).

## Sent after the menu closed. `loaded` is true when it closed because a load started.
signal closed(loaded: bool)

const ROWS_TOP := 26
const ROW_GAP := 2

## The SaveManager to use; null means the autoload.
var save_manager: Node = null
## Where place names come from; null means SceneRouter's registry (or the one at its REGISTRY_PATH).
var registry: LocationRegistry = null
## Minutes to add to the UTC save time for the local date.
var utc_offset_minutes: int = SlotRow.system_utc_offset_minutes()
## UI sounds (M12): move, confirm, back, open.
var ui_sounds := UiSounds.new(Callable(self, &"_ui_cursor"))

var _keys := MenuInput.new()
var _open: bool = false
## The frame the menu opened in. The press that opened it arrives in the same frame and is ignored.
var _opened_frame: int = -1
var _selected: int = 0
var _rows: Array[SlotRow] = []
var _summaries: Array[SaveSlotSummary] = []

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _message: Label = $Box/Message
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_message, PixelUi.Role.BODY)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	for i: int in _slots().size():
		var row := SlotRow.new()
		row.name = "Row%d" % i
		_box.add_child(row)
		row.position = Vector2(8, ROWS_TOP + i * (SlotRow.SIZE.y + ROW_GAP))
		_rows.append(row)
	visible = false


## Freed while open (a new Main, a test): close properly, so `menu_closed` is still sent once and the
## player's `menu_<id>` block is released. These menus never leave the tree paused (the load menu only
## unpauses around `load_slot` and restores it in the same call).
func _exit_tree() -> void:
	if _open:
		close()


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_refresh_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var action: StringName = _keys.pressed_action(event)
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _keys.is_repeat(event, action) or Engine.get_process_frames() == _opened_frame:
		return
	ui_sounds.run(action, _on_action)


## Opens on the first row. Ignored while already open.
func open() -> void:
	if _open:
		return
	_open = true
	_opened_frame = Engine.get_process_frames()
	_keys.reset()
	_selected = 0
	_title.text = _title_text()
	_message.text = ""
	refresh_rows()
	_refresh_hint()
	visible = true
	ui_sounds.opened()
	EventBus.menu_opened.emit(_menu_id())


## Closes and sends `menu_closed`, then `closed`. Ignored while closed.
func close(loaded: bool = false) -> void:
	if not _open:
		return
	_open = false
	visible = false
	_message.text = ""
	_on_closing()
	EventBus.menu_closed.emit(_menu_id())
	closed.emit(loaded)


## Reads every slot's summary again and redraws the rows.
func refresh_rows() -> void:
	_summaries.clear()
	var slots: Array[int] = _slots()
	var saves: Node = _saves()
	for i: int in slots.size():
		var summary: SaveSlotSummary = null
		if saves != null:
			summary = saves.call(&"get_summary", slots[i]) as SaveSlotSummary
		if summary == null:
			summary = SaveSlotSummary.new()
			summary.slot = slots[i]
			summary.status = SaveSlotSummary.Status.DAMAGED
		_summaries.append(summary)
		_rows[i].show_summary(slot_name(slots[i]), summary, _place_name(summary.location_id), utc_offset_minutes)
		_rows[i].set_selected(i == _selected)


func is_open() -> bool:
	return _open


func get_selected() -> int:
	return _selected


func get_row(index: int) -> SlotRow:
	return _rows[index]


func get_message() -> String:
	return _message.text


func get_hint() -> String:
	return _hint.text


## "Autosave" or "Slot 2".
func slot_name(slot: int) -> String:
	return tr("Autosave") if slot == SaveManager.AUTOSAVE_SLOT else tr("Slot %d") % slot


## A SaveManager error in words, for the message line. The meanings are SaveManager's (its header lists
## them); an error it doesn't list gets the generic text with the number, for a bug report.
func error_text(error: Error, saving: bool) -> String:
	match error:
		ERR_BUSY:
			return tr("The game is busy. Try again in a moment.")
		ERR_FILE_NOT_FOUND:
			return tr("There is no save in this slot.")
		ERR_FILE_CORRUPT:
			return tr("The save is damaged.")
		ERR_INVALID_DATA:
			return tr("This save can't be used by this version of the game.")
		ERR_CANT_RESOLVE:
			return tr("The saved place couldn't be reached.")
		ERR_FILE_CANT_WRITE, ERR_FILE_CANT_OPEN, ERR_FILE_CANT_READ, ERR_CANT_CREATE, ERR_FILE_NO_PERMISSION:
			return tr("The save file can't be written.") if saving else tr("The save file can't be read.")
		ERR_INVALID_PARAMETER:
			if saving:
				return tr("This place can't be saved.")
		ERR_UNAVAILABLE:
			# SaveManager: a save made by a newer version. Also the menus' own answer with no SaveManager.
			return tr("Not available right now.") if saving else tr("It was made by a newer version of the game.")
	return tr("Something went wrong (error %d).") % error


# --- For subclasses -----------------------------------------------------------------------------------

func _menu_id() -> StringName:
	return &""


func _slots() -> Array[int]:
	return []


func _title_text() -> String:
	return ""


## What `interact` does on row `index`.
func _choose(_index: int) -> void:
	pass


## What a UI move sound compares (UiSounds): the selected row.
func _ui_cursor() -> Variant:
	return _selected


## Runs as the menu closes, before `menu_closed` is sent.
func _on_closing() -> void:
	pass


## Handles a fresh press of a menu action (MenuInput's ACCEPT, UP, DOWN or BACK).
func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_select(_selected + (-1 if action == MenuInput.UP else 1))
		MenuInput.ACCEPT:
			_choose(_selected)
		MenuInput.BACK:
			close()


func _select(index: int) -> void:
	var next: int = clampi(index, 0, _rows.size() - 1)
	if next == _selected:
		return
	_rows[_selected].set_selected(false)
	_selected = next
	_rows[_selected].set_selected(true)
	_message.text = ""


func _refresh_hint() -> void:
	_hint.text = _keys.hint(tr("Choose"), tr("Back"))


func _saves() -> Node:
	if save_manager == null:
		save_manager = get_node_or_null(^"/root/SaveManager")
	return save_manager


func _place_name(location_id: StringName) -> String:
	if location_id.is_empty():
		return ""
	if registry == null:
		registry = SceneRouter.registry
	if registry == null and ResourceLoader.exists(SceneRouter.REGISTRY_PATH):
		registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	return registry.display_name(location_id) if registry != null else String(location_id)
