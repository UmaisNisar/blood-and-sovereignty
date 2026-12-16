extends GdUnitTestSuite
## The slice's conversations and content beyond the six dawn rows (M13; docs/quests/quest_slice_factors_books.md
## and the three dialogue notes): Ida's three answers and the threat that closes her off, her tip, the gates on the
## Factor's choice and the watch box, re-reading and re-opening, Ida at dusk, the New Game contract, the recruit,
## the line lengths, and the player-facing text (no digit, no "(greybox)": plan H5, Q-51).

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const QUEST := &"quest_slice_factors_books"
const IDA := &"recruit_slice_ida"
const MAX_LINE := 140
const DIALOGUES: Array[String] = [Driver.HQ, Driver.DOCKS, Driver.WAREHOUSE]

var _d: Driver = null


func before_test() -> void:
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	_d.restore()


## A threat at the grate (Q-57: a tag, never harm): Ida refuses, and Bram's reunion line is the fearful one.
func test_threatening_the_captives_closes_ida_off() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false)
	_ok(await _d.free_captives(true))
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_true()
	assert_bool(GameState.has_flag(&"flag_slice_captives_freed")).is_true()
	assert_str(String(Quests.approach(QUEST))).is_equal("sneak")
	_ok(await _d.talk_to_ida(true))
	assert_array(_d.transcript).contains(["char_slice_ida: You frighten people for a living. I've worked for one of those before."])
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.REFUSED))
	assert_bool(Quests.is_objective_done(QUEST, &"obj_slice_hear_ida")).is_true()
	_ok(await _d.play(Driver.DOCKS, "reunion", &"char_slice_bram"))
	assert_array(_d.transcript).contains(["char_slice_bram: Not a word. Not to anyone. You can go now."])


## Turning Ida away leaves her met and gone; asking first opens the pay desk without Senses.
func test_ida_turned_away_and_ida_s_tip() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false)
	_ok(await _d.free_captives())
	_ok(await _d.talk_to_ida(false, true, true))
	assert_bool(GameState.has_flag(&"flag_slice_ida_told")).is_true()
	assert_bool(GameState.has_flag(&"flag_slice_ida_left")).is_true()
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.MET))
	assert_str(String(GameState.get_attitude(&"char_slice_ida"))).is_equal("suspicious")
	assert_bool(Quests.is_objective_done(QUEST, &"obj_slice_hear_ida")).is_true()


## The honest answer: a candidate (cooperative), no promise, so no promise tag follows any method.
func test_the_honest_answer_makes_a_candidate_without_a_promise() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false)
	_ok(await _d.free_captives() and await _d.talk_to_ida(true, false))
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.CANDIDATE))
	assert_str(String(GameState.get_attitude(&"char_slice_ida"))).is_equal("cooperative")
	assert_bool(GameState.has_flag(&"flag_slice_promised_ledger")).is_false()
	_ok(await _d.open_pay_desk() and await _d.meet_factor("blackmail"))
	assert_bool(GameState.has_choice(&"kept_word")).is_false()
	# Ida can't be turned in the slice (D11).
	assert_bool((load(RecruitRegistry.PATH) as RecruitRegistry).find(IDA).can_be_turned).is_false()


## Before the captives are out Ida only waits.
func test_ida_waits_until_the_others_are_out() -> void:
	_ok(await _d.play(Driver.WAREHOUSE, "ida", &"char_slice_ida"))
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.UNKNOWN))


## Without the ledger the Factor's decision offers only "No figure" (eliminate needs no clue); the watch box is
## just a box; with the tally slip the investigative line shows.
func test_the_decision_without_the_ledger() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false, true)
	_ok(await _d.free_captives())
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", &"char_slice_factor", ["'Cargo, six.", "Every buyer's name"]))
	assert_str(_d.error).contains("in [\"No figure, Factor. I came here to end you.\", \"Not tonight.")
	assert_str(_d.error).ends_with("books.\"]")  # two responses only: the killing (with its beat) and the way out
	_ok(await _d.play(Driver.DOCKS, "watch_box", &"char_adrian"))
	assert_array(_d.transcript).is_equal(["char_adrian: Draven's watch box. Lamp lit, stool empty. The watch is at the Anchor."])


## Re-reading and re-opening: the packet without the choice, the empty drawer, the box after the frame.
func test_re_reading_and_re_opening() -> void:
	_ok(await _d.night_to_the_factor(false))
	_ok(await _d.play(Driver.HQ, "contact_packet", &"char_slice_contact"))
	_ok(await _d.play(Driver.WAREHOUSE, "pay_desk", &"char_adrian"))
	assert_array(_d.transcript).is_equal(["char_adrian: Empty. The book's in my coat."])
	_ok(await _d.plant_ledger())
	_ok(await _d.play(Driver.WAREHOUSE, "pay_desk", &"char_adrian"))
	assert_array(_d.transcript).is_equal(["char_adrian: Nothing left in the drawer."])
	_ok(await _d.play(Driver.DOCKS, "watch_box", &"char_adrian"))
	assert_int(_d.transcript.size()).is_equal(1)
	# The Factor, who was never deceived, only knows something left the building.
	_ok(await _d.play(Driver.WAREHOUSE, "factor", &"char_slice_factor"))
	assert_int(_d.transcript.size()).is_equal(1)


