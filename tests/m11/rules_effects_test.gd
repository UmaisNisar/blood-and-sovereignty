extends GdUnitTestSuite
## PoliticsState.start() and duplicate_state(), and PoliticalEffectApplier: every effect type, clamping, blows,
## the no-ops, and every bad effect refused (reported, skipped, the rest still applied). M11 plan F3, F8.
## Fixture content only (rules_fixtures.gd).

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const E := PoliticalEffectData.Type
const VEYR := Fx.VEYR
const DRAVEN := Fx.DRAVEN
const MORVANE := Fx.MORVANE
const SABLE := Fx.SABLE


func test_start_builds_the_world_from_the_content() -> void:
	var content := Fx.content()
	var state := PoliticsState.start(content)
	assert_array(state.families.keys()).contains_exactly(Politics.FAMILIES)
	for id: StringName in Politics.FAMILIES:
		for i: int in Politics.ATTRIBUTES.size():
			assert_int(state.attribute(id, Politics.ATTRIBUTES[i])).is_equal(Fx.START[id][i])
		assert_str(String(state.standing(id))).is_equal(String(Politics.UNAWARE))
		assert_str(String(state.head_state(id))).is_equal(String(Politics.HEAD_PRESENT))
		assert_int(int(state.family(id)[PoliticsState.KEY_HEAD][PoliticsState.KEY_GENERATION])).is_equal(1)
		assert_int(int(state.family(id)[PoliticsState.KEY_LAST_INTEL_NIGHT])).is_equal(-1)
	assert_int(state.relations.size()).is_equal(6)
	assert_str(String(state.relation(SABLE, DRAVEN))).is_equal(String(Politics.HOSTILE))
	assert_str(String(state.figure_state(Fx.FIGURE))).is_equal(String(Politics.FIGURE_PRESENT))
	for id: StringName in Politics.REPUTATIONS:
		assert_int(state.reputation[id]).is_equal(0)
	assert_int(state.civilian_harm).is_equal(0)
	assert_str(String(state.harm_band)).is_equal(String(Politics.HARM_NONE))
	# The GDD profile leaves Draven with no cooperative or allied relation: isolated from the start, silently.
	for id: StringName in Politics.FAMILIES:
		var expected: Dictionary = {Politics.ISOLATED: 0} if id == DRAVEN else {}
		assert_dict(state.crises_of(id)).is_equal(expected)
	assert_array(Crises.invariant_problems(state, content)).is_empty()


func test_start_reports_missing_content_and_still_keeps_four_families() -> void:
	var content := Fx.content()
	content.families.remove_at(3)
	content.start_relations.erase(Politics.pair_key(VEYR, DRAVEN))
	var state: Array[PoliticsState] = []
	await assert_error(func() -> void: state.append(PoliticsState.start(content))).is_push_error(
			"PoliticsState.start(): the content has no family_sable; its attributes start at 0.")
	assert_int(state[0].attribute(SABLE, Politics.INTELLIGENCE)).is_equal(0)
	assert_str(String(state[0].relation(VEYR, DRAVEN))).is_equal(String(Politics.NEUTRAL))
	assert_array(Crises.invariant_problems(state[0], content)).is_empty()


func test_duplicate_state_is_deep() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.DISRUPT_ATTRIBUTE, DRAVEN, Politics.MILITARY, 1, 2)])
	var before := state.snapshot().duplicate(true)
	var copy := state.duplicate_state()
	Fx.apply(copy, content, [Fx.effect(E.DISRUPT_ATTRIBUTE, DRAVEN, Politics.MILITARY, 1, 2),
			Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE), Fx.effect(E.ADD_REPUTATION, &"", Politics.GHOST, 2),
			Fx.effect(E.SHIFT_RELATION, VEYR, &"", 1, 0, &"", SABLE),
			Fx.effect(E.RECORD_ATTACK, SABLE, &"", 1, 0, Politics.BY_UNKNOWN)])
	copy.event_nights[&"fe_x"] = 1
	copy.civilian_harm = 4
	assert_dict(state.snapshot()).is_equal(before)
	assert_dict(copy.snapshot()).is_not_equal(before)


