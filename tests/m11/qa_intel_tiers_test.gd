extends GdUnitTestSuite
## QA M11, real game (core/main/main.tscn, injected keys and simulated gamepad buttons through named actions; no
## physical controller): Roadmap M11 "With limited, reliable and excellent intelligence on the same family state,
## the board shows vague, specific and detailed assessments respectively, and no release screen shows a political
## number", and "A response unlocked by the intelligence tier appears only at that tier".
## New game → dusk of night 1 → the recruit met (candidate) → the map table at limited → Watch House Draven
## (your contacts, Success) → reliable → the Map room built (Money +50 from the debug Night page, then the real
## build) → excellent → three more dawns → limited again. Saves: user://test_saves/qa_m11_intel.

const Session := preload("res://tests/m11/qa_session_m11.gd")
const Driver := preload("res://tests/m11/qa_driver_m11.gd")
const SAVE_DIR := "user://test_saves/qa_m11_intel"
const DRAVEN := Politics.DRAVEN
## Authored phrases for Draven's starting state (content/factions/politics_content.tres).
const SPECIFIC_MILITARY := "House Draven's army is at full strength and spoiling for a fight."
const VAGUE_MILITARY := "House Draven seems strong."
const VULNERABILITY := "Rules the soldiers below by fear and has grown careless."

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start(self, SAVE_DIR)) as Driver
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_three_tiers_on_one_family_state_and_the_tier_gated_response() -> void:
	_ok(await _d.opening_night_to_dusk())
	_ok(await _d.meet_recruit())
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("candidate")
	# Limited: the candidate's choice has only the ungated response.
	var limited_responses: PackedStringArray = await _d.candidate_responses()
	print("QA_M11 limited responses: %s" % [limited_responses])
	assert_array(Array(limited_responses)).is_equal([Driver.NOT_TONIGHT])
	_ok(await _d.choose_text(Driver.NOT_TONIGHT) and await _d.finish_conversation())
	# Limited on the map table (keyboard).
	var draven: Dictionary = Driver.family_without_intel(DRAVEN)
	assert_str(String(Factions.intel_tier(DRAVEN))).is_equal("limited")
	_ok(await _d.open_politics())
	var limited: PackedStringArray = _d.politics_block(DRAVEN)
	print("QA_M11 limited: %s / %s" % [_d.politics_heading(DRAVEN), " / ".join(limited)])
	assert_str(_d.politics_heading(DRAVEN)).is_equal("House Draven: Limited intelligence")
	assert_array(Array(limited)).contains([VAGUE_MILITARY]).not_contains([SPECIFIC_MILITARY])
	_no_digits_on_politics()
	_ok(await _d.close_screen(_d.politics_screen()))
	# The watch: contacts (2) against difficulty 2 succeed; its consequence records intel at dawn.
	_ok(await _d.open_board())
	assert_array(Array(_d.board_digits())).override_failure_message("board digits: %s" % _d.board_digits()).is_empty()
	_ok(await _d.plan_note(Driver.OP_WATCH) and await _d.close_screen(_d.board()))
	_ok(await _d.night_and_sleep())
	var dawn: PackedStringArray = _d.dawn_lines()
	print("QA_M11 dawn after the watch: %s" % " / ".join(dawn))
	assert_array(Array(dawn)).contains(["Watch House Draven (greybox): Success"])
	assert_array(Array(_d.dawn_digits())).override_failure_message("dawn digits: %s" % _d.dawn_digits()).is_empty()
	assert_array(Array(_d.political_line_digits())).is_empty()
	_ok(await _d.close_dawn())
	# Reliable, same family state (only last_intel_night moved).
	assert_str(String(Factions.intel_tier(DRAVEN))).is_equal("reliable")
	assert_dict(Driver.family_without_intel(DRAVEN)).is_equal(draven)
	# Gamepad: open with A, D-pad right to Draven, B closes.
	_ok(await _d.open_politics(true))
	_ok(await _d.politics_to(DRAVEN, true))
	var reliable: PackedStringArray = _d.politics_block(DRAVEN)
	print("QA_M11 reliable: %s / %s" % [_d.politics_heading(DRAVEN), " / ".join(reliable)])
	assert_str(_d.politics_heading(DRAVEN)).is_equal("House Draven: Reliable intelligence")
	assert_array(Array(reliable)).contains([SPECIFIC_MILITARY]).not_contains([VAGUE_MILITARY])
	for line: String in reliable:
		assert_str(line).not_contains(VULNERABILITY)
	_no_digits_on_politics()
	_ok(await _d.close_screen(_d.politics_screen(), true))
	# Reliable: the gated response is offered; taking it changes nothing.
	var before_state: Dictionary = Factions.to_save_data()
	var loyalty: int = Roster.get_loyalty(Driver.RECRUIT)
	var reliable_responses: PackedStringArray = await _d.candidate_responses()
	print("QA_M11 reliable responses: %s" % [reliable_responses])
	assert_array(Array(reliable_responses)).contains([Driver.INTEL_RESPONSE, Driver.NOT_TONIGHT])
	_ok(await _d.choose(Array(reliable_responses).find(Driver.INTEL_RESPONSE)))
	assert_str(_d.box().get_text()).is_equal(Driver.INTEL_REPLY)
	_ok(await _d.finish_conversation())
	assert_dict(Factions.to_save_data()).is_equal(before_state)
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(loyalty)
	# Excellent: reliable plus the Map room.
	_ok(await _d.afford_and_build_map_room())
	assert_str(String(Factions.intel_tier(DRAVEN))).is_equal("excellent")
	assert_dict(Driver.family_without_intel(DRAVEN)).is_equal(draven)
	_ok(await _d.open_politics())
	_ok(await _d.politics_to(DRAVEN))
	var excellent: PackedStringArray = _d.politics_block(DRAVEN)
	print("QA_M11 excellent: %s / %s" % [_d.politics_heading(DRAVEN), " / ".join(excellent)])
	assert_str(_d.politics_heading(DRAVEN)).is_equal("House Draven: Excellent intelligence")
	for line: String in reliable:
		assert_array(Array(excellent)).contains([line])
	assert_int(excellent.size()).is_greater(reliable.size())
	var has_vulnerability := false
	for line: String in excellent:
		has_vulnerability = has_vulnerability or line.contains(VULNERABILITY)
	assert_bool(has_vulnerability).is_true()
	_no_digits_on_politics()
	_ok(await _d.close_screen(_d.politics_screen()))
	# As authored, the response shows at reliable or excellent (content/dialogue/demo_recruit.dialogue).
	var excellent_responses: PackedStringArray = await _d.candidate_responses()
	print("QA_M11 excellent responses: %s" % [excellent_responses])
	assert_array(Array(excellent_responses)).contains([Driver.INTEL_RESPONSE])
	_ok(await _d.choose_text(Driver.NOT_TONIGHT) and await _d.finish_conversation())
	# The watch's intel lasts Politics.INTEL_RECENT_NIGHTS nights; afterwards limited again, and the response goes.
	var watched: int = int(Factions.state().family(DRAVEN)[PoliticsState.KEY_LAST_INTEL_NIGHT])
	while GameState.get_night() - watched <= Politics.INTEL_RECENT_NIGHTS:
		var lines: PackedStringArray = await _d.play_night()
		assert_bool(lines.is_empty()).override_failure_message(_d.error).is_false()
	assert_str(String(Factions.intel_tier(DRAVEN))).is_equal("limited")
	_ok(await _d.open_politics())
	assert_str(_d.politics_heading(DRAVEN)).is_equal("House Draven: Limited intelligence")
	_ok(await _d.close_screen(_d.politics_screen()))
	var later_responses: PackedStringArray = await _d.candidate_responses()
	print("QA_M11 limited again (night %d) responses: %s" % [GameState.get_night(), later_responses])
	assert_array(Array(later_responses)).is_equal([Driver.NOT_TONIGHT])
	_ok(await _d.choose_text(Driver.NOT_TONIGHT) and await _d.finish_conversation())


func _no_digits_on_politics() -> void:
	assert_array(Array(_d.politics_digits())).override_failure_message("politics screen digits: %s"
			% _d.politics_digits()).is_empty()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
