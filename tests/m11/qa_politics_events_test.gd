extends GdUnitTestSuite
## QA M11, real game (core/main/main.tscn, injected keys through named actions): Roadmap M11 "Killing a test family
## head starts a succession crisis", "Framing one family changes a relation, and a later family event reacts to
## it", "Two reputations can be known at once, and each changes at least one dialogue line or rumour", "A Civilian
## Harm band change produces a dawn-report consequence and a recruit loyalty change", "[PROPOSED] A dialogue or quest
## consequence that frames a family changes nothing until dawn, then shows in the dawn report", and "Everything
## survives save and load". One fresh game per test. Setup shortcuts, said where used: Money +50 on the debug
## Night page (for the Map room's real build), the debug Factions page's reputation buttons (twelve nights of
## operations otherwise), and StoryBridge.apply() called directly as the stand-in for a dialogue's
## `do story.apply(...)` (no authored conversation frames a family yet). Saves: user://test_saves/qa_m11_events.

const Session := preload("res://tests/m11/qa_session_m11.gd")
const Driver := preload("res://tests/m11/qa_driver_m11.gd")
const SAVE_DIR := "user://test_saves/qa_m11_events"
const DRAVEN := Politics.DRAVEN
const MORVANE := Politics.MORVANE
const LEADERLESS := "House Morvane seems leaderless."
const BLAMES := "House Draven blames House Morvane for the attack on it."
const RETALIATES := "House Draven's soldiers strike at House Morvane in the night. The two houses are close to open war."
const TRACED := "House Draven has traced an earlier attack back to you."
const HARM_ROSE := "People in the city have started to talk about the innocents hurt in your wake."
const GHOST_KNOWN := "In the docks they say no one sees him come or go."
const DIPLOMAT_KNOWN := "Everyone has heard of the stranger who makes deals with the houses, and keeps them."
const FRAME_CSQ := "csq_demo_frame_morvane"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start(self, SAVE_DIR)) as Driver
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


## The recruit (rating 3) recruited at the roster, the Map room built (+1): 4 against the strike's difficulty 4.
func test_the_morvane_head_strike_starts_a_succession_that_resolves_after_the_set_nights() -> void:
	_ok(await _d.opening_night_to_dusk() and await _d.recruit_the_recruit() and await _d.afford_and_build_map_room())
	_ok(await _d.plan_with_recruit(Driver.OP_STRIKE))
	var struck_at: int = GameState.get_night()
	var lines: PackedStringArray = await _dawn("the strike")
	assert_array(Array(lines)).contains(["Strike at the head of House Morvane (greybox): Success",
			"House Morvane does not know who struck it."])
	assert_str(String(Factions.head_state(MORVANE))).is_equal("succession")
	assert_array(Factions.crises(MORVANE)).contains([Politics.SUCCESSION])
	assert_int(_generation()).is_equal(1)
	print("QA_M11 succession: Morvane %s, crises %s" % [Factions.state().family(MORVANE)[PoliticsState.KEY_ATTRIBUTES],
			Factions.crises(MORVANE)])
	_ok(await _d.open_politics())
	var block: PackedStringArray = _d.politics_block(MORVANE)
	print("QA_M11 succession, map table: %s / %s" % [_d.politics_heading(MORVANE), " / ".join(block)])
	assert_array(Array(block)).contains([LEADERLESS])
	assert_array(Array(_d.politics_digits())).is_empty()
	_ok(await _d.close_screen(_d.politics_screen()))
	# Saved with the succession in progress.
	var saved: String = Driver.factions_text()
	_ok(await _d.save_at_hq(1))
	var first: int = await _until_new_head(struck_at)
	_ok(await _d.load_row(1))
	assert_str(Driver.factions_text()).is_equal(saved)
	assert_str(String(Factions.head_state(MORVANE))).is_equal("succession")
	assert_int(await _until_new_head(struck_at)).is_equal(first)


