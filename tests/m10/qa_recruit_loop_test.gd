extends GdUnitTestSuite
## QA M10: the milestone's "Done when" loop in the real game. New game -> dusk of night 1 at the HQ -> talk
## to the demo recruit (met, the kept_word answer, candidate) -> the roster station -> Recruit through the flow
## -> Turn through the flow (disclosure -> ask -> they agree -> turn; the Blood reserve pays 30) -> three
## dawns of transition -> active -> the board: an assignment with the recruit as "Who goes" -> the dawn report
## shows its result. Keyboard keys and simulated gamepad buttons through named actions (no physical
## controller). No release screen shows the loyalty number. Saves: user://test_saves/qa_m10_loop.

const Session := preload("res://tests/m10/qa_session_m10.gd")
const Driver := preload("res://tests/m10/qa_driver_m10.gd")
const SAVE_DIR := "user://test_saves/qa_m10_loop"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start(self, SAVE_DIR)) as Driver
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_the_recruit_is_met_recruited_turned_recovers_and_is_assigned_in_the_real_game() -> void:
	_ok(await _d.opening_night_to_dusk())
	var who: String = Roster.display_name(Driver.RECRUIT)
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("unknown")
	# Met and made a candidate in the HQ's conversation; the kept_word answer raises loyalty 50 -> 60.
	_ok(await _d.answer_recruit(Driver.KEPT_WORD))
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("candidate")
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(60)
	# Exactly the turning cost in the reserve (20 + 10 from the debug page): the >= boundary.
	_ok(await _d.debug_night(&"reserve_add"))
	assert_int(Headquarters.get_blood_reserve()).is_equal(30)
	# The roster station: the candidate's note, then Recruit through the flow (keyboard).
	_ok(await _d.open_roster())
	assert_str(_d.roster_note_text()).is_equal("A candidate. Loyalty: steady.")
	assert_str(_d.roster_panel().get_note(Driver.RECRUIT).get_mark()).is_equal("Recruit")
	_no_leak(60)
	_ok(await _d.panel_act())
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.RECRUIT_CONFIRM)
	assert_str(String(_d.flow().get_selected_choice())).is_equal(String(RecruitmentFlowScreen.NOT_NOW))
	_ok(await _d.flow_take(RecruitmentFlowScreen.RECRUIT))
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("recruited")
	assert_bool(Roster.has_consent(Driver.RECRUIT)).is_false()
	_ok(await _d.close_flow())
	assert_str(_d.roster_note_text()).is_equal("Recruited. Loyalty: steady.")
	assert_str(_d.roster_panel().get_note(Driver.RECRUIT).get_mark()).is_equal("Turn")
	# Turn (gamepad): the disclosure first, nothing recorded; ask; they agree; the cost; turn.
	_ok(await _d.panel_act(true))
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	var disclosure: String = _d.flow().get_text()
	print("QA_M10 disclosure: %s" % disclosure.replace("\n\n", " / "))
	assert_str(disclosure).contains(RecruitmentFlow.DISCLOSURE_TERMS)
	assert_str(disclosure).contains(RecruitmentFlow.DISCLOSURE_FAILURE)
	assert_str(disclosure).contains(Roster.find_recruit(Driver.RECRUIT).turning_risk_text)
	assert_array(_d.flow().get_choices()).is_equal([RecruitmentFlowScreen.ASK, RecruitmentFlowScreen.NOT_NOW])
	assert_bool(Roster.has_consent(Driver.RECRUIT)).is_false()
	_ok(await _d.flow_take(RecruitmentFlowScreen.ASK, true))
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.CONSENTED)
	assert_bool(Roster.has_consent(Driver.RECRUIT)).is_true()
	assert_str(_d.flow().get_text()).contains("Turning costs 30 of the Blood reserve. You have 30.")
	_no_leak(60)
	_ok(await _d.flow_take(RecruitmentFlowScreen.TURN, true))
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.RESULT)
	assert_str(_d.flow().get_text()).contains("is turned")
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("transitioning")
	assert_int(Roster.nights_left(Driver.RECRUIT)).is_equal(3)
	assert_int(Headquarters.get_blood_reserve()).is_equal(0)
	_ok(await _d.close_flow())
	assert_str(_d.roster_note_text()).is_equal("Recovering from the turning. Loyalty: steady.")
	assert_str(_d.roster_note_text("Line")).is_equal("Turned, scholar")
	assert_str(_d.roster_panel().get_note(Driver.RECRUIT).get_mark()).is_empty()
	_ok(await _d.close_screen(_d.roster_panel()))
	# Three nights of transition: two "still" lines, then active.
	var expected: Array[String] = ["%s is still in the transition." % who, "%s is still in the transition." % who,
			"%s has come through the transition, and stands with you." % who]
	for night: int in 3:
		_ok(await _d.hq_to_yard() and await _d.yard_to_hq() and await _d.sleep())
		var lines: PackedStringArray = _d.dawn_lines()
		print("QA_M10 dawn %d: %s" % [night + 1, " / ".join(lines)])
		assert_array(Array(lines)).contains([expected[night]])
		_no_leak(60)
		_ok(await _d.close_dawn())
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("active")
	assert_int(Roster.nights_left(Driver.RECRUIT)).is_equal(0)
	assert_int(GameState.get_night()).is_equal(4)
	# Dusk of night 4: the restock assignment, then "Who goes" on the recruit (contacts 2 -> the recruit's 3).
	_ok(await _d.open_board() and await _d.plan_note(Driver.AS_RESTOCK))
	assert_str(_d.note_line(Driver.AS_RESTOCK)).is_equal("Expected: Uncertain")
	assert_str(_d.board().get_assignee_line()).is_equal("Who goes: Your contacts")
	for i: int in 6:
		if _d.board().is_assignee_selected():
			break
		await _d.press(KEY_S)
	assert_bool(_d.board().is_assignee_selected()).is_true()
	await _d.press(KEY_E)
	assert_str(String(NightCycle.planned_assignee())).is_equal(String(Driver.RECRUIT))
	assert_str(_d.board().get_assignee_line()).is_equal("Who goes: %s, steady" % who)
	assert_str(_d.note_line(Driver.AS_RESTOCK)).is_equal("Expected: Favourable")
	_no_leak(60)
	_ok(await _d.close_screen(_d.board()))
	_ok(await _d.hq_to_yard() and await _d.yard_to_hq() and await _d.sleep())
	var report: PackedStringArray = _d.dawn_lines()
	print("QA_M10 dawn with the recruit assigned: %s" % " / ".join(report))
	assert_str(String(_d.dawns.back().assignee)).is_equal(String(Driver.RECRUIT))
	assert_array(Array(report)).contains(["Restock the reserve: Success"])
	# The report names who actually went (M10 closure fix), never the contacts or the placeholder.
	assert_array(Array(report)).contains(["%s came back well stocked. The Blood reserve is fuller." % who])
	for line: String in report:
		assert_str(line).not_contains("Your contacts").not_contains("{who}")
	_no_leak(60)
	_ok(await _d.close_dawn())
	assert_int(_d.deaths).is_equal(0)


func _no_leak(loyalty: int) -> void:
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(loyalty)
	assert_array(Array(_d.loyalty_leaks(loyalty))).override_failure_message(
			"a release screen shows loyalty %d: %s" % [loyalty, _d.loyalty_leaks(loyalty)]).is_empty()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
