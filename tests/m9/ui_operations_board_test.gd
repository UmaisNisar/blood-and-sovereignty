extends GdUnitTestSuite
## The operations board (M9 plan D5, D16; GDD §1A.5): opened by EventBus.operations_board_requested without
## pausing; at dusk the playable operations ("Tonight": title, template and place, briefing) and the
## assignments ("Assign your contacts": the expected result in words) as notes, planned and cleared through
## NightCycle; at night tonight's plan, read-only; money and the Blood reserve as numbers, notoriety never;
## keyboard and gamepad through named actions; a box that never changes size. Fake NightCycle and
## Headquarters (tests/m9/fixtures/ui_fakes.gd).

const BOARD_SCENE := "res://ui/hq/operations_board.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const BOX_SIZE := Vector2(600, 340)

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle
var _hq: Fakes.FakeHeadquarters
var _board: OperationsBoard
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_opened.clear()
	_closed.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.offered = Fakes.demo_operations()
	_cycle.operation_registry.operations = Fakes.demo_operations()
	_cycle.expectations = {&"op_t_rumour": OperationResult.SUCCESS, &"op_t_ledger": OperationResult.PARTIAL,
			&"op_t_vault": OperationResult.FAILURE}
	_hq = Fakes.FakeHeadquarters.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, _hq]:
		_layer.add_child(node)
	_board = (load(BOARD_SCENE) as PackedScene).instantiate() as OperationsBoard
	_board.night_cycle = _cycle
	_board.headquarters = _hq
	_board.location_registry = Fakes.locations()
	_layer.add_child(_board)


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_layer.free()
	get_tree().paused = false


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _on_closed(menu_id: StringName) -> void:
	_closed.append(menu_id)


func _note_texts(id: StringName) -> PackedStringArray:
	var texts := PackedStringArray()
	for node: Node in _board.get_note(id).find_children("*", "Label", false, false):
		texts.append((node as Label).text)
	return texts


# --- Dusk ------------------------------------------------------------------------------------------------

