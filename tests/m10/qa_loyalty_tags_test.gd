extends GdUnitTestSuite
## QA M10: choice tags recorded by dialogue responses change loyalty, in opposite directions, in the real game.
## kept_word (the recruit's honesty, +10) and broke_deal (a manipulation tag, GDD §12.7 "breaking deals"; -15)
## are the two answers of the HQ conversation, so each runs from its own new game; the yard's threat
## (threatened_innocent, the recruit's protects_humans, -10) is a tag from another conversation. The recruit is
## set to met and the loyalty to a number near a band edge on the debug Roster page (real presses), so the
## roster panel's band word changes; the page's number gives the exact change. No release screen shows the
## number. Keyboard through named actions. Saves: user://test_saves/qa_m10_loyalty.

const Session := preload("res://tests/m10/qa_session_m10.gd")
const Driver := preload("res://tests/m10/qa_driver_m10.gd")
const SAVE_DIR := "user://test_saves/qa_m10_loyalty"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start(self, SAVE_DIR)) as Driver
	_ok(_d.error.is_empty() and await _d.opening_night_to_dusk())


func after_test() -> void:
	await _s.stop()


func test_kept_word_raises_loyalty_from_wavering_to_steady() -> void:
	_ok(await _d.debug_state(RecruitState.MET) and await _d.debug_loyalty(30))
	assert_str(await _band_on_panel()).is_equal("Met. Loyalty: wavering.")
	_ok(await _d.answer_recruit(Driver.KEPT_WORD))
	assert_int(await _debug_number()).is_equal(40)
	assert_str(await _band_on_panel()).is_equal("A candidate. Loyalty: steady.")


func test_broke_deal_and_a_threat_lower_loyalty_from_devoted() -> void:
	_ok(await _d.debug_state(RecruitState.MET) and await _d.debug_loyalty(70))
	assert_str(await _band_on_panel()).is_equal("Met. Loyalty: devoted.")
	_ok(await _d.answer_recruit(Driver.BROKE_DEAL))
	assert_int(await _debug_number()).is_equal(55)
	assert_str(await _band_on_panel()).is_equal("A candidate. Loyalty: steady.")
	# Another conversation's tag: the threat in the yard lowers it for protects_humans (55 -> 45).
	_ok(await _d.hq_to_yard() and await _d.threaten_lamplighter())
	assert_bool(GameState.has_choice(Driver.THREAT_TAG)).is_true()
	assert_int(await _debug_number()).is_equal(45)


## Opens the roster panel at the station, checks no number leaks, returns the recruit's state and band line.
func _band_on_panel() -> String:
	_ok(await _d.open_roster())
	var text: String = _d.roster_note_text()
	var loyalty: int = Roster.get_loyalty(Driver.RECRUIT)
	assert_array(Array(_d.loyalty_leaks(loyalty))).override_failure_message(
			"the roster panel shows loyalty %d: %s" % [loyalty, _d.loyalty_leaks(loyalty)]).is_empty()
	_ok(await _d.close_screen(_d.roster_panel()))
	return text


## The number the debug Roster page shows (F1, the page, F1).
func _debug_number() -> int:
	_ok(await _d.open_debug_roster())
	var shown: int = _d.debug_number()
	_ok(await _d.close_debug())
	return shown


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
