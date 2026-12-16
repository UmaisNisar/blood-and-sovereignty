extends GdUnitTestSuite
## ConditionEvaluator table tests for the M10 types (TDD §8.4.5, M10 plan E11): RECRUIT_STATE_IN and
## LOYALTY_BAND_IN, each with cases that are met and cases that are not, negated too; the invalid ones fail
## loudly and are never met; and WorldView's recruit snapshot, copied from a Roster stand-in. Pure: no
## autoload is touched (every view is given a roster, or built with of()).

const Fx := preload("res://tests/m10/vocab_fixtures.gd")
const RECRUIT := Fx.RECRUIT
const OTHER := Fx.OTHER
const NEVER := &"recruit_test_never_met"


func _view() -> WorldView:
	return WorldView.of([&"flag_test_a"], {}, [], [], {}, {
		RECRUIT: {"state": RecruitState.CANDIDATE, "band": RecruitState.WAVERING},
		OTHER: {"state": RecruitState.ACTIVE, "band": RecruitState.DEVOTED},
		NEVER: {"state": RecruitState.UNKNOWN, "band": RecruitState.STEADY},
	})


func _condition(type: ConditionData.Type, subject: StringName, values: Array[StringName] = [],
		negate: bool = false) -> ConditionData:
	return Fx.condition(type, subject, values, negate)


## Each case: [name, ConditionData, expected result]. A failure names the case.
func _check(cases: Array) -> void:
	var view := _view()
	for case: Array in cases:
		var met := ConditionEvaluator.is_met(case[1] as ConditionData, view)
		assert_bool(met).override_failure_message("case '%s': expected %s, got %s" % [case[0], case[2], met]) \
				.is_equal(case[2] as bool)


## Runs is_met() inside assert_error, so the expected push_error is consumed; returns the result.
func _is_met_with_error(condition: ConditionData, message: String) -> bool:
	var result: Array[bool] = []
	await assert_error(func() -> void: result.append(ConditionEvaluator.is_met(condition, _view()))) \
			.is_push_error(message)
	return result[0]


func test_recruit_state_in() -> void:
	var candidate: Array[StringName] = [RecruitState.CANDIDATE]
	var serving: Array[StringName] = [RecruitState.RECRUITED, RecruitState.ACTIVE]
	var unknown: Array[StringName] = [RecruitState.UNKNOWN]
	_check([
		["candidate, listed", _condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, candidate), true],
		["candidate, not listed", _condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, serving), false],
		["active among several", _condition(ConditionData.Type.RECRUIT_STATE_IN, OTHER, serving), true],
		["never met reads unknown", _condition(ConditionData.Type.RECRUIT_STATE_IN, NEVER, unknown), true],
		["never met is not a candidate", _condition(ConditionData.Type.RECRUIT_STATE_IN, NEVER, candidate), false],
		["negated, listed", _condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, candidate, true), false],
		["negated, not listed", _condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, serving, true), true],
	])


func test_loyalty_band_in() -> void:
	var wavering: Array[StringName] = [RecruitState.WAVERING]
	var firm: Array[StringName] = [RecruitState.STEADY, RecruitState.DEVOTED]
	_check([
		["wavering, listed", _condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, wavering), true],
		["wavering, not listed", _condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, firm), false],
		["devoted among several", _condition(ConditionData.Type.LOYALTY_BAND_IN, OTHER, firm), true],
		["no band for a recruit never met", _condition(ConditionData.Type.LOYALTY_BAND_IN, NEVER, firm), false],
		["negated, never met", _condition(ConditionData.Type.LOYALTY_BAND_IN, NEVER, firm, true), true],
		["no band for an unregistered recruit", _condition(ConditionData.Type.LOYALTY_BAND_IN, Fx.UNREGISTERED,
				firm), false],
		["negated, listed", _condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, wavering, true), false],
		["negated, not listed", _condition(ConditionData.Type.LOYALTY_BAND_IN, OTHER, wavering, true), true],
	])


func test_types_do_not_read_each_others_state() -> void:
	var candidate: Array[StringName] = [RecruitState.CANDIDATE]
	var wavering: Array[StringName] = [RecruitState.WAVERING]
	var active: Array[StringName] = [QuestStatus.ACTIVE]
	_check([
		["recruit id as flag", _condition(ConditionData.Type.FLAG_SET, RECRUIT), false],
		["flag id as recruit", _condition(ConditionData.Type.RECRUIT_STATE_IN, &"flag_test_a", candidate), false],
		["recruit id as quest", _condition(ConditionData.Type.QUEST_STATUS_IN, RECRUIT, active), false],
		["the band is not the state", _condition(ConditionData.Type.LOYALTY_BAND_IN, OTHER, wavering), false],
	])


