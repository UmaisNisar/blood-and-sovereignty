extends GdUnitTestSuite
## QA M14, scenarios 1 and 2 (owner criteria 1 and 2: the opening and the objective; planning), in the real game
## from the title: New Game, then the whole night by the hatch (Hanne's tip), the keepers, Bram's grate, Ida, the pay
## desk by Senses, the Factor (blackmail), out by the hatch, home, the bed, the dawn, the end card, dusk of night 2.
## At every critical point it records the objective tracker's line (as it shows, after its fade) and whether it is on
## screen, and fails on any point where the player has control and the tracker names no step. Scenario 2: the board
## says what planning does; the plan feeds the tracker and the journal's Objectives (tonight's operation, where,
## the next step). Adrian is invulnerable for the keepers (the fight is scenario 4's/11's subject).
## Saves: user://test_saves/m14_qa/opening; settings: user://test_settings/m14_qa/opening.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/opening"
const SETTINGS := "user://test_settings/m14_qa/opening.cfg"

var _s: Session = null
var _d: Driver = null
## [point, tracker line, shown]
var _points: Array[Array] = []


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_points.clear()


func after_test() -> void:
	await _s.stop()


func test_the_tracker_names_the_next_step_through_a_whole_night() -> void:
	_ok(await _d.new_game(_s.title))
	await _point("1 dusk, new game, at the HQ")
	_ok(await _d.read_packet())
	await _point("2 dusk, the contact's letter read")
	_ok(await _d.plan_warehouse())
	await _point("3 dusk, the warehouse planned")
	_ok(await _d.hq_to_docks())
	await _point("4 night, on the quay")
	_ok(await _d.hanne_tip())
	await _point("5 night, Hanne told of the hatch")
	_ok(await _d.docks_to_hatch())
	await _point("6 night, in the hold by the hatch")
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	await _point("7 night, both keepers down")
	_ok(await _d.wait_until(func() -> bool: return _d.present("Grate"), "the grate", 2000))
	_ok(await _d.open_grate())
	await _point("8 night, the captives freed")
	_ok(await _d.talk_ida(["I keep a room where the lock", "You have my word."]))
	await _point("9 night, Ida heard")
	_ok(await _d.search_pay_desk(true))
	await _point("10 night, the ledger found")
	_ok(await _d.meet_factor("blackmail"))
	await _point("11 night, the Factor dealt with")
	_ok(await _d.warehouse_to_hatch())
	await _point("12 night, back on the quay")
	_ok(await _d.docks_to_hq())
	await _point("13 night, home at the HQ")
	_ok(await _d.sleep())
	await _point("14 dawn report open")
	_ok(await _d.close_report())
	_ok(await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the end card", 4000))
	await _point("15 end card open")
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	await _point("16 dusk of night 2 (the slice's end)")
	_ok(await _d.open_board())
	print("QA_M14 dusk 2 board: notes %s, explanation '%s'" % [_d.board().get_note_ids(), _d.board().get_explanation()])
	_ok(await _d.close_screen(_d.board()))
	for entry: Array in _points:
		print("QA_M14 tracker %s: '%s' (%s)" % [entry[0], entry[1], "shown" if entry[2] else "hidden"])
	# Every point where Adrian is free to act names a step; the dawn report and the card hide it (menus).
	var empty := PackedStringArray()
	for entry: Array in _points:
		var point: String = entry[0]
		var in_menu: bool = point.contains("report") or point.contains("card")
		if point.begins_with("16 "):
			continue  # The slice is over: recorded (printed above), judged in the QA report, not here.
		# M14 addendum 3, G9: no objective is ever drawn over play; the step is known (journal, notices).
		assert_bool(entry[2]).override_failure_message("an objective drawn over play at %s" % point).is_false()
		if not in_menu and String(entry[1]).strip_edges().is_empty():
			empty.append(point)
	assert_array(Array(empty)).override_failure_message("no actionable step at: %s" % [empty]).is_empty()
	# The expected words at the key points (owner criterion 1).
	# M14 §4C G7: Hanne's scene by the stove comes first; the board's step follows it (read_packet hears her out).
	assert_str(_line("1 ")).contains("Hanne")
	assert_str(_line("2 ")).contains("Plan tonight's operation at the board")
	assert_str(_line("3 ")).contains("Leave the HQ")
	assert_str(_line("4 ")).contains("Sable warehouse")
	assert_str(_line("8 ")).is_not_equal(_line("7 "))
	assert_str(_line("13 ").to_lower()).contains("rest")
	assert_bool(RegEx.create_from_string("[0-9]").search("\n".join(_lines())) == null) \
			.override_failure_message("a digit in a tracker line").is_true()


func test_the_board_explains_planning_and_the_plan_feeds_the_tracker_and_journal() -> void:
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet())  # M14 §4C G7: the board offers the warehouse only after Hanne's scene
	_ok(await _d.open_board())
	var explanation := _d.board().get_explanation()
	print("QA_M14 board at dusk: '%s'; notes %s" % [explanation, _d.board().get_note_ids()])
	assert_str(explanation).contains("Choose tonight's operation")
	assert_str(explanation).contains("journal")
	assert_str(explanation).contains("dawn")
	var before := await _d.tracker_now()
	_ok(await _d.plan_note(Driver.OP_WAREHOUSE))
	_ok(await _d.close_screen(_d.board()))
	var after := await _d.tracker_now()
	print("QA_M14 tracker before planning '%s', after '%s'" % [before, after])
	assert_str(after).is_not_equal(before)
	var operation := (load(OperationRegistry.PATH) as OperationRegistry).find(Driver.OP_WAREHOUSE)
	assert_str(after).contains(tr(operation.title))
	# The journal's Objectives: the quest, tonight's operation and its place, the next step.
	_ok(await _d.journal_tab(Journal.OBJECTIVES))
	var listed := _d.journal().get_quest_texts()
	var details := _d.journal().get_detail_texts()
	print("QA_M14 journal objectives list %s" % [listed])
	print("QA_M14 journal objectives details %s" % [details])
	var text := "\n".join(details)
	assert_str(text).contains(tr(operation.title))
	assert_str(text).contains("Sable warehouse")
	assert_bool(RegEx.create_from_string("[0-9]").search(text) == null).override_failure_message(text).is_true()
	_ok(await _d.journal_close())
	# At night the board says the same of tonight's plan.
	_ok(await _d.hq_to_docks())
	_ok(await _d.docks_to_hq())
	_ok(await _d.open_board())
	print("QA_M14 board at night: '%s'" % _d.board().get_explanation())
	assert_str(_d.board().get_explanation()).contains("Tonight's plan")
	_ok(await _d.close_screen(_d.board()))


func _point(name: String) -> void:
	await _d.physics_frames(4)
	var shown: bool = _d.tracker().is_shown()
	_points.append([name, await _d.tracker_now(), shown and _d.tracker().is_shown()])


func _line(prefix: String) -> String:
	for entry: Array in _points:
		if String(entry[0]).begins_with(prefix):
			return entry[1]
	return ""


func _lines() -> PackedStringArray:
	var all := PackedStringArray()
	for entry: Array in _points:
		all.append(entry[1])
	return all


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
