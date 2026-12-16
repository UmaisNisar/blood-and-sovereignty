extends GdUnitTestSuite
## PoliticalConditionEvaluator: each of the 11 types met and not met, negated, and the invalid ones reported and
## never met whatever `negate` says. M11 plan F3. Fixture content only (rules_fixtures.gd).

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const C := PoliticalConditionData.Type
const E := PoliticalEffectData.Type
const DRAVEN := Fx.DRAVEN
const SABLE := Fx.SABLE
const VEYR := Fx.VEYR


## A world with something to read in every type: Draven hostile toward Adrian, Military 5; Sable in succession;
## the figure vacant after a like-for-like refill; Ghost at 3 (whispered); harm 6 (feared); an attack on Veyr.
func _state() -> PoliticsState:
	var content := Fx.content()
	var state := Fx.state(content)
	Fx.apply(state, content, [Fx.effect(E.SET_STANDING, DRAVEN, &"", 0, 0, Politics.STANDING_HOSTILE),
			Fx.effect(E.REMOVE_HEAD, SABLE), Fx.effect(E.ADD_REPUTATION, &"", Politics.GHOST, 3),
			Fx.effect(E.RECORD_ATTACK, VEYR, &"", 4, 0, Politics.BY_UNKNOWN)])
	state.figures[Fx.FIGURE][PoliticsState.KEY_REPLACEMENT] = Politics.LIKE_FOR_LIKE
	state.civilian_harm = 6
	return state