func test_attribute_changes_clamp_and_record_only_real_losses_as_blows() -> void:
	var content := Fx.content()
	# [effect, family, attribute, expected value, expected blows (amounts)]
	var cases: Array = [
		[Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.INFLUENCE, 2), DRAVEN, Politics.INFLUENCE, 4, []],
		[Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, 3), DRAVEN, Politics.MILITARY, 5, []],
		[Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, -2), DRAVEN, Politics.MILITARY, 3, [2]],
		[Fx.effect(E.CHANGE_ATTRIBUTE, VEYR, Politics.MILITARY, -9), VEYR, Politics.MILITARY, 0, [2]],
		[Fx.effect(E.DISRUPT_ATTRIBUTE, SABLE, Politics.INTELLIGENCE, 2, 1), SABLE, Politics.INTELLIGENCE, 3, [2]],
		[Fx.effect(E.DISRUPT_ATTRIBUTE, VEYR, Politics.MILITARY, 4, 2), VEYR, Politics.MILITARY, 0, [2]],
	]
	for case: Array in cases:
		var state := Fx.state(content)
		Fx.apply(state, content, [case[0]], 5)
		assert_int(state.attribute(case[1], case[2])).is_equal(case[3])
		var amounts: Array = state.family(case[1])[PoliticsState.KEY_BLOWS].map(
				func(blow: Dictionary) -> int: return blow["amount"])
		assert_array(amounts).is_equal(case[4])
	# A disruption keeps what it really took; at the floor it takes nothing and keeps nothing.
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.DISRUPT_ATTRIBUTE, VEYR, Politics.MILITARY, 4, 2),
			Fx.effect(E.DISRUPT_ATTRIBUTE, VEYR, Politics.MILITARY, 1, 2)], 5)
	assert_array(state.family(VEYR)[PoliticsState.KEY_DISRUPTIONS]).is_equal(
			[{"attribute": Politics.MILITARY, "amount": 2, "nights_left": 2}])
	assert_array(state.family(VEYR)[PoliticsState.KEY_BLOWS]).is_equal([{"night": 5, "amount": 2}])


func test_relations_move_one_step_each_and_stop_at_the_ends() -> void:
	var content := Fx.content()
	# [family, other, steps, expected] from GDD §12.4.2's starting states.
	var cases: Array = [
		[VEYR, SABLE, 1, Politics.COOPERATIVE], [SABLE, VEYR, -1, Politics.DISTRUSTFUL],
		[VEYR, SABLE, 2, Politics.ALLIED], [VEYR, SABLE, 5, Politics.ALLIED],
		[DRAVEN, SABLE, -1, Politics.HOSTILE], [MORVANE, SABLE, -3, Politics.HOSTILE],
	]
	for case: Array in cases:
		var state := Fx.state(content)
		Fx.apply(state, content, [Fx.effect(E.SHIFT_RELATION, case[0], &"", case[2], 0, &"", case[1])])
		assert_str(String(state.relation(case[0], case[1]))).is_equal(String(case[3]))


