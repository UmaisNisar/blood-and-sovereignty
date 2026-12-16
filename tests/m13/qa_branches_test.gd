extends GdUnitTestSuite
## QA M13, scenario 2 (Roadmap M13 done-when: every branch reached once), in the real game from the title: New
## Game, the packet, the board, the quay door; the way in (the hatch after Hanne's tip = sneak; seen by a quay guard
## and both guards fought down, then the front door = fight); the two keepers (fought), Bram at the grate, Ida
## (joins, promised), the pay desk by Senses; the Factor's decision; for the frame, out by the hatch and the ledger
## planted in Draven's watch box; back through the quay door; the bed; the dawn report; the end card.
## Each branch checks: the approach and outcome recorded; the dawn report's operation line and its row of field 12
## (Sable's event, the attribution line, the rumour), no other row's, and no demo event or rumour; the dawn
## autosave (OK, in the test folder); the end card after the report closes. Blackmail also checks the card shows
## once (a second dawn), eliminate-loud "Return to title" then Continue from the autosave, the partial run the next
## dusk's fail-forward assignments. Adrian is made invulnerable for these runs (Health's own seam): the fights are
## scenario 4's subject (qa_quay_test.gd), the story is this one's.
## Saves: user://test_saves/m13_qa/branches; settings: user://test_settings/m13_qa/branches.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/branches"
const SETTINGS := "user://test_settings/m13_qa/branches.cfg"
const QUEST := &"quest_slice_factors_books"
const SUCCESS_LINE := "The Sable warehouse stands open, and the people it held are home."
const PARTIAL_LINE := "The people from the Sable hold are home. The Factor is still at his books."
const BLAMES_DRAVEN := "House Sable blames House Draven for the attack on it."
const NOBODY := "House Sable does not know who struck it."
const KNOWS_YOU := "House Sable knows you were behind the attack on it."
## Field 12: [event, attribution line, rumour] ("" for none).
const ROWS: Dictionary[String, Array] = {
	"blackmail": [&"fe_slice_sable_squeezes_quay", "", &"rm_slice_new_master"],
	"frame clean": [&"fe_slice_sable_strikes_draven", BLAMES_DRAVEN, &"rm_slice_handed_knives"],
	"frame seen": [&"fe_slice_sable_doubts_frame", BLAMES_DRAVEN, &"rm_slice_handed_knives"],
	"eliminate quiet": [&"fe_slice_sable_prices_killer", NOBODY, &"rm_slice_locked_door"],
	"eliminate loud": [&"fe_slice_sable_prices_killer", KNOWS_YOU, &"rm_slice_through_the_guards"],
	"partial": [&"", "", &""],
}

var _s: Session = null
var _d: Driver = null
var _content: PoliticsContent = null


func before() -> void:
	_content = load(PoliticsContent.PATH) as PoliticsContent


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_sneak_and_blackmail_and_the_card_shows_once() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("blackmail"))
	_recorded(&"sneak", &"blackmail")
	assert_bool(GameState.has_flag(&"flag_slice_quay_fight")).is_false()
	_ok(await _d.warehouse_to_hatch())
	await _dawn_and_card("blackmail", OperationResult.SUCCESS)
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	# Dusk of night 2 at the HQ: the end note and Ida by the stove.
	assert_int(GameState.get_night()).is_equal(2)
	assert_bool(_d.present("EndNote")).is_true()
	assert_bool(_d.present("Ida")).is_true()
	await _ida_dusk("blackmail", ["So he's on your books now.", "And you kept the book. Good."], false)
	# A second night and dawn: the card does not come back.
	_ok(await _d.hq_to_docks())
	_ok(await _d.docks_to_hq())
	_ok(await _d.sleep())
	_ok(await _d.close_report())
	await _d.physics_frames(10)
	assert_bool(_d.end_card().is_open()).override_failure_message("the card showed a second time").is_false()
	assert_bool(SliceEndCard.shown_in_session()).is_true()
	print("QA_M13 branch sneak+blackmail: card shown once (second dawn of night %d: none)" % (GameState.get_night() - 1))


func test_sneak_and_frame_is_clean() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("deceive"))
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).is_true()
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.plant_ledger())
	_recorded(&"sneak", &"frame")
	assert_bool(GameState.has_item(&"item_slice_ledger")).override_failure_message("the ledger was planted").is_false()
	assert_bool(GameState.has_flag(&"flag_slice_frame_seen")).is_false()
	await _dawn_and_card("frame clean", OperationResult.SUCCESS)
	_ok(await _d.card_choose(false, true))
	await _ida_dusk("frame clean", ["Draven's paying for what Sable did.", "And the book went where Sable could find it."], false)


