extends GdUnitTestSuite
## Recovery and Crises (GDD §12.4.4, §12.4.6; M11 plan F8): disruptions return, vacancy delays with both
## modifiers, each replacement type and their order, the succession and the generation, the slow recovery,
## countdowns that wait for the next dawn, and every automatic crisis placed and lifted. Fixture content only.

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const E := PoliticalEffectData.Type
const DRAVEN := Fx.DRAVEN
const SABLE := Fx.SABLE
const VEYR := Fx.VEYR
const MORVANE := Fx.MORVANE


## One step 5 at `night`: recovery then crises, with `before` the state as the dawn began.
func _step5(state: PoliticsState, content: PoliticsContent, night: int, before: PoliticsState = null) -> PoliticsReport:
	var report := PoliticsReport.new()
	var start := before if before != null else state.duplicate_state()
	Recovery.run(state, content, night, start, report)
	Crises.update(state, content, night, start, report)
	return report


func test_a_disruption_returns_after_its_nights_counting_from_the_next_dawn() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	var before := state.duplicate_state()
	Fx.apply(state, content, [Fx.effect(E.DISRUPT_ATTRIBUTE, SABLE, Politics.INTELLIGENCE, 2, 2)], 4)
	_step5(state, content, 4, before)  # Begun at this dawn: it waits.
	assert_int(state.attribute(SABLE, Politics.INTELLIGENCE)).is_equal(3)
	_step5(state, content, 5)
	assert_int(state.attribute(SABLE, Politics.INTELLIGENCE)).is_equal(3)
	_step5(state, content, 6)
	assert_int(state.attribute(SABLE, Politics.INTELLIGENCE)).is_equal(5)
	assert_array(state.family(SABLE)[PoliticsState.KEY_DISRUPTIONS]).is_empty()


func test_vacancy_delay_and_its_two_modifiers() -> void:
	var content := Fx.content()
	var figure := content.find_figure(Fx.FIGURE)
	# [Resources, Stability, expected delay] for the figure's own 3.
	for case: Array in [[3, 3, 3], [4, 3, 2], [3, 1, 4], [5, 0, 3]]:
		var state := Fx.state(content)
		state.set_attribute(DRAVEN, Politics.RESOURCES, case[0])
		state.set_attribute(DRAVEN, Politics.STABILITY, case[1])
		assert_int(Recovery.vacancy_delay(state, figure)).is_equal(case[2])
	figure.replacement_delay_nights = 1
	var quick := Fx.state(content)
	quick.set_attribute(DRAVEN, Politics.RESOURCES, 5)
	assert_int(Recovery.vacancy_delay(quick, figure)).is_equal(1)


func test_replacement_types_in_order() -> void:
	var content := Fx.content()
	var figure := content.find_figure(Fx.FIGURE)
	# [Resources, Stability, standing, Butcher, compromised, expected]: the first that applies wins.
	var cases: Array = [
		[3, 3, Politics.UNAWARE, 0, false, Politics.LIKE_FOR_LIKE],
		[1, 0, Politics.AT_WAR, 9, true, Politics.LESS_COMPETENT],
		[2, 0, Politics.STANDING_HOSTILE, 0, true, Politics.MORE_AGGRESSIVE],
		[2, 0, Politics.AT_WAR, 0, false, Politics.MORE_AGGRESSIVE],
		[2, 0, Politics.WATCHFUL, Politics.KNOWN_FROM, false, Politics.MORE_AGGRESSIVE],
		[2, 3, Politics.WATCHFUL, Politics.KNOWN_FROM - 1, true, Politics.POLITICALLY_VULNERABLE],
		[2, 1, Politics.WATCHFUL, 0, false, Politics.POLITICALLY_VULNERABLE],
		[2, 2, Politics.COURTED, 0, false, Politics.LIKE_FOR_LIKE],
	]
	for case: Array in cases:
		var state := Fx.state(content)
		state.set_attribute(DRAVEN, Politics.RESOURCES, case[0])
		state.set_attribute(DRAVEN, Politics.STABILITY, case[1])
		state.families[DRAVEN][PoliticsState.KEY_STANDING] = case[2]
		state.reputation[Politics.BUTCHER] = case[3]
		state.figures[Fx.FIGURE][PoliticsState.KEY_WAS_COMPROMISED] = case[4]
		assert_str(String(Recovery.replacement_type(state, figure))).override_failure_message(str(case)) \
				.is_equal(String(case[5]))


