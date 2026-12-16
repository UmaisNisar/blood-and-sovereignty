extends GdUnitTestSuite
## The load menu (M6 plan D7, D9–D11): the slots in order, each row's text for every status, rows that
## can't be chosen, loading (unpaused, the right slot, then closed), a refused load (stays open, paused,
## the reason in words), the signals, one step per stick push, and rows that never change size. Uses a
## fake SaveManager and its own location registry; dates are shown at UTC+0 unless a test says otherwise.

const LOAD_SCENE := "res://ui/menus/load_menu.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeSaves := preload("res://tests/m6/fixtures/ui_fake_save_manager.gd")
const BOX_SIZE := Vector2(416, 200)
## 2026-11-02 21:04 and 2026-10-31 18:40, UTC.
const TIME_A := 1_793_653_440
const TIME_B := 1_793_472_000
const LONG_NAME := "The Chapel of the Drowned Saints beneath the Old Bridge"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _saves: FakeSaves
var _registry: LocationRegistry
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []
var _closed_loaded: Array[bool] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_saves = FakeSaves.new()
	_registry = LocationRegistry.new()
	_registry.names = {&"loc_demo_study": "Study", &"loc_demo_street": "Street", &"loc_long": LONG_NAME}
	_opened.clear()
	_closed.clear()
	_closed_loaded.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_layer.free()
	_saves.free()
	get_tree().paused = false


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _on_closed(menu_id: StringName) -> void:
	_closed.append(menu_id)


## The statuses most tests use: autosave READY, slot 1 BACKUP, slot 2 EMPTY, slot 3 DAMAGED.
func _mixed() -> void:
	_saves.summaries[0] = FakeSaves.make(0, SaveSlotSummary.Status.READY, &"loc_demo_study", TIME_A, 3725)
	_saves.summaries[1] = FakeSaves.make(1, SaveSlotSummary.Status.BACKUP, &"loc_demo_street", TIME_B, 1510)
	_saves.summaries[3] = FakeSaves.make(3, SaveSlotSummary.Status.DAMAGED)


func _menu(open: bool = true) -> LoadMenu:
	var menu := (load(LOAD_SCENE) as PackedScene).instantiate() as LoadMenu
	menu.save_manager = _saves
	menu.registry = _registry
	menu.utc_offset_minutes = 0
	menu.closed.connect(func(loaded: bool) -> void: _closed_loaded.append(loaded))
	_layer.add_child(menu)
	if open:
		menu.open()
	return menu


func _texts(menu: LoadMenu) -> PackedStringArray:
	var texts := PackedStringArray()
	for i: int in 4:
		texts.append(menu.get_row(i).get_shown_text())
	return texts


func _cursors(menu: LoadMenu) -> PackedStringArray:
	var cursors := PackedStringArray()
	for i: int in 4:
		cursors.append(menu.get_row(i).get_cursor())
	return cursors


## Moves the selection to row `index` from the top, one press at a time.
func _select(index: int) -> void:
	for _i: int in index:
		await _keys.press_later(&"move_down")


# --- Rows ----------------------------------------------------------------------------------------------

func test_rows_show_place_play_time_and_date_or_the_status_in_words() -> void:
	_mixed()
	var menu := _menu()
	assert_array(Array(_texts(menu))).is_equal([
		"Autosave | Study | 1:02 | 2026-11-02 21:04",
		"Slot 1 | Street | 0:25 | 2026-10-31 18:40 | Latest save damaged — loads the backup from 2026-10-31 18:40",
		"Slot 2 | Empty",
		"Slot 3 | Damaged — can't be loaded",
	])
	_saves.summaries[2] = FakeSaves.make(2, SaveSlotSummary.Status.TOO_NEW)
	menu.refresh_rows()
	assert_str(menu.get_row(2).get_shown_text()).is_equal("Slot 2 | Made by a newer version")
	assert_str(menu.get_row(2).describe()).is_equal("Made by a newer version")
	assert_str(menu.get_row(0).describe()).is_equal("Study, 1:02, 2026-11-02 21:04")


func test_dates_are_shown_in_local_time() -> void:
	_mixed()
	var menu := _menu(false)
	menu.utc_offset_minutes = -300
	menu.open()
	assert_str(menu.get_row(0).get_shown_text()).is_equal("Autosave | Study | 1:02 | 2026-11-02 16:04")
	assert_int(SlotRow.system_utc_offset_minutes()).is_equal(
			int(Time.get_time_zone_from_system()["bias"]))


