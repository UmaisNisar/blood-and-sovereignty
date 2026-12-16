extends GdUnitTestSuite
## The NightCycle autoload's script (M9 plan D2–D5, D8, D11, D12), as a fresh instance with a stand-in router
## (night_fake_router.gd), a stand-in Headquarters (night_fake_headquarters.gd, so this runs without agent
## C1's), fixture operations (night_fixtures.gd) and an autosave double. The real GameState applies the
## consequences. Covers the opening night, the plan rules, beginning the night from a location change,
## ending it at the HQ, the clock and its holds, dawn in place and the forced retreat, and dawn's outcomes.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const FakeRouter := preload("res://tests/m9/fixtures/night_fake_router.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const Fixtures := preload("res://tests/m9/fixtures/night_fixtures.gd")
const HQ := &"loc_demo_hq"
const OUTSIDE := &"loc_router_a"
const MAX_FRAMES := 300
## The night's length and first light (M13 retuned them; every timing below derives from these).
const FULL := NightCycleScript.NIGHT_SECONDS
const LIGHT := NightCycleScript.FIRST_LIGHT_SECONDS

var _fixtures: Fixtures
var _router: FakeRouter
var _hq: FakeHeadquarters
var _cycle: NightCycleScript
## Every autosave, as [location, spawn, router transitioning, phase].
var _saves: Array[Array] = []
var _autosave_result: Variant = OK
var _phases: Array[StringName] = []
var _clocks: Array[Array] = []
var _lights: int = 0
var _plans: int = 0
var _reports: Array[DawnReport] = []


func before_test() -> void:
	_fixtures = Fixtures.new()
	_fixtures.install()
	_saves.clear()
	_autosave_result = OK
	_phases.clear()
	_clocks.clear()
	_lights = 0
	_plans = 0
	_reports.clear()
	_router = auto_free(FakeRouter.new()) as FakeRouter
	add_child(_router)
	_hq = auto_free(FakeHeadquarters.new()) as FakeHeadquarters
	_cycle = auto_free(NightCycleScript.new()) as NightCycleScript
	_cycle.router = _router
	_cycle.headquarters = _hq
	_cycle.operation_registry = Fixtures.operations()
	_cycle.autosave_call = _autosave
	add_child(_cycle)
	_cycle.phase_changed.connect(func(phase: StringName) -> void: _phases.append(phase))
	_cycle.clock_changed.connect(func(s: int, t: int, r: bool) -> void: _clocks.append([s, t, r]))
	_cycle.first_light.connect(func() -> void: _lights += 1)
	_cycle.plan_changed.connect(func() -> void: _plans += 1)
	_cycle.dawn_reported.connect(func(report: DawnReport) -> void: _reports.append(report))


func after_test() -> void:
	get_tree().paused = false
	_fixtures.restore()


func _autosave(location_id: StringName, spawn_id: StringName) -> Variant:
	_saves.append([location_id, spawn_id, _router.is_transitioning(), _cycle.get_phase()])
	return _autosave_result


func _until(done: Callable) -> bool:
	for frame: int in MAX_FRAMES:
		if done.call():
			return true
		await get_tree().process_frame
	return bool(done.call())


## At the HQ, and ends the night there unless it is dusk already. Clears what that recorded.
func _at_dusk() -> void:
	_router.arrive(HQ)
	if _cycle.get_phase() != NightPhase.DUSK:
		assert_bool(_cycle.end_night()).is_true()
	_saves.clear()
	_phases.clear()
	_clocks.clear()
	_plans = 0
	_reports.clear()


## Dusk, with this plan, then out of the HQ: the night runs.
func _night(operation: StringName = &"", assignment: StringName = &"") -> void:
	_at_dusk()
	for id: StringName in [operation, assignment]:
		if not id.is_empty():
			assert_int(_cycle.plan(id)).is_equal(OK)
	_router.arrive(OUTSIDE)
	_phases.clear()
	_clocks.clear()


