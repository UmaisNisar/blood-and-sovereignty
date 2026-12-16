extends GdUnitTestSuite
## ConditionEvaluator table tests for the M7 types (TDD §8.4.5, M7 plan D3): ITEM_HELD, QUEST_STATUS_IN,
## QUEST_APPROACH_IN and QUEST_OUTCOME_IN, each with cases that are met and cases that are not, negated
## too; the invalid ones fail loudly and are never met; `any_met`; and WorldView's item and quest state,
## copied from a StoryState and a real QuestBook. Pure: no autoload is touched.

const Fixtures := preload("res://tests/m7/integration_fixtures.gd")
const ITEM := &"item_test_letter"
const OTHER_ITEM := &"item_test_key"
const OPEN := &"quest_test_open"
const DONE := &"quest_test_done"
const NEVER := &"quest_test_never"


func _view() -> WorldView:
	return WorldView.of([&"flag_test_a"], {}, [&"tag_test_a"], [ITEM], {
		OPEN: {"status": QuestStatus.ACTIVE, "approach": &"talk"},
		DONE: {"status": QuestStatus.COMPLETED, "approach": &"investigate", "outcome": &"exposed"},
	})


func _condition(type: ConditionData.Type, subject: StringName, values: Array[StringName] = [],
		negate: bool = false) -> ConditionData:
	return Fixtures.condition(type, subject, values, negate)


## Each case: [name, ConditionData, expected result]. A failure names the case.
func _check(cases: Array) -> void:
	var view := _view()
	for case: Array in cases:
		var met := ConditionEvaluator.is_met(case[1] as ConditionData, view)
		assert_bool(met).override_failure_message("case '%s': expected %s, got %s" % [case[0], case[2], met]) \
				.is_equal(case[2] as bool)


## Runs is_met() inside assert_error, so the expected push_error is consumed; returns the result.
func _is_met_with_error(condition: ConditionData, message: String) -> bool:
	var result: Array[bool] = []
	await assert_error(func() -> void: result.append(ConditionEvaluator.is_met(condition, _view()))) \
			.is_push_error(message)
	return result[0]


func test_item_held() -> void:
	_check([
		["held", _condition(ConditionData.Type.ITEM_HELD, ITEM), true],
		["not held", _condition(ConditionData.Type.ITEM_HELD, OTHER_ITEM), false],
		["negated held", _condition(ConditionData.Type.ITEM_HELD, ITEM, [], true), false],
		["negated not held", _condition(ConditionData.Type.ITEM_HELD, OTHER_ITEM, [], true), true],
	])


func test_quest_status_in() -> void:
	var active: Array[StringName] = [QuestStatus.ACTIVE]
	var finished: Array[StringName] = [QuestStatus.COMPLETED, QuestStatus.FAILED]
	var inactive: Array[StringName] = [QuestStatus.INACTIVE]
	_check([
		["active quest, active listed", _condition(ConditionData.Type.QUEST_STATUS_IN, OPEN, active), true],
		["active quest, not listed", _condition(ConditionData.Type.QUEST_STATUS_IN, OPEN, finished), false],
		["completed among several", _condition(ConditionData.Type.QUEST_STATUS_IN, DONE, finished), true],
		["never started reads inactive", _condition(ConditionData.Type.QUEST_STATUS_IN, NEVER, inactive), true],
		["never started is not active", _condition(ConditionData.Type.QUEST_STATUS_IN, NEVER, active), false],
		["negated, listed", _condition(ConditionData.Type.QUEST_STATUS_IN, OPEN, active, true), false],
		["negated, not listed", _condition(ConditionData.Type.QUEST_STATUS_IN, OPEN, finished, true), true],
	])


func test_quest_approach_in() -> void:
	var talk: Array[StringName] = [&"talk"]
	var others: Array[StringName] = [&"sneak", &"investigate"]
	_check([
		["recorded approach listed", _condition(ConditionData.Type.QUEST_APPROACH_IN, OPEN, talk), true],
		["recorded approach not listed", _condition(ConditionData.Type.QUEST_APPROACH_IN, OPEN, others), false],
		["kept after completion", _condition(ConditionData.Type.QUEST_APPROACH_IN, DONE, others), true],
		["none recorded", _condition(ConditionData.Type.QUEST_APPROACH_IN, NEVER, talk), false],
		["negated, listed", _condition(ConditionData.Type.QUEST_APPROACH_IN, OPEN, talk, true), false],
		["negated, none recorded", _condition(ConditionData.Type.QUEST_APPROACH_IN, NEVER, talk, true), true],
	])