func test_the_request_opens_it_at_dusk_with_both_columns_without_pausing() -> void:
	EventBus.operations_board_requested.emit()
	assert_bool(_board.is_open()).is_true()
	assert_bool(_board.visible).is_true()
	assert_bool(_board.is_planning()).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_int(_board.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	assert_array(_opened).is_equal([OperationsBoard.MENU_ID])
	assert_array(_board.get_note_ids()).is_equal([&"op_t_seal", &"op_t_guard", &"op_t_rumour", &"op_t_ledger",
			&"op_t_vault"])
	var texts := _board.get_texts()
	# M14 H8: the reserve is left out while nothing on offer or in the roster can change or use it (ReserveUse).
	for expected: String in ["Operations board", "Money 30", "Your approach tonight", "Work for your contacts"]:
		assert_bool(expected in texts).override_failure_message(expected).is_true()
	# M14 G6: a card holds the cursor, title, mark and the template and place; the briefing is in the dossier.
	assert_array(Array(_note_texts(&"op_t_seal"))).is_equal([">", "The broken seal", "", "Investigation, The street"])
	assert_str(_note_texts(&"op_t_guard")[3]).is_equal("Infiltration, The corridor")
	assert_bool("Find out who broke the seal on the letter." in _board.get_dossier()).is_true()
	assert_str(_board.get_hint()).is_equal("[E] Plan  [Esc] Back")


func test_assignments_show_the_expected_result_in_words() -> void:
	_board.open()
	assert_str(_note_texts(&"op_t_rumour")[3]).is_equal("Expected: Favourable")
	assert_str(_note_texts(&"op_t_ledger")[3]).is_equal("Expected: Uncertain")
	assert_str(_note_texts(&"op_t_vault")[3]).is_equal("Expected: Poor")
	# M14 G6: the assignments' cards follow Adrian's approaches in the cards' column; the dossier is to its right.
	await _keys.next_frame()  # the column lays its cards out
	assert_float(_board.get_note(&"op_t_rumour").global_position.y).is_greater(
			_board.get_note(&"op_t_guard").global_position.y)
	assert_float((_board.get_node(^"Box/Dossier") as Control).global_position.x).is_greater(
			_board.get_note(&"op_t_seal").global_position.x + OperationsBoard.CARD_SIZE.x)


func test_interact_plans_the_selected_note_and_again_clears_it() -> void:
	_board.open()
	await _keys.press_later(&"interact")
	assert_str(_cycle.planned).is_equal("op_t_seal")
	assert_str(_board.get_note(&"op_t_seal").get_mark()).is_equal("Planned")
	assert_str(_board.get_message()).is_equal("Planned for tonight.")
	assert_str(_board.get_hint()).is_equal("[E] Clear  [Esc] Back")
	await _keys.press_later(&"interact")
	assert_str(_cycle.planned).is_empty()
	assert_str(_board.get_note(&"op_t_seal").get_mark()).is_empty()
	assert_array(Array(_cycle.calls)).is_equal(["plan op_t_seal", "clear true"])


func test_one_of_each_kind_can_be_planned_and_a_second_playable_replaces_the_first() -> void:
	_board.open()
	await _keys.press_later(&"interact")  # the broken seal
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")  # the quiet guard replaces it
	assert_str(_cycle.planned).is_equal("op_t_guard")
	assert_str(_board.get_note(&"op_t_seal").get_mark()).is_empty()
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	assert_str(_board.get_selected_id()).is_equal("op_t_ledger")
	await _keys.press_later(&"interact")
	assert_str(_cycle.assigned).is_equal("op_t_ledger")
	assert_str(_board.get_note(&"op_t_guard").get_mark()).is_equal("Planned")
	assert_str(_board.get_note(&"op_t_ledger").get_mark()).is_equal("Planned")


func test_left_and_right_jump_between_the_columns_and_selection_does_not_wrap() -> void:
	_board.open()
	await _keys.press_later(&"move_up")
	assert_str(_board.get_selected_id()).is_equal("op_t_seal")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_right")
	assert_str(_board.get_selected_id()).is_equal("op_t_ledger")  # same row, other column
	assert_bool(_board.get_note(&"op_t_ledger").is_selected()).is_true()
	assert_bool(_board.get_note(&"op_t_guard").is_selected()).is_false()
	await _keys.press_later(&"move_left")
	assert_str(_board.get_selected_id()).is_equal("op_t_guard")
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	assert_str(_board.get_selected_id()).is_equal("op_t_vault")  # the last card
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	assert_bool(_board.is_confirm_selected()).is_true()  # then the seal, and no further (M14 G6)


func test_a_refused_plan_says_so() -> void:
	_board.open()
	_cycle.offered = []  # NightCycle no longer offers it
	_board.choose()
	assert_str(_board.get_message()).is_equal("That can't be planned now.")
	assert_str(_cycle.planned).is_empty()


func test_an_empty_board_says_so_and_offers_only_back() -> void:
	_cycle.offered = []
	_board.open()
	assert_array(_board.get_note_ids()).is_empty()
	var texts := _board.get_texts()
	# M14 G6: neutral information, not a dead end (the objective notice and the journal carry the direction).
	assert_bool("Nothing is ready to plan yet." in texts).is_true()
	assert_bool("No work for your contacts yet." in texts).is_true()
	assert_str(_board.get_hint()).is_equal("[Esc] Back")
	await _keys.press_later(&"interact")
	assert_array(Array(_cycle.calls)).is_empty()


## M14 QA (S3): in the slice before Hanne's scene, the empty board names what comes first.
func test_an_empty_board_points_to_the_next_objective() -> void:
	GameState.reset()
	Quests.reset()
	GameState.apply_consequence(&"csq_slice_new_game", &"test")
	_cycle.offered = []
	_board.open()
	var texts := _board.get_texts()
	GameState.reset()
	Quests.reset()
	assert_bool("Nothing is ready to plan yet. Hear out Hanne Toller by the stove." in texts) \
			.override_failure_message(str(texts)).is_true()


# --- Night -----------------------------------------------------------------------------------------------

func test_at_night_it_shows_tonights_plan_read_only() -> void:
	_cycle.planned = &"op_t_guard"
	_cycle.assigned = &"op_t_vault"
	_cycle.offered = []  # at night the board offers nothing; the plan comes from the registry
	_cycle.start_night()
	_board.open()
	assert_bool(_board.is_planning()).is_false()
	assert_array(_board.get_note_ids()).is_equal([&"op_t_guard", &"op_t_vault"])
	assert_bool("Tonight's plan" in _board.get_texts()).is_true()
	assert_str(_board.get_note(&"op_t_guard").get_mark()).is_equal("Planned")
	assert_str(_board.get_hint()).is_equal("[Esc] Back")
	await _keys.press_later(&"interact")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_array(Array(_cycle.calls)).is_empty()
	assert_str(_cycle.planned).is_equal("op_t_guard")


func test_at_night_with_nothing_planned_it_says_so() -> void:
	_cycle.start_night()  # the opening night, or a night begun with no plan
	_board.open()
	var texts := _board.get_texts()
	assert_bool("Nothing planned." in texts).is_true()
	assert_bool("No one assigned." in texts).is_true()


# --- Resources, never notoriety ---------------------------------------------------------------------------

func test_money_and_reserve_are_numbers_and_notoriety_is_never_shown() -> void:
	_hq.money = 41
	_hq.blood_reserve = 17
	_hq.notoriety = 63
	for phase: StringName in [NightPhase.DUSK, NightPhase.NIGHT]:
		_cycle.phase = phase
		_cycle.planned = &"op_t_seal"
		_board.open()
		var texts := _board.get_texts()
		assert_bool("Money 41   Blood reserve 17" in texts).is_true()
		for text: String in texts:
			assert_bool(text.contains("63")).override_failure_message(text).is_false()
			assert_bool(text.to_lower().contains("notoriety")).override_failure_message(text).is_false()
		_board.close()


func test_it_refreshes_when_the_hq_or_the_plan_changes_while_open() -> void:
	_board.open()
	_hq.set_money(75)
	assert_bool("Money 75" in _board.get_texts()).is_true()
	_cycle.planned = &"op_t_guard"
	_cycle.plan_changed.emit()
	assert_str(_board.get_note(&"op_t_guard").get_mark()).is_equal("Planned")
	_board.close()
	_hq.set_money(5)  # closed: no longer listening
	assert_bool(_hq.changed.is_connected(_board.refresh)).is_false()


# --- Menu behaviour ---------------------------------------------------------------------------------------

func test_the_opening_press_is_ignored_and_back_closes_it_once() -> void:
	await _keys.next_frame()
	EventBus.operations_board_requested.emit()
	_keys.press(&"interact")  # same frame as the open
	assert_array(Array(_cycle.calls)).is_empty()
	EventBus.operations_board_requested.emit()  # already open: ignored
	assert_array(_opened).is_equal([OperationsBoard.MENU_ID])
	await _keys.press_later(&"cancel")
	assert_bool(_board.is_open()).is_false()
	assert_bool(_board.visible).is_false()
	assert_array(_closed).is_equal([OperationsBoard.MENU_ID])


func test_gamepad_buttons_drive_it_and_the_hint_follows_the_device() -> void:
	_board.open()
	await _keys.send_later(Keys.button(JOY_BUTTON_A, true))
	_keys.send(Keys.button(JOY_BUTTON_A, false))
	assert_str(_cycle.planned).is_equal("op_t_seal")
	assert_str(_board.get_hint()).contains("(A)")
	await _keys.send_later(Keys.button(JOY_BUTTON_B, true))
	assert_bool(_board.is_open()).is_false()


func test_freed_while_open_it_still_sends_menu_closed() -> void:
	_board.open()
	_board.free()
	assert_array(_closed).is_equal([OperationsBoard.MENU_ID])


func test_the_box_never_changes_size() -> void:
	var box := _board.get_node(^"Box") as Panel
	_board.open()
	assert_vector(box.size).is_equal(BOX_SIZE)
	_board.choose()
	_cycle.offered = []
	_board.refresh()
	assert_vector(box.size).is_equal(BOX_SIZE)
	for id: StringName in [&"op_t_seal"]:
		assert_object(_board.get_note(id)).is_null()
