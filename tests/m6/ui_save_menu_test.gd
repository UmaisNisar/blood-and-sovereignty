extends GdUnitTestSuite
## The save menu (M6 plan D6, D7): opening on a save point without pausing, the three slots, saving an
## empty slot at once, the overwrite confirmation for anything else, the save point's ids, the feedback
## in words, the refreshed row, closing, the signals, the opening press, consumed input, and a box that
## never changes. Uses a fake SaveManager and its own location registry at UTC+0.

const SAVE_SCENE := "res://ui/menus/save_menu.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeSaves := preload("res://tests/m6/fixtures/ui_fake_save_manager.gd")
const BOX_SIZE := Vector2(416, 168)
const LOCATION := &"loc_demo_study"
const SPAWN := &"rest"
## 2026-10-31 18:40 UTC.
const TIME_B := 1_793_472_000


## Counts the menu presses that reach it. Added before the menu, so it sees only what the menu lets through.
class Recorder extends Node:
	var seen: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		for action: StringName in [&"interact", &"move_down", &"cancel"]:
			if event.is_action_pressed(action):
				seen += 1


var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _saves: FakeSaves
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_saves = FakeSaves.new()
	_saves.save_time_unix = TIME_B
	_saves.save_playtime = 754
	_opened.clear()
	_closed.clear()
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


func _menu() -> SaveMenu:
	var menu := (load(SAVE_SCENE) as PackedScene).instantiate() as SaveMenu
	menu.save_manager = _saves
	var registry := LocationRegistry.new()
	registry.names = {LOCATION: "Study", &"loc_demo_yard": "Yard"}
	menu.registry = registry
	menu.utc_offset_minutes = 0
	_layer.add_child(menu)
	return menu


func _use_save_point(autosave_error: Error = OK) -> void:
	EventBus.save_point_used.emit(LOCATION, SPAWN, autosave_error)


func _row_text(menu: SaveMenu, index: int) -> String:
	return menu.get_row(index).get_shown_text()


# --- Opening -------------------------------------------------------------------------------------------