## Contacts (2) against difficulty 3: a partial result, the sloppy frame (exposure 4 since Q-61 option B).
func test_framing_morvane_worsens_draven_morvane_and_draven_retaliates() -> void:
	_ok(await _d.opening_night_to_dusk())
	var before: StringName = Factions.relation(DRAVEN, MORVANE)
	var saved: String = Driver.factions_text()
	_ok(await _d.plan(Driver.OP_FRAME))
	assert_str(Driver.factions_text()).is_equal(saved)
	var framed_at: int = GameState.get_night()
	var lines: PackedStringArray = await _dawn("the frame")
	print("QA_M11 frame: Draven–Morvane %s → %s" % [before, Factions.relation(DRAVEN, MORVANE)])
	assert_str(String(before)).is_equal("distrustful")
	assert_str(String(Factions.relation(DRAVEN, MORVANE))).is_equal("hostile")
	assert_array(Array(lines)).contains([BLAMES, RETALIATES])
	assert_int(Array(lines).find(BLAMES)).is_less(Array(lines).find(RETALIATES))
	assert_int(int(Factions.state().event_nights.get(&"fe_demo_draven_retaliates", -1))).is_equal(framed_at)
	assert_str(String(Factions.standing(DRAVEN))).is_equal("unaware")
	# Q-61 option B: a waiting attack is traced when the victim's Intelligence + exposure reaches
	# Politics.TRACE_THRESHOLD. The sloppy frame's attack waits, and by that rule it must be traced.
	var attacks: Array[Dictionary] = Factions.state().attacks
	assert_int(attacks.size()).is_equal(1)
	var exposure: int = int(attacks[0]["exposure"])
	assert_int(exposure).is_between(0, Politics.EXPOSURE_MAX)
	assert_int(Factions.attribute(DRAVEN, Politics.INTELLIGENCE) + exposure).is_greater_equal(Politics.TRACE_THRESHOLD)
	# The next dawn the sloppy frame is traced back to Adrian.
	var next: PackedStringArray = await _dawn("after the frame")
	assert_array(Array(next)).contains([TRACED])
	assert_str(String(Factions.standing(DRAVEN))).is_equal("watchful")


## The political part of a consequence applied at night waits in Factions' queue; it shows only at dawn, and
## the queue survives save and load.
func test_a_dialogue_consequence_that_frames_a_family_changes_nothing_until_dawn() -> void:
	_ok(await _d.opening_night_to_dusk())
	_ok(await _d.hq_to_yard())
	assert_str(String(NightCycle.get_phase())).is_equal("night")
	var before: Dictionary = Factions.to_save_data()
	StoryBridge.new(&"qa_m11_dialogue_stand_in").apply(FRAME_CSQ)
	assert_int(Factions.queued_count()).is_equal(1)
	var after: Dictionary = Factions.to_save_data()
	after.erase(FactionsSection.QUEUE)
	before.erase(FactionsSection.QUEUE)
	assert_dict(after).is_equal(before)
	assert_str(String(Factions.relation(DRAVEN, MORVANE))).is_equal("distrustful")
	_ok(await _d.yard_to_hq())
	var saved: String = Driver.factions_text()
	_ok(await _d.save_at_hq(1))
	var first: PackedStringArray = await _sleep_and_read("the queued frame")
	assert_array(Array(first)).contains([BLAMES])
	assert_int(Factions.queued_count()).is_equal(0)
	assert_str(String(Factions.relation(DRAVEN, MORVANE))).is_equal("hostile")
	_ok(await _d.load_row(1))
	assert_str(Driver.factions_text()).is_equal(saved)
	assert_int(Factions.queued_count()).is_equal(1)
	assert_str(String(Factions.relation(DRAVEN, MORVANE))).is_equal("distrustful")
	var second: PackedStringArray = await _sleep_and_read("the queued frame, loaded")
	assert_array(_political(second)).is_equal(_political(first))


## Twelve presses on the debug Factions page stand in for twelve nights of ghostly and diplomatic operations.
func test_two_known_reputations_each_change_a_rumour_line() -> void:
	_ok(await _d.opening_night_to_dusk())
	var quiet: PackedStringArray = await _night("no reputation")
	assert_array(Array(quiet)).not_contains([GHOST_KNOWN, DIPLOMAT_KNOWN])
	var presses: Array[String] = []
	for i: int in Politics.KNOWN_FROM:
		presses.append("reputation/ghost")
		presses.append("reputation/diplomat")
	_ok(await _d.debug_factions(presses))
	assert_str(String(Factions.reputation_level(Politics.GHOST))).is_equal("known")
	assert_str(String(Factions.reputation_level(Politics.DIPLOMAT))).is_equal("known")
	var one: PackedStringArray = await _night("both known, first")
	var two: PackedStringArray = await _night("both known, second")
	var seen: Array = []
	for lines: PackedStringArray in [one, two]:
		for line: String in [GHOST_KNOWN, DIPLOMAT_KNOWN]:
			if lines.has(line):
				seen.append(line)
	assert_array(seen).contains_exactly_in_any_order([GHOST_KNOWN, DIPLOMAT_KNOWN])
	assert_str(String(Factions.reputation_level(Politics.GHOST))).is_equal("known")
	assert_str(String(Factions.reputation_level(Politics.DIPLOMAT))).is_equal("known")


