extends GdUnitTestSuite
## DawnResolution (M9 plan D7, D12; TDD §8.3 steps 1–2): the assignment first, then the playable operation,
## both read from the one WorldView; each entry carries its outcome (or null); an unknown or wrong-kind id
## is reported and skipped; nothing planned gives no entries. Fixture operations only (night_fixtures.gd).

const Fixtures := preload("res://tests/m9/fixtures/night_fixtures.gd")

var _registry: OperationRegistry


func before_test() -> void:
	_registry = Fixtures.operations()


func _view(flags: Array[StringName]) -> WorldView:
	return WorldView.of(flags, {}, [])


func _resolve(operation: StringName, assignment: StringName, flags: Array[StringName] = [],
		intel: int = 0) -> Array[DawnResolution.Entry]:
	return DawnResolution.resolve(operation, assignment, _registry, _view(flags), intel, 2, &"steady")


func _summary(entries: Array[DawnResolution.Entry]) -> Array[Array]:
	var rows: Array[Array] = []
	for entry: DawnResolution.Entry in entries:
		rows.append([entry.operation.id, entry.result,
				entry.outcome.report_text if entry.outcome != null else "<none>"])
	return rows


func test_the_assignment_comes_first_then_the_playable_operation() -> void:
	assert_array(_summary(_resolve(Fixtures.PLAY, Fixtures.EASY, [Fixtures.FLAG_WON]))).is_equal([
		[Fixtures.EASY, OperationResult.SUCCESS, "Easy done."],
		[Fixtures.PLAY, OperationResult.SUCCESS, "Play won."],
	])


func test_playable_results_follow_the_conditions() -> void:
	# [flags, expected result, expected text]
	var table: Array[Array] = [
		[[Fixtures.FLAG_WON], OperationResult.SUCCESS, "Play won."],
		[[Fixtures.FLAG_CLUE], OperationResult.PARTIAL, "Play half."],
		[[Fixtures.FLAG_WON, Fixtures.FLAG_LOST], OperationResult.FAILURE, "Play lost."],
		[[Fixtures.FLAG_LOST, Fixtures.FLAG_CLUE], OperationResult.FAILURE, "Play lost."],
		[[], OperationResult.FAILURE, "Play lost."],
	]
	for row: Array in table:
		var flags: Array[StringName] = []
		flags.assign(row[0])
		assert_array(_summary(_resolve(Fixtures.PLAY, &"", flags))).override_failure_message(str(row[0])) \
				.is_equal([[Fixtures.PLAY, row[1], row[2]]])


func test_assignments_reach_success_partial_and_failure_and_intel_moves_them_up() -> void:
	assert_array(_summary(_resolve(&"", Fixtures.EASY))).is_equal([[Fixtures.EASY, OperationResult.SUCCESS, "Easy done."]])
	assert_array(_summary(_resolve(&"", Fixtures.MID))).is_equal([[Fixtures.MID, OperationResult.PARTIAL, "Mid half."]])
	assert_array(_summary(_resolve(&"", Fixtures.HARD))).is_equal([[Fixtures.HARD, OperationResult.FAILURE, "Hard failed."]])
	# One intel: HARD is one short (partial), and it has no outcome for that result.
	assert_array(_summary(_resolve(&"", Fixtures.HARD, [], 1))).is_equal([[Fixtures.HARD, OperationResult.PARTIAL, "<none>"]])


func test_nothing_planned_gives_no_entries() -> void:
	assert_array(_resolve(&"", &"")).is_empty()


func test_an_unknown_id_is_reported_and_skipped() -> void:
	var entries: Array = []
	await assert_error(func() -> void: entries.append_array(_resolve(&"op_test_gone", Fixtures.EASY))) \
			.is_push_error("DawnResolution: 'op_test_gone' is not in the operation registry; skipped.")
	assert_int(entries.size()).is_equal(1)
	assert_str(String((entries[0] as DawnResolution.Entry).operation.id)).is_equal(String(Fixtures.EASY))


func test_an_id_of_the_wrong_kind_is_reported_and_skipped() -> void:
	var entries: Array = []
	await assert_error(func() -> void: entries.append_array(_resolve(Fixtures.EASY, &""))) \
			.is_push_error("DawnResolution: 'op_test_easy' is an assignment, not a playable operation; skipped.")
	assert_array(entries).is_empty()
	await assert_error(func() -> void: entries.append_array(_resolve(&"", Fixtures.PLAY))) \
			.is_push_error("DawnResolution: 'op_test_play' is a playable operation, not an assignment; skipped.")
	assert_array(entries).is_empty()


func test_a_playable_operation_with_no_success_conditions_never_succeeds() -> void:
	var operation := OperationData.new()
	operation.id = &"op_test_empty"
	assert_str(String(DawnResolution.resolve_playable(operation, _view([])))).is_equal(String(OperationResult.FAILURE))
