class_name TitleScreen
extends Control
## The title screen (M13 plan H1), the project's `run/main_scene`: the game's name and three rows, New Game,
## Continue and Quit. Continue loads the newest save of any slot (the autosave included; GameStart.newest_slot)
## and is shown dimmed and skipped by the cursor when there is none, so the layout never changes. New Game asks
## first when any save exists (the saves stay; the autosave will be replaced), then resets the game to a fresh
## start, applies the opening consequence and swaps Main in as the current scene (GameStart).
##
## As the scene the game started with, it points Audio at the per-machine settings file and reads it (never
## writes it), by Main's rule (Main.audio_settings_path_for): only when no path is set yet **and** it is the
## current scene. Main, swapped in later, then finds the path set and leaves it. A title a test instances is
## not the current scene, so it never touches the real file. Quiet title music: the HQ's (no new audio).
##
## Input through MenuInput (named actions only, keyboard and gamepad, one step per press); `cancel`/`pause` move
## the cursor to Quit. UI sounds through UiSounds. Fixed layout (Art Bible §9 menus): the name centred at the top
## third, a crimson rule, a 144×74 menu panel; nothing moves or resizes.
##
## Testing seams: `new_game_data`, `save_manager` (unset: the autoload), `scene_switcher` and `quit_handler`.
## Without a `scene_switcher` it changes scene only when it is itself the current scene, so a test can never make
## Main the started scene through it (tests/m13/flow_title_settings_guard_test.gd).

const GAME_NAME := "Blood & Sovereignty"
enum Item { NEW_GAME, CONTINUE, QUIT }
const MainScript := preload("res://core/main/main.gd")
const NIGHT_1 := Color("#0B0E1A")
const STONE_3 := Color("#5C606B")
const TITLE_MUSIC := AudioIds.MUS_HQ
const NAME_FONT_SIZE := PixelUi.FONT_SIZE * 2
const NAME_RECT := Rect2(0, 92, 640, 34)
const RULE_RECT := Rect2(260, 132, 120, 1)
const PANEL_SIZE := Vector2(144, 74)
const PANEL_TOP := 172
const ITEMS_TOP := 7
const PANEL_CORNER := 2
const NOTICE_RECT := Rect2(0, 256, 640, 17)
## Shown under the menu when Continue's save could not be loaded after all (GameStart.return_to_title).
const LOAD_FAILED_NOTICE := "That save could not be loaded."
## Saves a title that is not the started scene may use (a test's folder); see may_use_saves.
const TEST_SAVES_PREFIX := "user://test_saves/"

## A notice for the next title shown (set before changing scene to it); shown once, then cleared.
static var pending_notice: String = ""

## Injected by tests. Unset: GameStart.load_data() (the authored one, or null: Main's defaults).
var new_game_data: NewGameData = null
## The SaveManager to ask for summaries; null means the autoload.
var save_manager: Node = null
## Receives the configured Main; tests replace it. Unset: `change_scene_to_node`, only as the current scene.
var scene_switcher: Callable = Callable()
## Quits the game; tests replace it. Unset means `get_tree().quit()`.
var quit_handler: Callable = Callable()
## The owner-review check (tests replace it): returns "" or the problem. Unset: OwnerReviewGuard.check_this_build.
var review_check: Callable = Callable()
## The failed check's message box and quit (tests replace them): `review_alert(problem)`, `review_quit(code)`.
## Unset: OS.alert (never when headless) and the tree's quit.
var review_alert: Callable = Callable()
var review_quit: Callable = Callable()
var ui_sounds := UiSounds.new(Callable(self, &"_ui_cursor"))

var _keys := MenuInput.new()
var _selected: int = Item.NEW_GAME
var _continue_slot: int = GameStart.NO_SLOT
var _has_any_save: bool = false
var _ready_frame: int = -1
var _starting: bool = false
var _data_loaded: bool = false
var _panel: Panel = null
var _name: Label = null
var _hint: Label = null
var _notice: Label = null
var _cursors: Array[Label] = []
var _items: Array[Label] = []
var _confirm: ConfirmBox = null


## A palette panel (Art Bible §9: Night 2 fill, 1 px Bone 1 border, 2×2 Crimson 3 corners) of a fixed `size`,
## centred horizontally in `parent` at `top` (or centred both ways when `top` is negative). Also the end card's.
static func make_panel(parent: Control, node_name: String, size: Vector2, top: float = -1.0) -> Panel:
	var style := StyleBoxFlat.new()
	style.bg_color = PixelUi.NIGHT_2
	style.set_border_width_all(1)
	style.border_color = PixelUi.BONE_1
	style.anti_aliasing = false
	var panel := Panel.new()
	panel.name = node_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(&"panel", style)
	parent.add_child(panel)
	var view := Vector2(640, 360)
	panel.position = Vector2(floorf((view.x - size.x) / 2.0),
			top if top >= 0.0 else floorf((view.y - size.y) / 2.0))
	panel.size = size
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x - PANEL_CORNER, 0), Vector2(0, size.y - PANEL_CORNER),
			size - Vector2(PANEL_CORNER, PANEL_CORNER)]:
		var accent := ColorRect.new()
		accent.color = PixelUi.CRIMSON_3
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(accent)
		accent.position = corner
		accent.size = Vector2(PANEL_CORNER, PANEL_CORNER)
	return panel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _owner_review_allowed():
		return
	_ready_frame = Engine.get_process_frames()
	_use_real_audio_settings()
	_build()
	_keys.reset()
	refresh_saves()
	_selected = Item.CONTINUE if can_continue() else Item.NEW_GAME
	_refresh()
	Audio.set_ambience([] as Array[StringName])
	Audio.play_music(TITLE_MUSIC)