func test_play_time_is_whole_hours_and_minutes() -> void:
	var cases: Dictionary[int, String] = {-5: "0:00", 0: "0:00", 59: "0:00", 60: "0:01", 3725: "1:02",
			36000 + 59 * 60 + 59: "10:59", 100 * 3600: "100:00"}
	for seconds: int in cases:
		assert_str(SlotRow.format_playtime(seconds)).is_equal(cases[seconds])


func test_an_unknown_place_shows_its_id() -> void:
	_saves.summaries[0] = FakeSaves.make(0, SaveSlotSummary.Status.READY, &"loc_nowhere", TIME_A, 0)
	var menu := _menu()
	assert_str(menu.get_row(0).get_shown_text()).is_equal("Autosave | loc_nowhere | 0:00 | 2026-11-02 21:04")


# --- Choosing ------------------------------------------------------------------------------------------

func test_rows_that_cant_be_loaded_cant_be_chosen() -> void:
	_saves.summaries[1] = FakeSaves.make(1, SaveSlotSummary.Status.TOO_NEW)
	_saves.summaries[3] = FakeSaves.make(3, SaveSlotSummary.Status.DAMAGED)
	var menu := _menu()
	for row: int in 4:  # autosave EMPTY, TOO_NEW, EMPTY, DAMAGED
		await _keys.press_later(&"interact")
		assert_str(menu.get_message()).is_equal("That slot can't be loaded.")
		if row < 3:
			await _keys.press_later(&"move_down")  # moving on clears the message
			assert_str(menu.get_message()).is_empty()
	assert_array(Array(_saves.calls)).is_empty()
	assert_bool(menu.is_open()).is_true()
	assert_array(_closed).is_empty()


func test_loading_unpauses_calls_load_slot_with_the_row_and_closes() -> void:
	_mixed()
	get_tree().paused = true  # as under the pause menu
	var menu := _menu()
	await _select(1)
	await _keys.press_later(&"interact")
	assert_array(Array(_saves.calls)).is_equal(["load 1"])
	assert_array(_saves.paused_at_load).is_equal([false])
	assert_bool(get_tree().paused).is_false()
	assert_bool(menu.is_open()).is_false()
	assert_bool(menu.visible).is_false()
	assert_array(_closed_loaded).is_equal([true])
	assert_array(_opened).is_equal([&"load"])
	assert_array(_closed).is_equal([&"load"])


func test_the_autosave_is_loaded_as_slot_zero() -> void:
	_mixed()
	var menu := _menu()
	await _keys.press_later(&"interact")
	assert_array(Array(_saves.calls)).is_equal(["load %d" % SaveManager.AUTOSAVE_SLOT])
	assert_bool(menu.is_open()).is_false()


func test_a_refused_load_stays_open_paused_with_the_reason() -> void:
	_mixed()
	var reasons: Dictionary[Error, String] = {
		ERR_FILE_CORRUPT: "Couldn't load. The save is damaged.",
		ERR_BUSY: "Couldn't load. The game is busy. Try again in a moment.",
		ERR_FILE_CANT_READ: "Couldn't load. The save file can't be read.",
		ERR_UNAVAILABLE: "Couldn't load. It was made by a newer version of the game.",
		ERR_INVALID_DATA: "Couldn't load. This save can't be used by this version of the game.",
		ERR_CANT_RESOLVE: "Couldn't load. The saved place couldn't be reached.",
		ERR_INVALID_PARAMETER: "Couldn't load. Something went wrong (error %d)." % ERR_INVALID_PARAMETER,
	}
	get_tree().paused = true
	var menu := _menu()
	for error: Error in reasons:
		_saves.load_result = error
		await _keys.press_later(&"interact")
		assert_str(menu.get_message()).is_equal(reasons[error])
		assert_bool(menu.is_open()).is_true()
		assert_bool(get_tree().paused).is_true()
	assert_array(_saves.paused_at_load).is_equal([false, false, false, false, false, false, false])
	assert_array(_closed).is_empty()
	assert_array(_closed_loaded).is_empty()


func test_a_refused_load_redraws_the_rows() -> void:
	_mixed()
	_saves.load_result = ERR_FILE_CORRUPT
	var menu := _menu()
	_saves.summaries[0] = FakeSaves.make(0, SaveSlotSummary.Status.DAMAGED)  # damaged since the menu opened
	await _keys.press_later(&"interact")
	assert_str(menu.get_row(0).get_shown_text()).is_equal("Autosave | Damaged — can't be loaded")


# --- Open, close, input --------------------------------------------------------------------------------

