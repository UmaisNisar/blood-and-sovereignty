extends GdUnitTestSuite
## QA M9: the phase rules in the real game (plan D2–D5, D10, D12, D16) and what the release screens must
## never show (GDD §1A.5: notoriety as a number; Q-18: dates, days or clock times). Saves:
## user://test_saves/qa_m9_rules (never user://saves).

const Session := preload("res://tests/m9/qa_session_m9.gd")
const Driver := preload("res://tests/m9/qa_driver_m9.gd")
const SAVE_DIR := "user://test_saves/qa_m9_rules"
const HOLD_MS := 2500
const CALENDAR_WORDS: Array[String] = ["day", "days", "today", "tomorrow", "yesterday", "week", "month", "year",
		"monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday", "january", "february",
		"march", "april", "june", "july", "august", "september", "october", "november", "december", "o'clock",
		"hour", "hours", "minute", "minutes", "am", "pm", "date", "calendar"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_the_bed_works_only_at_night_and_the_slot_builds_only_at_dusk() -> void:
	_ok(await _d.street_to_hq())
	# Night (the opening night): the slot is looked at, never built; the notice holds nothing (no clock yet).
	_ok(await _d.reach(Driver.SLOT_FEET, &"FacilitySlot"))
	assert_str(_d.station("FacilitySlot").verb).is_equal("Inspect")
	await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_true()
	assert_bool(_d.build_prompt().is_open()).is_false()
	await _d.press(KEY_E)
	_ok(await _d.sleep() and await _d.close_dawn())
	# Dusk: the bed doesn't sleep, the board plans, the slot offers the prompt (money 30 < 40: nothing spent).
	_d.player().place_at(Driver.BED_FEET, Vector2i.UP)
	await _d.physics_frames(30)
	await _d.press(KEY_E)
	await _d.frames(10)
	assert_int(_d.dawns.size()).is_equal(1)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_bool(_d.target_name() == "Sleep").override_failure_message("the bed is a target at dusk").is_false()
	_ok(await _d.reach(Driver.SLOT_FEET, &"FacilitySlot"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.build_prompt().is_open, "the build prompt"))
	assert_str(_d.build_prompt().get_message()).is_equal("Not enough money.")
	await _d.press(KEY_W)
	await _d.press(KEY_E)
	assert_int(Headquarters.get_money()).is_equal(30)
	assert_bool(Headquarters.has_facility(Driver.MAP_ROOM)).is_false()
	_ok(await _d.close_screen(_d.build_prompt()))


func test_the_board_plans_at_dusk_and_is_read_only_at_night_and_the_hq_does_not_end_the_night() -> void:
	_ok(await _d.opening_night_to_dusk())
	_ok(await _d.open_board() and await _d.plan_note(Driver.AS_WATCH) and await _d.close_screen(_d.board()))
	_ok(await _d.hq_to_yard() and await _d.yard_to_hq())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_str(_d.station("OperationsBoard").verb).is_equal("Look")
	_ok(await _d.open_board())
	assert_bool(_d.board().is_planning()).is_false()
	assert_array(_d.board().get_note_ids()).is_equal([Driver.AS_WATCH])
	assert_bool(Array(_d.board().get_texts()).has("Tonight's plan")).is_true()
	await _d.press(KEY_E)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	assert_str(String(NightCycle.planned_assignment())).is_equal(String(Driver.AS_WATCH))
	assert_int(NightCycle.plan(Driver.AS_LEDGER)).is_equal(ERR_UNAVAILABLE)
	_ok(await _d.close_screen(_d.board(), true))
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_true()


func test_an_inspect_notice_holds_the_clock_and_the_dawn_autosave_is_at_the_hq() -> void:
	_ok(await _d.opening_night_to_dusk())
	var autosave: Dictionary = _read_json(SAVE_DIR.path_join("autosave.json"))
	assert_dict(autosave.get("checkpoint", {}) as Dictionary).is_equal({"location_id": "loc_demo_hq", "spawn_id": "rest"})
	assert_str(String((autosave.get("night_cycle", {}) as Dictionary).get("phase", ""))).is_equal("dusk")
	assert_int(int((autosave.get("game_state", {}) as Dictionary).get("night", -1))).is_equal(1)
	_ok(await _d.hq_to_street())
	NightCycle.debug_set_seconds_left(200)
	_d.player().place_at(Driver.NOTEBOOK_FEET, Vector2i.UP)
	_ok(await _d.await_target(&"InspectNotebook"))
	await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_true()
	var seconds: int = NightCycle.get_seconds_left()
	var deadline: int = Time.get_ticks_msec() + HOLD_MS
	while Time.get_ticks_msec() < deadline:
		await _d.frames(1)
	assert_bool(_d.notice().is_open()).is_true()
	assert_int(NightCycle.get_seconds_left()).override_failure_message("the notice did not hold the clock") \
			.is_equal(seconds)
	# Closed again, the clock runs (and no open notice is left behind for the next test).
	for i: int in 8:
		if _d.notice().is_open():
			await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_false()
	_ok(await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() < seconds, "the clock to run again"))