func test_a_post_is_filled_after_its_delay_with_the_supports_back() -> void:
	var content := Fx.content()
	# [Resources at the fill, expected Military, Influence, type]. Supports: Military 2, Influence 1.
	for case: Array in [[3, 5, 2, Politics.LIKE_FOR_LIKE], [1, 4, 1, Politics.LESS_COMPETENT]]:
		var state := Fx.state(content)
		var before := state.duplicate_state()
		Fx.apply(state, content, [Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE)], 2)
		state.set_attribute(DRAVEN, Politics.STABILITY, 3)
		var reports: Array[PoliticsReport] = [_step5(state, content, 2, before)]
		state.set_attribute(DRAVEN, Politics.RESOURCES, case[0])
		for night: int in [3, 4]:
			reports.append(_step5(state, content, night))
			assert_str(String(state.figure_state(Fx.FIGURE))).is_equal(String(Politics.FIGURE_VACANT))
		reports.append(_step5(state, content, 5))
		assert_str(String(state.figure_state(Fx.FIGURE))).is_equal(String(Politics.FIGURE_PRESENT))
		assert_int(state.attribute(DRAVEN, Politics.MILITARY)).is_equal(case[1])
		assert_int(state.attribute(DRAVEN, Politics.INFLUENCE)).is_equal(case[2])
		assert_dict(state.figures[Fx.FIGURE]).is_equal({"state": Politics.FIGURE_PRESENT, "nights_left": 0,
				"replacement": case[3], "taken": {}})
		assert_array(Array(reports[3].recovery_lines)).contains(["Test Draven has filled the post of the test lieutenant."])


func test_a_succession_ends_after_its_dawns_with_a_new_generation() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	var before := state.duplicate_state()
	Fx.apply(state, content, [Fx.effect(E.REMOVE_HEAD, VEYR)], 1)
	var lines := Array(_step5(state, content, 1, before).recovery_lines)
	assert_array(lines).contains(["Test Veyr is without a head, and contenders are circling."])
	for night: int in [2, 3]:
		_step5(state, content, night)
		assert_str(String(state.head_state(VEYR))).is_equal(String(Politics.HEAD_SUCCESSION))
	lines = Array(_step5(state, content, 4).recovery_lines)
	assert_str(String(state.head_state(VEYR))).is_equal(String(Politics.HEAD_PRESENT))
	assert_int(int(state.family(VEYR)[PoliticsState.KEY_HEAD][PoliticsState.KEY_GENERATION])).is_equal(2)
	assert_bool(state.has_crisis(VEYR, Politics.SUCCESSION)).is_false()
	assert_array(lines).contains(["Test Veyr has a new head."])


func test_slow_recovery_every_few_dawns_from_the_lowest_attribute_below_start() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	state.set_attribute(SABLE, Politics.MILITARY, 1)  # Start 3.
	state.set_attribute(SABLE, Politics.STABILITY, 1)  # Start 2: a tie at 1, Military first.
	state.set_attribute(VEYR, Politics.RESOURCES, 1)  # Too poor to recover (start 4).
	state.set_attribute(MORVANE, Politics.MILITARY, 2)
	state.crises_of(MORVANE)[Politics.PARALYSED] = 5  # Paralysed: no recovery.
	# Draven at its start of 5, disrupted by 1: what the disruption gives back counts, so it is not below.
	Fx.apply(state, content, [Fx.effect(E.DISRUPT_ATTRIBUTE, DRAVEN, Politics.MILITARY, 1, 9)])
	for night: int in [1, 2]:
		_step5(state, content, night)
	assert_int(state.attribute(SABLE, Politics.MILITARY)).is_equal(1)
	_step5(state, content, 3)
	assert_int(state.attribute(SABLE, Politics.MILITARY)).is_equal(2)
	assert_int(state.attribute(SABLE, Politics.STABILITY)).is_equal(1)
	assert_int(state.attribute(VEYR, Politics.RESOURCES)).is_equal(1)
	assert_int(state.attribute(MORVANE, Politics.MILITARY)).is_equal(2)
	assert_int(state.attribute(DRAVEN, Politics.MILITARY)).is_equal(4)
	for night: int in [4, 5]:
		_step5(state, content, night)
	assert_int(state.attribute(SABLE, Politics.STABILITY)).is_equal(1)
	_step5(state, content, 6)
	assert_int(state.attribute(SABLE, Politics.STABILITY)).is_equal(2)
	assert_int(state.attribute(SABLE, Politics.MILITARY)).is_equal(2)