func test_cancel_closes_and_the_signals_are_sent_once() -> void:
	var menu := _menu()
	_keys.press(&"cancel")  # the opening frame's press is ignored
	assert_bool(menu.is_open()).is_true()
	menu.open()
	await _keys.press_later(&"cancel")
	assert_bool(menu.is_open()).is_false()
	await _keys.press_later(&"cancel")
	menu.close()
	assert_array(_opened).is_equal([&"load"])
	assert_array(_closed).is_equal([&"load"])
	assert_array(_closed_loaded).is_equal([false])


func test_selection_moves_one_row_per_press_without_wrapping() -> void:
	var menu := _menu()
	await _keys.press_later(&"move_up")
	assert_int(menu.get_selected()).is_equal(0)
	assert_array(Array(_cursors(menu))).is_equal([">", "", "", ""])
	await _select(5)
	assert_int(menu.get_selected()).is_equal(3)
	assert_array(Array(_cursors(menu))).is_equal(["", "", "", ">"])


func test_one_stick_push_moves_one_step() -> void:
	var menu := _menu()
	for value: float in [0.3, 0.6, 0.9, 1.0, 0.95, 0.8]:
		await _keys.send_later(Keys.axis(value))
	assert_int(menu.get_selected()).is_equal(1)
	await _keys.send_later(Keys.axis(0.0))
	await _keys.send_later(Keys.axis(1.0))
	assert_int(menu.get_selected()).is_equal(2)


func test_the_hint_follows_the_device() -> void:
	var menu := _menu()
	assert_str(menu.get_hint()).is_equal("[E] Choose  [Esc] Back")
	await _keys.send_later(Keys.button(JOY_BUTTON_X, true))
	assert_str(menu.get_hint()).is_equal("(A) Choose  (B) Back")


# --- Layout --------------------------------------------------------------------------------------------

func test_the_box_and_rows_never_change_with_their_text() -> void:
	_mixed()
	var menu := _menu()
	await get_tree().process_frame
	var expected: Array[Rect2] = _rects(menu)
	var viewport: Vector2 = menu.get_viewport_rect().size
	var box := menu.get_node("Box") as Control
	assert_vector(box.size).is_equal(BOX_SIZE)
	assert_vector(box.global_position).is_equal(((viewport - BOX_SIZE) / 2.0).floor())
	for i: int in 4:
		_saves.summaries[i] = FakeSaves.make(i, SaveSlotSummary.Status.BACKUP, &"loc_long", TIME_B, 99 * 3600)
	_saves.load_result = ERR_FILE_CORRUPT
	menu.refresh_rows()
	await _keys.press_later(&"interact")
	await _keys.send_later(Keys.button(JOY_BUTTON_X, true))
	await get_tree().process_frame
	assert_str(menu.get_message()).is_not_empty()
	assert_array(_rects(menu)).is_equal(expected)
	var rows_end: float = menu.get_row(3).get_global_rect().end.y
	assert_float(rows_end).is_less_equal((menu.get_node("Box/Message") as Control).get_global_rect().position.y)


func test_long_text_ends_with_an_ellipsis() -> void:
	_saves.summaries[0] = FakeSaves.make(0, SaveSlotSummary.Status.READY, &"loc_long", TIME_A, 0)
	var menu := _menu()
	await get_tree().process_frame
	var place := menu.get_node("Box/Row0/Place") as Label
	assert_str(place.text).is_equal(LONG_NAME)
	assert_bool(place.clip_text).is_true()
	assert_int(place.text_overrun_behavior).is_equal(TextServer.OVERRUN_TRIM_ELLIPSIS)
	assert_vector(place.size).is_equal(SlotRow.PLACE_RECT.size)
	for label: Node in menu.get_row(0).get_children():
		assert_int((label as Label).text_overrun_behavior).is_equal(TextServer.OVERRUN_TRIM_ELLIPSIS)


# --- Freed while open ----------------------------------------------------------------------------------

func test_freed_while_open_it_sends_closed_once_and_leaves_the_pause_alone() -> void:
	get_tree().paused = true  # the pause menu's, not this menu's
	var menu := _menu()
	menu.free()
	assert_array(_opened).is_equal([&"load"])
	assert_array(_closed).is_equal([&"load"])
	assert_array(_closed_loaded).is_equal([false])
	assert_bool(get_tree().paused).is_true()


## Every row label's and the panel parts' screen rectangles.
func _rects(menu: LoadMenu) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for part: String in ["Box", "Box/Title", "Box/Message", "Box/Hint"]:
		rects.append((menu.get_node(part) as Control).get_global_rect())
	for i: int in 4:
		var row := menu.get_row(i)
		rects.append(row.get_global_rect())
		for label: Node in row.get_children():
			rects.append((label as Control).get_global_rect())
	return rects
