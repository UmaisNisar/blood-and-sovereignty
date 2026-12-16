extends GdUnitTestSuite
## QA M11, real game (core/main/main.tscn, injected keys and simulated gamepad buttons; no physical controller):
## Roadmap M11 "the test key figure can be handled in three different ways, with different results that can be
## seen at dawn" (three fresh games: blackmail, ambush, turn his soldiers), and "An assassinated key figure is
## replaced after the set delay, with the replacement type the rules predict" (F8), each surviving save and load.
## Setup shortcut (said where used): Money +50 on the debug Night page so a new game can build the Map room at
## dusk of night 1 (the real build), which gives the contacts the step they need for difficulty 3.
## Saves: user://test_saves/qa_m11_figure.

const Session := preload("res://tests/m11/qa_session_m11.gd")
const Driver := preload("res://tests/m11/qa_driver_m11.gd")
const SAVE_DIR := "user://test_saves/qa_m11_figure"
const DRAVEN := Politics.DRAVEN
const FILLED := "House Draven has filled the post of the test lieutenant (greybox)."

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	await _fresh()


func after_test() -> void:
	await _s.stop()


func test_the_key_figure_handled_three_ways_gives_three_different_dawns() -> void:
	var start: Dictionary = Factions.state().family(DRAVEN).duplicate(true)
	var start_sable: StringName = Factions.relation(DRAVEN, Politics.SABLE)
	# 1. Blackmail (political): Map room (Money +50 from the debug page, real build), contacts 2 + 1 = 3.
	_ok(await _d.opening_night_to_dusk() and await _d.afford_and_build_map_room())
	_ok(await _d.plan(Driver.OP_BLACKMAIL))
	var blackmail: PackedStringArray = await _dawn("blackmail")
	assert_array(Array(blackmail)).contains(["Blackmail the lieutenant (greybox): Success"])
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_equal("compromised")
	assert_dict(Factions.state().family(DRAVEN)[PoliticsState.KEY_ATTRIBUTES]).is_equal(start[PoliticsState.KEY_ATTRIBUTES])
	assert_str(String(Factions.standing(DRAVEN))).is_equal("unaware")
	assert_str(String(Factions.reputation_level(Politics.ARCHITECT))).is_equal("unknown")
	assert_int(Factions.reputation_value(Politics.ARCHITECT)).is_greater(0)
	# It survives save and load: saved at dusk of night 2, a night of watching after it, then loaded.
	var saved: String = Driver.factions_text()
	_ok(await _d.save_at_hq(1))
	_ok(await _d.plan(Driver.OP_WATCH))
	assert_bool((await _d.play_night()).is_empty()).override_failure_message(_d.error).is_false()
	assert_str(Driver.factions_text()).is_not_equal(saved)
	_ok(await _d.load_row(1))
	assert_str(Driver.factions_text()).is_equal(saved)
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_equal("compromised")
	# 2. Ambush (violent), a fresh game: Map room again; Success is the clean kill.
	await _restart()
	_ok(await _d.opening_night_to_dusk() and await _d.afford_and_build_map_room())
	_ok(await _d.plan(Driver.OP_AMBUSH))
	var ambush: PackedStringArray = await _dawn("ambush")
	assert_array(Array(ambush)).contains(["Ambush the lieutenant (greybox): Success",
			"House Draven does not know who struck it."])
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_equal("vacant")
	# The killing takes its supports (Military 1, Stability 1) and Stability 1; the same dawn Draven hunts for the
	# attacker (fe_demo_draven_investigates: soldiers off their posts, Military disrupted for a night).
	assert_array(Array(ambush)).contains(["House Draven pulls soldiers off their posts to hunt for whoever attacked it."])
	assert_int(Factions.attribute(DRAVEN, Politics.MILITARY)).is_equal(int(start[PoliticsState.KEY_ATTRIBUTES][Politics.MILITARY]) - 2)
	assert_int(Factions.attribute(DRAVEN, Politics.STABILITY)).is_equal(int(start[PoliticsState.KEY_ATTRIBUTES][Politics.STABILITY]) - 2)
	assert_int(Factions.reputation_value(Politics.GHOST)).is_greater(0)
	# 3. Turn his soldiers (other), a fresh game, planned with the gamepad; contacts 2 against difficulty 2.
	await _restart()
	_ok(await _d.opening_night_to_dusk())
	_ok(await _d.plan(Driver.OP_TURN, true))
	var turn: PackedStringArray = await _dawn("turn soldiers")
	assert_array(Array(turn)).contains(["Turn the lieutenant's soldiers (greybox): Success"])
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_equal("present")
	assert_str(String(Factions.relation(DRAVEN, Politics.SABLE))).is_not_equal(String(start_sable))
	assert_int(Factions.attribute(DRAVEN, Politics.STABILITY)).is_equal(int(start[PoliticsState.KEY_ATTRIBUTES][Politics.STABILITY]) - 1)
	assert_int(Factions.reputation_value(Politics.DIPLOMAT)).is_greater(0)
	# Three different dawns.
	assert_array(Array(blackmail)).is_not_equal(Array(ambush))
	assert_array(Array(ambush)).is_not_equal(Array(turn))
	assert_array(Array(turn)).is_not_equal(Array(blackmail))


