extends GdUnitTestSuite
## NightClock (M9 plan D3): whole seconds left rounded up, a whole-second change event, first light once per
## night, dawn at 0 (which stops it), nothing while stopped, restore and set_seconds_left.

const SECOND := NightClock.EVENT_SECOND
const LIGHT := NightClock.EVENT_FIRST_LIGHT
const DAWN := NightClock.EVENT_DAWN


func _clock(seconds: int, running: bool) -> NightClock:
	var clock := NightClock.new(480, 90)
	clock.restore(seconds, running)
	return clock


func test_a_new_clock_is_full_and_stopped() -> void:
	var clock := NightClock.new(480, 90)
	assert_int(clock.seconds_left()).is_equal(480)
	assert_bool(clock.is_running()).is_false()
	assert_bool(clock.is_first_light()).is_false()
	assert_array(clock.tick(5.0)).is_empty()
	assert_int(clock.seconds_left()).is_equal(480)


func test_tick_table() -> void:
	# [seconds left before, running, delta, events, seconds left after, running after, first light after]
	var table: Array[Array] = [
		[480, true, 0.25, [], 480, true, false],
		[480, true, 1.0, [SECOND], 479, true, false],
		[480, true, 2.5, [SECOND], 478, true, false],
		[92, true, 1.0, [SECOND], 91, true, false],
		[91, true, 1.0, [SECOND, LIGHT], 90, true, true],
		[95, true, 30.0, [SECOND, LIGHT], 65, true, true],
		[90, true, 1.0, [SECOND], 89, true, true],
		[1, true, 1.0, [SECOND, DAWN], 0, false, true],
		[2, true, 100.0, [SECOND, DAWN], 0, false, true],
		[300, true, 1000.0, [SECOND, LIGHT, DAWN], 0, false, true],
		[0, true, 0.0, [DAWN], 0, false, true],
		[300, false, 10.0, [], 300, false, false],
		[300, true, -1.0, [], 300, true, false],
		[300, true, NAN, [], 300, true, false],
	]
	for row: Array in table:
		var clock := _clock(row[0], row[1])
		var events := clock.tick(row[2])
		var what := "from %s (running %s) by %s" % [row[0], row[1], row[2]]
		assert_array(events).override_failure_message("events " + what).is_equal(row[3])
		assert_int(clock.seconds_left()).override_failure_message("seconds " + what).is_equal(row[4])
		assert_bool(clock.is_running()).override_failure_message("running " + what).is_equal(row[5])
		assert_bool(clock.is_first_light()).override_failure_message("first light " + what).is_equal(row[6])


func test_a_whole_night_sends_each_second_once_first_light_once_and_dawn_once() -> void:
	var clock := NightClock.new(480, 90)
	clock.start()
	var seconds := 0
	var lights := 0
	var dawns := 0
	for frame: int in 480 * 60 + 10:
		for event: StringName in clock.tick(1.0 / 60.0):
			match event:
				SECOND:
					seconds += 1
				LIGHT:
					lights += 1
				DAWN:
					dawns += 1
	assert_int(seconds).is_equal(480)
	assert_int(lights).is_equal(1)
	assert_int(dawns).is_equal(1)
	assert_int(clock.seconds_left()).is_equal(0)
	assert_bool(clock.is_running()).is_false()


func test_start_and_stop_full_rearm_first_light() -> void:
	var clock := _clock(10, true)
	assert_bool(clock.is_first_light()).is_true()
	clock.start()
	assert_int(clock.seconds_left()).is_equal(480)
	assert_bool(clock.is_running()).is_true()
	assert_bool(clock.is_first_light()).is_false()
	clock.restore(10, true)
	clock.stop_full()
	assert_int(clock.seconds_left()).is_equal(480)
	assert_bool(clock.is_running()).is_false()
	assert_bool(clock.is_first_light()).is_false()


func test_restore_clamps_and_counts_first_light_as_passed() -> void:
	var clock := _clock(900, true)
	assert_int(clock.seconds_left()).is_equal(480)
	clock.restore(-4, false)
	assert_int(clock.seconds_left()).is_equal(0)
	clock.restore(90, true)
	assert_bool(clock.is_first_light()).is_true()
	assert_array(clock.tick(1.0)).is_equal([SECOND])


func test_set_seconds_left_reports_what_it_passed_and_keeps_running() -> void:
	var clock := _clock(480, true)
	assert_array(clock.set_seconds_left(200)).is_equal([SECOND])
	assert_array(clock.set_seconds_left(200)).is_empty()
	assert_array(clock.set_seconds_left(60)).is_equal([SECOND, LIGHT])
	assert_array(clock.set_seconds_left(30)).is_equal([SECOND])
	assert_bool(clock.is_running()).is_true()
	assert_array(clock.set_seconds_left(300)).is_equal([SECOND])
	assert_bool(clock.is_first_light()).is_false()
	assert_array(clock.set_seconds_left(0)).is_equal([SECOND, LIGHT])
	assert_bool(clock.is_running()).is_true()
	assert_array(clock.tick(0.0)).is_equal([DAWN])
	var stopped := _clock(480, false)
	stopped.set_seconds_left(1000)
	assert_int(stopped.seconds_left()).is_equal(480)
	assert_bool(stopped.is_running()).is_false()
