extends GdUnitTestSuite
## QA M9: the milestone's "Done when" loop in the real game, then its save and load through the real menus.
## New game (opening night, street) -> yard -> HQ door -> sleep -> the dawn report for night 0 -> dusk of
## night 1 -> plan the broken seal and an assignment at the board -> leave (the clock runs) -> the M7 quest
## to completion (the M7 driver's Talk path) -> back to the HQ -> sleep -> the report shows both results and
## money and the Blood reserve changed -> dusk of night 2 -> build the Map room at the slot -> the map table
## appears -> the assignment's expectation improves one step. Keyboard keys and simulated gamepad buttons
## through named actions. Saves: user://test_saves/qa_m9_loop (never user://saves).

const Session := preload("res://tests/m9/qa_session_m9.gd")
const Driver := preload("res://tests/m9/qa_driver_m9.gd")
const SAVE_DIR := "user://test_saves/qa_m9_loop"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_the_done_when_loop_plays_through_in_the_real_game() -> void:
	# A new game: the opening night in the street, no clock.
	assert_str(String(_d.here())).is_equal(String(Driver.STREET))
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_false()
	assert_int(GameState.get_night()).is_equal(0)
	assert_str(_d.hud().get_night_word()).is_equal("Night")
	assert_bool(_d.hud().is_night_bar_shown()).is_false()
	# To the HQ and to bed: the dawn report for the opening night, then dusk of night 1.
	_ok(await _d.street_to_hq() and await _d.sleep())
	var opening: PackedStringArray = _d.dawn_lines()
	assert_array(Array(opening)).contains(["Dawn ends the opening night.", "Nothing was planned for the night.",
			"Money unchanged", "Blood reserve unchanged", "Your notoriety is unchanged."])
	assert_bool(_d.dawns[0].forced_retreat).is_false()
	assert_int(_d.dawns[0].autosave_error).is_equal(OK)
	_ok(await _d.close_dawn())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_int(GameState.get_night()).is_equal(1)
	assert_str(_d.hud().get_night_word()).is_equal("Dusk")
	# The board at dusk: plan the broken seal with the keyboard and the restock with the gamepad.
	assert_str(_d.station("OperationsBoard").verb).is_equal("Plan")
	_ok(await _d.open_board())
	assert_bool(_d.board().is_planning()).is_true()
	# M9's five, in board order; since M11 the board also lists six greybox political assignments (11 notes).
	var m9_notes: Array[StringName] = [Driver.OP_SEAL, Driver.OP_GUARD, Driver.AS_WATCH, Driver.AS_RESTOCK,
			Driver.AS_LEDGER]
	var notes := _d.board().get_note_ids()
	assert_array(notes.filter(func(id: StringName) -> bool: return id in m9_notes)).is_equal(m9_notes)
	assert_int(notes.size()).is_equal(11)
	assert_str(_d.note_line(Driver.AS_RESTOCK)).is_equal("Expected: Uncertain")
	_ok(await _d.plan_note(Driver.OP_SEAL))
	_ok(await _d.plan_note(Driver.AS_RESTOCK, true))
	assert_str(_d.board().get_note(Driver.OP_SEAL).get_mark()).is_equal("Planned")
	_ok(await _d.close_screen(_d.board(), true))
	assert_bool(_d.pause_menu().is_open()).is_false()
	# Leaving the HQ begins night 1: the clock runs and the operation starts the quest.
	_ok(await _d.hq_to_yard())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	assert_bool(_d.hud().is_night_bar_shown()).is_true()
	var at_start: int = NightCycle.get_seconds_left()
	# The M7 quest: the letter in the study, then the Talk approach and the settle.
	_ok(await _d.yard_to_street() and await _d.start_quest() and await _d.talk_to_settle()
			and await _d.settle(Driver.WORD))
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	assert_int(NightCycle.get_seconds_left()).is_less(at_start)
	assert_int(NightCycle.get_seconds_left()).is_greater(NightCycle.FIRST_LIGHT_SECONDS)
	# Back to the HQ: entering doesn't end the night; sleeping does.
	_ok(await _d.yard_to_hq())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_true()
	_ok(await _d.sleep())
	var lines: PackedStringArray = _d.dawn_lines()
	print("QA_M9 dawn report of night 1: %s" % " / ".join(lines))
	assert_array(Array(lines)).contains(["Dawn ends night 1.", "Restock the reserve: Partial success",
			"The broken seal: Success", "Money +30", "Blood reserve +5", "Your notoriety is unchanged."])
	assert_bool(Array(lines).has("The sun forced you back to the HQ.")).is_false()
	assert_int(Headquarters.get_money()).is_equal(60)
	assert_int(Headquarters.get_blood_reserve()).is_equal(25)
	assert_int(Headquarters.get_notoriety()).is_equal(0)
	assert_int(_d.health().current).is_equal(_d.health().maximum)
	_ok(await _d.close_dawn())
	assert_int(GameState.get_night()).is_equal(2)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_str(String(NightCycle.planned_operation()) + String(NightCycle.planned_assignment())).is_empty()
	# Dusk of night 2: the expectations before, the Map room built at the slot, the table, the expectations after.
	_ok(await _d.open_board())
	var before: Array = [_d.note_line(Driver.AS_WATCH), _d.note_line(Driver.AS_RESTOCK), _d.note_line(Driver.AS_LEDGER)]
	assert_bool(_d.board().get_note_ids().has(Driver.OP_SEAL)).is_false()
	_ok(await _d.close_screen(_d.board()))
	assert_bool(_d.map_table().visible).is_false()
	assert_str(_d.station("FacilitySlot").verb).is_equal("Build")
	_ok(await _d.build_map_room())
	assert_bool(_d.map_table().visible).is_true()
	assert_bool(_d.map_table().is_built()).is_true()
	assert_int(Headquarters.get_money()).is_equal(20)
	assert_str(_d.station("FacilitySlot").verb).is_equal("Inspect")
	_ok(await _d.open_board())
	var after: Array = [_d.note_line(Driver.AS_WATCH), _d.note_line(Driver.AS_RESTOCK), _d.note_line(Driver.AS_LEDGER)]
	print("QA_M9 expectations before %s, after %s" % [before, after])
	assert_array(before).is_equal(["Expected: Favourable", "Expected: Uncertain", "Expected: Poor"])
	assert_array(after).is_equal(["Expected: Favourable", "Expected: Favourable", "Expected: Uncertain"])
	_ok(await _d.close_screen(_d.board()))
	print("QA_M9 HQ screen timer after the loop: %s" % _d.hq_clock().describe())
	assert_int(_d.deaths).is_equal(0)