func test_quest_outcome_in() -> void:
	var exposed: Array[StringName] = [&"exposed"]
	var spared: Array[StringName] = [&"spared"]
	_check([
		["recorded outcome listed", _condition(ConditionData.Type.QUEST_OUTCOME_IN, DONE, exposed), true],
		["recorded outcome not listed", _condition(ConditionData.Type.QUEST_OUTCOME_IN, DONE, spared), false],
		["none recorded on an active quest", _condition(ConditionData.Type.QUEST_OUTCOME_IN, OPEN, exposed), false],
		["negated, listed", _condition(ConditionData.Type.QUEST_OUTCOME_IN, DONE, exposed, true), false],
		["negated, none recorded", _condition(ConditionData.Type.QUEST_OUTCOME_IN, OPEN, exposed, true), true],
	])


func test_types_do_not_read_each_others_state() -> void:
	var talk: Array[StringName] = [&"talk"]
	var exposed: Array[StringName] = [&"exposed"]
	var active: Array[StringName] = [QuestStatus.ACTIVE]
	_check([
		["flag id as item", _condition(ConditionData.Type.ITEM_HELD, &"flag_test_a"), false],
		["item id as flag", _condition(ConditionData.Type.FLAG_SET, ITEM), false],
		["item id as quest", _condition(ConditionData.Type.QUEST_STATUS_IN, ITEM, active), false],
		["outcome read as approach", _condition(ConditionData.Type.QUEST_APPROACH_IN, DONE, exposed), false],
		["approach read as outcome", _condition(ConditionData.Type.QUEST_OUTCOME_IN, OPEN, talk), false],
	])


func test_invalid_quest_conditions_fail_loudly_and_are_never_met() -> void:
	var none: Array[StringName] = []
	var misspelt: Array[StringName] = [QuestStatus.ACTIVE, &"done"]
	var empty: Array[StringName] = [&"talk", &""]
	var cases: Array = [
		[ConditionData.Type.QUEST_STATUS_IN, none, "lists no quest statuses"],
		[ConditionData.Type.QUEST_STATUS_IN, misspelt, "lists 'done', which is not a quest status"],
		[ConditionData.Type.QUEST_APPROACH_IN, none, "lists no approaches"],
		[ConditionData.Type.QUEST_APPROACH_IN, empty, "lists an empty value"],
		[ConditionData.Type.QUEST_OUTCOME_IN, none, "lists no outcomes"],
		[ConditionData.Type.QUEST_OUTCOME_IN, empty, "lists an empty value"],
	]
	for case: Array in cases:
		for negate: bool in [false, true]:
			var type: ConditionData.Type = case[0]
			var message := "ConditionEvaluator: %s condition on 'quest_test_open' %s; treated as not met." \
					% [ConditionData.Type.find_key(type), case[2]]
			var met := await _is_met_with_error(_condition(type, OPEN, case[1] as Array[StringName], negate), message)
			assert_bool(met).override_failure_message("%s negate=%s was met" % [message, negate]).is_false()


func test_new_types_with_no_subject_fail_loudly() -> void:
	var active: Array[StringName] = [QuestStatus.ACTIVE]
	for type: ConditionData.Type in [ConditionData.Type.ITEM_HELD, ConditionData.Type.QUEST_STATUS_IN,
			ConditionData.Type.QUEST_APPROACH_IN, ConditionData.Type.QUEST_OUTCOME_IN]:
		for negate: bool in [false, true]:
			var met := await _is_met_with_error(_condition(type, &"", active, negate), "ConditionEvaluator: %s "
					% ConditionData.Type.find_key(type) + "condition on '' has no subject; treated as not met.")
			assert_bool(met).override_failure_message("%s negate=%s was met" % [type, negate]).is_false()


