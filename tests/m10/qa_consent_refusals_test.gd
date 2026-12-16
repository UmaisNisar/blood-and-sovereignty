extends GdUnitTestSuite
## QA M10: no in-game action turns the recruit without informed consent (a fixed point, CLAUDE.md; Q-10).
## One recruited human at the HQ, then each way a turning must be refused, through the real roster station,
## roster panel and recruitment flow with named-action keys: "Not now" on the disclosure and reopening (asked
## again, nothing recorded); agreeing, "Not now", reopening (a recorded consent is not current: the
## disclosure and the ask come again); declining (consent conditions unmet: loyalty wavering, set on the debug
## page; the recorded consent is withdrawn); not at dusk; not at the HQ (no roster station anywhere else, and
## leaving the HQ at dusk begins the night); short of Blood. The reserve and the recruit's state never change.
## Saves: user://test_saves/qa_m10_consent.

const Session := preload("res://tests/m10/qa_session_m10.gd")
const Driver := preload("res://tests/m10/qa_driver_m10.gd")
const SAVE_DIR := "user://test_saves/qa_m10_consent"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start(self, SAVE_DIR)) as Driver
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_every_in_game_path_without_current_consent_or_conditions_is_refused() -> void:
	_ok(await _d.opening_night_to_dusk() and await _d.answer_recruit(Driver.KEPT_WORD))
	_ok(await _d.debug_night(&"reserve_add"))
	_ok(await _d.open_roster() and await _d.panel_act() and await _d.flow_take(RecruitmentFlowScreen.RECRUIT))
	_ok(await _d.close_flow())
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("recruited")
	# 1. "Not now" on the disclosure, then reopen: the disclosure again, nothing recorded.
	_ok(await _d.panel_act() and await _d.flow_take(RecruitmentFlowScreen.NOT_NOW))
	_ok(await _d.wait_until(func() -> bool: return not _d.flow().is_open(), "Not now to close the flow"))
	assert_bool(Roster.has_consent(Driver.RECRUIT)).is_false()
	_ok(await _d.panel_act())
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	assert_array(_d.flow().get_choices()).is_equal([RecruitmentFlowScreen.ASK, RecruitmentFlowScreen.NOT_NOW])
	# 2. They agree, "Not now"; reopened, the recorded consent doesn't skip the disclosure or the ask.
	_ok(await _d.flow_take(RecruitmentFlowScreen.ASK))
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.CONSENTED)
	_ok(await _d.flow_take(RecruitmentFlowScreen.NOT_NOW))
	_ok(await _d.wait_until(func() -> bool: return not _d.flow().is_open(), "Not now to close the flow"))
	assert_bool(Roster.has_consent(Driver.RECRUIT)).is_true()
	_ok(await _d.panel_act())
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	assert_bool(_d.flow().get_choices().has(RecruitmentFlowScreen.TURN)).is_false()
	_d.flow().turn_now()  # not an in-game action: the screen's own guard on a step that isn't the agreement
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("recruited")
	_ok(await _d.close_flow() and await _d.close_screen(_d.roster_panel()))
	# 3. Declining: wavering loyalty fails their consent condition; the earlier consent is withdrawn.
	_ok(await _d.debug_loyalty(20))
	_ok(await _d.open_roster())
	assert_str(_d.roster_note_text()).is_equal("Recruited. Loyalty: wavering.")
	_ok(await _d.panel_act() and await _d.flow_take(RecruitmentFlowScreen.ASK))
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.DECLINED)
	assert_str(_d.flow().get_text()).contains("says no")
	assert_array(_d.flow().get_choices()).is_equal([RecruitmentFlowScreen.CLOSE])
	assert_bool(Roster.has_consent(Driver.RECRUIT)).is_false()
	assert_array(Array(_d.loyalty_leaks(20))).is_empty()
	_ok(await _d.close_flow() and await _d.close_screen(_d.roster_panel()))
	_ok(await _d.debug_loyalty(60))
	# 4. Not dusk: leaving the HQ at dusk begins the night; back at the HQ, the panel refuses.
	_ok(await _d.hq_to_yard())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	_ok(await _d.yard_to_hq())
	await _refused_at_panel("A turning can only be done at dusk.")
	# 5. Not at the HQ: the HQ is the only location with a roster station.
	assert_array(_locations_with_roster_station()).is_equal([NightCycle.HQ_LOCATION])
	# 6. Short of Blood at the next dusk: reserve 20 of 30.
	_ok(await _d.sleep() and await _d.close_dawn())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	_ok(await _d.open_debug_night() and await _d.press_night(&"reserve_0") and await _d.press_night(&"reserve_add")
			and await _d.press_night(&"reserve_add") and await _d.close_debug())
	assert_int(Headquarters.get_blood_reserve()).is_equal(20)
	await _refused_at_panel("The HQ's Blood reserve is too low for a turning.")
	assert_str(String(Roster.get_state(Driver.RECRUIT))).is_equal("recruited")
	assert_bool(Roster.has_consent(Driver.RECRUIT) or Roster.turning_failed(Driver.RECRUIT)).is_false()


## Opens the panel: the note gives `reason` and no Turn mark; interact shows the reason and opens nothing.
func _refused_at_panel(reason: String) -> void:
	_ok(await _d.open_roster())
	assert_str(_d.roster_note_text()).contains(reason)
	assert_str(_d.roster_panel().get_note(Driver.RECRUIT).get_mark()).is_empty()
	await _d.press(KEY_E)
	await _d.frames(4)
	assert_bool(_d.flow().is_open()).is_false()
	assert_str(_d.roster_panel().get_message()).is_equal(reason)
	_ok(await _d.close_screen(_d.roster_panel()))


func _locations_with_roster_station() -> Array[StringName]:
	var found: Array[StringName] = []
	var registry := load("res://content/locations/location_registry.tres") as LocationRegistry
	for id: StringName in registry.scenes:
		var scene := load(registry.scene_path(id)) as PackedScene
		var root: Node = scene.instantiate()
		for node: Node in root.find_children("*", "Area2D", true, false):
			if node is RosterStation:
				found.append(id)
				break
		root.free()
	return found


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