func test_fragmented_isolated_and_civil_war_are_placed_and_lifted() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	state.set_attribute(VEYR, Politics.MILITARY, 1)
	var lines := Array(_step5(state, content, 1).recovery_lines)
	assert_bool(state.has_crisis(VEYR, Politics.FRAGMENTED_MILITARY)).is_true()
	assert_array(lines).is_equal(["Test Veyr's fighters are scattered."])
	state.set_attribute(VEYR, Politics.MILITARY, 2)
	assert_array(Array(_step5(state, content, 2).recovery_lines)).is_equal(["Test Veyr has regrouped its fighters."])
	# Draven starts isolated; one cooperative relation lifts it.
	state.relations[Politics.pair_key(DRAVEN, MORVANE)] = Politics.COOPERATIVE
	assert_array(Array(_step5(state, content, 3).recovery_lines)).is_equal(
			["Test Draven has found a friend among the families again."])
	state.relations[Politics.pair_key(DRAVEN, MORVANE)] = Politics.NEUTRAL
	_step5(state, content, 4)
	assert_bool(state.has_crisis(DRAVEN, Politics.ISOLATED)).is_true()
	# Civil war: Stability 0 during a succession. Placed by the rules, it ends with the succession.
	var before := state.duplicate_state()
	Fx.apply(state, content, [Fx.effect(E.REMOVE_HEAD, SABLE)], 5)
	_step5(state, content, 5, before)
	assert_bool(state.has_crisis(SABLE, Politics.CIVIL_WAR)).is_true()
	assert_bool(state.has_crisis(SABLE, Politics.PARALYSED)).is_false()  # A head strike alone: two blows.
	for night: int in [6, 7]:
		_step5(state, content, night)
		assert_bool(state.has_crisis(SABLE, Politics.CIVIL_WAR)).is_true()
	var ended := Array(_step5(state, content, 8).recovery_lines)
	assert_str(String(state.head_state(SABLE))).is_equal(String(Politics.HEAD_PRESENT))
	assert_bool(state.has_crisis(SABLE, Politics.CIVIL_WAR)).is_false()
	assert_array(ended).contains(["Test Sable has a new head.", "Test Sable's civil war is over."])
	# Placed by an effect, it waits for CLEAR_CRISIS, even through a succession.
	before = state.duplicate_state()
	Fx.apply(state, content, [Fx.effect(E.SET_CRISIS, MORVANE, Politics.CIVIL_WAR),
			Fx.effect(E.REMOVE_HEAD, MORVANE)], 9)
	_step5(state, content, 9, before)
	for night: int in [10, 11, 12, 13]:
		_step5(state, content, night)
	assert_str(String(state.head_state(MORVANE))).is_equal(String(Politics.HEAD_PRESENT))
	assert_bool(state.has_crisis(MORVANE, Politics.CIVIL_WAR)).is_true()
	Fx.apply(state, content, [Fx.effect(E.CLEAR_CRISIS, MORVANE, Politics.CIVIL_WAR)])
	assert_bool(state.has_crisis(MORVANE, Politics.CIVIL_WAR)).is_false()
	# Stability 0 without a succession is no civil war.
	state.set_attribute(VEYR, Politics.STABILITY, 0)
	_step5(state, content, 14)
	assert_bool(state.has_crisis(VEYR, Politics.CIVIL_WAR)).is_false()


