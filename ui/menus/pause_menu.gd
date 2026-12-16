class_name PauseMenu
extends Control
## The pause menu (M6 plan D7). `pause` (Esc, gamepad Start) opens it when nothing else has the player's
## attention: no other menu, conversation or inspect notice, no location transition, no save or load
## running. It pauses the tree while open, and runs while paused. Items: Resume, Load (opens the LoadMenu),
## Settings (M12 "Audio"; renamed in M14: opens the AudioSettingsScreen), Quit (after a confirmation). `pause` or `cancel` resumes;
## inside the load menu, the audio settings or the confirmation they go back one step instead. Fixed size
## (208×112), centred; the selection is a `>` cursor plus brighter text. UI sounds through UiSounds.
## The quit question is drawn over the box, which stays where it is and only dims (QA S4).
##
## Freed while open, it closes properly: `menu_closed` is sent once and the tree is unpaused if this menu
## paused it.
##
## Esc is bound to both `pause` and `cancel`, so one press must never close something and also open this
## menu. Three things make sure of it, whatever order nodes receive input in: every menu consumes its
## presses; this menu tracks the other menus (EventBus.menu_opened/closed), dialogue and inspect, and won't
## open while any is up; and it won't open in a frame in which any of them, or this menu, closed.

const MENU_ID := &"pause"
## The rows, top to bottom.
enum Item { RESUME, LOAD, AUDIO, QUIT }
const ITEMS_TOP := 26

## Quits the game after the confirmation; tests replace it. Unset means `get_tree().quit()`.
var quit_handler: Callable = Callable()
## Returns whether a location transition is running; tests replace it. Unset means SceneRouter's.
var transition_check: Callable = Callable()
## The SaveManager to ask `is_busy` and to hand to the load menu; null means the autoload.
var save_manager: Node = null
var ui_sounds := UiSounds.new(Callable(self, &"_ui_cursor"))