func test_a_new_game_is_the_opening_night_with_a_stopped_clock() -> void:
	assert_str(String(_cycle.get_phase())).is_equal("night")
	assert_bool(_cycle.is_clock_running()).is_false()
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	assert_bool(_cycle.is_first_light()).is_false()
	assert_str(String(_cycle.planned_operation())).is_empty()
	assert_dict(_cycle.records()).is_empty()
	_cycle._process(100.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	assert_array(_clocks).is_empty()


func test_dusk_plans_one_operation_and_one_assignment_and_the_board_offers_only_whats_available() -> void:
	assert_int(_cycle.plan(Fixtures.PLAY)).is_equal(ERR_UNAVAILABLE)  # The opening night: no dusk yet.
	_at_dusk()
	assert_int(_cycle.plan(&"op_test_gone")).is_equal(ERR_DOES_NOT_EXIST)
	assert_int(_cycle.plan(Fixtures.LOCKED)).is_equal(ERR_UNAVAILABLE)
	assert_int(_cycle.plan(Fixtures.PLAY)).is_equal(OK)
	assert_int(_cycle.plan(Fixtures.EASY)).is_equal(OK)
	assert_int(_cycle.plan(Fixtures.MID)).is_equal(OK)
	assert_str(String(_cycle.planned_operation())).is_equal(String(Fixtures.PLAY))
	assert_str(String(_cycle.planned_assignment())).is_equal(String(Fixtures.MID))
	assert_int(_cycle.plan(Fixtures.MID)).is_equal(OK)
	assert_int(_plans).is_equal(3)  # Planning the same one again changes nothing.
	GameState.set_flag(Fixtures.FLAG_UNLOCK)
	assert_int(_cycle.plan(Fixtures.LOCKED)).is_equal(OK)
	assert_str(String(_cycle.planned_operation())).is_equal(String(Fixtures.LOCKED))
	_cycle.clear_plan(true)
	assert_str(String(_cycle.planned_operation())).is_empty()
	assert_str(String(_cycle.planned_assignment())).is_equal(String(Fixtures.MID))
	_cycle.clear_plan(false)
	assert_str(String(_cycle.planned_assignment())).is_empty()
	assert_int(_plans).is_equal(6)


func test_the_plan_is_fixed_once_the_night_begins() -> void:
	_night(Fixtures.PLAY, Fixtures.EASY)
	assert_int(_cycle.plan(Fixtures.MID)).is_equal(ERR_UNAVAILABLE)
	_cycle.clear_plan(true)
	_cycle.clear_plan(false)
	assert_str(String(_cycle.planned_operation())).is_equal(String(Fixtures.PLAY))
	assert_str(String(_cycle.planned_assignment())).is_equal(String(Fixtures.EASY))


func test_a_resolved_operation_leaves_the_board_unless_it_is_repeatable() -> void:
	_night(&"", Fixtures.REPEAT)
	_router.arrive(HQ)
	_cycle.end_night()
	_night(&"", Fixtures.EASY)
	_router.arrive(HQ)
	_cycle.end_night()
	var ids: Array[StringName] = []
	for operation: OperationData in _cycle.available_operations():
		ids.append(operation.id)
	assert_array(ids).is_equal([Fixtures.PLAY, Fixtures.MID, Fixtures.HARD, Fixtures.REPEAT])
	assert_int(_cycle.plan(Fixtures.EASY)).is_equal(ERR_UNAVAILABLE)


func test_expectation_is_the_resolver_with_the_demo_assignee_and_the_hqs_intel() -> void:
	assert_str(String(_cycle.expectation(Fixtures.EASY))).is_equal("success")
	assert_str(String(_cycle.expectation(Fixtures.MID))).is_equal("partial")
	assert_str(String(_cycle.expectation(Fixtures.HARD))).is_equal("failure")
	_hq.fake_intel = 1
	assert_str(String(_cycle.expectation(Fixtures.MID))).is_equal("success")
	assert_str(String(_cycle.expectation(Fixtures.HARD))).is_equal("partial")
	await assert_error(func() -> void: _cycle.expectation(Fixtures.PLAY)) \
			.is_push_error("NightCycle.expectation(op_test_play): not an assignment in the registry.")


func test_leaving_the_hq_at_dusk_begins_the_night_and_applies_the_start_consequence() -> void:
	_at_dusk()
	_cycle.plan(Fixtures.PLAY)
	_router.arrive(HQ)  # Arriving at the HQ (a load, a respawn) begins nothing.
	assert_str(String(_cycle.get_phase())).is_equal("dusk")
	assert_bool(GameState.has_flag(Fixtures.FLAG_STARTED)).is_false()
	_router.arrive(OUTSIDE)
	assert_str(String(_cycle.get_phase())).is_equal("night")
	assert_bool(_cycle.is_clock_running()).is_true()
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	assert_bool(GameState.has_flag(Fixtures.FLAG_STARTED)).is_true()
	assert_array(_phases).is_equal([&"night"])
	assert_array(_clocks).is_equal([[FULL, FULL, true]])
	# Coming back to the HQ at night doesn't end it, and another location doesn't begin it again.
	_router.arrive(HQ)
	_router.arrive(OUTSIDE)
	assert_array(_phases).is_equal([&"night"])
	await assert_error(func() -> void: _cycle.begin_night()) \
			.is_push_warning("NightCycle.begin_night(): it is night, not dusk; nothing changed.")


func test_ending_the_night_needs_the_night_and_the_hq() -> void:
	_router.arrive(OUTSIDE)
	assert_bool(_cycle.end_night()).is_false()
	_router.arrive(HQ)
	assert_bool(_cycle.end_night()).is_true()
	assert_str(String(_cycle.get_phase())).is_equal("dusk")
	assert_int(GameState.get_night()).is_equal(1)
	assert_bool(_reports[0].forced_retreat).is_false()
	assert_int(_reports[0].night).is_equal(0)
	assert_bool(_cycle.end_night()).is_false()  # Dusk.


func test_the_clock_counts_down_and_is_held_while_paused_in_dialogue_menus_transitions_or_dead() -> void:
	_night()
	_cycle._process(1.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL - 1)
	var holds: Array[Array] = [
		["paused", func() -> void: get_tree().paused = true, func() -> void: get_tree().paused = false],
		["dialogue", func() -> void: EventBus.dialogue_started.emit(&"char_test"),
				func() -> void: EventBus.dialogue_ended.emit(&"char_test")],
		["menu", func() -> void: EventBus.menu_opened.emit(&"test_menu"),
				func() -> void: EventBus.menu_closed.emit(&"test_menu")],
		["transition", func() -> void: _router.busy = true, func() -> void: _router.busy = false],
		["dead", func() -> void: EventBus.player_died.emit(), func() -> void: EventBus.player_respawned.emit()],
	]
	var expected := FULL - 1
	for hold: Array in holds:
		(hold[1] as Callable).call()
		_cycle._process(5.0)
		assert_int(_cycle.get_seconds_left()).override_failure_message("held while %s" % hold[0]).is_equal(expected)
		(hold[2] as Callable).call()
		_cycle._process(1.0)
		expected -= 1
		assert_int(_cycle.get_seconds_left()).override_failure_message("runs after %s" % hold[0]).is_equal(expected)
	assert_int(_clocks.size()).is_equal(6)


func test_two_menus_hold_the_clock_until_both_close() -> void:
	_night()
	EventBus.menu_opened.emit(&"test_a")
	EventBus.menu_opened.emit(&"test_b")
	EventBus.menu_closed.emit(&"test_a")
	_cycle._process(3.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	EventBus.menu_closed.emit(&"test_b")
	_cycle._process(3.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL - 3)


## The board's ids now.
func _ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for operation: OperationData in _cycle.available_operations():
		ids.append(operation.id)
	return ids


## Plans PLAY, ends the night at the HQ and returns its result (M9 review W2).
func _play_result() -> StringName:
	_night(Fixtures.PLAY)
	_router.arrive(HQ)
	assert_bool(_cycle.end_night()).is_true()
	return _reports[0].entries[0]["result"]


func test_a_partial_result_or_a_plain_failure_keeps_a_one_off_operation_on_the_board() -> void:
	GameState.set_flag(Fixtures.FLAG_CLUE)
	assert_str(String(_play_result())).is_equal("partial")
	assert_bool(_ids().has(Fixtures.PLAY)).override_failure_message("kept after a partial").is_true()
	GameState.clear_flag(Fixtures.FLAG_CLUE)
	assert_str(String(_play_result())).is_equal("failure")
	assert_bool(_ids().has(Fixtures.PLAY)).override_failure_message("kept after a plain failure").is_true()
	GameState.set_flag(Fixtures.FLAG_WON)
	assert_str(String(_play_result())).is_equal("success")
	GameState.clear_flag(Fixtures.FLAG_WON)
	assert_bool(_ids().has(Fixtures.PLAY)).override_failure_message("gone after a success").is_false()


func test_a_one_off_operation_is_off_the_board_while_a_failure_condition_holds() -> void:
	_at_dusk()
	GameState.set_flag(Fixtures.FLAG_LOST)
	assert_bool(_ids().has(Fixtures.PLAY)).is_false()
	assert_int(_cycle.plan(Fixtures.PLAY)).is_equal(ERR_UNAVAILABLE)
	GameState.clear_flag(Fixtures.FLAG_LOST)
	assert_bool(_ids().has(Fixtures.PLAY)).is_true()


func test_a_death_on_the_way_to_the_hq_waits_for_the_respawn_then_dawns_there() -> void:
	_night()
	_cycle.debug_force_dawn()
	assert_bool(await _until(func() -> bool: return not _router.trips.is_empty())).is_true()
	EventBus.player_died.emit()  # Mid-trip (review I1).
	for frame: int in 10:
		await get_tree().process_frame
	assert_array(_reports).override_failure_message("no dawn while he is dead").is_empty()
	EventBus.player_respawned.emit()  # Respawned at the HQ (the fake trip already arrived there).
	assert_bool(await _until(func() -> bool: return _reports.size() > 0)).is_true()
	assert_int(_reports.size()).is_equal(1)


func test_health_back_above_zero_without_a_respawn_releases_the_dead_hold() -> void:
	_night()
	EventBus.player_died.emit()
	_cycle._process(3.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	EventBus.player_health_changed.emit(100, 100)  # The debug menu's "Health full" (review I2).
	_cycle._process(3.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL - 3)


func test_an_inspect_notice_holds_the_clock_until_it_closes() -> void:
	_night()
	EventBus.inspect_requested.emit(PackedStringArray(["A note."]))
	_cycle._process(3.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	EventBus.inspect_closed.emit()
	_cycle._process(3.0)
	assert_int(_cycle.get_seconds_left()).is_equal(FULL - 3)


func test_first_light_is_sent_once_and_shows_until_dawn() -> void:
	_night()
	_cycle.debug_set_seconds_left(LIGHT + 2)
	_cycle._process(1.0)
	assert_int(_lights).is_equal(0)
	_cycle._process(1.0)
	assert_int(_lights).is_equal(1)
	assert_bool(_cycle.is_first_light()).is_true()
	_cycle._process(1.0)
	assert_int(_lights).is_equal(1)
	assert_array(_clocks).is_equal([[LIGHT + 2, FULL, true], [LIGHT + 1, FULL, true], [LIGHT, FULL, true], [LIGHT - 1, FULL, true]])


func test_dawn_starts_in_place_when_the_clock_runs_out_at_the_hq() -> void:
	_night(Fixtures.PLAY)
	_router.arrive(HQ)
	_cycle.debug_set_seconds_left(1)
	_cycle._process(1.0)
	assert_int(_reports.size()).is_equal(1)
	assert_bool(_reports[0].forced_retreat).override_failure_message("already at the HQ: no retreat").is_false()
	assert_array(_router.trips).is_empty()
	assert_str(String(_cycle.get_phase())).is_equal("dusk")
	assert_array(_saves).is_equal([[HQ, &"rest", false, &"dusk"]])


func test_the_clock_running_out_outside_forces_a_retreat_then_dawn_after_the_transition() -> void:
	_night(Fixtures.PLAY)
	_cycle.debug_set_seconds_left(1)
	# The tree's own frames run the clock out, as in play (the retreat starts inside _process).
	assert_bool(await _until(func() -> bool: return not _router.trips.is_empty())).is_true()
	assert_array(_router.trips).is_equal([[HQ, &"rest"]])
	assert_str(String(_cycle.get_phase())).is_equal("night")  # Still travelling.
	assert_bool(_cycle.end_night()).is_false()
	assert_bool(await _until(func() -> bool: return _reports.size() > 0)).is_true()
	assert_int(_reports.size()).is_equal(1)
	assert_bool(_reports[0].forced_retreat).is_true()
	# The autosave ran once the transition had finished (the real one refuses during one).
	assert_array(_saves).is_equal([[HQ, &"rest", false, &"dusk"]])
	assert_str(String(_cycle.get_phase())).is_equal("dusk")


func test_the_retreat_waits_for_a_busy_router_and_for_adrian_to_stand_up() -> void:
	_night()
	_router.busy = true
	_cycle.debug_force_dawn()
	for frame: int in 5:
		await get_tree().process_frame
	assert_array(_router.trips).is_empty()
	EventBus.player_died.emit()
	_router.busy = false
	for frame: int in 5:
		await get_tree().process_frame
	assert_array(_router.trips).is_empty()
	assert_array(_reports).is_empty()
	EventBus.player_respawned.emit()
	assert_bool(await _until(func() -> bool: return _reports.size() > 0)).is_true()
	assert_array(_router.trips).is_equal([[HQ, &"rest"]])


func test_an_abandoned_trip_is_tried_again() -> void:
	_night()
	_router.abandon = 1
	_cycle.debug_force_dawn()
	assert_bool(await _until(func() -> bool: return _reports.size() > 0)).is_true()
	assert_array(_router.trips).is_equal([[HQ, &"rest"], [HQ, &"rest"]])


func test_refused_trips_end_in_dawn_where_adrian_stands() -> void:
	_night()
	_router.refused = [HQ]
	await assert_error(func() -> void:
		_cycle.debug_force_dawn()
		for frame: int in 5:
			_cycle._process(0.0)
	).is_push_warning("NightCycle: no trip to the HQ worked; dawn runs where Adrian stands.")
	assert_int(_router.refusals.size()).is_equal(NightCycleScript.MAX_RETREAT_ATTEMPTS)
	assert_int(_reports.size()).is_equal(1)
	assert_str(String(_cycle.get_phase())).is_equal("dusk")


func test_dawn_applies_the_outcomes_in_order_records_them_and_reports_the_real_changes() -> void:
	_night(Fixtures.PLAY, Fixtures.EASY)
	GameState.set_flag(Fixtures.FLAG_WON)
	_hq.fake_blood_reserve = 95  # +3 then +10, clamped at 100: 5 in all.
	_autosave_result = ERR_BUSY
	_router.arrive(HQ)
	assert_bool(_cycle.end_night()).is_true()
	assert_array(_hq.fake_calls).is_equal([
		[&"change_money", 12], [&"change_blood_reserve", 3], [&"change_notoriety", 1],
		[&"change_money", 25], [&"change_blood_reserve", 10], [&"change_notoriety", 5],
	])
	var report := _reports[0]
	assert_int(report.night).is_equal(1)
	assert_array(report.entries).is_equal([
		{"operation": Fixtures.EASY, "title": "Title of op_test_easy", "result": &"success", "text": "Easy done."},
		{"operation": Fixtures.PLAY, "title": "Title of op_test_play", "result": &"success", "text": "Play won."},
	])
	assert_int(report.money_change).is_equal(37)
	assert_int(report.blood_reserve_change).is_equal(5)
	assert_int(report.notoriety_change).is_equal(6)
	assert_int(report.autosave_error).is_equal(ERR_BUSY)
	assert_bool(GameState.has_flag(Fixtures.FLAG_EASY_DONE)).is_true()
	assert_bool(GameState.has_flag(Fixtures.FLAG_PAID)).is_true()
	assert_dict(_cycle.records()).is_equal({
		Fixtures.EASY: {"result": &"success", "night": 1},
		Fixtures.PLAY: {"result": &"success", "night": 1},
	})
	assert_int(GameState.get_night()).is_equal(2)
	assert_array(_phases).is_equal([&"dawn", &"dusk"])
	assert_bool(_cycle.is_clock_running()).is_false()
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	assert_str(String(_cycle.planned_operation())).is_empty()
	assert_str(String(_cycle.planned_assignment())).is_empty()
	assert_array(_saves).is_equal([[HQ, &"rest", false, &"dusk"]])


func test_a_failed_playable_operation_and_a_result_with_no_outcome() -> void:
	_night(Fixtures.PLAY, Fixtures.HARD)
	_hq.fake_intel = 1  # HARD is partial, which has no outcome.
	_hq.fake_money = 4  # The failure's −10 can only take 4.
	_router.arrive(HQ)
	_cycle.end_night()
	var report := _reports[0]
	assert_array(report.entries).is_equal([
		{"operation": Fixtures.HARD, "title": "Title of op_test_hard", "result": &"partial", "text": ""},
		{"operation": Fixtures.PLAY, "title": "Title of op_test_play", "result": &"failure", "text": "Play lost."},
	])
	assert_int(report.money_change).is_equal(-4)
	assert_int(report.blood_reserve_change).is_equal(-5)
	assert_int(report.notoriety_change).is_equal(8)
	assert_bool(GameState.has_flag(Fixtures.FLAG_PAID)).is_false()


func test_dawn_outside_the_night_is_refused_and_an_odd_autosave_answer_counts_as_failed() -> void:
	_at_dusk()
	await assert_error(func() -> void: _cycle.run_dawn(false)) \
			.is_push_error("NightCycle.run_dawn(): it is dusk, not night; nothing resolved.")
	assert_array(_reports).is_empty()
	assert_int(GameState.get_night()).is_equal(1)
	_router.arrive(OUTSIDE)
	_autosave_result = "not an error"
	assert_int(_cycle.run_dawn(true).autosave_error).is_equal(FAILED)


func test_reset_returns_to_the_opening_night() -> void:
	_night(Fixtures.PLAY, Fixtures.EASY)
	_cycle._process(10.0)
	_cycle.reset()
	assert_str(String(_cycle.get_phase())).is_equal("night")
	assert_bool(_cycle.is_clock_running()).is_false()
	assert_int(_cycle.get_seconds_left()).is_equal(FULL)
	assert_str(String(_cycle.planned_operation())).is_empty()
	assert_dict(_cycle.records()).is_empty()
	assert_array(_clocks).is_equal([[FULL - 10, FULL, true], [FULL, FULL, false]])
	_at_dusk()
	await assert_error(func() -> void: _cycle.debug_force_dawn()) \
			.is_push_warning("NightCycle.debug_force_dawn(): it is dusk; nothing changed.")


func test_the_autoload_follows_the_real_router() -> void:
	assert_object(NightCycle.router).is_same(SceneRouter)
	var listeners: Array[Object] = []
	for connection: Dictionary in SceneRouter.location_changed.get_connections():
		listeners.append((connection["callable"] as Callable).get_object())
	assert_bool(listeners.has(NightCycle)).is_true()