func test_an_assassinated_figure_is_replaced_after_the_f8_delay_with_the_predicted_type() -> void:
	var figure: KeyFigureData = Factions.content.find_figure(Driver.LIEUTENANT)
	_ok(await _d.opening_night_to_dusk() and await _d.afford_and_build_map_room())
	_ok(await _d.plan(Driver.OP_AMBUSH))
	var killed_at: int = GameState.get_night()
	var kill: PackedStringArray = await _dawn("the kill")
	assert_array(Array(kill)).contains(["Ambush the lieutenant (greybox): Success"])
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_equal("vacant")
	var delay: int = Driver.f8_delay(Factions.state(), figure)
	var left: int = int(Factions.state().figures[Driver.LIEUTENANT][PoliticsState.KEY_NIGHTS_LEFT])
	print("QA_M11 F8: killed at the dawn of night %d; Draven %s; vacancy %d dawns, F8 predicts %d"
			% [killed_at, Factions.state().family(DRAVEN)[PoliticsState.KEY_ATTRIBUTES], left, delay])
	assert_int(left).is_equal(delay)
	# Q-61 option B: the clean kill's attack waits and, by Intelligence + exposure < Politics.TRACE_THRESHOLD,
	# stays hidden: dropped at the next dawn, the standing untouched.
	var attacks: Array[Dictionary] = Factions.state().attacks
	assert_int(attacks.size()).is_equal(1)
	var hidden_sum: int = Factions.attribute(DRAVEN, Politics.INTELLIGENCE) + int(attacks[0]["exposure"])
	# Watch Draven (reliable, then excellent with the Map room) so the refill line reaches the report.
	_ok(await _d.plan(Driver.OP_WATCH))
	var watched: PackedStringArray = await _dawn("watch")
	assert_bool(watched.is_empty()).is_false()
	print("QA_M11 Q-61: Draven Intelligence + exposure %d against %d" % [hidden_sum, Politics.TRACE_THRESHOLD])
	assert_int(hidden_sum).is_less(Politics.TRACE_THRESHOLD)
	assert_array(Array(watched)).not_contains(["House Draven has traced an earlier attack back to you."])
	assert_array(Factions.state().attacks).is_empty()
	assert_str(String(Factions.standing(DRAVEN))).is_equal("unaware")
	# A save with the vacancy in progress.
	var saved: String = Driver.factions_text()
	var saved_night: int = GameState.get_night()
	_ok(await _d.save_at_hq(1))
	var first: Array = await _until_filled(figure, killed_at + delay)
	# Loaded, the same vacancy is filled on the same dawn with the same type.
	_ok(await _d.load_row(1))
	assert_str(Driver.factions_text()).is_equal(saved)
	assert_int(GameState.get_night()).is_equal(saved_night)
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_equal("vacant")
	var second: Array = await _until_filled(figure, killed_at + delay)
	assert_array(second).is_equal(first)


## Plays empty nights until the post is filled; checks it is not filled before the dawn of night `due` and is at
## it, with the type F8 predicts from the state at dusk before that dawn. Returns [night, type].
func _until_filled(figure: KeyFigureData, due: int) -> Array:
	var predicted: StringName = &""
	while Factions.figure_state(Driver.LIEUTENANT) == Politics.FIGURE_VACANT and GameState.get_night() <= due:
		predicted = Driver.f8_type(Factions.state(), figure)
		var night: int = GameState.get_night()
		var lines: PackedStringArray = await _dawn("vacancy, night %d" % night)
		if Factions.figure_state(Driver.LIEUTENANT) == Politics.FIGURE_VACANT:
			assert_int(night).override_failure_message("still vacant after the dawn of night %d" % night).is_less(due)
			assert_array(Array(lines)).not_contains([FILLED])
		else:
			assert_int(night).override_failure_message("filled at the dawn of night %d, not %d" % [night, due]).is_equal(due)
			# The line reaches the report when Adrian's tier on Draven at that dawn is reliable or better.
			var tier: StringName = IntelAssessment.tier(Factions.state(), DRAVEN, night,
					Headquarters.has_facility(Politics.MAP_ROOM))
			print("QA_M11 F8: tier on Draven at that dawn: %s" % tier)
			if tier != Politics.LIMITED:
				assert_array(Array(lines)).contains([FILLED])
			else:
				assert_array(Array(lines)).not_contains([FILLED])
	var got: StringName = StringName(Factions.state().figures[Driver.LIEUTENANT][PoliticsState.KEY_REPLACEMENT])
	print("QA_M11 F8: filled at the dawn of night %d as %s (F8 predicts %s)" % [GameState.get_night() - 1, got, predicted])
	assert_str(String(Factions.figure_state(Driver.LIEUTENANT))).is_not_equal("vacant")
	assert_str(String(got)).is_equal(String(predicted))
	return [GameState.get_night() - 1, got]


## A night with what is planned; the dawn report's lines (printed), checked for political numbers.
func _dawn(what: String) -> PackedStringArray:
	if not await _d.night_and_sleep():
		_ok(false)
		return PackedStringArray()
	var lines: PackedStringArray = _d.dawn_lines()
	print("QA_M11 dawn (%s): %s" % [what, " / ".join(lines)])
	assert_array(Array(_d.dawn_digits())).override_failure_message("dawn digits: %s" % _d.dawn_digits()).is_empty()
	_ok(await _d.close_dawn())
	return lines


func _fresh() -> void:
	_s = Session.new()
	_d = (await _s.start(self, SAVE_DIR)) as Driver
	_ok(_d.error.is_empty())


func _restart() -> void:
	await _s.stop()
	await _fresh()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % (_d.error if _d != null else "")).is_true()