func test_fight_and_frame_is_seen() -> void:
	_ok(await _d.night_to_warehouse(true))
	assert_bool(GameState.has_flag(&"flag_slice_quay_fight")).is_true()
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("deceive"))
	_ok(await _d.warehouse_to_front())
	_ok(await _d.plant_ledger())
	_recorded(&"fight", &"frame")
	assert_bool(GameState.has_flag(&"flag_slice_frame_seen")).is_true()
	await _dawn_and_card("frame seen", OperationResult.SUCCESS)
	_ok(await _d.card_choose(false))
	await _ida_dusk("frame seen", ["Draven's paying for what Sable did.", "And the book went where Sable could find it."], true)


func test_sneak_and_eliminate_is_quiet() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("eliminate"))
	_recorded(&"sneak", &"eliminate")
	assert_bool(_d.present("Factor")).is_false()
	assert_bool(_d.present("InspectAftermath")).is_true()
	var aftermath := await _d.inspect("InspectAftermath")
	assert_str(aftermath[0]).starts_with("The chair is on its side.")
	_ok(await _d.warehouse_to_hatch())
	await _dawn_and_card("eliminate quiet", OperationResult.SUCCESS)
	_ok(await _d.card_choose(false))
	await _ida_dusk("eliminate quiet", ["There'll be a new Factor by the thaw.", "And you kept the book. Good."], false)


func test_fight_and_eliminate_is_loud_then_return_to_title_and_continue_the_autosave() -> void:
	_ok(await _d.night_to_warehouse(true))
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("eliminate"))
	_recorded(&"fight", &"eliminate")
	_ok(await _d.warehouse_to_front())
	await _dawn_and_card("eliminate loud", OperationResult.SUCCESS)
	_ok(await _d.card_choose(true))
	_ok(await _d.wait_until(func() -> bool: return is_instance_valid(_s.title) and _s.title.is_inside_tree(),
			"the title after Return to title"))
	assert_int(_s.returns_to_title).is_equal(1)
	assert_bool(_s.title.can_continue()).override_failure_message("Continue after the dawn autosave").is_true()
	assert_int(_s.title.get_continue_slot()).is_equal(SaveManager.AUTOSAVE_SLOT)
	assert_int(_s.title.get_selected()).is_equal(TitleScreen.Item.CONTINUE)
	# Continue: the dawn autosave, dusk of night 2 at the HQ, the night's results kept; no card again.
	GameState.reset()
	_ok(await _d.continue_game(_s.title))
	assert_str(String(_d.here())).is_equal(String(Driver.HQ))
	assert_int(GameState.get_night()).is_equal(2)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_bool(GameState.has_flag(&"flag_slice_dawn_passed")).is_true()
	_recorded(&"fight", &"eliminate")
	assert_bool(_d.present("EndNote")).is_true()
	await _d.physics_frames(10)
	assert_bool(_d.end_card().is_open()).is_false()
	await _ida_dusk("eliminate loud", ["There'll be a new Factor by the thaw.", "And you kept the book. Good."], true)
	print("QA_M13 branch fight+eliminate: Return to title, Continue loaded slot %d at %s night %d %s"
			% [_d.loads.back()[0], _d.here(), GameState.get_night(), NightCycle.get_phase()])


func test_partial_leave_the_factor_return_and_sleep_then_fail_forward() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("leave"))
	assert_str(String(Quests.status(QUEST))).is_equal("active")
	assert_str(String(Quests.outcome(QUEST))).is_empty()
	_ok(await _d.warehouse_to_hatch())
	await _dawn_and_card("partial", OperationResult.PARTIAL)
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	await _ida_dusk("partial", ["He's still at his desk, then"], false)
	# The next dusk: the operation again and both fail-forward assignments (the ledger is held).
	_ok(await _d.open_board())
	var notes: Array[StringName] = _d.board().get_note_ids()
	print("QA_M13 branch partial: next dusk's board %s" % [notes])
	for id: StringName in [Driver.OP_WAREHOUSE, Driver.OP_SQUEEZE, Driver.OP_REMOVAL]:
		assert_bool(id in notes).override_failure_message("%s not offered: %s" % [id, notes]).is_true()
	for id: StringName in notes:
		assert_bool(String(id).begins_with("op_demo_")).override_failure_message("demo %s offered" % id).is_false()
	_ok(await _d.close_screen(_d.board()))


# --- Shared ---------------------------------------------------------------------------------------------