func test_standing_reputation_intel_informant_and_double_agent() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.SET_STANDING, SABLE, &"", 0, 0, Politics.COERCED),
			Fx.effect(E.ADD_REPUTATION, &"", Politics.ARCHITECT, 2), Fx.effect(E.ADD_REPUTATION, &"", Politics.ARCHITECT, 1),
			Fx.effect(E.RECORD_INTEL, MORVANE), Fx.effect(E.SET_INFORMANT, VEYR, &"", 1),
			Fx.effect(E.SET_DOUBLE_AGENT, DRAVEN, &"", 1)], 7)
	assert_str(String(state.standing(SABLE))).is_equal(String(Politics.COERCED))
	assert_int(state.reputation[Politics.ARCHITECT]).is_equal(3)
	assert_int(int(state.family(MORVANE)[PoliticsState.KEY_LAST_INTEL_NIGHT])).is_equal(7)
	assert_bool(state.family(VEYR)[PoliticsState.KEY_INFORMANT]).is_true()
	assert_bool(state.family(DRAVEN)[PoliticsState.KEY_DOUBLE_AGENT]).is_true()
	Fx.apply(state, content, [Fx.effect(E.SET_INFORMANT, VEYR, &"", 0), Fx.effect(E.SET_DOUBLE_AGENT, DRAVEN, &"", 0)])
	assert_bool(state.family(VEYR)[PoliticsState.KEY_INFORMANT]).is_false()
	assert_bool(state.family(DRAVEN)[PoliticsState.KEY_DOUBLE_AGENT]).is_false()


func test_removing_a_figure_takes_its_supports_and_stability_and_leaves_a_timed_vacancy() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE)], 4)
	assert_int(state.attribute(DRAVEN, Politics.MILITARY)).is_equal(3)
	assert_int(state.attribute(DRAVEN, Politics.INFLUENCE)).is_equal(1)
	assert_int(state.attribute(DRAVEN, Politics.STABILITY)).is_equal(2)
	var entry: Dictionary = state.figures[Fx.FIGURE]
	assert_str(String(entry[PoliticsState.KEY_STATE])).is_equal(String(Politics.FIGURE_VACANT))
	assert_dict(entry[PoliticsState.KEY_TAKEN]).is_equal({Politics.MILITARY: 2, Politics.INFLUENCE: 1})
	assert_int(entry[PoliticsState.KEY_NIGHTS_LEFT]).is_equal(3)
	assert_bool(entry[PoliticsState.KEY_WAS_COMPROMISED]).is_false()
	# Killing a vacant post again changes nothing.
	var after := state.snapshot().duplicate(true)
	Fx.apply(state, content, [Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE), Fx.effect(E.COMPROMISE_FIGURE, &"", Fx.FIGURE)])
	assert_dict(state.snapshot()).is_equal(after)
	# Compromised, then killed: the vacancy remembers it.
	state = Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.COMPROMISE_FIGURE, &"", Fx.FIGURE)])
	assert_str(String(state.figure_state(Fx.FIGURE))).is_equal(String(Politics.FIGURE_COMPROMISED))
	Fx.apply(state, content, [Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE)])
	assert_bool(state.figures[Fx.FIGURE][PoliticsState.KEY_WAS_COMPROMISED]).is_true()


func test_removing_a_head_starts_one_succession() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.REMOVE_HEAD, VEYR)], 2)
	assert_int(state.attribute(VEYR, Politics.STABILITY)).is_equal(1)
	assert_str(String(state.head_state(VEYR))).is_equal(String(Politics.HEAD_SUCCESSION))
	assert_int(int(state.family(VEYR)[PoliticsState.KEY_HEAD][PoliticsState.KEY_NIGHTS_LEFT])) \
			.is_equal(Politics.SUCCESSION_NIGHTS)
	assert_bool(state.has_crisis(VEYR, Politics.SUCCESSION)).is_true()
	Fx.apply(state, content, [Fx.effect(E.REMOVE_HEAD, VEYR)], 2)
	assert_int(state.attribute(VEYR, Politics.STABILITY)).is_equal(1)
	# CLEAR_CRISIS of the succession ends it now: a new head.
	Fx.apply(state, content, [Fx.effect(E.CLEAR_CRISIS, VEYR, Politics.SUCCESSION)])
	assert_str(String(state.head_state(VEYR))).is_equal(String(Politics.HEAD_PRESENT))
	assert_int(int(state.family(VEYR)[PoliticsState.KEY_HEAD][PoliticsState.KEY_GENERATION])).is_equal(2)
	assert_bool(state.has_crisis(VEYR, Politics.SUCCESSION)).is_false()


