extends GdUnitTestSuite
## M14 addendum 3, G11 (dialogue intent; agent N): before each irreversible choice in the slice the other person reacts
## or states the terms back, and Adrian commits or steps back. Nothing irreversible happens until he commits; stepping
## back records nothing; committing keeps the M13 consequences (the paths tests cover each one end to end through the
## same beats). Real content through the M13 content driver.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const QUEST := &"quest_slice_factors_books"
const IDA := &"recruit_slice_ida"

var _d: Driver = null


func before_test() -> void:
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	_d.restore()


## Bram names the threat before it is recorded; taking it back frees them with no tag.
func test_the_threat_has_a_beat_and_can_be_taken_back() -> void:
	_d.apply(&"csq_slice_keeper_west_down")
	_d.apply(&"csq_slice_keeper_east_down")
	# The beat comes before the tag: a choice is waiting and nothing is recorded yet.
	_ok(not await _d.play(Driver.WAREHOUSE, "hold", &"char_slice_bram", ["Nobody hears about tonight"]))
	assert_str(_d.transcript[_d.transcript.size() - 1]).contains("That's a threat.")
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_false()
	_ok(await _d.play(Driver.WAREHOUSE, "hold", &"char_slice_bram", ["Nobody hears about tonight", "No. Sable"]))
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_false()
	assert_bool(GameState.has_flag(&"flag_slice_captives_freed")).is_true()


## Meaning it records the tag, as in M13.
func test_meaning_the_threat_records_it() -> void:
	_ok(await _d.free_captives(true))
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_true()
	assert_bool(GameState.has_flag(&"flag_slice_captives_freed")).is_true()


## Ida says what the dismissal means before she goes; "Wait." takes it back and she can still be asked to join.
func test_ida_s_dismissal_has_a_beat_and_can_be_taken_back() -> void:
	_d.apply(&"csq_slice_keeper_west_down")
	_d.apply(&"csq_slice_keeper_east_down")
	_ok(await _d.free_captives())
	_ok(not await _d.play(Driver.WAREHOUSE, "ida", &"char_slice_ida", ["You wrote them down as cargo"]))
	assert_str(_d.transcript[_d.transcript.size() - 1]).contains("you'll not see me again")
	assert_bool(GameState.has_flag(&"flag_slice_ida_left")).is_false()
	_ok(await _d.play(Driver.WAREHOUSE, "ida", &"char_slice_ida",
			["You wrote them down as cargo", "Wait.", "I keep a room where the lock", "You have my word."]))
	assert_bool(GameState.has_flag(&"flag_slice_ida_left")).is_false()
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.CANDIDATE))
	assert_bool(GameState.has_flag(&"flag_slice_promised_ledger")).is_true()


## Letting her go is the M13 consequence: she leaves, still only met.
func test_letting_ida_go_keeps_the_m13_consequence() -> void:
	_ok(await _d.free_captives())
	_ok(await _d.talk_to_ida(false))
	assert_bool(GameState.has_flag(&"flag_slice_ida_left")).is_true()
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.MET))


## Each of the Factor's three outcomes has its beat; stepping back from all three, then leaving, records nothing.
func test_the_factor_states_each_price_and_stepping_back_records_nothing() -> void:
	_ok(await _d.night_to_the_factor(false))
	var attitude := GameState.get_attitude(&"char_slice_factor")
	_ok(await _d.play(Driver.WAREHOUSE, "factor", &"char_slice_factor", ["You can't afford me",
			"Every buyer's name", "Not yet.", "Draven sent me", "Forget Draven.", "No figure, Factor", "No. Not like this.",
			"Not tonight."]))
	var said := "\n".join(_d.transcript)
	assert_str(said).contains("You would own me.")  # M14 §4G (F2): the Factor never uses a contraction
	assert_str(said).contains("the quay pays for it")
	assert_str(said).contains("write a new one in my chair")
	assert_str(String(Quests.outcome(QUEST))).is_empty()
	assert_bool(GameState.has_flag(&"flag_slice_factor_dead")).is_false()
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).is_false()
	assert_str(String(GameState.get_attitude(&"char_slice_factor"))).is_equal(String(attitude))
	assert_bool(GameState.has_choice(&"kept_word")).is_false()


## Choosing an outcome stops at its beat: nothing irreversible has happened until Adrian commits.
func test_nothing_happens_before_the_commit() -> void:
	_ok(await _d.night_to_the_factor(false))
	for pick: String in ["Every buyer's name", "Draven sent me", "No figure, Factor"]:
		_ok(not await _d.play(Driver.WAREHOUSE, "factor", &"char_slice_factor", ["You can't afford me", pick]))
		assert_str(_d.error).contains("no pick left")
		assert_str(String(Quests.outcome(QUEST))).override_failure_message(pick).is_empty()
		assert_bool(GameState.has_flag(&"flag_slice_factor_dead")).override_failure_message(pick).is_false()
		assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).override_failure_message(pick).is_false()


## Committing keeps the M13 consequences: blackmail (and the kept promise), the lie, the killing.
func test_committing_keeps_each_consequence() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("blackmail"))
	assert_str(String(Quests.outcome(QUEST))).is_equal("blackmail")
	assert_str(String(GameState.get_attitude(&"char_slice_factor"))).is_equal("fearful")
	assert_bool(GameState.has_choice(&"kept_word")).is_true()
	_d.restore()
	_d = Driver.new()
	_d.install()
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("deceive"))
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).is_true()
	assert_str(String(Quests.outcome(QUEST))).is_empty()
	_d.restore()
	_d = Driver.new()
	_d.install()
	_ok(await _d.night_to_the_factor(true) and await _d.meet_factor("eliminate"))
	assert_str(String(Quests.outcome(QUEST))).is_equal("eliminate")
	assert_bool(GameState.has_flag(&"flag_slice_factor_dead")).is_true()


## With the promise made, the watch box says the frame breaks it before the choice.
func test_the_watch_box_foreshadows_the_broken_promise() -> void:
	_ok(await _d.night_to_the_factor(false))
	_ok(not await _d.play(Driver.DOCKS, "watch_box", &"char_adrian"))
	assert_str("\n".join(_d.transcript)).contains("I swore to Ida")
	assert_bool(GameState.has_choice(&"broke_deal")).is_false()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