var _keys := MenuInput.new()
var _open: bool = false
## The frame the menu opened in. The press that opened it arrives in the same frame and is ignored.
var _opened_frame: int = -1
## The last frame in which something that blocks this menu closed, or this menu closed.
var _unblocked_frame: int = -1
var _selected: int = Item.RESUME
## True while the tree is paused because this menu paused it.
var _paused_tree: bool = false
## What is up that blocks opening: other menus by id, `&"dialogue"`, `&"inspect"`.
var _blockers: Dictionary[StringName, bool] = {}
var _cursors: Array[Label] = []
var _items: Array[Label] = []

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _hint: Label = $Box/Hint
@onready var _load_menu: LoadMenu = $LoadMenu
@onready var _confirm: ConfirmBox = $Confirm
@onready var _audio_screen: AudioSettingsScreen = $AudioSettings


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	var width: float = _box.size.x - 16 - MenuStyle.CURSOR_WIDTH
	for i: int in Item.size():
		var y: float = ITEMS_TOP + i * MenuStyle.ROW_PITCH
		_cursors.append(MenuStyle.label(_box, "Cursor%d" % i,
				Rect2(8, y, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		_items.append(MenuStyle.label(_box, "Item%d" % i,
				Rect2(8 + MenuStyle.CURSOR_WIDTH, y, width, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1))
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.dialogue_started.connect(_block.bind(&"dialogue").unbind(1))
	EventBus.dialogue_ended.connect(_unblock.bind(&"dialogue").unbind(1))
	EventBus.inspect_requested.connect(_block.bind(&"inspect").unbind(1))
	EventBus.inspect_closed.connect(_unblock.bind(&"inspect"))
	_load_menu.closed.connect(_on_load_menu_closed)
	_audio_screen.closed.connect(_on_load_menu_closed.bind(false))
	visible = false


## Children leave the tree first, so an open load menu has already closed itself here.
func _exit_tree() -> void:
	if _open:
		close()


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		if InputMap.has_action(MenuInput.PAUSE) and event.is_action_pressed(MenuInput.PAUSE) and can_open():
			get_viewport().set_input_as_handled()
			open()
		return
	var action: StringName = _keys.pressed_action(event)
	# The load menu and the audio settings take their own input; as children they get every event first.
	if action.is_empty() or _load_menu.is_open() or _audio_screen.is_open():
		return
	get_viewport().set_input_as_handled()
	if _keys.is_repeat(event, action) or Engine.get_process_frames() == _opened_frame:
		return
	ui_sounds.run(action, _on_action)


func _on_action(action: StringName) -> void:
	if _confirm.is_asking():
		_on_confirm_action(action)
		return
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_selected = clampi(_selected + (-1 if action == MenuInput.UP else 1), 0, Item.size() - 1)
			_refresh()
		MenuInput.ACCEPT:
			_choose(_selected)
		MenuInput.BACK:
			close()


## Whether `pause` would open the menu now.
func can_open() -> bool:
	if _open or not _blockers.is_empty() or Engine.get_process_frames() == _unblocked_frame:
		return false
	var transitioning: bool = transition_check.call() if transition_check.is_valid() else SceneRouter.is_transitioning()
	if transitioning:
		return false
	var saves: Node = _saves()
	return saves == null or not bool(saves.call(&"is_busy"))


## Opens on Resume and pauses the tree. Use `can_open` first; this doesn't check.
func open() -> void:
	if _open:
		return
	_open = true
	_opened_frame = Engine.get_process_frames()
	_keys.reset()
	_selected = Item.RESUME
	_box.visible = true
	visible = true
	_refresh()
	ui_sounds.opened()
	_paused_tree = not get_tree().paused
	get_tree().paused = true
	EventBus.menu_opened.emit(MENU_ID)


## Closes the menu (and the load menu, the audio settings or the confirmation under it) and unpauses the
## tree if it paused it.
func close() -> void:
	if not _open:
		return
	if _load_menu.is_open():
		_load_menu.close()
	if _audio_screen.is_open():
		_audio_screen.close()
	_end_confirm()
	_open = false
	visible = false
	_unblocked_frame = Engine.get_process_frames()
	if _paused_tree:
		get_tree().paused = false
	_paused_tree = false
	EventBus.menu_closed.emit(MENU_ID)


func is_open() -> bool:
	return _open


func get_selected() -> int:
	return _selected


func get_item_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _items:
		texts.append(label.text)
	return texts


func get_hint() -> String:
	return _hint.text


func get_load_menu() -> LoadMenu:
	return _load_menu


func get_confirm() -> ConfirmBox:
	return _confirm


func get_audio_screen() -> AudioSettingsScreen:
	return _audio_screen


func _choose(item: int) -> void:
	match item:
		Item.RESUME:
			close()
		Item.LOAD:
			_box.visible = false
			_load_menu.save_manager = _saves()
			_load_menu.open()
		Item.QUIT:
			MenuStyle.dim(_box, true)
			_confirm.ask(tr("Quit? Progress since your last save will be lost."), tr("Quit"), tr("Cancel"),
					_keys.hint(tr("Choose"), tr("Back")))
		Item.AUDIO:
			_box.visible = false
			_audio_screen.open()


func _on_confirm_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_confirm.move(-1 if action == MenuInput.UP else 1)
		MenuInput.ACCEPT:
			var confirmed: bool = _confirm.is_confirm_selected()
			_end_confirm()
			if confirmed:
				_quit()
		MenuInput.BACK:
			_end_confirm()


func _end_confirm() -> void:
	_confirm.dismiss()
	MenuStyle.dim(_box, false)


func _quit() -> void:
	if quit_handler.is_valid():
		quit_handler.call()
	else:
		get_tree().quit()


func _on_load_menu_closed(loaded: bool) -> void:
	if loaded:
		close()
		return
	_keys.reset()
	_box.visible = true
	_refresh()


func _refresh() -> void:
	_title.text = tr("Paused")
	var words: PackedStringArray = [tr("Resume"), tr("Load"), tr("Settings"), tr("Quit")]
	for i: int in Item.size():
		_items[i].text = words[i]
		MenuStyle.mark(_cursors[i], _items[i], i == _selected)
	_hint.text = _keys.hint(tr("Choose"), tr("Resume"))
	if _confirm.is_asking():
		_confirm.set_hint(_keys.hint(tr("Choose"), tr("Back")))


## What a UI move sound compares: the row, and the confirmation's choice while it asks.
func _ui_cursor() -> Variant:
	return [_selected, _confirm.is_asking(), _confirm.get_selected()]


func _on_menu_opened(menu_id: StringName) -> void:
	if menu_id != MENU_ID:
		_block(menu_id)


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id != MENU_ID:
		_unblock(menu_id)


func _block(reason: StringName) -> void:
	_blockers[reason] = true


func _unblock(reason: StringName) -> void:
	_blockers.erase(reason)
	_unblocked_frame = Engine.get_process_frames()


func _saves() -> Node:
	if save_manager == null:
		save_manager = get_node_or_null(^"/root/SaveManager")
	return save_manager