func _input(event: InputEvent) -> void:
	if _items.is_empty():
		return
	if _keys.track_device(event):
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _items.is_empty():
		return
	var action: StringName = _keys.pressed_action(event)
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _starting or _keys.is_repeat(event, action) or Engine.get_process_frames() == _ready_frame:
		return
	ui_sounds.run(action, _on_action)


## Whether this title may read the save slots or start a game: always as the started scene (the real game);
## otherwise (a test instanced it) only while the SaveManager's folder is under user://test_saves/, so no test
## can reach the player's saves through it.
func may_use_saves() -> bool:
	if is_inside_tree() and get_tree().current_scene == self:
		return true
	var saves := _saves()
	return saves != null and str(saves.get(&"save_dir")).begins_with(TEST_SAVES_PREFIX)


## Re-reads the save slots: whether Continue is offered and which slot it loads. Reads nothing (no Continue)
## when may_use_saves is false.
func refresh_saves() -> void:
	var saves := _saves()
	if not may_use_saves():
		push_error("TitleScreen: not the started scene and the save folder is not a test folder; no slot is read.")
		saves = null
	_continue_slot = GameStart.newest_slot(saves)
	_has_any_save = _continue_slot != GameStart.NO_SLOT
	if not _has_any_save and saves != null:
		# A damaged or too-new save is still the player's: New Game asks before the autosave is replaced.
		for slot: int in GameStart.all_slots():
			var summary := saves.call(&"get_summary", slot) as SaveSlotSummary
			if summary != null and summary.status != SaveSlotSummary.Status.EMPTY:
				_has_any_save = true
	if not can_continue() and _selected == Item.CONTINUE:
		_selected = Item.NEW_GAME
	if _items.size() == Item.size():
		_refresh()


func can_continue() -> bool:
	return _continue_slot != GameStart.NO_SLOT


## The slot Continue would load, or GameStart.NO_SLOT.
func get_continue_slot() -> int:
	return _continue_slot


func get_selected() -> int:
	return _selected


func get_item_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _items:
		texts.append(label.text)
	return texts


func get_name_text() -> String:
	return _name.text


func get_hint() -> String:
	return _hint.text


func get_confirm() -> ConfirmBox:
	return _confirm


func get_notice_text() -> String:
	return _notice.text


func get_panel() -> Panel:
	return _panel


func is_starting() -> bool:
	return _starting


## New Game: a fresh start with the opening consequence, then Main at the new game's start (GameStart).
func start_new_game() -> void:
	if _starting or not _check_saves_allowed():
		return
	_starting = true
	var data := _data()
	GameStart.begin_new_game(data)
	_switch(GameStart.make_main(data, GameStart.NO_SLOT))


## Continue: Main loads the newest save instead of starting its own trip. Ignored when there is none.
func continue_game() -> void:
	if _starting or not can_continue() or not _check_saves_allowed():
		return
	_starting = true
	SliceEndCard.reset_session()  # A continued game may show the end card again (review).
	_switch(GameStart.make_main(null, _continue_slot))


func _on_action(action: StringName) -> void:
	if _confirm.is_asking():
		_on_confirm_action(action)
		return
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_move(-1 if action == MenuInput.UP else 1)
		MenuInput.ACCEPT:
			_choose(_selected)
		MenuInput.BACK:
			_selected = Item.QUIT
			_refresh()


func _move(step: int) -> void:
	var next := _selected + step
	if next == Item.CONTINUE and not can_continue():
		next += step
	if next >= 0 and next < Item.size():
		_selected = next
	_refresh()


func _choose(item: int) -> void:
	match item:
		Item.NEW_GAME:
			if _has_any_save:
				MenuStyle.dim(_panel, true)
				_confirm.ask(tr("Start a new game? Your saves stay, but the autosave will be replaced."),
						tr("New Game"), tr("Cancel"), _keys.hint(tr("Choose"), tr("Back")))
			else:
				start_new_game()
		Item.CONTINUE:
			continue_game()
		Item.QUIT:
			if quit_handler.is_valid():
				quit_handler.call()
			else:
				get_tree().quit()


