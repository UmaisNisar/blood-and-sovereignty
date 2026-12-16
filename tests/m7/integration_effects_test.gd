extends GdUnitTestSuite
## ConsequenceApplier table tests for the M7 effects (TDD §8.4.5, M7 plan D1, D3): GIVE_ITEM and TAKE_ITEM
## on the StoryState; START_QUEST, COMPLETE_OBJECTIVE, RECORD_APPROACH, RECORD_OUTCOME and FAIL_QUEST on a
## real QuestBook with the fixture registry. Each has a case that changes state as authored and a case
## that must not. With no book, quest effects are reported and skipped and the story effects around them
## still apply. The applier leaves the book's follow-ups queued: running them is ConsequenceRunner's job.
## Pure: no autoload is touched.

const Fixtures := preload("res://tests/m7/integration_fixtures.gd")
const SOURCE := Fixtures.SOURCE
const CASE := Fixtures.CASE

var _log: Fixtures.Log


func before_test() -> void:
	_log = Fixtures.Log.new()


func after_test() -> void:
	OS.remove_logger(_log)


func _apply(effects: Array[StoryEffectData], state: StoryState, book: QuestBook) -> void:
	ConsequenceApplier.apply(Fixtures.consequence(&"csq_test", effects), state, SOURCE, book)


## Applies with the log attached, so the book's own errors and warnings can be counted.
func _apply_logged(effects: Array[StoryEffectData], state: StoryState, book: QuestBook) -> void:
	OS.add_logger(_log)
	_apply(effects, state, book)
	OS.remove_logger(_log)


func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	return Fixtures.effect(type, subject, value)


func _book() -> QuestBook:
	return QuestBook.new(Fixtures.quests())


## A book with the case quest active.
func _active_book(state: StoryState) -> QuestBook:
	var book := _book()
	book.start(CASE, WorldView.from_state(state, book))
	return book


func test_give_item() -> void:
	var state := StoryState.new()
	_apply([_effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM)], state, null)
	assert_bool(state.has_item(Fixtures.ITEM)).is_true()
	assert_bool(state.has_item(Fixtures.OTHER_ITEM)).is_false()


func test_give_item_already_held_changes_nothing() -> void:
	var state := StoryState.new()
	state.add_item(Fixtures.ITEM)
	var revision := state.get_revision()
	_apply([_effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM)], state, null)
	assert_array(state.item_ids()).is_equal([Fixtures.ITEM])
	assert_int(state.get_revision()).is_equal(revision)


func test_give_item_with_no_subject_is_reported_and_skipped() -> void:
	var state := StoryState.new()
	await assert_error(func() -> void: _apply([_effect(StoryEffectData.Type.GIVE_ITEM, &"")], state, null)) \
			.is_push_error("ConsequenceApplier: 'csq_test' has a GIVE_ITEM effect with no subject; skipped.")
	assert_bool(state.is_empty()).is_true()


func test_take_item() -> void:
	var state := StoryState.new()
	state.add_item(Fixtures.ITEM)
	state.add_item(Fixtures.OTHER_ITEM)
	_apply([_effect(StoryEffectData.Type.TAKE_ITEM, Fixtures.ITEM)], state, null)
	assert_array(state.item_ids()).is_equal([Fixtures.OTHER_ITEM])


func test_take_item_not_held_changes_nothing() -> void:
	var state := StoryState.new()
	state.add_item(Fixtures.OTHER_ITEM)
	var revision := state.get_revision()
	_apply([_effect(StoryEffectData.Type.TAKE_ITEM, Fixtures.ITEM)], state, null)
	assert_array(state.item_ids()).is_equal([Fixtures.OTHER_ITEM])
	assert_int(state.get_revision()).is_equal(revision)


func test_start_quest() -> void:
	var state := StoryState.new()
	var book := _book()
	_apply([_effect(StoryEffectData.Type.START_QUEST, CASE)], state, book)
	assert_str(String(book.status(CASE))).is_equal("active")
	assert_str(String(book.status(Fixtures.GATED))).is_equal("inactive")


func test_start_quest_whose_start_conditions_fail_changes_nothing() -> void:
	var state := StoryState.new()
	var book := _book()
	var revision := book.get_revision()
	_apply_logged([_effect(StoryEffectData.Type.START_QUEST, Fixtures.GATED)], state, book)
	assert_str(String(book.status(Fixtures.GATED))).is_equal("inactive")
	assert_int(book.get_revision()).is_equal(revision)
	assert_int(_log.errors_containing("quest_test_gated")).is_equal(1)


## The view START_QUEST checks is built when it runs, so an item given earlier in the same bundle counts.
func test_start_quest_sees_the_effects_before_it() -> void:
	var state := StoryState.new()
	var book := _book()
	_apply([_effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM),
			_effect(StoryEffectData.Type.START_QUEST, Fixtures.GATED)], state, book)
	assert_str(String(book.status(Fixtures.GATED))).is_equal("active")


func test_complete_objective() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply([_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.CLUE)], state, book)
	assert_bool(book.is_objective_done(CASE, Fixtures.CLUE)).is_true()
	assert_bool(book.is_objective_done(CASE, Fixtures.WITNESS)).is_false()


func test_complete_objective_on_an_inactive_quest_changes_nothing() -> void:
	var state := StoryState.new()
	var book := _book()
	_apply_logged([_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.CLUE)], state, book)
	assert_bool(book.is_objective_done(CASE, Fixtures.CLUE)).is_false()
	assert_str(String(book.status(CASE))).is_equal("inactive")
	assert_int(_log.errors_containing("quest_test_case")).is_equal(1)