## Ida at dusk: one line before the dawn; after it, her reaction to the method, the promise and the page.
func test_ida_at_dusk_reacts_to_the_night() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("eliminate"))
	_ok(await _d.play(Driver.HQ, "ida_dusk", &"char_slice_ida"))
	assert_array(_d.transcript).is_equal(["char_slice_ida: Go on, then. I'll keep the stove in. Sitting up for bad news is something I'm good at."])
	_d.dawn()
	_ok(await _d.play(Driver.HQ, "ida_dusk", &"char_slice_ida", ["It's my sister's hand."]))
	assert_array(_d.transcript).contains([
		"char_slice_ida: There'll be a new Factor by the thaw. Same books. Different hand.",
		"char_slice_ida: And you kept the book. Good. Keep it close.",
		"char_slice_ida: I'm sorry. I never asked whose it was. I should have.",
		"char_slice_ida: If you want me, do it properly. The little desk in the far corner. Write me in there.",
	])


## Hanne's tip opens the hatch; after the rescue she is the reunion.
func test_hanne_s_tip_and_the_reunion() -> void:
	_d.cross_quay(false, true)
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne", ["I found this by their gate"]))
	assert_bool(GameState.has_flag(&"flag_slice_found_hatch")).is_true()
	GameState.apply_consequence(&"csq_slice_captives_freed", &"test")
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne"))
	assert_str(_d.transcript[0]).starts_with("char_slice_bram: All six of us got home.")


## The New Game contract (M13 plan H1, H2; NewGameData): the HQ's rest spawn at dusk of night 1, the opening
## consequence that sets the slice flag, the end flag, a title and two to four calm lines with no digit.
func test_the_new_game_data() -> void:
	var data := NewGameData.load_default()
	assert_object(data).is_not_null()
	assert_str(String(data.start_location)).is_equal("loc_demo_hq")
	assert_str(String(data.start_spawn)).is_equal("rest")
	assert_int(data.start_night).is_equal(1)
	assert_bool(data.start_at_dusk).is_true()
	assert_str(String(data.opening_consequence)).is_equal("csq_slice_new_game")
	assert_str(String(data.end_flag)).is_equal("flag_slice_dawn_passed")
	assert_str(data.end_title).is_not_empty()
	assert_int(data.end_lines.size()).is_between(2, 4)
	assert_bool(GameState.has_flag(&"flag_slice_active")).is_true()
	assert_bool(GameState.has_flag(&"flag_slice_work_pending")).is_true()
	var digit := RegEx.create_from_string("[0-9]")
	for line: String in [data.end_title] + Array(data.end_lines):
		assert_object(digit.search(line)).override_failure_message(line).is_null()


func test_every_slice_line_is_under_140_characters() -> void:
	for path: String in DIALOGUES:
		var source := DMCompiler.compile_string(FileAccess.get_file_as_string(path), path)
		assert_array(source.errors).is_empty()
		for key: Variant in source.lines:
			var text: String = (source.lines[key] as Dictionary).get("text", "")
			assert_int(text.length()).override_failure_message("%s:%d is %d characters" % [path, int(str(key)) + 1,
					text.length()]).is_less(MAX_LINE)


## Plan H5 and Q-51: the slice's player-facing political text and board text is final text: no "(greybox)", no digit.
func test_the_slice_s_player_facing_text_has_no_greybox_and_no_digit() -> void:
	var content := load(PoliticsContent.PATH) as PoliticsContent
	var texts: Array[String] = []
	var figure := content.find_figure(&"kf_slice_factor")
	texts.append_array([figure.title, figure.vulnerability_text])
	for event: FamilyEventData in content.events:
		if String(event.id).begins_with("fe_slice_"):
			texts.append(event.report_text)
	for rumour: RumourData in content.rumours:
		if String(rumour.id).begins_with("rm_slice_"):
			texts.append(rumour.text)
	for operation: OperationData in (load(OperationRegistry.PATH) as OperationRegistry).operations:
		if String(operation.id).begins_with("op_slice_"):
			texts.append_array([operation.title, operation.briefing])
			for outcome: OutcomeData in operation.outcomes:
				texts.append(outcome.report_text)
	# M14 §4G: five slice rumours (the four methods' and the boat lead's).
	assert_int(texts.size()).is_equal(2 + 5 + 5 + 3 * 5)
	var digit := RegEx.create_from_string("[0-9]")
	for text: String in texts:
		assert_str(text).override_failure_message("empty").is_not_empty()
		assert_str(text).not_contains("greybox")
		assert_object(digit.search(text)).override_failure_message(text).is_null()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