func test_invalid_recruit_conditions_fail_loudly_and_are_never_met() -> void:
	var none: Array[StringName] = []
	var dead: Array[StringName] = [RecruitState.CANDIDATE, &"dead"]
	var loyal: Array[StringName] = [&"loyal"]
	var state_as_band: Array[StringName] = [RecruitState.CANDIDATE]
	var band_as_state: Array[StringName] = [RecruitState.WAVERING]
	var cases: Array = [
		[ConditionData.Type.RECRUIT_STATE_IN, none, "lists no recruit states"],
		[ConditionData.Type.RECRUIT_STATE_IN, dead, "lists 'dead', which is not a recruit state"],
		[ConditionData.Type.RECRUIT_STATE_IN, band_as_state, "lists 'wavering', which is not a recruit state"],
		[ConditionData.Type.LOYALTY_BAND_IN, none, "lists no loyalty bands"],
		[ConditionData.Type.LOYALTY_BAND_IN, loyal, "lists 'loyal', which is not a loyalty band"],
		[ConditionData.Type.LOYALTY_BAND_IN, state_as_band, "lists 'candidate', which is not a loyalty band"],
	]
	for case: Array in cases:
		for negate: bool in [false, true]:
			var type: ConditionData.Type = case[0]
			var message := "ConditionEvaluator: %s condition on 'recruit_test_a' %s; treated as not met." \
					% [ConditionData.Type.find_key(type), case[2]]
			var met := await _is_met_with_error(_condition(type, RECRUIT, case[1] as Array[StringName], negate), message)
			assert_bool(met).override_failure_message("%s negate=%s was met" % [message, negate]).is_false()


func test_recruit_types_with_no_subject_fail_loudly() -> void:
	var values: Array[StringName] = [RecruitState.STEADY]
	var states: Array[StringName] = [RecruitState.MET]
	for case: Array in [[ConditionData.Type.RECRUIT_STATE_IN, states], [ConditionData.Type.LOYALTY_BAND_IN, values]]:
		var type: ConditionData.Type = case[0]
		for negate: bool in [false, true]:
			var met := await _is_met_with_error(_condition(type, &"", case[1] as Array[StringName], negate),
					"ConditionEvaluator: %s condition on '' has no subject; treated as not met." % ConditionData.Type.find_key(type))
			assert_bool(met).override_failure_message("%s negate=%s was met" % [type, negate]).is_false()


func test_world_view_of_without_recruits_reads_unknown_with_no_band() -> void:
	var view := WorldView.of([], {}, [])
	assert_str(String(view.recruit_state(RECRUIT))).is_equal("unknown")
	assert_str(String(view.loyalty_band(RECRUIT))).is_empty()
	var partial := WorldView.of([], {}, [], [], {}, {RECRUIT: {"band": RecruitState.DEVOTED}, OTHER: "not a dictionary"})
	# A band without a state: never met, so no band.
	assert_str(String(partial.recruit_state(RECRUIT))).is_equal("unknown")
	assert_str(String(partial.loyalty_band(RECRUIT))).is_empty()
	assert_str(String(partial.recruit_state(OTHER))).is_equal("unknown")
	assert_str(String(partial.loyalty_band(OTHER))).is_empty()


## from_state() copies each registered recruit's state and band from the roster (in its StoryContext since M11),
## and nothing else; later
## changes to the roster don't show through.
func test_world_view_from_state_snapshots_the_roster() -> void:
	var roster := Fx.roster()
	roster.states[RECRUIT] = RecruitState.CANDIDATE
	roster.states[Fx.UNREGISTERED] = RecruitState.ACTIVE
	roster.bands[RECRUIT] = RecruitState.WAVERING
	roster.bands[OTHER] = RecruitState.DEVOTED
	var view := WorldView.from_state(StoryState.new(), null, StoryContext.new(roster))

	roster.states[RECRUIT] = RecruitState.REFUSED
	roster.bands[RECRUIT] = RecruitState.STEADY

	assert_str(String(view.recruit_state(RECRUIT))).is_equal("candidate")
	assert_str(String(view.loyalty_band(RECRUIT))).is_equal("wavering")
	# OTHER is registered but never met: unknown, and no band, whatever the roster's band says.
	assert_str(String(view.recruit_state(OTHER))).is_equal("unknown")
	assert_str(String(view.loyalty_band(OTHER))).is_empty()
	assert_str(String(view.recruit_state(Fx.UNREGISTERED))).is_equal("unknown")
	assert_str(String(view.loyalty_band(Fx.UNREGISTERED))).is_empty()
	var later := WorldView.from_state(StoryState.new(), null, StoryContext.new(roster))
	assert_str(String(later.recruit_state(RECRUIT))).is_equal("refused")
	assert_str(String(later.loyalty_band(RECRUIT))).is_equal("steady")


## A conditions list mixing the new types with the old ones, through a snapshot: the demo recruit's consent
## shape (band steady or devoted) and a defector-style wavering band plus another condition.
func test_all_met_mixes_recruit_and_story_conditions() -> void:
	var roster := Fx.roster()
	roster.states[RECRUIT] = RecruitState.RECRUITED
	roster.bands[RECRUIT] = RecruitState.WAVERING
	var state := StoryState.new()
	var firm: Array[StringName] = [RecruitState.STEADY, RecruitState.DEVOTED]
	var wavering: Array[StringName] = [RecruitState.WAVERING]
	var consent: Array[ConditionData] = [_condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, firm)]
	var warning_and_flag: Array[ConditionData] = [_condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, wavering),
			_condition(ConditionData.Type.FLAG_SET, &"flag_test_a")]
	assert_bool(ConditionEvaluator.all_met(consent, WorldView.from_state(state, null, StoryContext.new(roster)))).is_false()
	assert_bool(ConditionEvaluator.all_met(warning_and_flag, WorldView.from_state(state, null, StoryContext.new(roster)))).is_false()
	state.set_flag(&"flag_test_a")
	assert_bool(ConditionEvaluator.all_met(warning_and_flag, WorldView.from_state(state, null, StoryContext.new(roster)))).is_true()
	roster.bands[RECRUIT] = RecruitState.STEADY
	assert_bool(ConditionEvaluator.all_met(consent, WorldView.from_state(state, null, StoryContext.new(roster)))).is_true()