func test_set_and_clear_crisis() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.SET_CRISIS, SABLE, Politics.LOST_TERRITORY, 0, 0),
			Fx.effect(E.SET_CRISIS, MORVANE, Politics.PARALYSED, 0, 2)])
	assert_dict(state.crises_of(SABLE)).is_equal({Politics.LOST_TERRITORY: 0})
	assert_dict(state.crises_of(MORVANE)).is_equal({Politics.PARALYSED: 2})
	Fx.apply(state, content, [Fx.effect(E.CLEAR_CRISIS, SABLE, Politics.LOST_TERRITORY),
			Fx.effect(E.CLEAR_CRISIS, VEYR, Politics.CIVIL_WAR)])
	assert_dict(state.crises_of(SABLE)).is_empty()


func test_bad_effects_are_reported_and_skipped_and_the_rest_still_apply() -> void:
	var content := Fx.content()
	var bad: Array[PoliticalEffectData] = [
		Fx.effect(E.CHANGE_ATTRIBUTE, &"family_nobody", Politics.MILITARY, 1),
		Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, &"charm", 1),
		Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, 0),
		Fx.effect(E.DISRUPT_ATTRIBUTE, DRAVEN, Politics.MILITARY, 1, 0),
		Fx.effect(E.DISRUPT_ATTRIBUTE, DRAVEN, Politics.MILITARY, -1, 2),
		Fx.effect(E.SHIFT_RELATION, DRAVEN, &"", 1, 0, &"", DRAVEN),
		Fx.effect(E.SHIFT_RELATION, DRAVEN, &"", 0, 0, &"", SABLE),
		Fx.effect(E.SET_STANDING, DRAVEN, &"", 0, 0, &"friendly"),
		Fx.effect(E.ADD_REPUTATION, &"", &"saint", 1),
		Fx.effect(E.ADD_REPUTATION, &"", Politics.GHOST, 0),
		Fx.effect(E.REMOVE_FIGURE, &"", &"kf_nobody"),
		Fx.effect(E.COMPROMISE_FIGURE, &"", &""),
		Fx.effect(E.REMOVE_HEAD, &""),
		Fx.effect(E.SET_CRISIS, DRAVEN, &"plague"),
		Fx.effect(E.SET_CRISIS, DRAVEN, Politics.SUCCESSION),
		Fx.effect(E.SET_CRISIS, DRAVEN, Politics.PARALYSED, 0, -1),
		Fx.effect(E.CLEAR_CRISIS, DRAVEN, &"plague"),
		Fx.effect(E.SET_INFORMANT, DRAVEN, &"", 2),
		Fx.effect(E.SET_DOUBLE_AGENT, DRAVEN, &"", -1),
		Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", 1, 0, &"rumour"),
		Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", -1, 0, Politics.BY_UNKNOWN),
		Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", 6, 0, Politics.BY_UNKNOWN),
		Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", 1, 0, Politics.BY_FRAMED),
		Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", 1, 0, Politics.BY_FRAMED, DRAVEN),
		Fx.effect(E.RECORD_INTEL, &""),
		null,
	]
	var unknown := Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, 1)
	unknown.type = 99 as PoliticalEffectData.Type
	bad.append(unknown)
	for effect: PoliticalEffectData in bad:
		var state := Fx.state(content)
		var problem := PoliticalEffectApplier.problem_of(effect, state, content)
		assert_str(problem).override_failure_message("expected a problem with %s" % effect).is_not_empty()
		var good := Fx.effect(E.CHANGE_ATTRIBUTE, VEYR, Politics.MILITARY, 1)
		var start := state.snapshot().duplicate(true)
		await assert_error(func() -> void: Fx.apply(state, content, [effect, good])) \
				.is_push_error("PoliticalEffectApplier: %s; skipped." % problem)
		assert_int(state.attribute(VEYR, Politics.MILITARY)).is_equal(3)
		state.set_attribute(VEYR, Politics.MILITARY, 2)
		assert_dict(state.snapshot()).override_failure_message(problem).is_equal(start)