func _on_confirm_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_confirm.move(-1 if action == MenuInput.UP else 1)
		MenuInput.ACCEPT:
			var confirmed: bool = _confirm.is_confirm_selected()
			_end_confirm()
			if confirmed:
				start_new_game()
		MenuInput.BACK:
			_end_confirm()


func _end_confirm() -> void:
	_confirm.dismiss()
	MenuStyle.dim(_panel, false)


func _check_saves_allowed() -> bool:
	if may_use_saves():
		return true
	push_error("TitleScreen: not the started scene and the save folder is not a test folder; not starting.")
	return false


func _switch(main: Node) -> void:
	if scene_switcher.is_valid():
		scene_switcher.call(main)
		return
	if get_tree().current_scene != self:
		push_error("TitleScreen: not the current scene and no scene_switcher; the game was not started.")
		main.free()
		_starting = false
		return
	get_tree().change_scene_to_node(main)


## The owner-review build's fail-closed check (OwnerReviewGuard), before anything reads saves or settings. In that
## build it also prints where its data lives. False after it stopped the game.
func _owner_review_allowed() -> bool:
	var problem: String = review_check.call() if review_check.is_valid() else OwnerReviewGuard.check_this_build()
	if problem.is_empty():
		if OS.has_feature(OwnerReviewGuard.FEATURE):
			print("OWNER_REVIEW user data: %s" % OS.get_user_data_dir())
		return true
	OwnerReviewGuard.stop(problem, DisplayServer.get_name() == "headless",
			review_alert if review_alert.is_valid() else OwnerReviewGuard.show_alert,
			review_quit if review_quit.is_valid() else get_tree().quit)
	return false


## Main's rule (M12 plan G5), applied by the started title: the real file only when no path is set yet and this
## is the scene the game started with. Read only.
func _use_real_audio_settings() -> void:
	var path: String = MainScript.audio_settings_path_for(Audio.settings_path, get_tree().current_scene == self)
	if path.is_empty():
		return
	Audio.settings_path = path
	Audio.load_settings()  # A missing file (first run) or a damaged one: defaults, reported by Audio.


func _data() -> NewGameData:
	if new_game_data == null and not _data_loaded:
		_data_loaded = true
		new_game_data = GameStart.load_data()
	return new_game_data


func _saves() -> Node:
	if save_manager == null:
		save_manager = get_node_or_null(^"/root/SaveManager")
	return save_manager


func _refresh() -> void:
	var words: PackedStringArray = [tr("New Game"), tr("Continue"), tr("Quit")]
	for i: int in Item.size():
		_items[i].text = words[i]
		MenuStyle.mark(_cursors[i], _items[i], i == _selected)
	if not can_continue():
		_items[Item.CONTINUE].add_theme_color_override(&"font_color", PixelUi.role_color(PixelUi.Role.UNAVAILABLE))
	_hint.text = InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, tr("Choose"))
	if _confirm.is_asking():
		_confirm.set_hint(_keys.hint(tr("Choose"), tr("Back")))


## What a UI move sound compares: the row, and the confirmation's choice while it asks.
func _ui_cursor() -> Variant:
	return [_selected, _confirm.is_asking(), _confirm.get_selected()]


func _build() -> void:
	var back := ColorRect.new()
	back.name = "Back"
	back.color = NIGHT_1
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	back.position = Vector2.ZERO
	back.size = Vector2(640, 360)
	_name = MenuStyle.label(self, "GameName", NAME_RECT, PixelUi.BONE_2, HORIZONTAL_ALIGNMENT_CENTER)
	_name.add_theme_font_size_override(&"font_size", NAME_FONT_SIZE)
	_name.text = GAME_NAME
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = PixelUi.CRIMSON_3
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	rule.position = RULE_RECT.position
	rule.size = RULE_RECT.size
	_panel = make_panel(self, "Menu", PANEL_SIZE, PANEL_TOP)
	var width: float = PANEL_SIZE.x - 16 - MenuStyle.CURSOR_WIDTH
	for i: int in Item.size():
		var y: float = ITEMS_TOP + i * MenuStyle.ROW_PITCH
		_cursors.append(MenuStyle.label(_panel, "Cursor%d" % i,
				Rect2(8, y, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		_items.append(MenuStyle.label(_panel, "Item%d" % i,
				Rect2(8 + MenuStyle.CURSOR_WIDTH, y, width, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1))
	_hint = MenuStyle.label(_panel, "Hint", Rect2(8, PANEL_SIZE.y - 20, PANEL_SIZE.x - 16, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_RIGHT)
	_notice = MenuStyle.label(self, "Notice", NOTICE_RECT, PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_CENTER)
	_notice.text = pending_notice
	pending_notice = ""
	_confirm = (load("res://ui/menus/confirm_box.tscn") as PackedScene).instantiate() as ConfirmBox
	_confirm.name = "Confirm"
	add_child(_confirm)
