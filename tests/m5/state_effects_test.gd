extends GdUnitTestSuite
## ConsequenceApplier table tests (TDD §8.4.5, M5 plan D2): every M5 story-effect type with a case that
## changes the state as authored and a case that must not (an invalid effect is reported and skipped,
## and nothing else is touched). Then order, determinism, and that the authored bundle is never changed.

const CHAR := &"char_test_a"
const FLAG := &"flag_test_a"
const OTHER_FLAG := &"flag_test_b"
const TAG := &"tag_test_a"
const OTHER_TAG := &"tag_test_b"
const SOURCE := &"dlg_test_source"


func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect


func _consequence(effects: Array[StoryEffectData], id: StringName = &"csq_test") -> ConsequenceData:
	var consequence := ConsequenceData.new()
	consequence.id = id
	consequence.story_effects = effects
	return consequence


## Everything a StoryState holds, in one comparable value.
func _snapshot(state: StoryState) -> Dictionary:
	return {"flags": state.flag_ids(), "attitudes": state.attitudes(), "choices": state.choices(),
			"counters": state.counters(), "items": state.item_ids(), "night": state.get_night()}


## Applies inside assert_error, so the expected push_error is consumed.
func _apply_with_error(consequence: ConsequenceData, state: StoryState, message: String) -> void:
	await assert_error(func() -> void: ConsequenceApplier.apply(consequence, state, SOURCE)) \
			.is_push_error(message)


func test_set_flag() -> void:
	var state := StoryState.new()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.SET_FLAG, FLAG)]), state, SOURCE)
	assert_bool(state.has_flag(FLAG)).is_true()
	assert_bool(state.has_flag(OTHER_FLAG)).is_false()


func test_set_flag_with_no_subject_is_reported_and_skipped() -> void:
	var state := StoryState.new()
	await _apply_with_error(_consequence([_effect(StoryEffectData.Type.SET_FLAG, &"")]), state,
			"ConsequenceApplier: 'csq_test' has a SET_FLAG effect with no subject; skipped.")
	assert_bool(state.is_empty()).is_true()


func test_clear_flag() -> void:
	var state := StoryState.new()
	state.set_flag(FLAG)
	state.set_flag(OTHER_FLAG)
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.CLEAR_FLAG, FLAG)]), state, SOURCE)
	assert_bool(state.has_flag(FLAG)).is_false()
	assert_bool(state.has_flag(OTHER_FLAG)).is_true()


func test_clear_flag_that_is_not_set_changes_nothing() -> void:
	var state := StoryState.new()
	state.set_flag(OTHER_FLAG)
	var revision := state.get_revision()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.CLEAR_FLAG, FLAG)]), state, SOURCE)
	assert_array(state.flag_ids()).is_equal([OTHER_FLAG])
	assert_int(state.get_revision()).is_equal(revision)


func test_set_attitude() -> void:
	var state := StoryState.new()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, Attitude.FEARFUL)]),
			state, SOURCE)
	assert_str(String(state.get_attitude(CHAR))).is_equal("fearful")
	assert_str(String(state.get_attitude(&"char_test_other"))).is_equal("neutral")


func test_set_attitude_outside_the_list_is_reported_and_skipped() -> void:
	var state := StoryState.new()
	state.set_attitude(CHAR, Attitude.SUSPICIOUS)
	await _apply_with_error(_consequence([_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, &"grateful")]), state,
			"ConsequenceApplier: 'csq_test' sets 'char_test_a' to 'grateful', which is not an attitude; skipped.")
	assert_str(String(state.get_attitude(CHAR))).is_equal("suspicious")


func test_record_choice_records_source_and_night() -> void:
	var state := StoryState.new()
	state.set_night(7)
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.RECORD_CHOICE, TAG)]), state, SOURCE)
	assert_bool(state.has_choice(TAG)).is_true()
	assert_bool(state.has_choice(OTHER_TAG)).is_false()
	assert_array(state.choices()).is_equal([{"tag": TAG, "source": SOURCE, "night": 7}])


func test_record_choice_with_no_subject_is_reported_and_skipped() -> void:
	var state := StoryState.new()
	await _apply_with_error(_consequence([_effect(StoryEffectData.Type.RECORD_CHOICE, &"")]), state,
			"ConsequenceApplier: 'csq_test' has a RECORD_CHOICE effect with no subject; skipped.")
	assert_array(state.choices()).is_empty()