func test_paralysis_from_blows_in_the_window_lasts_its_dawns() -> void:
	var content := Fx.content()
	# [blows as [night, amount], dawn night, paralysed]: several heavy blows (4) within the 2-night window; one
	# blow of 3 (a single key-figure kill: supports 1 + 1, Stability 1) is not enough.
	var cases: Array = [
		[[[5, 4]], 5, true], [[[4, 2], [5, 2]], 5, true], [[[3, 2], [5, 2]], 5, false], [[[5, 3]], 5, false],
		[[[4, 1], [5, 2]], 5, false],
	]
	for case: Array in cases:
		var state := Fx.state(content)
		for blow: Array in case[0]:
			Fx.apply(state, content, [Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.INFLUENCE, 1)], blow[0])
			Fx.apply(state, content, [Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, -blow[1])], blow[0])
		_step5(state, content, case[1])
		assert_bool(state.has_crisis(DRAVEN, Politics.PARALYSED)).override_failure_message(str(case)) \
				.is_equal(case[2])
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, -2),
			Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.INFLUENCE, -2)], 5)
	assert_array(Array(_step5(state, content, 5).recovery_lines)).is_equal(
			["Test Draven is reeling and has stopped acting."])
	assert_array(state.family(DRAVEN)[PoliticsState.KEY_BLOWS]).is_empty()
	_step5(state, content, 6)
	assert_bool(state.has_crisis(DRAVEN, Politics.PARALYSED)).is_true()
	assert_array(Array(_step5(state, content, 7).recovery_lines)).is_equal(["Test Draven has begun to act again."])
	# A timed crisis set by an effect lifts after its dawns; set during a dawn, it waits for the next one.
	Fx.apply(state, content, [Fx.effect(E.SET_CRISIS, VEYR, Politics.LOST_TERRITORY, 0, 1)])
	_step5(state, content, 8)
	assert_bool(state.has_crisis(VEYR, Politics.LOST_TERRITORY)).is_false()
	var before := state.duplicate_state()
	Fx.apply(state, content, [Fx.effect(E.SET_CRISIS, VEYR, Politics.LOST_TERRITORY, 0, 1)], 9)
	_step5(state, content, 9, before)
	assert_bool(state.has_crisis(VEYR, Politics.LOST_TERRITORY)).is_true()
	_step5(state, content, 10)
	assert_bool(state.has_crisis(VEYR, Politics.LOST_TERRITORY)).is_false()


func test_the_invariant_catches_every_broken_world() -> void:
	var content := Fx.content()
	assert_array(Crises.invariant_problems(Fx.state(content), content)).is_empty()
	var breaks: Array[Callable] = [
		func(s: PoliticsState) -> void: s.families.erase(SABLE),
		func(s: PoliticsState) -> void: s.families[VEYR][PoliticsState.KEY_ATTRIBUTES][Politics.MILITARY] = 6,
		func(s: PoliticsState) -> void: s.families[VEYR][PoliticsState.KEY_ATTRIBUTES].erase(Politics.STABILITY),
		func(s: PoliticsState) -> void: s.families[VEYR].erase(PoliticsState.KEY_HEAD),
		func(s: PoliticsState) -> void: s.families[VEYR][PoliticsState.KEY_STANDING] = &"bored",
		func(s: PoliticsState) -> void: s.relations.erase(Politics.pair_key(VEYR, SABLE)),
		func(s: PoliticsState) -> void: s.relations[Politics.pair_key(VEYR, SABLE)] = &"friends",
		func(s: PoliticsState) -> void: s.figures.erase(Fx.FIGURE),
	]
	for i: int in breaks.size():
		var state := Fx.state(content)
		breaks[i].call(state)
		assert_array(Crises.invariant_problems(state, content)).override_failure_message("break %d" % i).is_not_empty()
