extends GdUnitTestSuite
## ConditionEvaluator table tests (TDD §8.4.5, M5 plan D2): every M5 condition type with cases that are
## met and cases that are not, the same with `negate`, and the invalid conditions that must fail loudly
## and never be met. WorldView is covered here too: conditions read only through it.

const CHAR := &"char_test_a"
const OTHER_CHAR := &"char_test_unrecorded"
const FLAG := &"flag_test_set"
const OTHER_FLAG := &"flag_test_unset"
const TAG := &"tag_test_recorded"
const OTHER_TAG := &"tag_test_unrecorded"


func _view() -> WorldView:
	return WorldView.of([FLAG], {CHAR: Attitude.FEARFUL}, [TAG])


func _condition(type: ConditionData.Type, subject: StringName, negate: bool = false,
		values: Array[StringName] = []) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = type
	condition.subject = subject
	condition.negate = negate
	condition.values = values
	return condition


## Each case: [name, ConditionData, expected result]. A failure names the case.
func _check(cases: Array) -> void:
	var view := _view()
	for case: Array in cases:
		var met := ConditionEvaluator.is_met(case[1] as ConditionData, view)
		assert_bool(met).override_failure_message("case '%s': expected %s, got %s" % [case[0], case[2], met]) \
				.is_equal(case[2] as bool)


## Runs is_met() inside assert_error, so the expected push_error is consumed; returns the result.
func _is_met_with_error(condition: ConditionData, view: WorldView, message: String) -> bool:
	var result: Array[bool] = []
	await assert_error(func() -> void: result.append(ConditionEvaluator.is_met(condition, view))) \
			.is_push_error(message)
	return result[0]


func test_flag_set() -> void:
	_check([
		["set flag", _condition(ConditionData.Type.FLAG_SET, FLAG), true],
		["unset flag", _condition(ConditionData.Type.FLAG_SET, OTHER_FLAG), false],
		["negated set flag", _condition(ConditionData.Type.FLAG_SET, FLAG, true), false],
		["negated unset flag", _condition(ConditionData.Type.FLAG_SET, OTHER_FLAG, true), true],
	])


func test_attitude_in() -> void:
	var fearful: Array[StringName] = [Attitude.FEARFUL]
	var friendly: Array[StringName] = [Attitude.COOPERATIVE, Attitude.TRUSTING]
	var neutral: Array[StringName] = [Attitude.NEUTRAL]
	var fearful_or_neutral: Array[StringName] = [Attitude.NEUTRAL, Attitude.FEARFUL]
	_check([
		["recorded attitude listed", _condition(ConditionData.Type.ATTITUDE_IN, CHAR, false, fearful), true],
		["recorded attitude among several", _condition(ConditionData.Type.ATTITUDE_IN, CHAR, false,
				fearful_or_neutral), true],
		["recorded attitude not listed", _condition(ConditionData.Type.ATTITUDE_IN, CHAR, false, friendly),
				false],
		["unrecorded reads neutral", _condition(ConditionData.Type.ATTITUDE_IN, OTHER_CHAR, false, neutral),
				true],
		["unrecorded is not fearful", _condition(ConditionData.Type.ATTITUDE_IN, OTHER_CHAR, false, fearful),
				false],
		["negated, listed", _condition(ConditionData.Type.ATTITUDE_IN, CHAR, true, fearful), false],
		["negated, not listed", _condition(ConditionData.Type.ATTITUDE_IN, CHAR, true, friendly), true],
	])


func test_choice_recorded() -> void:
	_check([
		["recorded tag", _condition(ConditionData.Type.CHOICE_RECORDED, TAG), true],
		["unrecorded tag", _condition(ConditionData.Type.CHOICE_RECORDED, OTHER_TAG), false],
		["negated recorded tag", _condition(ConditionData.Type.CHOICE_RECORDED, TAG, true), false],
		["negated unrecorded tag", _condition(ConditionData.Type.CHOICE_RECORDED, OTHER_TAG, true), true],
	])


func test_types_do_not_read_each_others_state() -> void:
	# A flag id used as a choice tag (and the reverse) must not match: each type reads its own store.
	_check([
		["flag id as choice tag", _condition(ConditionData.Type.CHOICE_RECORDED, FLAG), false],
		["choice tag as flag", _condition(ConditionData.Type.FLAG_SET, TAG), false],
	])