func test_any_met() -> void:
	var view := _view()
	var none: Array[ConditionData] = []
	var one: Array[ConditionData] = [_condition(ConditionData.Type.ITEM_HELD, OTHER_ITEM),
			_condition(ConditionData.Type.ITEM_HELD, ITEM)]
	var neither: Array[ConditionData] = [_condition(ConditionData.Type.ITEM_HELD, OTHER_ITEM),
			_condition(ConditionData.Type.FLAG_SET, &"flag_test_unset")]
	assert_bool(ConditionEvaluator.any_met(none, view)).override_failure_message("empty list").is_false()
	assert_bool(ConditionEvaluator.any_met(one, view)).override_failure_message("one of two").is_true()
	assert_bool(ConditionEvaluator.any_met(neither, view)).override_failure_message("neither").is_false()


func test_world_view_of_without_items_or_quests_reads_none() -> void:
	var view := WorldView.of([], {}, [])
	assert_bool(view.has_item(ITEM)).is_false()
	assert_str(String(view.quest_status(OPEN))).is_equal("inactive")
	assert_str(String(view.quest_approach(OPEN))).is_empty()
	assert_str(String(view.quest_outcome(OPEN))).is_empty()


func test_world_view_of_fills_missing_quest_keys_and_copies_its_inputs() -> void:
	var items: Array[StringName] = [ITEM]
	var entry := {"approach": &"talk"}
	var quests := {OPEN: entry}
	var view := WorldView.of([], {}, [], items, quests)
	items.append(OTHER_ITEM)
	entry["approach"] = &"sneak"
	quests[DONE] = {"status": QuestStatus.COMPLETED}

	assert_str(String(view.quest_status(OPEN))).is_equal("inactive")
	assert_str(String(view.quest_approach(OPEN))).is_equal("talk")
	assert_str(String(view.quest_outcome(OPEN))).is_empty()
	assert_bool(view.has_item(OTHER_ITEM)).is_false()
	assert_str(String(view.quest_status(DONE))).is_equal("inactive")


## from_state() copies the items and every started quest's status, approach and outcome; later changes to
## the state or the book don't show through. Uses a real QuestBook with the fixture registry.
func test_world_view_from_state_copies_items_and_quests() -> void:
	var state := StoryState.new()
	state.add_item(ITEM)
	var book := QuestBook.new(Fixtures.quests())
	book.start(Fixtures.CASE, WorldView.from_state(state, book))
	book.record_approach(Fixtures.CASE, Fixtures.TALK)
	book.record_outcome(Fixtures.CASE, Fixtures.SPARED)
	var view := WorldView.from_state(state, book)

	state.remove_item(ITEM)
	state.add_item(OTHER_ITEM)
	book.record_approach(Fixtures.CASE, Fixtures.INVESTIGATE)
	book.record_outcome(Fixtures.CASE, Fixtures.EXPOSED)
	book.fail(Fixtures.CASE)
	book.start(Fixtures.RECOVERY, WorldView.from_state(state, book))

	assert_bool(view.has_item(ITEM)).is_true()
	assert_bool(view.has_item(OTHER_ITEM)).is_false()
	assert_str(String(view.quest_status(Fixtures.CASE))).is_equal("active")
	assert_str(String(view.quest_approach(Fixtures.CASE))).is_equal("talk")
	assert_str(String(view.quest_outcome(Fixtures.CASE))).is_equal("spared")
	assert_str(String(view.quest_status(Fixtures.RECOVERY))).is_equal("inactive")
	var later := WorldView.from_state(state, book)
	assert_str(String(later.quest_status(Fixtures.CASE))).is_equal("failed")
	assert_str(String(later.quest_approach(Fixtures.CASE))).is_equal("investigate")
	assert_str(String(later.quest_status(Fixtures.RECOVERY))).is_equal("active")


func test_world_view_from_state_without_a_book_reads_every_quest_inactive() -> void:
	var state := StoryState.new()
	state.add_item(ITEM)
	var view := WorldView.from_state(state)
	assert_bool(view.has_item(ITEM)).is_true()
	assert_str(String(view.quest_status(Fixtures.CASE))).is_equal("inactive")
