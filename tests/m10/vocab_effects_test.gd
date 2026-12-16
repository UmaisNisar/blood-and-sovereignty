extends GdUnitTestSuite
## ConsequenceApplier and ConsequenceRunner table tests for SET_RECRUIT_STATE (TDD §8.4.5, M10 plan E11,
## Q-53): met, candidate and refused go to the roster's set_state_from_story(); every other state, an empty
## one, no roster, and the roster refusing are reported and skipped, and the effects around them still
## apply. The runner hands the same roster to the follow-ups and to the views of its fail passes. Pure: a
## Roster stand-in, never the autoload (in a StoryContext since M11, plan F5).

const Fx := preload("res://tests/m10/vocab_fixtures.gd")
const RECRUIT := Fx.RECRUIT
const QUEST := &"quest_test_recruit_watch"


func _apply(effects: Array[StoryEffectData], state: StoryState, roster: Object) -> void:
	var bundle := ConsequenceData.new()
	bundle.id = &"csq_test"
	bundle.story_effects = effects
	ConsequenceApplier.apply(bundle, state, &"test", null, StoryContext.new(roster))


func test_the_dialogue_states_go_to_the_roster() -> void:
	for value: StringName in RecruitState.DIALOGUE_SETTABLE:
		var roster := Fx.roster()
		_apply([Fx.set_state(RECRUIT, value)], StoryState.new(), roster)
		assert_str("|".join(roster.calls)).override_failure_message(String(value)) \
				.is_equal("set_state_from_story %s %s" % [RECRUIT, value])
		assert_str(String(roster.get_state(RECRUIT))).is_equal(String(value))


## Recruited, transitioning, active and lost belong to the recruitment flow and dawn; unknown would forget a
## recruit; an empty or misspelt value is an authoring error. None of them reaches the roster.
func test_every_other_state_is_reported_and_never_reaches_the_roster() -> void:
	var others: Array[StringName] = [RecruitState.UNKNOWN, RecruitState.RECRUITED, RecruitState.TRANSITIONING,
			RecruitState.ACTIVE, RecruitState.LOST, &"dead", &""]
	for value: StringName in others:
		var roster := Fx.roster()
		var state := StoryState.new()
		await assert_error(func() -> void: _apply([Fx.set_state(RECRUIT, value)], state, roster)) \
				.is_push_error("ConsequenceApplier: 'csq_test' sets recruit 'recruit_test_a' to '%s'; a story " % value
						+ "effect may set only met, candidate, refused; skipped.")
		assert_str("|".join(roster.calls)).override_failure_message(String(value)).is_empty()


func test_with_no_roster_it_is_reported_and_skipped() -> void:
	var state := StoryState.new()
	await assert_error(func() -> void: _apply([Fx.set_state(RECRUIT, RecruitState.MET)], state, null)) \
			.is_push_error("ConsequenceApplier: 'csq_test' sets recruit 'recruit_test_a' to 'met', but there is no " \
					+ "roster; skipped.")
	# An object without the Roster's method is no roster either.
	await assert_error(func() -> void: _apply([Fx.set_state(RECRUIT, RecruitState.MET)], state, RefCounted.new())) \
			.is_push_error("ConsequenceApplier: 'csq_test' sets recruit 'recruit_test_a' to 'met', but there is no " \
					+ "roster; skipped.")


func test_a_change_the_roster_refuses_is_reported() -> void:
	var roster := Fx.roster()
	roster.refuse = true
	await assert_error(func() -> void: _apply([Fx.set_state(RECRUIT, RecruitState.REFUSED)], StoryState.new(), roster)) \
			.is_push_error("ConsequenceApplier: 'csq_test' could not set recruit 'recruit_test_a' to 'refused' " \
					+ "(%s); skipped." % error_string(ERR_UNAVAILABLE))
	assert_str(String(roster.get_state(RECRUIT))).is_equal("unknown")


func test_a_skipped_recruit_effect_leaves_the_effects_around_it() -> void:
	var roster := Fx.roster()
	var state := StoryState.new()
	var effects: Array[StoryEffectData] = [Fx.effect(StoryEffectData.Type.SET_FLAG, &"flag_test_before"),
			Fx.set_state(RECRUIT, RecruitState.ACTIVE), Fx.set_state(Fx.OTHER, RecruitState.MET),
			Fx.effect(StoryEffectData.Type.RECORD_CHOICE, &"kept_word")]
	await assert_error(func() -> void: _apply(effects, state, roster)).is_push_error(
			"ConsequenceApplier: 'csq_test' sets recruit 'recruit_test_a' to 'active'; a story effect may set only "
			+ "met, candidate, refused; skipped.")
	assert_bool(state.has_flag(&"flag_test_before")).is_true()
	assert_bool(state.has_choice(&"kept_word")).is_true()
	assert_str("|".join(roster.calls)).is_equal("set_state_from_story %s met" % Fx.OTHER)


## The runner gives its roster to the fail pass: a quest that fails once the recruit refuses fails in the
## same change that records the refusal.
func test_the_runner_s_fail_pass_reads_its_roster() -> void:
	var roster := Fx.roster()
	var book := QuestBook.new(_watch_quest())
	var state := StoryState.new()
	book.start(QUEST, WorldView.from_state(state, book, StoryContext.new(roster)))
	assert_str(String(book.status(QUEST))).is_equal("active")
	ConsequenceRunner.run_effects([Fx.set_state(RECRUIT, RecruitState.REFUSED)], &"test", &"test", state, book,
			ConsequenceRegistry.new(), StoryContext.new(roster))
	assert_str(String(book.status(QUEST))).is_equal("failed")


## A quest that fails when RECRUIT refuses.
func _watch_quest() -> QuestRegistry:
	var objective := ObjectiveData.new()
	objective.id = &"obj_test_watch"
	var quest := QuestData.new()
	quest.id = QUEST
	quest.main_story = false
	quest.objectives = [objective]
	var refused: Array[StringName] = [RecruitState.REFUSED]
	quest.fail_conditions = [Fx.condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, refused)]
	var registry := QuestRegistry.new()
	registry.quests = [quest]
	return registry