func test_all_met() -> void:
	var view := _view()
	var none: Array[ConditionData] = []
	var all_true: Array[ConditionData] = [
		_condition(ConditionData.Type.FLAG_SET, FLAG),
		_condition(ConditionData.Type.CHOICE_RECORDED, TAG),
	]
	var one_false: Array[ConditionData] = [
		_condition(ConditionData.Type.FLAG_SET, FLAG),
		_condition(ConditionData.Type.FLAG_SET, OTHER_FLAG),
	]
	assert_bool(ConditionEvaluator.all_met(none, view)).is_true()
	assert_bool(ConditionEvaluator.all_met(all_true, view)).is_true()
	assert_bool(ConditionEvaluator.all_met(one_false, view)).is_false()


func test_empty_subject_fails_loudly_and_is_not_met_even_negated() -> void:
	var view := _view()
	var any: Array[StringName] = [Attitude.NEUTRAL]
	for type: ConditionData.Type in [ConditionData.Type.FLAG_SET, ConditionData.Type.ATTITUDE_IN,
			ConditionData.Type.CHOICE_RECORDED]:
		for negate: bool in [false, true]:
			var condition := _condition(type, &"", negate, any)
			var met := await _is_met_with_error(condition, view, "ConditionEvaluator: %s condition on '' has no "
					% ConditionData.Type.find_key(type) + "subject; treated as not met.")
			assert_bool(met).override_failure_message("%s negate=%s was met" % [type, negate]).is_false()


func test_attitude_in_with_no_values_fails_loudly() -> void:
	for negate: bool in [false, true]:
		var met := await _is_met_with_error(_condition(ConditionData.Type.ATTITUDE_IN, CHAR, negate), _view(),
				"ConditionEvaluator: ATTITUDE_IN condition on 'char_test_a' lists no attitudes; treated as not met.")
		assert_bool(met).is_false()


func test_attitude_in_with_unknown_attitude_fails_loudly() -> void:
	# "fearful" would match; the misspelt value next to it still makes the whole condition invalid.
	var values: Array[StringName] = [Attitude.FEARFUL, &"frightened"]
	for negate: bool in [false, true]:
		var met := await _is_met_with_error(_condition(ConditionData.Type.ATTITUDE_IN, CHAR, negate, values),
				_view(), "ConditionEvaluator: ATTITUDE_IN condition on 'char_test_a' lists 'frightened', which "
				+ "is not an attitude; treated as not met.")
		assert_bool(met).is_false()


func test_unknown_type_fails_loudly() -> void:
	var condition := _condition(ConditionData.Type.FLAG_SET, FLAG, true)
	condition.type = 99 as ConditionData.Type
	var met := await _is_met_with_error(condition, _view(),
			"ConditionEvaluator: <null> condition on 'flag_test_set' has an unknown type; treated as not met.")
	assert_bool(met).is_false()


func test_missing_condition_or_view_fails_loudly() -> void:
	var message := "ConditionEvaluator: is_met() needs a condition and a view; treated as not met."
	assert_bool(await _is_met_with_error(null, _view(), message)).is_false()
	assert_bool(await _is_met_with_error(_condition(ConditionData.Type.FLAG_SET, FLAG), null, message)).is_false()


func test_world_view_from_state_is_a_copy() -> void:
	var state := StoryState.new()
	state.set_flag(FLAG)
	state.set_attitude(CHAR, Attitude.TRUSTING)
	state.record_choice(TAG, &"src_test")
	var view := WorldView.from_state(state)

	state.clear_flag(FLAG)
	state.set_flag(OTHER_FLAG)
	state.set_attitude(CHAR, Attitude.HOSTILE)
	state.record_choice(OTHER_TAG, &"src_test")

	assert_bool(view.has_flag(FLAG)).is_true()
	assert_bool(view.has_flag(OTHER_FLAG)).is_false()
	assert_str(String(view.attitude(CHAR))).is_equal("trusting")
	assert_str(String(view.attitude(OTHER_CHAR))).is_equal("neutral")
	assert_bool(view.has_choice(TAG)).is_true()
	assert_bool(view.has_choice(OTHER_TAG)).is_false()


func test_world_view_of_copies_its_inputs() -> void:
	var flags: Array[StringName] = [FLAG]
	var attitudes: Dictionary[StringName, StringName] = {CHAR: Attitude.FEARFUL}
	var tags: Array[StringName] = [TAG]
	var view := WorldView.of(flags, attitudes, tags)

	flags.append(OTHER_FLAG)
	attitudes[CHAR] = Attitude.TRUSTING
	tags.append(OTHER_TAG)

	assert_bool(view.has_flag(OTHER_FLAG)).is_false()
	assert_str(String(view.attitude(CHAR))).is_equal("fearful")
	assert_bool(view.has_choice(OTHER_TAG)).is_false()
