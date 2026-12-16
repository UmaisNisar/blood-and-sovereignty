extends GdUnitTestSuite
## The HQ screen timer (TDD §11; M9 plan D16): counts real unpaused time as play time, and as HQ time while
## the operations board, the build prompt or the dawn report is open (EventBus.menu_opened/closed); other menus
## don't count; paused time doesn't count; a release build frees it; it joins its group. Not saved.

var _clock: HqScreenClock
var _paused: bool = false


func before_test() -> void:
	_paused = false
	_clock = HqScreenClock.new()
	_clock.debug_build_check = func() -> bool: return true
	_clock.paused_check = func() -> bool: return _paused
	add_child(_clock)
	_clock.set_process(false)  # the test hands it time itself


func after_test() -> void:
	for menu_id: StringName in HqScreenClock.SCREENS:
		EventBus.menu_closed.emit(menu_id)
	if is_instance_valid(_clock):
		_clock.free()


func test_only_the_three_hq_screens_count_as_hq_time() -> void:
	_clock.advance(10.0)
	EventBus.menu_opened.emit(&"pause")
	_clock.advance(5.0)
	EventBus.menu_closed.emit(&"pause")
	for menu_id: StringName in [&"operations_board", &"facility_prompt", &"dawn_report"]:
		EventBus.menu_opened.emit(menu_id)
		assert_bool(_clock.is_counting()).is_true()
		_clock.advance(2.0)
		EventBus.menu_closed.emit(menu_id)
		assert_bool(_clock.is_counting()).is_false()
	_clock.advance(3.0)
	assert_float(_clock.play_seconds).is_equal_approx(24.0, 0.0001)
	assert_float(_clock.hq_seconds).is_equal_approx(6.0, 0.0001)
	assert_str(_clock.describe()).is_equal("HQ screens 6 s of 24 s (25%)")


func test_paused_time_and_non_positive_steps_are_left_out() -> void:
	EventBus.menu_opened.emit(&"dawn_report")
	_clock.advance(4.0)
	_paused = true
	_clock.advance(100.0)
	_paused = false
	_clock.advance(0.0)
	_clock.advance(-3.0)
	assert_float(_clock.play_seconds).is_equal_approx(4.0, 0.0001)
	assert_float(_clock.hq_seconds).is_equal_approx(4.0, 0.0001)


func test_two_screens_open_at_once_count_once_and_reset_clears() -> void:
	EventBus.menu_opened.emit(&"operations_board")
	EventBus.menu_opened.emit(&"dawn_report")
	_clock.advance(1.5)
	EventBus.menu_closed.emit(&"dawn_report")
	assert_bool(_clock.is_counting()).is_true()
	_clock.advance(1.0)
	assert_float(_clock.hq_seconds).is_equal_approx(2.5, 0.0001)
	assert_str(_clock.describe()).is_equal("HQ screens 2 s of 2 s (100%)")
	_clock.reset()
	assert_str(_clock.describe()).is_equal("HQ screens 0 s of 0 s (0%)")


func test_it_counts_real_frames_by_itself_and_joins_its_group() -> void:
	assert_bool(_clock.is_in_group(HqScreenClock.GROUP)).is_true()
	assert_int(_clock.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	EventBus.menu_opened.emit(&"operations_board")
	_clock.set_process(true)
	var started: int = Time.get_ticks_msec()
	while _clock.hq_seconds < 0.05 and Time.get_ticks_msec() - started < 3000:
		await get_tree().process_frame
	assert_float(_clock.hq_seconds).is_greater_equal(0.05)


func test_a_release_build_frees_it() -> void:
	var release := HqScreenClock.new()
	release.debug_build_check = func() -> bool: return false
	add_child(release)
	assert_bool(release.is_queued_for_deletion()).is_true()
	assert_bool(release.is_in_group(HqScreenClock.GROUP)).is_false()
	await get_tree().process_frame
	assert_bool(is_instance_valid(release)).is_false()
