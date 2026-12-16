extends GdUnitTestSuite
## The AudioDirector's pure rules (M12 plan G4): MusicRules (which music, fast fades, the combat hold) and
## FootstepCadence (a step per stride walked, none while still, none across a placement).

const HOLD := MusicRules.COMBAT_RELEASE_SECONDS


func test_desired_music_table() -> void:
	# [location music, dawn report open, combat] -> music.
	var table: Array[Array] = [
		[AudioIds.MUS_TOWN, false, false, AudioIds.MUS_TOWN],
		[AudioIds.MUS_HQ, false, false, AudioIds.MUS_HQ],
		[&"", false, false, &""],
		[AudioIds.MUS_TOWN, false, true, AudioIds.MUS_COMBAT],
		[&"", false, true, AudioIds.MUS_COMBAT],
		[AudioIds.MUS_HQ, true, false, AudioIds.MUS_DAWN],
		[AudioIds.MUS_TOWN, true, true, AudioIds.MUS_DAWN],
		[&"", true, false, AudioIds.MUS_DAWN],
	]
	for row: Array in table:
		assert_str(String(MusicRules.desired(row[0], row[1], row[2]))).override_failure_message(str(row)) \
				.is_equal(String(row[3]))
	# [location music, dawn report open, combat, the dawn sting has ended] -> music: a report left open after
	# its sting falls through to the location's music, never silence.
	var after_sting: Array[Array] = [
		[AudioIds.MUS_HQ, true, false, true, AudioIds.MUS_HQ],
		[AudioIds.MUS_HQ, true, false, false, AudioIds.MUS_DAWN],
		[AudioIds.MUS_TOWN, true, true, true, AudioIds.MUS_COMBAT],
		[AudioIds.MUS_HQ, false, false, true, AudioIds.MUS_HQ],
	]
	for row: Array in after_sting:
		assert_str(String(MusicRules.desired(row[0], row[1], row[2], row[3]))) \
				.override_failure_message(str(row)).is_equal(String(row[4]))


func test_only_entering_combat_is_fast() -> void:
	var table: Array[Array] = [
		[AudioIds.MUS_TOWN, AudioIds.MUS_COMBAT, true],
		[&"", AudioIds.MUS_COMBAT, true],
		[AudioIds.MUS_COMBAT, AudioIds.MUS_COMBAT, false],
		[AudioIds.MUS_COMBAT, AudioIds.MUS_TOWN, false],
		[AudioIds.MUS_COMBAT, AudioIds.MUS_DAWN, false],
		[AudioIds.MUS_HQ, AudioIds.MUS_DAWN, false],
		[AudioIds.MUS_DAWN, AudioIds.MUS_HQ, false],
		[AudioIds.MUS_TOWN, &"", false],
	]
	for row: Array in table:
		assert_bool(MusicRules.is_fast(row[0], row[1])).override_failure_message(str(row)).is_equal(row[2])


func test_the_combat_hold_is_full_while_engaged_then_counts_down_to_zero() -> void:
	assert_float(HOLD).is_equal_approx(3.0, 0.0001)
	# [engaged, hold left before, delta] -> hold left after, still combat.
	var table: Array[Array] = [
		[true, 0.0, 0.016, HOLD, true],
		[true, 1.0, 5.0, HOLD, true],
		[false, HOLD, 1.0, HOLD - 1.0, true],
		[false, 0.5, 0.5, 0.0, false],
		[false, 0.2, 1.0, 0.0, false],
		[false, 0.0, 0.016, 0.0, false],
		[false, 1.0, -1.0, 1.0, true],  # a negative delta never extends the hold
	]
	for row: Array in table:
		var left: float = MusicRules.step_release(row[0], row[1], row[2])
		assert_float(left).override_failure_message(str(row)).is_equal_approx(row[3], 0.0001)
		assert_bool(MusicRules.in_combat(row[0], left)).override_failure_message(str(row)).is_equal(row[4])


func test_the_stride_follows_the_walk_cycle() -> void:
	# 0.3 s per footfall: 6 frames at 10 fps, two footfalls a cycle. At Adrian's 56 px/s, 16.8 px.
	assert_float(FootstepCadence.stride_for(56.0)).is_equal_approx(16.8, 0.0001)
	assert_float(FootstepCadence.stride_for(0.0)).is_equal(1.0)


func test_a_footstep_every_stride_walked_the_first_after_half_a_stride() -> void:
	var cadence := FootstepCadence.new(10.0)
	var steps: Array[int] = []
	assert_bool(cadence.update(Vector2.ZERO, true)).is_false()  # starts tracking
	for px: int in range(1, 41):
		if cadence.update(Vector2(px, 0), true):
			steps.append(px)
	assert_array(steps).is_equal([5, 15, 25, 35])


func test_no_footstep_while_standing_still_or_not_walking() -> void:
	var cadence := FootstepCadence.new(10.0)
	for _i: int in 100:
		assert_bool(cadence.update(Vector2(3, 3), true)).is_false()  # walking into a wall: no distance
	for px: int in 100:
		assert_bool(cadence.update(Vector2(px, 0), false)).is_false()  # moving, but not walking


func test_stopping_restarts_the_cadence() -> void:
	var cadence := FootstepCadence.new(10.0)
	var steps: int = 0
	for px: int in range(0, 13):
		steps += int(cadence.update(Vector2(px, 0), true))
	assert_int(steps).is_equal(1)  # at 5 px; 7 px into the next stride
	cadence.update(Vector2(12, 0), false)
	steps = 0
	var first: int = -1
	for px: int in range(12, 30):
		if cadence.update(Vector2(px, 0), true):
			steps += 1
			first = px if first < 0 else first
	assert_int(first).is_equal(17)  # half a stride after starting again, not 3 px


func test_a_placement_jump_makes_no_footstep() -> void:
	var cadence := FootstepCadence.new(10.0)
	cadence.update(Vector2.ZERO, true)
	assert_bool(cadence.update(Vector2(200, 0), true)).is_false()
	assert_bool(cadence.update(Vector2(204, 0), true)).is_false()
	assert_bool(cadence.update(Vector2(206, 0), true)).is_true()  # 6 px walked after the jump: past half
