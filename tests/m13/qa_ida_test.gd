extends GdUnitTestSuite
## QA M13, scenario 3 (Ida), in the real game from the title. Each run: the packet, the board, the quay, the hatch
## (Hanne's tip), the keepers, Bram at the grate, then Ida in the hold:
## - joins (promised): a candidate; at the HQ that night she says her one waiting line; after the dawn (the Factor
##   left alone: partial) she reacts and sends Adrian to the roster desk; the desk lists her alone (no demo recruit),
##   "Recruit" goes through RecruitmentFlow (confirm, Recruit) to recruited, with no consent recorded and no "Turn"
##   ever offered (can_be_turned false, D11); afterwards she says she is written in.
## - refuses after Adrian threatened the captives: refused, gone from the hold, never at the HQ, no action at the
##   desk.
## - turned away: her flag, gone from the hold, never at the HQ, never a candidate.
## Her dusk reactions to each method and promise are checked in qa_branches_test.gd (every branch's dusk).
## Adrian is invulnerable in these runs (the fights are qa_quay_test.gd's). Saves: user://test_saves/m13_qa/ida;
## settings: user://test_settings/m13_qa/ida.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/ida"
const SETTINGS := "user://test_settings/m13_qa/ida.cfg"
const IDA := &"recruit_slice_ida"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_ok(await _d.night_to_warehouse(false))


func after_test() -> void:
	await _s.stop()


func test_a_candidate_is_recruited_at_the_roster_desk_and_is_never_offered_turning() -> void:
	var said := PackedStringArray()
	# Before the others are out she waits.
	_ok(await _d.talk("Ida", [], said))
	assert_str(said[0]).contains("Get the others out first.")
	_ok(await _d.free_and_find())
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.CANDIDATE))
	assert_bool(GameState.has_flag(&"flag_slice_promised_ledger")).is_true()
	_ok(await _d.wait_until(func() -> bool: return not _d.present("Ida"), "a candidate to walk out", 15000))  # M14 B3
	_ok(await _d.meet_factor("leave"))
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.docks_to_hq())
	# At the HQ that night: by the stove, one line.
	assert_bool(_d.present("Ida")).is_true()
	said.clear()
	_ok(await _d.talk("Ida", [], said))
	assert_int(said.size()).is_equal(1)
	assert_str(said[0]).ends_with(": Go on, then. I'll keep the stove in. Sitting up for bad news is something I'm good at.")
	_ok(await _d.sleep())
	_ok(await _d.close_report())
	_ok(await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the end card"))
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	said.clear()
	_ok(await _d.talk("Ida", ["It's my sister's hand."], said))
	print("QA_M13 Ida at dusk (partial): %s" % [said])
	assert_str(said[said.size() - 1]).contains("do it properly. The little desk in the far corner. Write me in there.")
	# The desk: Ida alone, "Recruit", the flow's confirm (opens on Not now), Recruit.
	_ok(await _d.open_roster())
	assert_array(_d.roster_panel().get_note_ids()).is_equal([IDA])
	assert_str(_d.roster_panel().get_note(IDA).get_mark()).is_equal("Recruit")
	print("QA_M13 Ida's note before: '%s'" % (_d.roster_panel().get_note(IDA).get_node(^"Body") as Label).text)
	_ok(await _d.panel_act())
	assert_int(_d.flow().get_step()).is_equal(RecruitmentFlowScreen.Step.RECRUIT_CONFIRM)
	assert_str(String(_d.flow().get_selected_choice())).is_equal(String(RecruitmentFlowScreen.NOT_NOW))
	assert_bool(RecruitmentFlowScreen.TURN in _d.flow().get_choices()).is_false()
	_ok(await _d.flow_take(RecruitmentFlowScreen.RECRUIT))
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.RECRUITED))
	assert_bool(Roster.has_consent(IDA)).is_false()
	_ok(await _d.close_flow())
	var body := (_d.roster_panel().get_note(IDA).get_node(^"Body") as Label).text
	print("QA_M13 Ida's note after: '%s', mark '%s'" % [body, _d.roster_panel().get_note(IDA).get_mark()])
	assert_str(body).contains("A human ally.")
	assert_str(_d.roster_panel().get_note(IDA).get_mark()).is_empty()
	assert_int(_d.roster_panel().action_of(IDA)).is_equal(RosterPanel.Action.NONE)
	# Pressing on her again opens nothing (no turning flow).
	await _d.press(KEY_E)
	await _d.physics_frames(6)
	assert_bool(_d.flow().is_open()).override_failure_message("a flow opened for a recruited Ida").is_false()
	# M14 §4G (F3): a recruited Ida offers "Listen in a district" instead, so the press opens the district chooser;
	# Escape backs out of it to the roster first.
	assert_bool(RosterPanel.Action.LISTEN in _d.roster_panel().actions_of(IDA)).is_true()
	assert_bool(_d.roster_panel().is_choosing_district()) \
			.override_failure_message("interact on a recruited Ida did not open the district chooser").is_true()
	await _d.press(KEY_ESCAPE)
	await _d.physics_frames(6)
	assert_bool(_d.roster_panel().is_choosing_district()).is_false()
	assert_bool(_d.roster_panel().is_open()).is_true()
	_ok(await _d.close_screen(_d.roster_panel()))
	said.clear()
	# M14 H3: a talk straight after the last one gets her "still here" line; this checks the line a later visit gets.
	NpcTalkMemory.forget_recent()
	_ok(await _d.talk("Ida", [], said))
	# M14 H3: a kept promise adds her "entered it, in ink" line after this one.
	assert_int(said.size()).is_between(1, 2)
	assert_str(said[0]).ends_with(": I'm on your books now. Ask when you need me. I'll tell you what Sable's books leave out.")