func test_a_dusk_save_with_a_plan_and_the_map_room_loads_through_the_menus_and_plays_on_to_dawn() -> void:
	_ok(await _d.opening_night_to_dusk())
	# Money for the Map room from the debug page, then build it for real; notoriety to a non-default value.
	_ok(await _d.debug_night(&"money_add") and await _d.debug_night(&"notoriety_add"))
	_ok(await _d.build_map_room())
	_ok(await _d.open_board() and await _d.plan_note(Driver.OP_SEAL) and await _d.plan_note(Driver.AS_LEDGER))
	_ok(await _d.close_screen(_d.board()))
	_ok(await _d.use_hq_save_point() and await _d.save_to_slot(1) and await _d.close_save_menu())
	var file: Dictionary = _read_json(SAVE_DIR.path_join("slot_1.json"))
	assert_int(int(file.get("save_version", 0))).is_equal(7)  # 4 in M9; 5 since M10; 6 since M11; 7 since M14.
	assert_dict(file.get("checkpoint", {}) as Dictionary).is_equal({"location_id": "loc_demo_hq", "spawn_id": "rest"})
	var saved: Array = [Headquarters.to_save_data(), NightCycle.to_save_data(), GameState.get_night()]
	assert_dict(JSON.parse_string(JSON.stringify(saved[0])) as Dictionary).is_equal(file.get("headquarters"))
	assert_dict(JSON.parse_string(JSON.stringify(saved[1])) as Dictionary).is_equal(file.get("night_cycle"))
	# Change everything: clear the plan, spend, leave (the night begins), then load slot 1.
	_ok(await _d.hq_to_yard())
	Headquarters.set_money(0)
	Headquarters.debug_set_facility(Driver.MAP_ROOM, false)
	_ok(await _d.load_row(1))
	assert_str(String(_d.here())).is_equal(String(Driver.HQ))
	assert_vector(_d.player().global_position).is_equal(Driver.HQ_REST_FEET)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_bool(NightCycle.is_clock_running()).is_false()
	assert_int(GameState.get_night()).is_equal(1)
	assert_dict(Headquarters.to_save_data()).is_equal(saved[0])
	assert_int(Headquarters.get_notoriety()).is_equal(10)
	assert_str(String(NightCycle.planned_operation())).is_equal(String(Driver.OP_SEAL))
	assert_str(String(NightCycle.planned_assignment())).is_equal(String(Driver.AS_LEDGER))
	assert_bool(_d.map_table().visible).is_true()
	assert_str(_d.hud().get_night_word()).is_equal("Dusk")
	# Plays on: leave, return, sleep. The seal failed (nothing done), the ledger is partial with the Map room.
	_ok(await _d.hq_to_yard() and await _d.yard_to_hq() and await _d.sleep())
	var lines: PackedStringArray = _d.dawn_lines()
	assert_array(Array(lines)).contains(["Copy a ledger: Partial success", "The broken seal: Failure", "Money +10",
			"Your notoriety has risen."])
	assert_int(Headquarters.get_notoriety()).is_equal(15)
	_ok(await _d.close_dawn())


func test_a_mid_night_save_at_the_study_restores_the_clock_seconds() -> void:
	_ok(await _d.opening_night_to_dusk())
	_ok(await _d.hq_to_street() and await _d.street_to_study())
	_ok(await _d.debug_night(&"seconds_before_first_light"))
	_ok(await _d.use_save_point() and await _d.save_to_slot(2))
	var file: Dictionary = _read_json(SAVE_DIR.path_join("slot_2.json"))
	var clock: Dictionary = (file.get("night_cycle", {}) as Dictionary).get("clock", {}) as Dictionary
	var saved_seconds: int = int(clock.get("seconds_left", -1))
	print("QA_M9 the study save's night_cycle: %s" % JSON.stringify(file.get("night_cycle")))
	assert_bool(bool(clock.get("running", false))).is_true()
	assert_int(saved_seconds).is_between(NightCycle.FIRST_LIGHT_SECONDS, DebugNightSection.BEFORE_FIRST_LIGHT)
	assert_str(String((file.get("night_cycle", {}) as Dictionary).get("phase", ""))).is_equal("night")
	_ok(await _d.close_save_menu())
	NightCycle.debug_set_seconds_left(300)
	_ok(await _d.load_row(2))
	assert_str(String(_d.here())).is_equal(String(Driver.STUDY))
	assert_int(NightCycle.get_seconds_left()).is_equal(saved_seconds)
	assert_bool(NightCycle.is_clock_running()).is_true()
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	# The loaded clock keeps running toward dawn.
	_ok(await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() < saved_seconds, "the clock to run"))


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}
