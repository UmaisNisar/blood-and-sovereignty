extends GdUnitTestSuite
## The operations board's "Who goes" row (M10 plan E8; Q-17): while an assignment is planned, a row under the
## right column says who carries it out, "Your contacts" or an assignable recruit by name and loyalty band word
## (never a number); at dusk `interact` on it plans the next option through NightCycle.plan_assignee and the
## assignment's expected result follows; at night it is read-only. Fake NightCycle, Headquarters and Roster.

const BOARD_SCENE := "res://ui/hq/operations_board.tscn"
const Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const MARA := &"recruit_t_mara"
const IVO := &"recruit_t_ivo"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _cycle: Fakes.FakeCycle
var _hq: M9Fakes.FakeHeadquarters
var _roster: Fakes.FakeRoster
var _board: OperationsBoard


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_cycle = Fakes.FakeCycle.new()
	_cycle.offered = M9Fakes.demo_operations()
	_cycle.operation_registry.operations = M9Fakes.demo_operations()
	_cycle.expectations = {&"op_t_ledger": OperationResult.PARTIAL}
	_cycle.assignee_results = {MARA: OperationResult.SUCCESS}
	_hq = M9Fakes.FakeHeadquarters.new()
	_roster = Fakes.FakeRoster.new()
	_roster.put(Fakes.recruit(MARA), "Mara", RecruitState.RECRUITED, 47)
	_roster.put(Fakes.recruit(IVO), "Ivo", RecruitState.ACTIVE, 91)
	_roster.put(Fakes.recruit(&"recruit_t_sel"), "Sel", RecruitState.TRANSITIONING, 50)
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, _hq, _roster]:
		_layer.add_child(node)
	_board = (load(BOARD_SCENE) as PackedScene).instantiate() as OperationsBoard
	_board.night_cycle = _cycle
	_board.headquarters = _hq
	_board.roster = _roster
	_board.location_registry = M9Fakes.locations()
	_layer.add_child(_board)


func after_test() -> void:
	_layer.free()


func _expected(id: StringName) -> String:
	return (_board.get_note(id).get_node(^"Line") as Label).text


func test_without_a_planned_assignment_there_is_no_row() -> void:
	_board.open()
	assert_bool(_board.has_assignee_row()).is_false()
	assert_str(_board.get_assignee_line()).is_empty()
	for _i: int in 8:
		await _keys.press_later(&"move_down")
	assert_bool(_board.is_confirm_selected()).is_true()  # past the last note: the seal (M14 G6), no row
	assert_bool(_board.is_assignee_selected()).is_false()


func test_who_goes_cycles_through_the_contacts_and_the_assignable_recruits_and_the_expectation_follows() -> void:
	_board.open()
	_board.select_note(&"op_t_ledger")
	await _keys.press_later(&"interact")  # plan the assignment
	assert_str(_board.get_assignee_line()).is_equal("Who goes: Your contacts")
	assert_str(_expected(&"op_t_ledger")).is_equal("Expected: Uncertain")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	assert_bool(_board.is_assignee_selected()).is_true()
	assert_bool(_board.get_note(&"op_t_vault").is_selected()).is_false()
	var tag := _board.get_choice_controls()[_board.get_choice_controls().size() - 2] as OperationCard
	assert_bool(tag.is_selected()).is_true()  # the "Who goes" tag is a card of its own (M14 G6)
	assert_str(_board.get_hint()).is_equal("[E] Change  [Esc] Back")
	await _keys.press_later(&"interact")
	assert_str(_cycle.assignee).is_equal(MARA)
	assert_str(_board.get_assignee_line()).is_equal("Who goes: Mara, steady")
	assert_str(_expected(&"op_t_ledger")).is_equal("Expected: Favourable")
	assert_bool(_board.is_assignee_selected()).is_true()  # the row keeps the cursor
	await _keys.press_later(&"interact")
	assert_str(_board.get_assignee_line()).is_equal("Who goes: Ivo, devoted")  # never Sel: transitioning
	await _keys.press_later(&"interact")
	assert_str(_board.get_assignee_line()).is_equal("Who goes: Your contacts")
	assert_array(Array(_cycle.calls).slice(1)).is_equal(["assignee %s" % MARA, "assignee %s" % IVO, "assignee "])
	for text: String in _board.get_texts():
		if text.begins_with("Who goes"):
			assert_object(RegEx.create_from_string("[0-9]").search(text)).override_failure_message(text).is_null()


func test_left_from_the_row_goes_back_to_the_left_column() -> void:
	_cycle.assigned = &"op_t_rumour"
	_board.open()
	for _i: int in 5:  # M14 G6: the seal follows the row, so one press fewer
		await _keys.press_later(&"move_down")
	assert_bool(_board.is_assignee_selected()).is_true()
	await _keys.press_later(&"move_left")
	assert_str(_board.get_selected_id()).is_equal("op_t_guard")


func test_at_night_the_row_is_read_only() -> void:
	_cycle.assigned = &"op_t_vault"
	_cycle.assignee = MARA
	_cycle.offered = []
	_cycle.start_night()
	_board.open()
	assert_str(_board.get_assignee_line()).is_equal("Who goes: Mara, steady")
	assert_bool(_board.is_assignee_choosable()).is_false()
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	_board.choose_next_assignee()
	assert_array(Array(_cycle.calls)).is_empty()
	assert_str(_board.get_hint()).is_equal("[Esc] Back")