func test_a_save_point_opens_it_with_the_three_slots_without_pausing() -> void:
	var menu := _menu()
	assert_bool(menu.visible).is_false()
	_use_save_point()
	assert_bool(menu.is_open()).is_true()
	assert_bool(menu.visible).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_int(menu.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	assert_array([_row_text(menu, 0), _row_text(menu, 1), _row_text(menu, 2)]).is_equal(
			["Slot 1 | Empty", "Slot 2 | Empty", "Slot 3 | Empty"])
	assert_bool(menu.has_node("Box/Row3")).is_false()
	assert_str(menu.get_hint()).is_equal("[E] Choose  [Esc] Back")
	assert_array(_opened).is_equal([&"save"])


func test_the_press_that_used_the_save_point_does_not_save() -> void:
	var menu := _menu()
	await _keys.next_frame()
	_use_save_point()
	_keys.press(&"interact")  # same frame as the open
	assert_array(Array(_saves.calls)).is_empty()
	assert_bool(menu.is_open()).is_true()


func test_a_second_save_point_use_while_open_is_ignored() -> void:
	var menu := _menu()
	_use_save_point()
	EventBus.save_point_used.emit(&"loc_demo_yard", &"gate", ERR_FILE_CANT_WRITE)
	assert_str(menu.get_message()).is_empty()  # nor its autosave result
	await _keys.press_later(&"interact")
	assert_array(Array(_saves.calls)).is_equal(["save 1 loc_demo_study rest"])
	assert_array(_opened).is_equal([&"save"])
	assert_bool(menu.is_open()).is_true()
	assert_str(menu.get_message()).is_equal("Saved.")


func test_a_successful_autosave_adds_no_message() -> void:
	var menu := _menu()
	_use_save_point(OK)
	assert_str(menu.get_message()).is_empty()


func test_a_failed_autosave_is_shown_in_words_when_the_menu_opens() -> void:
	var menu := _menu()
	var reasons: Dictionary[Error, String] = {
		ERR_FILE_CANT_WRITE: "Autosave failed. The save file can't be written.",
		ERR_BUSY: "Autosave failed. The game is busy. Try again in a moment.",
		ERR_INVALID_PARAMETER: "Autosave failed. This place can't be saved.",
	}
	for error: Error in reasons:
		_use_save_point(error)
		assert_bool(menu.is_open()).is_true()
		assert_str(menu.get_message()).is_equal(reasons[error])
		await _keys.press_later(&"cancel")
	_use_save_point(OK)  # the next visit's autosave worked: nothing left over
	assert_str(menu.get_message()).is_empty()
	await _keys.press_later(&"interact")  # saving replaces the warning with the result
	assert_str(menu.get_message()).is_equal("Saved.")


# --- Saving --------------------------------------------------------------------------------------------

func test_an_empty_slot_saves_at_once_and_its_row_is_redrawn() -> void:
	var menu := _menu()
	_use_save_point()
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_bool(menu.is_confirming()).is_false()
	assert_array(Array(_saves.calls)).is_equal(["save 2 loc_demo_study rest"])
	assert_str(menu.get_message()).is_equal("Saved.")
	assert_str(_row_text(menu, 1)).is_equal("Slot 2 | Study | 0:12 | 2026-10-31 18:40")
	assert_str(_row_text(menu, 0)).is_equal("Slot 1 | Empty")
	assert_bool(menu.is_open()).is_true()
	await _keys.press_later(&"move_down")
	assert_str(menu.get_message()).is_empty()


func test_an_occupied_slot_asks_before_overwriting() -> void:
	_saves.summaries[1] = FakeSaves.make(1, SaveSlotSummary.Status.READY, &"loc_demo_yard", TIME_B, 1510)
	var menu := _menu()
	_use_save_point()
	await _keys.press_later(&"interact")
	var confirm := menu.get_confirm()
	assert_bool(menu.is_confirming()).is_true()
	assert_str(confirm.get_text()).is_equal("Overwrite Slot 1?\nYard, 0:25, 2026-10-31 18:40")
	assert_array(Array(confirm.get_options())).is_equal(["Overwrite", "Cancel"])
	assert_int(confirm.get_selected()).is_equal(ConfirmBox.CANCEL_INDEX)
	assert_str(confirm.get_hint()).is_equal("[E] Choose  [Esc] Back")
	assert_bool((menu.get_node("Box") as Control).visible).is_true()
	assert_object((menu.get_node("Box") as CanvasItem).modulate).is_equal(MenuStyle.DIMMED)
	assert_array(Array(_saves.calls)).is_empty()
	await _keys.press_later(&"interact")  # Cancel
	assert_bool(menu.is_confirming()).is_false()
	assert_object((menu.get_node("Box") as CanvasItem).modulate).is_equal(Color.WHITE)
	assert_array(Array(_saves.calls)).is_empty()
	assert_str(_row_text(menu, 0)).is_equal("Slot 1 | Yard | 0:25 | 2026-10-31 18:40")
	await _keys.press_later(&"interact")
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"interact")  # Overwrite
	assert_array(Array(_saves.calls)).is_equal(["save 1 loc_demo_study rest"])
	assert_str(menu.get_message()).is_equal("Saved.")
	assert_str(_row_text(menu, 0)).is_equal("Slot 1 | Study | 0:12 | 2026-10-31 18:40")
	assert_bool(menu.is_open()).is_true()


func test_backup_damaged_and_newer_slots_also_ask() -> void:
	_saves.summaries[1] = FakeSaves.make(1, SaveSlotSummary.Status.BACKUP, LOCATION, TIME_B, 60)
	_saves.summaries[2] = FakeSaves.make(2, SaveSlotSummary.Status.DAMAGED)
	_saves.summaries[3] = FakeSaves.make(3, SaveSlotSummary.Status.TOO_NEW)
	var menu := _menu()
	_use_save_point()
	var details: PackedStringArray = ["Study, 0:01, 2026-10-31 18:40", "Damaged — can't be loaded",
			"Made by a newer version"]
	for row: int in 3:
		await _keys.press_later(&"interact")
		assert_bool(menu.is_confirming()).override_failure_message("row %d" % row).is_true()
		assert_str(menu.get_confirm().get_text()).is_equal("Overwrite Slot %d?\n%s" % [row + 1, details[row]])
		await _keys.press_later(&"cancel")
		await _keys.press_later(&"move_down")
	assert_array(Array(_saves.calls)).is_empty()