func test_unknown_effect_type_is_reported_and_skipped() -> void:
	var state := StoryState.new()
	var effect := _effect(StoryEffectData.Type.SET_FLAG, FLAG)
	effect.type = 99 as StoryEffectData.Type
	await _apply_with_error(_consequence([effect]), state,
			"ConsequenceApplier: 'csq_test' has an effect of unknown type 99; skipped.")
	assert_bool(state.is_empty()).is_true()


func test_missing_consequence_is_reported() -> void:
	var state := StoryState.new()
	await _apply_with_error(null, state, "ConsequenceApplier: apply() from 'dlg_test_source' needs a consequence "
			+ "and a state.")
	assert_bool(state.is_empty()).is_true()


func test_effects_apply_in_order() -> void:
	var set_then_clear := StoryState.new()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.SET_FLAG, FLAG),
			_effect(StoryEffectData.Type.CLEAR_FLAG, FLAG)]), set_then_clear, SOURCE)
	assert_bool(set_then_clear.has_flag(FLAG)).is_false()

	var clear_then_set := StoryState.new()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.CLEAR_FLAG, FLAG),
			_effect(StoryEffectData.Type.SET_FLAG, FLAG)]), clear_then_set, SOURCE)
	assert_bool(clear_then_set.has_flag(FLAG)).is_true()

	var attitudes := StoryState.new()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, Attitude.HOSTILE),
			_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, Attitude.TRUSTING)]), attitudes, SOURCE)
	assert_str(String(attitudes.get_attitude(CHAR))).is_equal("trusting")

	var choices := StoryState.new()
	ConsequenceApplier.apply(_consequence([_effect(StoryEffectData.Type.RECORD_CHOICE, OTHER_TAG),
			_effect(StoryEffectData.Type.RECORD_CHOICE, TAG)]), choices, SOURCE)
	assert_array(choices.choices().map(func(entry: Dictionary) -> StringName: return entry["tag"])) \
			.is_equal([OTHER_TAG, TAG])


func test_an_invalid_effect_does_not_stop_the_others() -> void:
	var state := StoryState.new()
	await _apply_with_error(_consequence([
		_effect(StoryEffectData.Type.SET_FLAG, FLAG),
		_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, &""),
		_effect(StoryEffectData.Type.RECORD_CHOICE, TAG),
	]), state, "ConsequenceApplier: 'csq_test' sets 'char_test_a' to '', which is not an attitude; skipped.")
	assert_bool(state.has_flag(FLAG)).is_true()
	assert_str(String(state.get_attitude(CHAR))).is_equal("neutral")
	assert_bool(state.has_choice(TAG)).is_true()


func test_same_consequence_on_same_state_gives_same_result() -> void:
	var consequence := _consequence([
		_effect(StoryEffectData.Type.SET_FLAG, FLAG),
		_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, Attitude.COOPERATIVE),
		_effect(StoryEffectData.Type.RECORD_CHOICE, TAG),
		_effect(StoryEffectData.Type.CLEAR_FLAG, OTHER_FLAG),
	])
	var first := StoryState.new()
	var second := StoryState.new()
	for state: StoryState in [first, second]:
		state.set_flag(OTHER_FLAG)
		state.set_night(3)
		ConsequenceApplier.apply(consequence, state, SOURCE)
	assert_dict(_snapshot(first)).is_equal(_snapshot(second))
	assert_dict(_snapshot(first)).is_equal({"flags": [FLAG], "attitudes": {CHAR: Attitude.COOPERATIVE},
			"choices": [{"tag": TAG, "source": SOURCE, "night": 3}], "counters": {}, "items": [], "night": 3})


func test_the_authored_consequence_is_not_changed() -> void:
	var effect := _effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, Attitude.FEARFUL)
	var consequence := _consequence([effect, _effect(StoryEffectData.Type.RECORD_CHOICE, TAG)], &"csq_test_kept")
	ConsequenceApplier.apply(consequence, StoryState.new(), SOURCE)
	assert_str(String(consequence.id)).is_equal("csq_test_kept")
	assert_int(consequence.story_effects.size()).is_equal(2)
	assert_object(consequence.story_effects[0]).is_same(effect)
	assert_int(effect.type).is_equal(StoryEffectData.Type.SET_ATTITUDE)
	assert_str(String(effect.subject)).is_equal("char_test_a")
	assert_str(String(effect.value)).is_equal("fearful")