func test_after_threatening_the_captives_she_refuses_and_is_gone() -> void:
	_ok(await _d.free_and_find(true))
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_true()
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.REFUSED))
	_ok(await _d.wait_until(func() -> bool: return not _d.present("Ida"), "a refusing Ida to walk out", 15000))  # M14 B3
	_ok(await _d.meet_factor("leave"))
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.docks_to_hq())
	assert_bool(_d.present("Ida")).override_failure_message("a refusing Ida at the HQ").is_false()
	_ok(await _d.open_roster())
	var ids: Array[StringName] = _d.roster_panel().get_note_ids()
	print("QA_M13 Ida refused: roster notes %s, body '%s'" % [ids, (_d.roster_panel().get_note(IDA).get_node(^"Body")
			as Label).text if IDA in ids else "-"])
	if IDA in ids:
		assert_str(_d.roster_panel().get_note(IDA).get_mark()).is_empty()
	assert_int(_d.roster_panel().action_of(IDA)).is_equal(RosterPanel.Action.NONE)
	_ok(await _d.close_screen(_d.roster_panel()))


func test_turned_away_she_leaves_and_never_comes() -> void:
	await set_invulnerable_and_free()
	_ok(await _d.wait_until(func() -> bool: return GameState.has_flag(&"flag_slice_captives_freed"), "the captives"))
	_ok(await _d.talk_ida(["You wrote them down as cargo", "Go, then."]))  # M14 (G11): her beat, then he lets her go
	assert_bool(GameState.has_flag(&"flag_slice_ida_left")).is_true()
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.MET))
	_ok(await _d.wait_until(func() -> bool: return not _d.present("Ida"), "Ida to walk out", 15000))  # M14 B3
	# She told nothing: the drawer needs Senses.
	assert_bool(_d.present("DrawerTold")).is_false()
	_ok(await _d.search_pay_desk(true))
	assert_bool(GameState.has_item(&"item_slice_ledger")).is_true()
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.docks_to_hq())
	assert_bool(_d.present("Ida")).is_false()
	assert_int(_d.roster_panel().action_of(IDA)).is_equal(RosterPanel.Action.NONE)


## The keepers down and Bram's grate (empathetic), without Ida yet.
func set_invulnerable_and_free() -> void:
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return _d.present("Grate"), "the grate", 2000))
	_ok(await _d.open_grate())


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