## The recruit (protects_humans) met with the kept_word answer (60); the ambush planned without the Map room is a
## partial success: the loud kill, a passer-by hurt (minor × reckless): the band rises to noticed.
func test_a_harm_band_rise_reports_a_line_and_lowers_the_recruits_loyalty() -> void:
	_ok(await _d.opening_night_to_dusk() and await _d.meet_recruit())
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(60)
	_ok(await _d.plan(Driver.OP_AMBUSH))
	_ok(await _d.night_and_sleep())
	var lines: PackedStringArray = _d.dawn_lines()
	print("QA_M11 dawn (harm): %s" % " / ".join(lines))
	assert_array(Array(lines)).contains(["Ambush the lieutenant (greybox): Partial success", HARM_ROSE])
	assert_str(String(Factions.civilian_harm_band())).is_equal("noticed")
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(50)
	assert_bool(GameState.has_choice(Politics.TAG_HARM_ROSE)).is_true()
	assert_bool(GameState.has_choice(Politics.TAG_TARGETED_INNOCENT)).is_false()
	_no_numbers(50)
	_ok(await _d.close_dawn())
	_ok(await _d.open_roster())
	assert_str(_d.roster_note_text()).is_equal("A candidate. Loyalty: steady.")
	_no_numbers(50)
	_ok(await _d.close_screen(_d.roster_panel()))
	var saved: String = Driver.factions_text()
	_ok(await _d.save_at_hq(1))
	# The rise is reported once: the next dawn has no harm line and the loyalty stays.
	var next: PackedStringArray = await _night("after the rise")
	assert_array(Array(next)).not_contains([HARM_ROSE])
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(50)
	_ok(await _d.load_row(1))
	assert_str(Driver.factions_text()).is_equal(saved)
	assert_str(String(Factions.civilian_harm_band())).is_equal("noticed")
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(50)
	var loaded: PackedStringArray = await _night("after the rise, loaded")
	assert_array(Array(loaded)).not_contains([HARM_ROSE])
	assert_int(Roster.get_loyalty(Driver.RECRUIT)).is_equal(50)


## Empty nights until Morvane's head is back; checks it is at the dawn of night `struck_at` + SUCCESSION_NIGHTS,
## generation 2, the crisis lifted, the map table no longer "leaderless". Returns that night.
func _until_new_head(struck_at: int) -> int:
	var due: int = struck_at + Politics.SUCCESSION_NIGHTS
	while Factions.head_state(MORVANE) == Politics.HEAD_SUCCESSION and GameState.get_night() <= due:
		var night: int = GameState.get_night()
		var lines: PackedStringArray = await _night("succession, night %d" % night)
		print("QA_M11 succession after night %d: head %s, crises %s" % [night, Factions.head_state(MORVANE),
				Factions.crises(MORVANE)])
		if Factions.head_state(MORVANE) == Politics.HEAD_SUCCESSION:
			assert_int(night).override_failure_message("still in succession after the dawn of night %d" % night) \
					.is_less(due)
		else:
			assert_int(night).is_equal(due)
	assert_str(String(Factions.head_state(MORVANE))).is_equal("present")
	assert_int(_generation()).is_equal(2)
	assert_array(Factions.crises(MORVANE)).not_contains([Politics.SUCCESSION])
	_ok(await _d.open_politics())
	assert_array(Array(_d.politics_block(MORVANE))).not_contains([LEADERLESS])
	_ok(await _d.close_screen(_d.politics_screen()))
	return GameState.get_night() - 1


func _generation() -> int:
	return int(Factions.state().family(MORVANE)[PoliticsState.KEY_HEAD][PoliticsState.KEY_GENERATION])


## A night with what is planned (from dusk at the HQ); the report's lines, checked, closed.
func _night(what: String) -> PackedStringArray:
	if not await _d.night_and_sleep():
		_ok(false)
		return PackedStringArray()
	return await _read(what)


func _dawn(what: String) -> PackedStringArray:
	return await _night(what)


## Already at night at the HQ: sleep, then read.
func _sleep_and_read(what: String) -> PackedStringArray:
	if not await _d.sleep():
		_ok(false)
		return PackedStringArray()
	return await _read(what)


func _read(what: String) -> PackedStringArray:
	var lines: PackedStringArray = _d.dawn_lines()
	print("QA_M11 dawn (%s): %s" % [what, " / ".join(lines)])
	assert_array(Array(_d.dawn_digits())).override_failure_message("dawn digits: %s" % _d.dawn_digits()).is_empty()
	assert_array(Array(_d.political_line_digits())).is_empty()
	_ok(await _d.close_dawn())
	return lines


func _political(lines: PackedStringArray) -> Array:
	var found: Array = []
	for line: String in lines:
		if not line.begins_with("Dawn ends night"):
			found.append(line)
	return found


## No release screen shows the loyalty or a harm number.
func _no_numbers(loyalty: int) -> void:
	assert_array(Array(_d.loyalty_leaks(loyalty))).override_failure_message("loyalty %d shown: %s"
			% [loyalty, _d.loyalty_leaks(loyalty)]).is_empty()
	assert_array(Array(_d.loyalty_leaks(Factions.civilian_harm()))).is_empty()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
