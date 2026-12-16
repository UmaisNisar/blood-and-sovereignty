extends GdUnitTestSuite
## Continue (M13 plan H1; agent E): with no save it is unavailable (dimmed, skipped by the cursor, doing nothing);
## with a test save it is selected first and hands over a Main that loads the newest slot instead of starting its
## own trip. The newest of any slot (the autosave included) is a pure choice over the slots' summaries. Saves only
## under the test folder (tests/m13/flow_fixtures.gd).

const Flow := preload("res://tests/m13/flow_fixtures.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const Status := SaveSlotSummary.Status

var _flow := Flow.new()
var _keys := Keys.new()
var _title: TitleScreen = null
var _main: Node = null
var _switched: Array[Node] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_flow.begin()
	_switched.clear()


func after_test() -> void:
	if is_instance_valid(_title):
		_title.free()
	_title = null
	if is_instance_valid(_main):
		_main.free()
	_main = null
	for node: Node in _switched:
		if is_instance_valid(node):
			node.free()
	_switched.clear()
	_flow.end()


func test_with_no_saves_continue_is_unavailable() -> void:
	_open_title()
	assert_bool(_title.can_continue()).is_false()
	assert_int(_title.get_continue_slot()).is_equal(GameStart.NO_SLOT)
	assert_array(Array(_title.get_item_texts())).is_equal(["New Game", "Continue", "Quit"])
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.NEW_GAME)
	var row := _title.get_panel().get_node(^"Item1") as Label
	assert_object(row.get_theme_color(&"font_color")).is_equal(TitleScreen.STONE_3)
	await _keys.press_later(&"move_down")
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.QUIT)
	await _keys.press_later(&"move_up")
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.NEW_GAME)
	_title.continue_game()
	assert_array(_switched).is_empty()
	assert_bool(_title.is_starting()).is_false()


func test_with_a_test_save_continue_loads_it() -> void:
	GameState.set_flag(&"flag_m13_flow_saved")
	assert_int(SaveManager.save_checkpoint(2, Flow.HQ, Flow.HQ_SPAWN)).is_equal(OK)
	GameState.reset()
	SaveManager.clear_last_checkpoint()
	_open_title()
	assert_bool(_title.can_continue()).is_true()
	assert_int(_title.get_continue_slot()).is_equal(2)
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.CONTINUE)
	await _keys.press_later(&"interact")
	await _keys.wait_until(func() -> bool: return _switched.size() == 1)
	assert_int(_switched.size()).is_equal(1)
	_main = _switched.pop_back()
	assert_int(int(_main.get(&"start_slot"))).is_equal(2)
	var loads: Array[Array] = []
	SaveManager.load_finished.connect(func(slot: int, error: Error) -> void: loads.append([slot, error]),
			CONNECT_ONE_SHOT)
	add_child(_main)
	await _keys.wait_until(func() -> bool: return not loads.is_empty(), 240)
	assert_array(loads).is_equal([[2, OK]])
	assert_bool(GameState.has_flag(&"flag_m13_flow_saved")).is_true()
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(Flow.HQ))
	assert_dict(SaveManager.get_last_checkpoint()).is_equal({"location_id": Flow.HQ, "spawn_id": Flow.HQ_SPAWN})


func test_continue_starts_a_new_end_card_session() -> void:
	assert_int(SaveManager.save_checkpoint(1, Flow.HQ, Flow.HQ_SPAWN)).is_equal(OK)
	SliceEndCard._shown_in_session = true
	_open_title()
	_title.continue_game()
	assert_int(_switched.size()).is_equal(1)
	assert_bool(SliceEndCard.shown_in_session()).is_false()


## Review: a Continue whose load is refused after all (the file vanished) goes back to the title with a notice,
## never to Main's demo street. Here Main is not the current scene, so it only leaves the notice and travels nowhere.
func test_a_refused_continue_returns_to_the_title_with_a_notice_not_the_demo_street() -> void:
	_main = GameStart.make_main(null, 1)  # Slot 1 is empty in the test folder.
	assert_bool((_main.get(&"start_slot_refused") as Callable).is_valid()).is_true()
	add_child(_main)
	await _keys.wait_until(func() -> bool: return not TitleScreen.pending_notice.is_empty(), 30)
	await _keys.next_frame()
	assert_str(TitleScreen.pending_notice).is_equal(TitleScreen.LOAD_FAILED_NOTICE)
	assert_object(SceneRouter.current_location()).is_null()
	assert_bool(SceneRouter.is_transitioning()).is_false()
	_open_title()
	assert_str(_title.get_notice_text()).is_equal(TitleScreen.LOAD_FAILED_NOTICE)
	assert_str(TitleScreen.pending_notice).is_empty()
	var fresh := GameStart.make_main(null, GameStart.NO_SLOT)
	assert_bool((fresh.get(&"start_slot_refused") as Callable).is_valid()).is_false()
	fresh.free()


func test_the_newest_loadable_slot_wins_the_autosave_included() -> void:
	assert_int(GameStart.newest_of([_summary(0, Status.READY, 300), _summary(1, Status.READY, 200)])).is_equal(0)
	assert_int(GameStart.newest_of([_summary(0, Status.READY, 100), _summary(1, Status.READY, 200),
			_summary(2, Status.DAMAGED, 999), _summary(3, Status.BACKUP, 150)])).is_equal(1)
	assert_int(GameStart.newest_of([_summary(0, Status.TOO_NEW, 500), _summary(3, Status.BACKUP, 150)])) \
			.is_equal(3)
	# Equal times: the earlier slot in the list, so the result is stable.
	assert_int(GameStart.newest_of([_summary(1, Status.READY, 200), _summary(2, Status.READY, 200)])).is_equal(1)
	assert_int(GameStart.newest_of([_summary(0, Status.EMPTY, 0), _summary(1, Status.DAMAGED, 9)])) \
			.is_equal(GameStart.NO_SLOT)
	var none: Array[SaveSlotSummary] = []
	assert_int(GameStart.newest_of(none)).is_equal(GameStart.NO_SLOT)


func _summary(slot: int, status: Status, saved_at: int) -> SaveSlotSummary:
	var summary := SaveSlotSummary.new()
	summary.slot = slot
	summary.status = status
	summary.saved_at_unix = saved_at
	return summary


func _open_title() -> void:
	_title = (load(Flow.TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	_title.new_game_data = Flow.data()
	_title.scene_switcher = func(main: Node) -> void: _switched.append(main)
	_title.quit_handler = func() -> void: pass
	add_child(_title)
