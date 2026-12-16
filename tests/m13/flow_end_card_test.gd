extends GdUnitTestSuite
## The end-of-slice card (M13 plan H2; agent E): shown when the dawn report closes (EventBus.menu_closed with
## DawnReportScreen.MENU_ID) while the fixture's end flag is set; never without the flag, never for another menu,
## never when the data's end flag is empty; once per session (a New Game starts a new one). While open it is a menu
## (menu_opened/closed once each) and pauses the tree. "Continue playing" closes it; "Return to title" calls the
## title handler (a stand-in here, so no test changes scenes).

const Flow := preload("res://tests/m13/flow_fixtures.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")

var _flow := Flow.new()
var _keys := Keys.new()
var _card: SliceEndCard = null
var _to_title: int = 0
var _closed: Array[bool] = []
var _opened_ids: Array[StringName] = []
var _closed_ids: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_flow.begin()
	_to_title = 0
	_closed.clear()
	_opened_ids.clear()
	_closed_ids.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)


func after_test() -> void:
	if is_instance_valid(_card):
		_card.free()
	_card = null
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_flow.end()


func test_it_shows_only_with_the_flag_and_only_once() -> void:
	_make_card(Flow.data())
	_report_closed()
	assert_bool(_card.is_open()).override_failure_message("shown without the flag").is_false()
	GameState.set_flag(Flow.END_FLAG)
	EventBus.menu_closed.emit(&"pause")
	assert_bool(_card.is_open()).override_failure_message("shown for another menu").is_false()
	_report_closed()
	assert_bool(_card.is_open()).is_true()
	assert_str(_card.get_title_text()).is_equal("The end of the test night")
	assert_str(_card.get_lines_text()).is_equal("A first line.\nA second line.")
	assert_array(Array(_card.get_item_texts())).is_equal(["Continue playing", "Return to title"])
	assert_int(_card.get_selected()).is_equal(SliceEndCard.Item.CONTINUE)
	assert_bool(get_tree().paused).is_true()
	assert_array(_opened_ids).is_equal([SliceEndCard.MENU_ID])
	await _keys.press_later(&"interact")
	assert_bool(_card.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_array(_closed).is_equal([false])
	assert_int(_to_title).is_equal(0)
	assert_int(_closed_ids.count(SliceEndCard.MENU_ID)).is_equal(1)
	_report_closed()
	assert_bool(_card.is_open()).override_failure_message("shown twice in a session").is_false()
	SliceEndCard.reset_session()
	_report_closed()
	assert_bool(_card.is_open()).override_failure_message("a new session shows it again").is_true()


func test_return_to_title_calls_the_title_handler() -> void:
	_make_card(Flow.data())
	GameState.set_flag(Flow.END_FLAG)
	_report_closed()
	await _keys.press_later(&"move_down")
	assert_int(_card.get_selected()).is_equal(SliceEndCard.Item.TITLE)
	await _keys.press_later(&"interact")
	assert_int(_to_title).is_equal(1)
	assert_array(_closed).is_equal([true])
	assert_bool(get_tree().paused).is_false()


func test_back_means_continue_playing_and_the_opening_press_is_ignored() -> void:
	_make_card(Flow.data())
	GameState.set_flag(Flow.END_FLAG)
	_report_closed()
	_keys.press(&"interact")  # Same frame as the opening: ignored.
	assert_bool(_card.is_open()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(_card.is_open()).is_false()
	assert_array(_closed).is_equal([false])


func test_never_when_the_end_flag_is_empty() -> void:
	var no_flag := Flow.data()
	no_flag.end_flag = &""
	_make_card(no_flag)
	GameState.set_flag(Flow.END_FLAG)
	_report_closed()
	assert_bool(_card.is_open()).is_false()
	assert_bool(_card.should_show()).is_false()


func test_the_box_is_fixed_and_inside_the_view() -> void:
	_make_card(Flow.data())
	var box := _card.get_box()
	var lines := box.get_node(^"Lines") as Label
	var lines_rect := Rect2(lines.position, lines.size)
	assert_vector(box.size).is_equal(SliceEndCard.BOX_SIZE)
	assert_bool(Rect2(0, 0, 640, 360).encloses(Rect2(box.position, box.size))).is_true()
	GameState.set_flag(Flow.END_FLAG)
	var long := Flow.data()
	var many := PackedStringArray()
	for i: int in 30:
		many.append("A long line of the ending that keeps going and going so that it has to wrap at least once.")
	long.end_lines = many
	_card.new_game_data = long
	_report_closed()
	await get_tree().process_frame
	assert_vector(box.size).is_equal(SliceEndCard.BOX_SIZE)
	assert_object(Rect2(lines.position, lines.size)).is_equal(lines_rect)


func _make_card(data: NewGameData) -> void:
	_card = (load(Flow.CARD_SCENE) as PackedScene).instantiate() as SliceEndCard
	_card.new_game_data = data
	_card.title_handler = func() -> void: _to_title += 1
	_card.closed.connect(func(to_title: bool) -> void: _closed.append(to_title))
	add_child(_card)


func _report_closed() -> void:
	EventBus.menu_closed.emit(DawnReportScreen.MENU_ID)


func _on_opened(id: StringName) -> void:
	_opened_ids.append(id)


func _on_closed(id: StringName) -> void:
	_closed_ids.append(id)
