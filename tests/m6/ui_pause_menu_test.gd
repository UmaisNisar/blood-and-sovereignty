extends GdUnitTestSuite
## The pause menu (M6 plan D7): when `pause` opens it, pausing the tree, resuming, Esc never closing and
## reopening in one press, the load menu and the quit confirmation under it, the opening press, consumed
## input, one step per stick push, the hint, and a box that never changes. Uses a fake SaveManager.

const PAUSE_SCENE := "res://ui/menus/pause_menu.tscn"
const SAVE_SCENE := "res://ui/menus/save_menu.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeSaves := preload("res://tests/m6/fixtures/ui_fake_save_manager.gd")
const BOX_SIZE := Vector2(208, 112)  # M12: four rows (Audio added)


## Counts the menu presses that reach it. Added before the menus, so it sees only what they let through.
class Recorder extends Node:
	var seen: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		for action: StringName in [&"interact", &"move_down", &"pause", &"cancel"]:
			if event.is_action_pressed(action):
				seen += 1


var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _saves: FakeSaves
var _transitioning: bool = false
var _quits: int = 0
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_saves = FakeSaves.new()
	_transitioning = false
	_quits = 0
	_opened.clear()
	_closed.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)


## Freed at once, not queued: a menu left in the tree would also answer the next test's presses.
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


func _pause_menu() -> PauseMenu:
	var menu := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseMenu
	menu.save_manager = _saves
	menu.transition_check = func() -> bool: return _transitioning
	menu.quit_handler = func() -> void: _quits += 1
	_layer.add_child(menu)
	return menu


func _save_menu() -> SaveMenu:
	var menu := (load(SAVE_SCENE) as PackedScene).instantiate() as SaveMenu
	menu.save_manager = _saves
	_layer.add_child(menu)
	return menu


## Opens `menu` with `pause` in a later frame and checks it opened.
func _open(menu: PauseMenu) -> void:
	await _keys.press_later(&"pause")
	assert_bool(menu.is_open()).is_true()


func _box(menu: PauseMenu) -> Panel:
	return menu.get_node("Box") as Panel


# --- Opening, pausing, resuming ------------------------------------------------------------------------