func test_esc_in_the_question_goes_back_and_esc_again_closes() -> void:
	_saves.summaries[1] = FakeSaves.make(1, SaveSlotSummary.Status.READY, LOCATION, TIME_B, 60)
	var menu := _menu()
	_use_save_point()
	await _keys.press_later(&"interact")
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_confirming()).is_false()
	assert_bool(menu.is_open()).is_true()
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_false()
	assert_array(Array(_saves.calls)).is_empty()


func test_a_failed_save_says_why_and_keeps_the_row() -> void:
	var menu := _menu()
	_use_save_point()
	var reasons: Dictionary[Error, String] = {
		ERR_FILE_CANT_WRITE: "Couldn't save. The save file can't be written.",
		ERR_BUSY: "Couldn't save. The game is busy. Try again in a moment.",
		ERR_UNAVAILABLE: "Couldn't save. Not available right now.",
		ERR_INVALID_PARAMETER: "Couldn't save. This place can't be saved.",
	}
	for error: Error in reasons:
		_saves.save_result = error
		await _keys.press_later(&"interact")
		assert_str(menu.get_message()).is_equal(reasons[error])
		assert_str(_row_text(menu, 0)).is_equal("Slot 1 | Empty")
	assert_int(_saves.calls.size()).is_equal(reasons.size())
	assert_bool(menu.is_open()).is_true()


# --- Closing, input ------------------------------------------------------------------------------------

func test_cancel_closes_and_the_signals_are_sent_once() -> void:
	var menu := _menu()
	_use_save_point()
	await _keys.press_later(&"cancel")
	assert_bool(menu.is_open()).is_false()
	assert_bool(menu.visible).is_false()
	await _keys.press_later(&"cancel")
	_use_save_point()
	await _keys.press_later(&"pause")  # gamepad Start goes back too
	assert_bool(menu.is_open()).is_false()
	assert_array(_opened).is_equal([&"save", &"save"])
	assert_array(_closed).is_equal([&"save", &"save"])


func test_handled_input_never_reaches_the_world() -> void:
	var recorder := Recorder.new()
	_layer.add_child(recorder)
	var menu := _menu()
	await _keys.press_later(&"interact")
	assert_int(recorder.seen).is_equal(1)  # closed: the press passes through
	_use_save_point()
	_keys.press(&"interact")  # the opening frame's press is consumed too
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	await _keys.press_later(&"cancel")
	assert_bool(menu.is_open()).is_false()
	assert_int(recorder.seen).is_equal(1)


func test_one_stick_push_moves_one_step_in_the_list_and_the_question() -> void:
	_saves.summaries[2] = FakeSaves.make(2, SaveSlotSummary.Status.READY, LOCATION, TIME_B, 60)
	var menu := _menu()
	_use_save_point()
	for value: float in [0.3, 0.7, 1.0, 0.9]:
		await _keys.send_later(Keys.axis(value))
	assert_int(menu.get_selected()).is_equal(1)
	await _keys.send_later(Keys.axis(0.0))
	await _keys.press_later(&"interact")
	for value: float in [-0.4, -0.8, -1.0]:
		await _keys.send_later(Keys.axis(value))
	assert_int(menu.get_confirm().get_selected()).is_equal(ConfirmBox.CONFIRM_INDEX)


# --- Layout --------------------------------------------------------------------------------------------

