class_name SliceEndCard
extends CanvasLayer
## The end-of-slice card (M13 plan H2): when the dawn report closes (`EventBus.menu_closed` with the report's
## menu id) while the story flag `NewGameData.end_flag` is set, a calm full-screen card shows `end_title` and
## `end_lines`, with two choices: "Continue playing" (selected first; closes it, the game goes on at dusk) and
## "Return to title". Shown at most once per session (New Game and Continue each start a new one,
## `reset_session`); never when `end_flag` is empty. Unset `new_game_data` falls back to the authored
## `new_game.tres` (NewGameData.load_default()); only when that is missing too is there no card.
##
## A menu like the others (menu id `slice_end`): it sends `menu_opened`/`menu_closed` once each, so the player's
## Interactor blocks input, NightCycle holds the clock and the pause menu stays shut; it pauses the tree while
## open (as the pause menu) and runs while paused. Input through MenuInput (named actions, one step per press,
## the press that opened it ignored); `cancel`/`pause` mean "Continue playing". UI sounds through UiSounds.
## Fixed layout: a 400×240 box centred on a Night 1 screen; the lines wrap inside it and are clipped, never
## resized. Added to Main by GameStart.make_main, on layer 15 (above the UI, below the screen fade).
##
## Testing seams: `new_game_data` (unset: the authored one), `title_handler` (unset: change to the title scene,
## only when this card's Main is the current scene, so a test can never make the title the started scene).

const MENU_ID := &"slice_end"
const TITLE_SCENE_PATH := "res://ui/title/title_screen.tscn"
enum Item { CONTINUE, TITLE }
const NIGHT_1 := Color("#0B0E1A")
const BOX_SIZE := Vector2(400, 240)
const LINES_TOP := 30
## Wrapped rows for the lines: 15 px apart, as every menu.
const LINE_ROWS := 9
const ITEMS_TOP := 176

## Sent after the card closed; `to_title` when the player chose "Return to title".
signal closed(to_title: bool)

## Injected by GameStart and tests. Unset: NewGameData.load_default() on first use.
var new_game_data: NewGameData = null
## Returns to the title; tests replace it. Unset: change to the title scene (see the class note).
var title_handler: Callable = Callable()
var ui_sounds := UiSounds.new(Callable(self, &"_ui_cursor"))

## Whether the card was shown in this session (a static: the session outlives one Main).
static var _shown_in_session: bool = false

var _keys := MenuInput.new()
var _open: bool = false
var _opened_frame: int = -1
var _selected: int = Item.CONTINUE
var _paused_tree: bool = false
var _data_loaded: bool = false
var _root: Control = null
var _box: Panel = null
var _title: Label = null
var _lines: Label = null
var _hint: Label = null
var _cursors: Array[Label] = []
var _items: Array[Label] = []


## A new session (New Game): the card may show again.
static func reset_session() -> void:
	_shown_in_session = false


static func shown_in_session() -> bool:
	return _shown_in_session


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	EventBus.menu_closed.connect(_on_menu_closed)


## Children leave first; an open card closes properly (menu_closed once, the tree unpaused if it paused it).
func _exit_tree() -> void:
	if _open:
		_close(false)


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_refresh()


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


## Whether the card would show now: there is an end flag, it is set, and the card wasn't shown this session.
func should_show() -> bool:
	var data := _data()
	return data != null and not data.end_flag.is_empty() and not _shown_in_session \
			and GameState.has_flag(data.end_flag)


## Shows the card on "Continue playing" and pauses the tree. Use should_show first; this doesn't check.
func open() -> void:
	if _open:
		return
	var data := _data()
	_open = true
	_shown_in_session = true
	_opened_frame = Engine.get_process_frames()
	_keys.reset()
	_selected = Item.CONTINUE
	_title.text = data.end_title if data != null else ""
	_lines.text = "\n".join(data.end_lines) if data != null else ""
	visible = true
	_refresh()
	ui_sounds.opened()
	_paused_tree = not get_tree().paused
	get_tree().paused = true
	EventBus.menu_opened.emit(MENU_ID)


func is_open() -> bool:
	return _open


func get_selected() -> int:
	return _selected


func get_title_text() -> String:
	return _title.text


func get_lines_text() -> String:
	return _lines.text


func get_item_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _items:
		texts.append(label.text)
	return texts


func get_box() -> Panel:
	return _box


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_selected = clampi(_selected + (-1 if action == MenuInput.UP else 1), 0, Item.size() - 1)
			_refresh()
		MenuInput.ACCEPT:
			_close(_selected == Item.TITLE)
		MenuInput.BACK:
			_close(false)


func _close(to_title: bool) -> void:
	if not _open:
		return
	_open = false
	visible = false
	if _paused_tree and is_inside_tree():
		get_tree().paused = false
	_paused_tree = false
	EventBus.menu_closed.emit(MENU_ID)
	closed.emit(to_title)
	if to_title:
		_return_to_title()


func _return_to_title() -> void:
	if title_handler.is_valid():
		title_handler.call()
		return
	var main := get_parent()
	if main == null or get_tree().current_scene != main:
		push_warning("SliceEndCard: its Main is not the current scene; not changing to the title.")
		return
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


func _data() -> NewGameData:
	if new_game_data == null and not _data_loaded:
		_data_loaded = true
		new_game_data = NewGameData.load_default()
	return new_game_data


func _refresh() -> void:
	var words: PackedStringArray = [tr("Continue playing"), tr("Return to title")]
	for i: int in Item.size():
		_items[i].text = words[i]
		MenuStyle.mark(_cursors[i], _items[i], i == _selected)
	_hint.text = InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, tr("Choose"))


func _ui_cursor() -> Variant:
	return _selected


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var back := ColorRect.new()
	back.name = "Back"
	back.color = NIGHT_1
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	_box = TitleScreen.make_panel(_root, "Box", BOX_SIZE)
	_title = MenuStyle.label(_box, "Title", Rect2(8, 6, BOX_SIZE.x - 16, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2,
			HORIZONTAL_ALIGNMENT_CENTER)
	_lines = HqScreen.wrapped_label(_box, "Lines",
			Rect2(16, LINES_TOP, BOX_SIZE.x - 32, LINE_ROWS * MenuStyle.ROW_PITCH + 2), PixelUi.BONE_1, LINE_ROWS)
	var width: float = BOX_SIZE.x - 16 - MenuStyle.CURSOR_WIDTH
	for i: int in Item.size():
		var y: float = ITEMS_TOP + i * MenuStyle.ROW_PITCH
		_cursors.append(MenuStyle.label(_box, "Cursor%d" % i,
				Rect2(8, y, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		_items.append(MenuStyle.label(_box, "Item%d" % i,
				Rect2(8 + MenuStyle.CURSOR_WIDTH, y, width, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1))
	_hint = MenuStyle.label(_box, "Hint", Rect2(8, BOX_SIZE.y - 22, BOX_SIZE.x - 16, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_RIGHT)


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id == DawnReportScreen.MENU_ID and not _open and is_inside_tree() and should_show():
		open()