func test_pause_opens_the_menu_and_pauses_the_tree() -> void:
	var menu := _pause_menu()
	assert_bool(menu.visible).is_false()
	assert_int(menu.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	await _keys.press_later(&"pause")
	assert_bool(menu.is_open()).is_true()
	assert_bool(menu.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_array(Array(menu.get_item_texts())).is_equal(["Resume", "Load", "Settings", "Quit"])
	assert_int(menu.get_selected()).is_equal(PauseMenu.Item.RESUME)
	assert_array(_opened).is_equal([&"pause"])
	assert_array(_closed).is_empty()


func test_resume_unpauses_and_closes_once() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await _keys.press_later(&"interact")
	assert_bool(menu.is_open()).is_false()
	assert_bool(menu.visible).is_false()
	assert_bool(get_tree().paused).is_false()
	await _keys.press_later(&"interact")
	assert_array(_opened).is_equal([&"pause"])
	assert_array(_closed).is_equal([&"pause"])


func test_pause_and_cancel_both_resume() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await _keys.press_later(&"pause")
	assert_bool(menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	await _open(menu)
	await _keys.press_later(&"cancel")
	assert_bool(menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	await _keys.press_later(&"cancel")  # cancel alone never opens it
	assert_bool(menu.is_open()).is_false()
	assert_array(_opened).is_equal([&"pause", &"pause"])
	assert_array(_closed).is_equal([&"pause", &"pause"])


func test_the_opening_press_does_not_also_close_it() -> void:
	var menu := _pause_menu()
	await _keys.next_frame()
	_keys.press(&"pause")
	_keys.press(&"pause")  # same frame as the open
	_keys.send(Keys.key(KEY_ESCAPE, true))
	assert_bool(menu.is_open()).is_true()
	assert_array(_opened).is_equal([&"pause"])


func test_esc_closes_the_menu_without_reopening_it() -> void:
	var menu := _pause_menu()
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_true()
	await _keys.tap_key_later(KEY_ESCAPE)  # Esc is `pause` and `cancel`: one press, one effect
	assert_bool(menu.is_open()).is_false()
	await _keys.next_frame()
	await _keys.next_frame()
	assert_bool(menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_array(_opened).is_equal([&"pause"])
	assert_array(_closed).is_equal([&"pause"])
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_true()


func test_gamepad_start_opens_and_b_resumes() -> void:
	var menu := _pause_menu()
	await _keys.send_later(Keys.button(JOY_BUTTON_START, true))
	assert_bool(menu.is_open()).is_true()
	assert_str(menu.get_hint()).is_equal("(A) Choose  (B) Resume")
	await _keys.send_later(Keys.button(JOY_BUTTON_START, false))
	await _keys.send_later(Keys.button(JOY_BUTTON_B, true))
	assert_bool(menu.is_open()).is_false()


# --- When it may open ----------------------------------------------------------------------------------

func test_it_does_not_open_while_something_else_is_up() -> void:
	var menu := _pause_menu()
	var cases: Array[Array] = [
		[func() -> void: EventBus.dialogue_started.emit(&"char_x"),
				func() -> void: EventBus.dialogue_ended.emit(&"char_x")],
		[func() -> void: EventBus.inspect_requested.emit(PackedStringArray(["A page."])),
				func() -> void: EventBus.inspect_closed.emit()],
		[func() -> void: EventBus.menu_opened.emit(&"debug"), func() -> void: EventBus.menu_closed.emit(&"debug")],
		[func() -> void: EventBus.menu_opened.emit(&"save"), func() -> void: EventBus.menu_closed.emit(&"save")],
		[func() -> void: _transitioning = true, func() -> void: _transitioning = false],
		[func() -> void: _saves.busy = true, func() -> void: _saves.busy = false],
	]
	for i: int in cases.size():
		(cases[i][0] as Callable).call()
		await _keys.press_later(&"pause")
		assert_bool(menu.is_open()).override_failure_message("case %d opened" % i).is_false()
		assert_bool(get_tree().paused).is_false()
		(cases[i][1] as Callable).call()
		await _keys.press_later(&"pause")
		assert_bool(menu.is_open()).override_failure_message("case %d stayed shut" % i).is_true()
		await _keys.press_later(&"pause")
		assert_bool(menu.is_open()).is_false()
	assert_int(_opened.count(&"pause")).is_equal(cases.size())


func test_it_does_not_open_in_the_frame_a_blocker_closed() -> void:
	var menu := _pause_menu()
	EventBus.menu_opened.emit(&"debug")
	await _keys.next_frame()
	EventBus.menu_closed.emit(&"debug")
	_keys.press(&"pause")
	assert_bool(menu.is_open()).is_false()
	await _keys.press_later(&"pause")
	assert_bool(menu.is_open()).is_true()


## Esc in the save menu closes it and doesn't open the pause menu, whichever of the two gets input first.
func test_esc_in_the_save_menu_closes_only_the_save_menu() -> void:
	for save_first: bool in [true, false]:
		var save: SaveMenu = _save_menu() if save_first else null
		var pause := _pause_menu()
		if not save_first:
			save = _save_menu()
		EventBus.save_point_used.emit(&"loc_demo_study", &"rest", OK)
		assert_bool(save.is_open()).is_true()
		await _keys.tap_key_later(KEY_ESCAPE)
		assert_bool(save.is_open()).override_failure_message("save first: %s" % save_first).is_false()
		assert_bool(pause.is_open()).override_failure_message("save first: %s" % save_first).is_false()
		assert_bool(get_tree().paused).is_false()
		save.free()
		pause.free()
	assert_array(_opened).is_equal([&"save", &"save"])
	assert_array(_closed).is_equal([&"save", &"save"])


# --- Load and quit -------------------------------------------------------------------------------------

func test_load_opens_the_load_menu_and_esc_goes_back_one_step() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	var load_menu := menu.get_load_menu()
	assert_bool(load_menu.is_open()).is_true()
	assert_bool(_box(menu).visible).is_false()
	assert_array(_opened).is_equal([&"pause", &"load"])
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(load_menu.is_open()).is_false()
	assert_bool(menu.is_open()).is_true()
	assert_bool(_box(menu).visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_int(menu.get_selected()).is_equal(PauseMenu.Item.LOAD)
	assert_array(_closed).is_equal([&"load"])
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_false()
	assert_array(_opened).is_equal([&"pause", &"load"])
	assert_array(_closed).is_equal([&"load", &"pause"])


func test_a_load_that_starts_closes_both_menus() -> void:
	_saves.summaries[2] = FakeSaves.make(2, SaveSlotSummary.Status.READY, &"loc_demo_study", 1_793_653_440, 60)
	var menu := _pause_menu()
	await _open(menu)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	for _i: int in 2:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_array(Array(_saves.calls)).is_equal(["load 2"])
	assert_array(_saves.paused_at_load).is_equal([false])
	assert_bool(menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_array(_closed).is_equal([&"load", &"pause"])


func test_quit_asks_first_and_cancel_is_selected() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	var confirm := menu.get_confirm()
	assert_bool(confirm.is_asking()).is_true()
	assert_str(confirm.get_text()).is_equal("Quit? Progress since your last save will be lost.")
	assert_array(Array(confirm.get_options())).is_equal(["Quit", "Cancel"])
	assert_int(confirm.get_selected()).is_equal(ConfirmBox.CANCEL_INDEX)
	await _keys.press_later(&"interact")  # Cancel
	assert_bool(confirm.is_asking()).is_false()
	assert_bool(menu.is_open()).is_true()
	assert_int(_quits).is_equal(0)
	await _keys.press_later(&"interact")
	await _keys.tap_key_later(KEY_ESCAPE)  # back from the question, not out of the menu
	assert_bool(confirm.is_asking()).is_false()
	assert_bool(menu.is_open()).is_true()
	assert_int(_quits).is_equal(0)
	await _keys.press_later(&"interact")
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"interact")
	assert_int(_quits).is_equal(1)


# --- Input ---------------------------------------------------------------------------------------------

func test_one_stick_push_moves_one_step() -> void:
	var menu := _pause_menu()
	await _open(menu)
	for value: float in [0.3, 0.6, 0.9, 1.0, 0.95, 0.8]:
		await _keys.send_later(Keys.axis(value))
	assert_int(menu.get_selected()).is_equal(1)
	await _keys.send_later(Keys.axis(0.1))  # back inside the dead zone: released
	for value: float in [0.5, 1.0]:
		await _keys.send_later(Keys.axis(value))
	assert_int(menu.get_selected()).is_equal(2)
	await _keys.send_later(Keys.key(KEY_W, true))
	await _keys.send_later(Keys.key(KEY_W, true, true))  # a held key's echoes don't move it
	assert_int(menu.get_selected()).is_equal(1)


func test_handled_input_never_reaches_the_world() -> void:
	var recorder := Recorder.new()
	_layer.add_child(recorder)
	var menu := _pause_menu()
	await _keys.press_later(&"interact")
	assert_int(recorder.seen).is_equal(1)  # closed: the press passes through
	await _open(menu)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"cancel")
	await _keys.tap_key_later(KEY_ESCAPE)  # reopens it
	await _keys.press_later(&"interact")
	assert_bool(menu.is_open()).is_false()
	assert_int(recorder.seen).is_equal(1)


# --- Layout --------------------------------------------------------------------------------------------

func test_the_box_never_changes_and_sits_in_the_middle() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await get_tree().process_frame
	var parts: PackedStringArray = ["Box", "Box/Title", "Box/Hint", "Box/Item0", "Box/Item2", "Confirm"]
	var expected: Array[Rect2] = _rects(menu, parts)
	var viewport: Vector2 = menu.get_viewport_rect().size
	assert_vector(_box(menu).size).is_equal(BOX_SIZE)
	assert_vector(_box(menu).global_position).is_equal(((viewport - BOX_SIZE) / 2.0).floor())
	await _keys.send_later(Keys.button(JOY_BUTTON_X, true))  # the hint changes to the gamepad's
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")  # the quit question
	await get_tree().process_frame
	assert_array(_rects(menu, parts)).is_equal(expected)
	assert_vector((menu.get_node("Confirm") as Control).size).is_equal(Vector2(288, 96))


## The quit question is an overlay: the box under it keeps its place, size and visibility (QA S4) and only
## dims; its title stays uncovered above the question.
func test_the_box_stays_put_and_visible_under_the_quit_question() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await get_tree().process_frame
	var parts: PackedStringArray = ["Box", "Box/Title", "Box/Hint", "Box/Item0", "Box/Item2"]
	var before_rects: Array[Rect2] = _rects(menu, parts)
	var box := _box(menu)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	await get_tree().process_frame
	assert_bool(menu.get_confirm().is_asking()).is_true()
	assert_array(_rects(menu, parts)).is_equal(before_rects)
	assert_bool(box.is_visible_in_tree()).is_true()
	assert_object(box.modulate).is_equal(MenuStyle.DIMMED)
	var question := menu.get_confirm().get_global_rect()
	assert_bool(question.intersects((menu.get_node("Box/Title") as Control).get_global_rect())).is_false()
	await _keys.press_later(&"cancel")
	assert_bool(box.is_visible_in_tree()).is_true()
	assert_object(box.modulate).is_equal(Color.WHITE)
	assert_array(_rects(menu, parts)).is_equal(before_rects)


# --- Freed while open ----------------------------------------------------------------------------------

func test_freed_while_open_it_unpauses_and_sends_closed_once() -> void:
	var menu := _pause_menu()
	await _open(menu)
	menu.free()
	assert_bool(get_tree().paused).is_false()
	assert_array(_opened).is_equal([&"pause"])
	assert_array(_closed).is_equal([&"pause"])


func test_freed_with_the_load_menu_open_both_send_closed_once() -> void:
	var menu := _pause_menu()
	await _open(menu)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_bool(menu.get_load_menu().is_open()).is_true()
	menu.free()
	assert_bool(get_tree().paused).is_false()
	assert_array(_closed).is_equal([&"load", &"pause"])


func test_freed_it_leaves_a_pause_it_did_not_make() -> void:
	var menu := _pause_menu()
	get_tree().paused = true  # paused by something else before the menu opened
	menu.open()
	assert_bool(menu.is_open()).is_true()
	menu.free()
	assert_bool(get_tree().paused).is_true()
	assert_array(_opened).is_equal([&"pause"])
	assert_array(_closed).is_equal([&"pause"])


func _rects(menu: Control, parts: PackedStringArray) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for part: String in parts:
		rects.append((menu.get_node(part) as Control).get_global_rect())
	return rects