func test_record_approach() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply([_effect(StoryEffectData.Type.RECORD_APPROACH, CASE, Fixtures.TALK)], state, book)
	assert_str(String(book.approach(CASE))).is_equal("talk")


func test_record_approach_the_quest_does_not_declare_changes_nothing() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply_logged([_effect(StoryEffectData.Type.RECORD_APPROACH, CASE, &"fight")], state, book)
	assert_str(String(book.approach(CASE))).is_empty()
	assert_int(_log.errors_containing("fight")).is_equal(1)


func test_record_outcome() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply([_effect(StoryEffectData.Type.RECORD_OUTCOME, CASE, Fixtures.EXPOSED)], state, book)
	assert_str(String(book.outcome(CASE))).is_equal("exposed")


func test_record_outcome_the_quest_does_not_declare_changes_nothing() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply_logged([_effect(StoryEffectData.Type.RECORD_OUTCOME, CASE, &"forgiven")], state, book)
	assert_str(String(book.outcome(CASE))).is_empty()
	assert_int(_log.errors_containing("forgiven")).is_equal(1)


func test_fail_quest_fails_it_and_queues_on_fail() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply([_effect(StoryEffectData.Type.FAIL_QUEST, CASE)], state, book)
	assert_str(String(book.status(CASE))).is_equal("failed")
	assert_array(book.take_pending_consequences()) \
			.is_equal([{"id": &"csq_test_case_lost", "source": Fixtures.FROM_FAILED}])
	assert_bool(state.has_choice(Fixtures.TAG_LOST)).override_failure_message("the applier ran a follow-up") \
			.is_false()


func test_fail_quest_that_is_not_active_changes_nothing() -> void:
	var state := StoryState.new()
	var book := _book()
	_apply_logged([_effect(StoryEffectData.Type.FAIL_QUEST, CASE)], state, book)
	assert_str(String(book.status(CASE))).is_equal("inactive")
	assert_array(book.take_pending_consequences()).is_empty()
	assert_int(_log.errors_containing("quest_test_case")).is_equal(1)


## COMPLETE_OBJECTIVE, RECORD_APPROACH and RECORD_OUTCOME need the id in `value`: the applier refuses
## them before the book sees them.
func test_quest_effects_with_no_value_are_reported_and_skipped() -> void:
	for type: StoryEffectData.Type in [StoryEffectData.Type.COMPLETE_OBJECTIVE,
			StoryEffectData.Type.RECORD_APPROACH, StoryEffectData.Type.RECORD_OUTCOME]:
		var state := StoryState.new()
		var book := _active_book(state)
		var revision := book.get_revision()
		await assert_error(func() -> void: _apply([_effect(type, CASE)], state, book)).is_push_error(
				"ConsequenceApplier: 'csq_test' has a %s effect on 'quest_test_case' with no value; skipped."
				% StoryEffectData.Type.find_key(type))
		assert_int(book.get_revision()).override_failure_message("%s changed the book" % type).is_equal(revision)


## No Quests autoload (some unit tests): every quest effect is reported and skipped; the story effects
## around them still apply, in order.
func test_without_a_book_quest_effects_are_reported_and_skipped() -> void:
	var quest_types: Array[StoryEffectData.Type] = [StoryEffectData.Type.START_QUEST,
			StoryEffectData.Type.COMPLETE_OBJECTIVE, StoryEffectData.Type.RECORD_APPROACH,
			StoryEffectData.Type.RECORD_OUTCOME, StoryEffectData.Type.FAIL_QUEST]
	for type: StoryEffectData.Type in quest_types:
		var state := StoryState.new()
		await assert_error(func() -> void: _apply([_effect(StoryEffectData.Type.SET_FLAG, Fixtures.FLAG),
				_effect(type, CASE, &"x"), _effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM)], state, null)) \
				.is_push_error("ConsequenceApplier: 'csq_test' has a %s effect on 'quest_test_case', but there is "
				% StoryEffectData.Type.find_key(type) + "no quest book; skipped.")
		assert_bool(state.has_flag(Fixtures.FLAG)).is_true()
		assert_bool(state.has_item(Fixtures.ITEM)).is_true()


## The last required objective completes the quest; its follow-ups are queued, not run, by the applier.
func test_completion_queues_follow_ups_for_the_caller() -> void:
	var state := StoryState.new()
	var book := _active_book(state)
	_apply([_effect(StoryEffectData.Type.RECORD_APPROACH, CASE, Fixtures.TALK),
			_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.WITNESS),
			_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.CONFRONT)], state, book)
	assert_str(String(book.status(CASE))).is_equal("completed")
	assert_array(book.take_pending_consequences()).is_equal([
		{"id": &"csq_test_talk_done", "source": Fixtures.FROM_APPROACH},
		{"id": &"csq_test_case_closed", "source": Fixtures.FROM_COMPLETED},
	])
	assert_array(state.choices()).is_empty()


func test_apply_effects_matches_apply() -> void:
	var effects: Array[StoryEffectData] = [_effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM),
			_effect(StoryEffectData.Type.START_QUEST, Fixtures.GATED)]
	var by_bundle := StoryState.new()
	var bundle_book := _book()
	_apply(effects, by_bundle, bundle_book)
	var by_list := StoryState.new()
	var list_book := _book()
	ConsequenceApplier.apply_effects(effects, &"debug", by_list, SOURCE, list_book)
	assert_array(by_list.item_ids()).is_equal(by_bundle.item_ids())
	assert_dict(list_book.to_dict()).is_equal(bundle_book.to_dict())
	assert_str(String(list_book.status(Fixtures.GATED))).is_equal("active")