func _values(list: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(list)
	return result


## Each case: [name, condition, expected]. The same condition negated must give the opposite.
func _check(cases: Array) -> void:
	var state := _state()
	var input := Fx.input(4, 7)
	for case: Array in cases:
		var condition: PoliticalConditionData = case[1]
		var met := PoliticalConditionEvaluator.is_met(condition, state, input)
		assert_bool(met).override_failure_message("case '%s': expected %s" % [case[0], case[2]]).is_equal(case[2])
		condition.negate = not condition.negate
		met = PoliticalConditionEvaluator.is_met(condition, state, input)
		assert_bool(met).override_failure_message("case '%s' inverted" % case[0]).is_equal(not case[2])


func test_attributes_relations_and_standing() -> void:
	_check([
		["military at least 5", Fx.condition(C.ATTRIBUTE_AT_LEAST, DRAVEN, Politics.MILITARY, [], 5), true],
		["military at least 6", Fx.condition(C.ATTRIBUTE_AT_LEAST, DRAVEN, Politics.MILITARY, [], 6), false],
		["influence at most 2 (not at least 3)", Fx.condition(C.ATTRIBUTE_AT_LEAST, DRAVEN, Politics.INFLUENCE, [], 3,
				true), true],
		["influence at most 1 (not at least 2)", Fx.condition(C.ATTRIBUTE_AT_LEAST, DRAVEN, Politics.INFLUENCE, [], 2,
				true), false],
		["draven-sable hostile", Fx.condition(C.RELATION_IN, SABLE, &"", _values([Politics.HOSTILE]), 0, false,
				DRAVEN), true],
		["draven-sable friendly", Fx.condition(C.RELATION_IN, DRAVEN, &"", _values([Politics.ALLIED,
				Politics.COOPERATIVE]), 0, false, SABLE), false],
		["draven hostile to Adrian", Fx.condition(C.STANDING_IN, DRAVEN, &"", _values([Politics.STANDING_HOSTILE,
				Politics.AT_WAR])), true],
		["veyr not hostile", Fx.condition(C.STANDING_IN, VEYR, &"", _values([Politics.STANDING_HOSTILE])), false],
	])


func test_reputation_harm_crises_figures_and_heads() -> void:
	_check([
		["ghost whispered", Fx.condition(C.REPUTATION_LEVEL_IN, &"", Politics.GHOST, _values([Politics.WHISPERED])),
				true],
		["butcher known", Fx.condition(C.REPUTATION_LEVEL_IN, &"", Politics.BUTCHER, _values([Politics.KNOWN])),
				false],
		["harm feared", Fx.condition(C.HARM_BAND_IN, &"", &"", _values([Politics.HARM_FEARED,
				Politics.HARM_INFAMOUS])), true],
		["harm none", Fx.condition(C.HARM_BAND_IN, &"", &"", _values([Politics.HARM_NONE])), false],
		["sable in succession crisis", Fx.condition(C.CRISIS_ACTIVE, SABLE, Politics.SUCCESSION), true],
		["veyr not paralysed", Fx.condition(C.CRISIS_ACTIVE, VEYR, Politics.PARALYSED), false],
		["figure present", Fx.condition(C.FIGURE_STATE_IN, &"", Fx.FIGURE, _values([Politics.FIGURE_PRESENT])), true],
		["figure not vacant", Fx.condition(C.FIGURE_STATE_IN, &"", Fx.FIGURE, _values([Politics.FIGURE_VACANT])),
				false],
		["like for like", Fx.condition(C.FIGURE_REPLACEMENT_IN, &"", Fx.FIGURE, _values([Politics.LIKE_FOR_LIKE])),
				true],
		["not less competent", Fx.condition(C.FIGURE_REPLACEMENT_IN, &"", Fx.FIGURE,
				_values([Politics.LESS_COMPETENT])), false],
		["sable head in succession", Fx.condition(C.HEAD_STATE_IN, SABLE, &"", _values([Politics.HEAD_SUCCESSION])),
				true],
		["draven head present", Fx.condition(C.HEAD_STATE_IN, DRAVEN, &"", _values([Politics.HEAD_SUCCESSION])),
				false],
	])


func test_notoriety_and_attacks() -> void:
	_check([
		["notoriety at least 7", Fx.condition(C.NOTORIETY_AT_LEAST, &"", &"", [], 7), true],
		["notoriety at least 8", Fx.condition(C.NOTORIETY_AT_LEAST, &"", &"", [], 8), false],
		["attack on veyr waiting", Fx.condition(C.UNSOLVED_ATTACK_ON, VEYR), true],
		["no attack on draven", Fx.condition(C.UNSOLVED_ATTACK_ON, DRAVEN), false],
	])


func test_all_met_needs_every_condition_and_an_empty_list_is_met() -> void:
	var state := _state()
	var input := Fx.input(4, 7)
	var none: Array[PoliticalConditionData] = []
	assert_bool(PoliticalConditionEvaluator.all_met(none, state, input)).is_true()
	var both: Array[PoliticalConditionData] = [Fx.condition(C.NOTORIETY_AT_LEAST, &"", &"", [], 7),
			Fx.condition(C.UNSOLVED_ATTACK_ON, VEYR)]
	assert_bool(PoliticalConditionEvaluator.all_met(both, state, input)).is_true()
	both.append(Fx.condition(C.UNSOLVED_ATTACK_ON, DRAVEN))
	assert_bool(PoliticalConditionEvaluator.all_met(both, state, input)).is_false()


func test_invalid_conditions_are_reported_and_never_met() -> void:
	var cases: Array[PoliticalConditionData] = [
		Fx.condition(C.ATTRIBUTE_AT_LEAST, &"family_nobody", Politics.MILITARY, [], 1),
		Fx.condition(C.ATTRIBUTE_AT_LEAST, DRAVEN, &"charm", [], 1),
		Fx.condition(C.RELATION_IN, DRAVEN, &"", _values([Politics.HOSTILE]), 0, false, DRAVEN),
		Fx.condition(C.RELATION_IN, DRAVEN, &"", _values([&"friends"]), 0, false, SABLE),
		Fx.condition(C.STANDING_IN, DRAVEN),
		Fx.condition(C.REPUTATION_LEVEL_IN, &"", &"saint", _values([Politics.KNOWN])),
		Fx.condition(C.REPUTATION_LEVEL_IN, &"", Politics.GHOST, _values([&"famous"])),
		Fx.condition(C.HARM_BAND_IN, &"", &"", _values([&"awful"])),
		Fx.condition(C.CRISIS_ACTIVE, DRAVEN, &"plague"),
		Fx.condition(C.FIGURE_STATE_IN, &"", &"kf_nobody", _values([Politics.FIGURE_PRESENT])),
		Fx.condition(C.FIGURE_REPLACEMENT_IN, &"", Fx.FIGURE, _values([Politics.FIGURE_PRESENT])),
		Fx.condition(C.HEAD_STATE_IN, DRAVEN, &"", _values([&"crowned"])),
		Fx.condition(C.UNSOLVED_ATTACK_ON, &""),
	]
	var unknown := Fx.condition(C.NOTORIETY_AT_LEAST)
	unknown.type = 77 as PoliticalConditionData.Type
	cases.append(unknown)
	var state := _state()
	var input := Fx.input(4)
	for condition: PoliticalConditionData in cases:
		for negate: bool in [false, true]:
			condition.negate = negate
			var problem := PoliticalConditionEvaluator.problem_of(condition, state, input)
			assert_str(problem).is_not_empty()
			var result: Array[bool] = []
			await assert_error(func() -> void: result.append(PoliticalConditionEvaluator.is_met(condition, state,
					input))).is_push_error("PoliticalConditionEvaluator: %s; treated as not met." % problem)
			assert_bool(result[0]).override_failure_message(problem).is_false()
	# Notoriety needs an input.
	var notoriety := Fx.condition(C.NOTORIETY_AT_LEAST, &"", &"", [], 1)
	await assert_error(func() -> void: PoliticalConditionEvaluator.is_met(notoriety, state, null)).is_push_error(
			"PoliticalConditionEvaluator: NOTORIETY_AT_LEAST on '' needs a dawn input; treated as not met.")