func test_the_box_never_changes_and_sits_in_the_middle() -> void:
	_saves.summaries[2] = FakeSaves.make(2, SaveSlotSummary.Status.BACKUP, LOCATION, TIME_B, 60)
	var menu := _menu()
	_use_save_point()
	await get_tree().process_frame
	var parts: PackedStringArray = ["Box", "Box/Title", "Box/Message", "Box/Hint", "Box/Row0", "Box/Row2",
			"Box/Row1/Place", "Box/Row1/Note", "Confirm", "Confirm/Text", "Confirm/Option0", "Confirm/Hint"]
	var expected: Array[Rect2] = []
	for part: String in parts:
		expected.append((menu.get_node(part) as Control).get_global_rect())
	var viewport: Vector2 = menu.get_viewport_rect().size
	var box := menu.get_node("Box") as Control
	assert_vector(box.size).is_equal(BOX_SIZE)
	assert_vector(box.global_position).is_equal(((viewport - BOX_SIZE) / 2.0).floor())
	await _keys.press_later(&"interact")  # saved
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")  # the question
	await _keys.send_later(Keys.button(JOY_BUTTON_X, true))
	await get_tree().process_frame
	var actual: Array[Rect2] = []
	for part: String in parts:
		actual.append((menu.get_node(part) as Control).get_global_rect())
	assert_array(actual).is_equal(expected)
	assert_str(menu.get_confirm().get_hint()).is_equal("(A) Choose  (B) Back")
	var text := menu.get_node("Confirm/Text") as Label
	assert_int(text.get_visible_line_count()).is_equal(2)
	assert_float(text.get_global_rect().end.y).is_less_equal(
			(menu.get_node("Confirm/Option0") as Control).get_global_rect().position.y)


## The question is an overlay: the panel under it keeps its place, size and visibility (QA S4), and the
## question sits inside the screen over the rows, leaving the title, message line and hint uncovered.
func test_the_panel_stays_put_and_visible_under_the_question() -> void:
	_saves.summaries[1] = FakeSaves.make(1, SaveSlotSummary.Status.READY, LOCATION, TIME_B, 60)
	var menu := _menu()
	_use_save_point()
	await get_tree().process_frame
	var box := menu.get_node("Box") as Control
	var parts: PackedStringArray = ["Box", "Box/Title", "Box/Message", "Box/Hint", "Box/Row0", "Box/Row2"]
	var before_rects: Array[Rect2] = []
	for part: String in parts:
		before_rects.append((menu.get_node(part) as Control).get_global_rect())
	var before_visible: Array[bool] = _visibility(menu, parts)
	await _keys.press_later(&"interact")
	await get_tree().process_frame
	assert_bool(menu.is_confirming()).is_true()
	var during: Array[Rect2] = []
	for part: String in parts:
		during.append((menu.get_node(part) as Control).get_global_rect())
	assert_array(during).is_equal(before_rects)
	assert_array(_visibility(menu, parts)).is_equal(before_visible)
	assert_bool(box.is_visible_in_tree()).is_true()
	var question := (menu.get_node("Confirm") as Control).get_global_rect()
	assert_bool(box.get_global_rect().encloses(question)).is_true()
	for part: String in ["Box/Title", "Box/Message", "Box/Hint"]:
		assert_bool(question.intersects((menu.get_node(part) as Control).get_global_rect())) \
				.override_failure_message("the question covers %s" % part).is_false()
	await _keys.press_later(&"cancel")
	assert_array(_visibility(menu, parts)).is_equal(before_visible)


func _visibility(menu: Control, parts: PackedStringArray) -> Array[bool]:
	var shown: Array[bool] = []
	for part: String in parts:
		shown.append((menu.get_node(part) as CanvasItem).is_visible_in_tree())
	return shown


# --- Freed while open ----------------------------------------------------------------------------------

func test_freed_while_open_it_sends_closed_once() -> void:
	var menu := _menu()
	_use_save_point()
	await _keys.press_later(&"interact")
	menu.free()
	assert_array(_opened).is_equal([&"save"])
	assert_array(_closed).is_equal([&"save"])
	assert_bool(get_tree().paused).is_false()


func test_freed_while_closed_it_sends_nothing() -> void:
	var menu := _menu()
	_use_save_point()
	await _keys.press_later(&"cancel")
	menu.free()
	assert_array(_closed).is_equal([&"save"])