func _recorded(approach: StringName, outcome: StringName) -> void:
	assert_str(String(Quests.approach(QUEST))).override_failure_message(_d.error).is_equal(String(approach))
	assert_str(String(Quests.outcome(QUEST))).is_equal(String(outcome))
	assert_str(String(Quests.status(QUEST))).is_equal("completed")


## From the quay (anywhere): the HQ door, the bed, the dawn report with `row`, the autosave; closes the report and
## expects the end card.
func _dawn_and_card(row: String, result: StringName) -> void:
	_ok(await _d.docks_to_hq())
	assert_bool(_d.present("Sleep")).override_failure_message("the bed is hidden after the captives").is_true()
	var saves_before: int = _d.saves.size()
	_ok(await _d.sleep())
	var lines := Array(_d.dawn_lines())
	print("QA_M13 branch %s dawn: %s" % [row, lines])
	var title: String = String(_d.dawn_screen().get_report().entries[0].get("title", ""))
	assert_bool(("%s: %s" % [title, DawnReportScreen.result_word(result)]) in lines) \
			.override_failure_message("%s: no '%s' result line in %s" % [row, result, lines]).is_true()
	assert_bool((SUCCESS_LINE if result == OperationResult.SUCCESS else PARTIAL_LINE) in lines).is_true()
	var expected: Array = ROWS[row]
	var event: StringName = expected[0]
	for other: String in ROWS:
		var other_event: StringName = ROWS[other][0]
		if other_event.is_empty() or other_event == event:
			continue
		assert_bool(_content.find_event(other_event).report_text in lines) \
				.override_failure_message("%s shows %s's event" % [row, other]).is_false()
	if not event.is_empty():
		assert_bool(_content.find_event(event).report_text in lines) \
				.override_failure_message("%s: event %s missing" % [row, event]).is_true()
	for line: String in [BLAMES_DRAVEN, NOBODY, KNOWS_YOU]:
		assert_bool(line in lines).override_failure_message("%s: '%s'" % [row, line]).is_equal(line == expected[1])
	var shown: Array[StringName] = []
	for rumour: RumourData in _content.rumours:
		if rumour.text in lines:
			shown.append(rumour.id)
	var rumour_id: StringName = expected[2]
	assert_array(shown).override_failure_message("%s rumours %s" % [row, shown]) \
			.is_equal([rumour_id] if not rumour_id.is_empty() else [])
	for each: FamilyEventData in _content.events:
		if String(each.id).begins_with("fe_demo_"):
			assert_bool(each.report_text in lines).override_failure_message("demo %s" % each.id).is_false()
	for line: String in lines:
		assert_bool(line.contains("(greybox)")).override_failure_message("greybox: " + line).is_false()
	# The dawn autosave, in the test folder.
	assert_int(_d.dawn_screen().get_report().autosave_error).is_equal(OK)
	var autosaved: bool = false
	for i: int in range(saves_before, _d.saves.size()):
		autosaved = autosaved or (_d.saves[i][0] == SaveManager.AUTOSAVE_SLOT and _d.saves[i][1] == OK)
	assert_bool(autosaved).override_failure_message("no dawn autosave").is_true()
	assert_bool(FileAccess.file_exists(SAVE_DIR.path_join("autosave.json"))).is_true()
	# The end card after the report closes, and not before.
	assert_bool(_d.end_card().is_open()).is_false()
	_ok(await _d.close_report())
	_ok(await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the end card", 2000))
	assert_str(_d.end_card().get_title_text()).is_equal("The night is over")
	assert_array(Array(_d.end_card().get_item_texts())).is_equal(["Continue playing", "Return to title"])
	assert_bool(get_tree().paused).is_true()


## Ida by the stove at the dusk after: her reaction to the method (`expected`, each the start of a line she says),
## the gate line only after a fight, the page, and the roster desk.
func _ida_dusk(row: String, expected: Array[String], fight: bool) -> void:
	var said := PackedStringArray()
	_ok(await _d.talk("Ida", ["It's my sister's hand."], said))
	print("QA_M13 branch %s Ida at dusk: %s" % [row, said])
	var text := "
".join(said)
	for start: String in expected:
		assert_str(text).override_failure_message("%s: Ida never says '%s': %s" % [row, start, said]).contains(start)
	assert_bool(text.contains("The whole quay heard you at that gate.")).is_equal(fight)
	assert_str(text).contains("The little desk in the far corner.")
	for other: String in ["So he's on your books now.", "Draven's paying for what Sable did.", "There'll be a new Factor by the thaw.",
			"He's still at his desk, then"]:
		if not other in expected:
			assert_bool(text.contains(other)).override_failure_message("%s: Ida says '%s'" % [row, other]).is_false()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
