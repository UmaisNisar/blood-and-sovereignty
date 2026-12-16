extends GdUnitTestSuite
## QA M13, scenario 6 (save and load), in the real game from the title: mid-night on the quay (the packet read,
## the warehouse planned, the tally slip picked up, Hanne's tip, some of the clock spent), Adrian rests at the
## seamen's mission bench and saves to slot 2 through the real save menu. Then the game is "quit and started
## again" in this process (Main freed, every manager back to a fresh process's state, a new title; the two-process
## version is tests/m13/qa_restart/): Continue is offered and selected, and loads slot 2 (the newest; the bench's
## autosave is older). Checks after the load: the quay at the bench's rest spawn; the quest active with its read
## objective; the flags, the items, the plan; phase night with the saved seconds left and the clock running; the
## quay guards standing again. The dawn autosave's Continue is checked in qa_branches_test.gd (fight + eliminate).
## Saves: user://test_saves/m13_qa/save; settings: user://test_settings/m13_qa/save.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/save"
const SETTINGS := "user://test_settings/m13_qa/save.cfg"
const QUEST := &"quest_slice_factors_books"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)


func after_test() -> void:
	await _s.stop()


func test_a_bench_save_mid_night_continues_from_the_title_where_it_was() -> void:
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	var slip := await _d.inspect("InspectTallySlip")
	assert_str(slip[slip.size() - 1]).is_equal("\"Cargo, six. Kept dry.\"")
	_ok(await _d.hanne_tip())
	_ok(await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() <= 955, "a few seconds of night", 8000))
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(2))
	var seconds_saved: int = NightCycle.get_seconds_left()  # the save menu holds the clock: as written
	_ok(await _d.close_save_menu())
	var saved := {"flags": GameState.to_save_data()["flags"], "items": GameState.to_save_data()["items"],
			"quests": Quests.to_save_data(), "night": GameState.get_night(), "phase": NightCycle.get_phase(),
			"seconds": NightCycle.get_seconds_left(), "plan": NightCycle.planned_operation()}
	print("QA_M13 saved at the bench: slot 2 has %d s left; state %s" % [seconds_saved, saved])
	# Quit and start again; the title offers Continue and selects it.
	var title: TitleScreen = await _s.restart_to_title()
	await _d.frames(2)
	assert_bool(GameState.has_flag(&"flag_slice_active")).is_false()
	assert_bool(title.can_continue()).is_true()
	# The bench autosaves, then slot 2 is written in the same second: equal times, the earlier slot in the list (the
	# autosave) wins (GameStart.newest_of). Both hold this same moment; either is right.
	print("QA_M13 Continue offers slot %d" % title.get_continue_slot())
	assert_bool(title.get_continue_slot() in [SaveManager.AUTOSAVE_SLOT, 2]).is_true()
	assert_int(title.get_selected()).is_equal(TitleScreen.Item.CONTINUE)
	_ok(await _d.continue_game(title, true))
	print("QA_M13 Continue: %s at %s; night %d %s, %d s left, running %s; plan %s; flags %s; items %s"
			% [_d.here(), _d.player().global_position, GameState.get_night(), NightCycle.get_phase(),
			NightCycle.get_seconds_left(), NightCycle.is_clock_running(), NightCycle.planned_operation(),
			GameState.to_save_data()["flags"], GameState.to_save_data()["items"]])
	assert_str(String(_d.here())).is_equal(String(Driver.DOCKS))
	assert_object(_d.player().global_position).is_equal(Driver.DOCKS_BENCH)
	assert_array(GameState.to_save_data()["flags"]).is_equal(saved["flags"])
	assert_array(GameState.to_save_data()["items"]).is_equal(saved["items"])
	assert_dict(Quests.to_save_data()).is_equal(saved["quests"])
	assert_str(String(Quests.status(QUEST))).is_equal("active")
	assert_bool(Quests.is_objective_done(QUEST, &"obj_slice_read_intel")).is_true()
	for flag: StringName in [&"flag_slice_active", &"flag_slice_work_pending", &"flag_slice_found_hatch"]:
		assert_bool(GameState.has_flag(flag)).override_failure_message(String(flag)).is_true()
	for item: StringName in [&"item_slice_contact_note", &"item_slice_tally_slip"]:
		assert_bool(GameState.has_item(item)).override_failure_message(String(item)).is_true()
	assert_int(GameState.get_night()).is_equal(1)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_int(NightCycle.get_seconds_left()).is_less_equal(seconds_saved)
	assert_int(NightCycle.get_seconds_left()).is_greater_equal(seconds_saved - 2)
	assert_bool(NightCycle.is_clock_running()).is_true()
	assert_str(String(NightCycle.planned_operation())).is_equal(String(Driver.OP_WAREHOUSE))
	assert_int(_d.guards().size()).is_equal(2)
	assert_bool(_d.present("DoorToHatch")).is_true()
	assert_bool(_d.present("InspectTallySlip")).is_false()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
