extends GdUnitTestSuite
## The debug combat clock (TDD §11; M8 plan D13): CombatClock counts play time only while not paused, and
## combat time only while a fight is on, and describes it as "Combat 42 s of 300 s (14%)";
## CombatClockCounter feeds it real time and the `enemies_engaged` group, and is freed in a release build.

const TIMEOUT_FRAMES := 600


func test_play_time_leaves_out_paused_time_and_combat_counts_only_while_engaged() -> void:
	var clock := CombatClock.new()
	clock.advance(10.0, false, false)
	clock.advance(5.0, true, true)  # paused: neither counts
	clock.advance(2.5, false, true)
	clock.advance(0.5, false, true)
	assert_float(clock.play_seconds).is_equal(13.0)
	assert_float(clock.combat_seconds).is_equal(3.0)
	assert_float(clock.share()).is_equal_approx(3.0 / 13.0, 0.000001)


func test_it_describes_whole_seconds_and_a_rounded_percentage() -> void:
	var clock := CombatClock.new()
	assert_str(clock.describe()).is_equal("Combat 0 s of 0 s (0%)")
	clock.advance(258.0, false, false)
	clock.advance(42.0, false, true)
	assert_str(clock.describe()).is_equal("Combat 42 s of 300 s (14%)")
	clock.advance(0.9, false, true)  # 42.9 of 300.9: seconds round down, 14.26% rounds to 14
	assert_str(clock.describe()).is_equal("Combat 42 s of 300 s (14%)")
	var half := CombatClock.new()
	half.advance(1.0, false, true)
	half.advance(1.0, false, false)
	assert_str(half.describe()).is_equal("Combat 1 s of 2 s (50%)")
	var rounding := CombatClock.new()
	rounding.advance(199.0, false, false)
	rounding.advance(1.0, false, true)  # 0.5%: rounds up
	assert_str(rounding.describe()).is_equal("Combat 1 s of 200 s (1%)")


func test_steps_that_are_not_above_zero_change_nothing_and_reset_clears() -> void:
	var clock := CombatClock.new()
	clock.advance(0.0, false, true)
	clock.advance(-3.0, false, true)
	assert_float(clock.play_seconds).is_equal(0.0)
	clock.advance(4.0, false, true)
	clock.reset()
	assert_float(clock.play_seconds).is_equal(0.0)
	assert_float(clock.combat_seconds).is_equal(0.0)


func test_the_counter_follows_the_engaged_group_in_real_time() -> void:
	var counter: CombatClockCounter = auto_free(CombatClockCounter.new())
	counter.debug_build_check = func() -> bool: return true
	add_child(counter)
	assert_bool(counter.is_in_group(CombatClockCounter.GROUP)).is_true()
	assert_bool(counter.in_combat()).is_false()
	var frames: int = 0
	while counter.clock.play_seconds <= 0.0 and frames < TIMEOUT_FRAMES:
		await get_tree().process_frame
		frames += 1
	assert_float(counter.clock.play_seconds).is_greater(0.0)
	assert_float(counter.clock.combat_seconds).is_equal(0.0)
	var enemy: Node = auto_free(Node.new())
	add_child(enemy)
	enemy.add_to_group(CombatClockCounter.ENGAGED_GROUP)
	assert_bool(counter.in_combat()).is_true()
	frames = 0
	while counter.clock.combat_seconds <= 0.0 and frames < TIMEOUT_FRAMES:
		await get_tree().process_frame
		frames += 1
	assert_float(counter.clock.combat_seconds).is_greater(0.0)
	enemy.remove_from_group(CombatClockCounter.ENGAGED_GROUP)
	assert_bool(counter.in_combat()).is_false()
	await get_tree().process_frame
	var combat_then := counter.clock.combat_seconds
	var play_then := counter.clock.play_seconds
	frames = 0
	while counter.clock.play_seconds <= play_then and frames < TIMEOUT_FRAMES:
		await get_tree().process_frame
		frames += 1
	assert_float(counter.clock.combat_seconds).is_equal(combat_then)


func test_the_counter_leaves_out_paused_time() -> void:
	var counter: CombatClockCounter = auto_free(CombatClockCounter.new())
	counter.debug_build_check = func() -> bool: return true
	add_child(counter)
	await get_tree().process_frame
	get_tree().paused = true
	var play_then := counter.clock.play_seconds
	for frame: int in 5:
		await get_tree().process_frame
	assert_float(counter.clock.play_seconds).is_equal(play_then)
	get_tree().paused = false
	var frames: int = 0
	while counter.clock.play_seconds <= play_then and frames < TIMEOUT_FRAMES:
		await get_tree().process_frame
		frames += 1
	assert_float(counter.clock.play_seconds).is_greater(play_then)


func test_a_release_build_frees_the_counter() -> void:
	var counter := CombatClockCounter.new()
	counter.debug_build_check = func() -> bool: return false
	add_child(counter)
	assert_bool(counter.is_queued_for_deletion()).is_true()
	assert_bool(counter.is_in_group(CombatClockCounter.GROUP)).is_false()
	await get_tree().process_frame
	assert_bool(is_instance_valid(counter)).is_false()
