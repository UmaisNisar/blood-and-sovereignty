extends GdUnitTestSuite
## M14 addendum 4 (H8): the HQ's Blood reserve is shown only while it is in play (ReserveUse): a known recruit
## could still be turned, an operation on offer changes it, or it has already moved from its start. In the slice
## (Ida can't be turned, no slice operation touches it) it stays hidden; the demo recruit brings it back.


class StubHq extends Node:
	var reserve: int = 20

	func get_blood_reserve() -> int:
		return reserve


class StubCycle extends Node:
	var operations: Array[OperationData] = []

	func available_operations() -> Array[OperationData]:
		return operations


func before_test() -> void:
	Roster.reset()


func after_test() -> void:
	Roster.reset()


func _operation(reserve_change: int) -> OperationData:
	var outcome := OutcomeData.new()
	outcome.blood_reserve = reserve_change
	var operation := OperationData.new()
	operation.outcomes = [outcome]
	return operation


func test_untouched_reserve_with_nothing_to_use_it_is_hidden() -> void:
	var hq := auto_free(StubHq.new()) as StubHq
	var cycle := auto_free(StubCycle.new()) as StubCycle
	cycle.operations = [_operation(0)]
	assert_bool(ReserveUse.in_play(hq, Roster, cycle)).is_false()


func test_an_operation_that_changes_it_brings_it_in_play() -> void:
	var hq := auto_free(StubHq.new()) as StubHq
	var cycle := auto_free(StubCycle.new()) as StubCycle
	cycle.operations = [_operation(0), _operation(15)]
	assert_bool(ReserveUse.in_play(hq, Roster, cycle)).is_true()


func test_a_moved_reserve_stays_shown() -> void:
	var hq := auto_free(StubHq.new()) as StubHq
	hq.reserve = 35
	assert_bool(ReserveUse.in_play(hq, null, null)).is_true()


func test_ida_cannot_be_turned_so_the_slice_keeps_it_hidden() -> void:
	assert_int(Roster.set_state_from_story(&"recruit_slice_ida", RecruitState.MET)).is_equal(OK)
	assert_bool(Roster.can_turn_someone()).is_false()
	assert_bool(ReserveUse.in_play(auto_free(StubHq.new()) as StubHq, Roster, null)).is_false()


func test_a_known_turnable_recruit_brings_it_in_play() -> void:
	assert_bool(Roster.can_turn_someone()).is_false()
	assert_int(Roster.set_state_from_story(&"recruit_demo_recruit", RecruitState.MET)).is_equal(OK)
	assert_bool(Roster.can_turn_someone()).is_true()
	assert_bool(ReserveUse.in_play(auto_free(StubHq.new()) as StubHq, Roster, null)).is_true()


func test_a_refused_recruit_does_not() -> void:
	assert_int(Roster.set_state_from_story(&"recruit_demo_recruit", RecruitState.REFUSED)).is_equal(OK)
	assert_bool(Roster.can_turn_someone()).is_false()