func test_no_screen_shows_notoriety_as_a_number_or_any_date_day_or_clock_time() -> void:
	var seen: PackedStringArray = []
	_ok(await _d.street_to_hq())
	seen.append_array(_d.hud_texts())
	_ok(await _d.sleep())
	seen.append_array(_d.dawn_screen().get_texts())
	_ok(await _d.close_dawn())
	Headquarters.set_money(100)
	_ok(await _d.open_board())
	seen.append_array(_d.board().get_texts())
	_ok(await _d.plan_note(Driver.OP_SEAL) and await _d.plan_note(Driver.AS_LEDGER) and await _d.close_screen(_d.board()))
	_ok(await _d.reach(Driver.SLOT_FEET, &"FacilitySlot"))
	await _d.press(KEY_E)
	seen.append_array(_d.build_prompt().get_texts())
	_ok(await _d.close_screen(_d.build_prompt()))
	_ok(await _d.hq_to_yard())
	seen.append_array(_d.hud_texts())
	_ok(await _d.yard_to_hq() and await _d.open_board())
	seen.append_array(_d.board().get_texts())
	_ok(await _d.close_screen(_d.board()))
	NightCycle.debug_set_seconds_left(NightCycle.FIRST_LIGHT_SECONDS + 1)
	_ok(await _d.wait_until(func() -> bool: return _d.first_lights == 1, "first light", 5000))
	seen.append_array(_d.hud_texts())
	_ok(await _d.sleep())  # the seal fails, the ledger fails: notoriety 15
	assert_int(Headquarters.get_notoriety()).is_equal(15)
	seen.append_array(_d.dawn_screen().get_texts())
	_ok(await _d.close_dawn())
	print("QA_M9 release texts seen: %s" % " / ".join(seen))
	var clock_time := RegEx.create_from_string("\\d{1,2}:\\d{2}")
	for text: String in seen:
		var lower: String = text.to_lower()
		if lower.contains("notoriety"):
			assert_bool(RegEx.create_from_string("\\d").search(text) == null) \
					.override_failure_message("notoriety with a number: '%s'" % text).is_true()
		assert_object(clock_time.search(text)).override_failure_message("a clock time: '%s'" % text).is_null()
		for word: String in RegEx.create_from_string("[a-z']+").search_all(lower).map(
				func(m: RegExMatch) -> String: return m.get_string()):
			assert_bool(word in CALENDAR_WORDS).override_failure_message("a calendar word in '%s'" % text).is_false()
	for text: String in _d.hud_texts():
		assert_bool(RegEx.create_from_string("\\d").search(text) == null) \
				.override_failure_message("a number on the HUD: '%s'" % text).is_true()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}
