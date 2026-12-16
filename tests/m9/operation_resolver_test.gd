extends GdUnitTestSuite
## OperationResolver (M9 plan D7): tables for both resolvers, covering success, partial success and failure
## (a Done-when item). Playable: failure wins, then success, then progress; nothing met fails. Assignment:
## score = rating + intel + band modifier (wavering −1, steady 0, devoted +1); score ≥ difficulty succeeds,
## one short is partial, lower fails. Deterministic: the same inputs always give the same result.

const S := OperationResult.SUCCESS
const P := OperationResult.PARTIAL
const F := OperationResult.FAILURE


func test_resolve_playable_table() -> void:
	# [succeeded, failed, progressed, expected]
	var table: Array[Array] = [
		[true, false, false, S],
		[true, false, true, S],
		[false, false, true, P],
		[false, false, false, F],
		[false, true, false, F],
		[false, true, true, F],
		[true, true, false, F],
		[true, true, true, F],
	]
	for row: Array in table:
		assert_str(String(OperationResolver.resolve_playable(row[0], row[1], row[2]))) \
				.override_failure_message("resolve_playable(%s, %s, %s)" % [row[0], row[1], row[2]]) \
				.is_equal(String(row[3]))


func test_resolve_assignment_table() -> void:
	# [difficulty, rating, band, intel, expected]
	var table: Array[Array] = [
		# The demo assignee (rating 2, steady) against the demo difficulties 2, 3 and 4 (plan D15).
		[2, 2, &"steady", 0, S],
		[3, 2, &"steady", 0, P],
		[4, 2, &"steady", 0, F],
		# The Map room's +1 intel moves each one step up.
		[2, 2, &"steady", 1, S],
		[3, 2, &"steady", 1, S],
		[4, 2, &"steady", 1, P],
		# Loyalty bands.
		[3, 2, &"devoted", 0, S],
		[3, 2, &"wavering", 0, F],
		[2, 2, &"wavering", 0, P],
		[4, 2, &"devoted", 1, S],
		# Well above the difficulty is still success; far below is failure.
		[1, 5, &"steady", 0, S],
		[6, 1, &"wavering", 0, F],
		# Edges: difficulty 0, a rating of 0.
		[0, 0, &"wavering", 0, P],
		[0, 0, &"steady", 0, S],
	]
	for row: Array in table:
		assert_str(String(OperationResolver.resolve_assignment(row[0], row[1], row[2], row[3]))) \
				.override_failure_message("resolve_assignment(%s, %s, %s, %s)" % [row[0], row[1], row[2], row[3]]) \
				.is_equal(String(row[4]))


func test_band_modifiers_are_the_plan_values() -> void:
	assert_int(OperationResolver.band_modifier(&"wavering")).is_equal(-1)
	assert_int(OperationResolver.band_modifier(&"steady")).is_equal(0)
	assert_int(OperationResolver.band_modifier(&"devoted")).is_equal(1)


func test_an_unknown_band_is_reported_and_counts_as_steady() -> void:
	var results: Array[StringName] = []
	await assert_error(func() -> void: results.append(OperationResolver.resolve_assignment(3, 2, &"loyal", 0))) \
			.is_push_error("OperationResolver: 'loyal' is not a loyalty band; counted as steady.")
	assert_str(String(results[0])).is_equal(String(P))


func test_the_same_inputs_always_give_the_same_result() -> void:
	for attempt: int in 50:
		assert_str(String(OperationResolver.resolve_assignment(3, 2, &"steady", 0))).is_equal(String(P))
		assert_str(String(OperationResolver.resolve_playable(false, false, true))).is_equal(String(P))
